import AudioToolbox
import AVFoundation
import Foundation

/// ADR-003 Fase B (v46.0.0): Sayr Oud Rig AUv3 (`aufx/soud/Sayr`)
/// Channel Strip nativo para Oud físico amplificado (piezo + mic):
/// De-Piezo dinâmico, alinhamento de fase/delay, Body Sculptor IR (Shared Vault),
/// Tracker de fundamental tolerante a cordas duplas, Harmonizador Modal 24-TET/Scala,
/// Cordas Simpáticas dinâmicas e saída paralela Audio-to-MPE (MIDI Output na DAW quando suportado).
public final class SayrOudRigAudioUnit: AUAudioUnit {
    public enum ParameterAddress: AUParameterAddress {
        case hpfHz = 0
        case dePiezoAmount = 1
        case transientSoften = 2
        case phaseInvert = 3
        case phaseDelayMs = 4
        case bodyPreset = 5
        case bodyMix = 6
        case airGain = 7
        case rootPitchClass = 8
        case maqamIndex = 9
        case harmMode = 10
        case harmMix = 11
        case sympAmount = 12
        case wetMix = 13
        case mpeEnabled = 14
        case mpeQuantizeMode = 15
        case mpeGravity = 16
        case mpeBendRange = 17
        case gateDb = 18
        case inputProfile = 19
        case jawariAmount = 20
        case jawariToneHz = 21
        case harmVoice2Mode = 22
        case delayTimeMs = 23
        case delayFeedback = 24
        case delayMix = 25
        case shimmerAmount = 26
    }

    public static let inputProfileLabels = [
        "Oud Piezo / Fishman Blend",
        "Oud Mic Condensador",
        "Guitarra Elétrica (Magnet)",
        "Linha / Pré-amp Direto"
    ]

    public static let bodyPresetLabels = [
        "Damascus Cedar (Quente)",
        "Cairo Walnut (Focado)",
        "Baghdad Spruce (Brilhante)",
        "Studio Condenser Room"
    ]
    public static let rootLabels = ["C", "C#", "D", "Eb", "E", "F", "F#", "G", "Ab", "A", "Bb", "B"]
    public static let maqamLabels = ["Rast", "Bayati", "Hijaz", "Nahawand", "Kurd", "Saba", "Sikah", "Ajam"]
    public static let harmModeLabels = [
        "Desligado",
        "3ª Modal (Maqam)",
        "4ª / Ghammaz",
        "5ª Justa",
        "-1 Oitava (Grave)",
        "+1 Oitava (Agudo)"
    ]
    public static let mpeQuantizeLabels = [
        "Contínuo (Fretless)",
        "Gravity Assist",
        "Snap 24-TET / Scala"
    ]

    public struct SharedVaultScalaSummary {
        public let name: String
        public let sclText: String
    }

    public struct SharedVaultIRSummary {
        public let name: String
        public let filePath: String
    }

    private let kernel: OpaquePointer
    private var inputBus: AUAudioUnitBus
    private var outputBus: AUAudioUnitBus
    private var _inputBusses: AUAudioUnitBusArray!
    private var _outputBusses: AUAudioUnitBusArray!
    private var _parameterTree: AUParameterTree!
    private var _factoryPresets: [AUAudioUnitPreset] = []
    private var _currentPreset: AUAudioUnitPreset?
    private var _scratchL: [Float] = Array(repeating: 0, count: 4096)
    private var _scratchR: [Float] = Array(repeating: 0, count: 4096)
    private var _mpeScratch: [SayrOudMpeEventC] = Array(
        repeating: SayrOudMpeEventC(kind: 0, channel: 1, data1: 60, data2: 0, bend14: 8192, freqHz: 0, centsError: 0),
        count: 32
    )

    public private(set) var activeScalaName: String? = nil
    public private(set) var activeCustomIRName: String? = nil
    private var mtsEspFrequencies128: [Double] = []
    public private(set) var activeMTSESPName: String? = nil
    private var mtsEspWatcher: SayrSharedVaultTuningWatcher?
    public var followStudioTuning: Bool = true {
        didSet { mtsEspWatcher?.isEnabled = followStudioTuning }
    }

    public func applyMTSESPSnapshot(_ snapshot: SayrSharedVaultTuningSnapshot) {
        guard snapshot.frequenciesHz.count == 128 else { return }
        mtsEspFrequencies128 = snapshot.frequenciesHz
        activeMTSESPName = snapshot.name
        if followStudioTuning && activeScalaName == nil {
            mtsEspFrequencies128.withUnsafeBufferPointer { ptr in
                if let base = ptr.baseAddress { sayr_oud_rig_set_scala_128(kernel, base) }
            }
        }
    }

    private func startMTSESPWatcher() {
        if mtsEspWatcher == nil {
            let watcher = SayrSharedVaultTuningWatcher { [weak self] snap in
                self?.applyMTSESPSnapshot(snap)
            }
            watcher.isEnabled = followStudioTuning
            mtsEspWatcher = watcher
        }
        if let snap = mtsEspWatcher?.pollNow() { applyMTSESPSnapshot(snap) }
        mtsEspWatcher?.start()
    }

    public override init(
        componentDescription: AudioComponentDescription,
        options: AudioComponentInstantiationOptions = []
    ) throws {
        guard let k = sayr_oud_rig_create(48000.0) else {
            throw NSError(domain: "SayrOudRigAUv3", code: -1)
        }
        self.kernel = k
        let fmt = AVAudioFormat(standardFormatWithSampleRate: 48000.0, channels: 2)!
        self.inputBus = try AUAudioUnitBus(format: fmt)
        self.outputBus = try AUAudioUnitBus(format: fmt)
        try super.init(componentDescription: componentDescription, options: options)

        self._inputBusses = AUAudioUnitBusArray(audioUnit: self, busType: .input, busses: [inputBus])
        self._outputBusses = AUAudioUnitBusArray(audioUnit: self, busType: .output, busses: [outputBus])
        self.maximumFramesToRender = 4096

        buildParameterTree()
        buildFactoryPresets()
        applyFactoryPreset(number: 0)
    }

    deinit {
        mtsEspWatcher?.stop()
        sayr_oud_rig_destroy(kernel)
    }

    public override var inputBusses: AUAudioUnitBusArray { _inputBusses }
    public override var outputBusses: AUAudioUnitBusArray { _outputBusses }
    public override var parameterTree: AUParameterTree? {
        get { _parameterTree }
        set { _parameterTree = newValue }
    }
    public override var factoryPresets: [AUAudioUnitPreset]? { _factoryPresets }
    public override var supportsUserPresets: Bool { true }
    public override var midiOutputNames: [String] { ["Sayr Oud Audio-to-MPE Out"] }

    public override var currentPreset: AUAudioUnitPreset? {
        get { _currentPreset }
        set {
            _currentPreset = newValue
            if let num = newValue?.number, num >= 0 {
                applyFactoryPreset(number: num)
            }
        }
    }

    public override var canProcessInPlace: Bool { false }
    public override var latency: TimeInterval { 0.0012 } // ~1.2 ms (zero-latency De-Piezo + direct IR)

    private func buildParameterTree() {
        let pHpf = AUParameterTree.createParameter(withIdentifier: "hpfHz", name: "HPF Subsônico", address: ParameterAddress.hpfHz.rawValue, min: 45, max: 140, unit: .hertz, unitName: nil, flags: [.flag_IsReadable, .flag_IsWritable], valueStrings: nil, dependentParameters: nil)
        let pDePiezo = AUParameterTree.createParameter(withIdentifier: "dePiezoAmount", name: "De-Piezo Anti-Quack", address: ParameterAddress.dePiezoAmount.rawValue, min: 0, max: 1, unit: .generic, unitName: nil, flags: [.flag_IsReadable, .flag_IsWritable], valueStrings: nil, dependentParameters: nil)
        let pSoft = AUParameterTree.createParameter(withIdentifier: "transientSoften", name: "Suavizar Risha", address: ParameterAddress.transientSoften.rawValue, min: 0, max: 1, unit: .generic, unitName: nil, flags: [.flag_IsReadable, .flag_IsWritable], valueStrings: nil, dependentParameters: nil)
        let pPhase = AUParameterTree.createParameter(withIdentifier: "phaseInvert", name: "Inverter Fase", address: ParameterAddress.phaseInvert.rawValue, min: 0, max: 1, unit: .boolean, unitName: nil, flags: [.flag_IsReadable, .flag_IsWritable], valueStrings: nil, dependentParameters: nil)
        let pDelay = AUParameterTree.createParameter(withIdentifier: "phaseDelayMs", name: "Alinhamento Fase (ms)", address: ParameterAddress.phaseDelayMs.rawValue, min: 0, max: 2, unit: .milliseconds, unitName: nil, flags: [.flag_IsReadable, .flag_IsWritable], valueStrings: nil, dependentParameters: nil)
        let pBodyPreset = AUParameterTree.createParameter(withIdentifier: "bodyPreset", name: "Corpo de Oud (IR)", address: ParameterAddress.bodyPreset.rawValue, min: 0, max: 3, unit: .indexed, unitName: nil, flags: [.flag_IsReadable, .flag_IsWritable], valueStrings: Self.bodyPresetLabels, dependentParameters: nil)
        let pBodyMix = AUParameterTree.createParameter(withIdentifier: "bodyMix", name: "Body IR Mix", address: ParameterAddress.bodyMix.rawValue, min: 0, max: 1, unit: .generic, unitName: nil, flags: [.flag_IsReadable, .flag_IsWritable], valueStrings: nil, dependentParameters: nil)
        let pAir = AUParameterTree.createParameter(withIdentifier: "airGain", name: "Ar / Brilho (dB)", address: ParameterAddress.airGain.rawValue, min: -6, max: 9, unit: .decibels, unitName: nil, flags: [.flag_IsReadable, .flag_IsWritable], valueStrings: nil, dependentParameters: nil)
        let pRoot = AUParameterTree.createParameter(withIdentifier: "rootPitchClass", name: "Tônica", address: ParameterAddress.rootPitchClass.rawValue, min: 0, max: 11, unit: .indexed, unitName: nil, flags: [.flag_IsReadable, .flag_IsWritable], valueStrings: Self.rootLabels, dependentParameters: nil)
        let pMaqam = AUParameterTree.createParameter(withIdentifier: "maqamIndex", name: "Maqam 24-TET", address: ParameterAddress.maqamIndex.rawValue, min: 0, max: 7, unit: .indexed, unitName: nil, flags: [.flag_IsReadable, .flag_IsWritable], valueStrings: Self.maqamLabels, dependentParameters: nil)
        let pHarmMode = AUParameterTree.createParameter(withIdentifier: "harmMode", name: "Harmonizador Modal", address: ParameterAddress.harmMode.rawValue, min: 0, max: 5, unit: .indexed, unitName: nil, flags: [.flag_IsReadable, .flag_IsWritable], valueStrings: Self.harmModeLabels, dependentParameters: nil)
        let pHarmMix = AUParameterTree.createParameter(withIdentifier: "harmMix", name: "Harmonizador Mix", address: ParameterAddress.harmMix.rawValue, min: 0, max: 1, unit: .generic, unitName: nil, flags: [.flag_IsReadable, .flag_IsWritable], valueStrings: nil, dependentParameters: nil)
        let pSymp = AUParameterTree.createParameter(withIdentifier: "sympAmount", name: "Cordas Simpáticas", address: ParameterAddress.sympAmount.rawValue, min: 0, max: 1, unit: .generic, unitName: nil, flags: [.flag_IsReadable, .flag_IsWritable], valueStrings: nil, dependentParameters: nil)
        let pWet = AUParameterTree.createParameter(withIdentifier: "wetMix", name: "Dry / Wet Global", address: ParameterAddress.wetMix.rawValue, min: 0, max: 1, unit: .generic, unitName: nil, flags: [.flag_IsReadable, .flag_IsWritable], valueStrings: nil, dependentParameters: nil)
        let pMpeEn = AUParameterTree.createParameter(withIdentifier: "mpeEnabled", name: "Audio-to-MPE Ativo", address: ParameterAddress.mpeEnabled.rawValue, min: 0, max: 1, unit: .boolean, unitName: nil, flags: [.flag_IsReadable, .flag_IsWritable], valueStrings: nil, dependentParameters: nil)
        let pMpeMode = AUParameterTree.createParameter(withIdentifier: "mpeQuantizeMode", name: "Modo Pitch MPE", address: ParameterAddress.mpeQuantizeMode.rawValue, min: 0, max: 2, unit: .indexed, unitName: nil, flags: [.flag_IsReadable, .flag_IsWritable], valueStrings: Self.mpeQuantizeLabels, dependentParameters: nil)
        let pMpeGrav = AUParameterTree.createParameter(withIdentifier: "mpeGravity", name: "Gravity Assist", address: ParameterAddress.mpeGravity.rawValue, min: 0, max: 1, unit: .generic, unitName: nil, flags: [.flag_IsReadable, .flag_IsWritable], valueStrings: nil, dependentParameters: nil)
        let pMpeBend = AUParameterTree.createParameter(withIdentifier: "mpeBendRange", name: "MPE Bend Range", address: ParameterAddress.mpeBendRange.rawValue, min: 2, max: 48, unit: .generic, unitName: nil, flags: [.flag_IsReadable, .flag_IsWritable], valueStrings: nil, dependentParameters: nil)
        let pGate = AUParameterTree.createParameter(withIdentifier: "gateDb", name: "Gate Tracker (dB)", address: ParameterAddress.gateDb.rawValue, min: -72, max: -18, unit: .decibels, unitName: nil, flags: [.flag_IsReadable, .flag_IsWritable], valueStrings: nil, dependentParameters: nil)
        let pProfile = AUParameterTree.createParameter(withIdentifier: "inputProfile", name: "Perfil de Entrada", address: ParameterAddress.inputProfile.rawValue, min: 0, max: 3, unit: .indexed, unitName: nil, flags: [.flag_IsReadable, .flag_IsWritable], valueStrings: Self.inputProfileLabels, dependentParameters: nil)
        let pJawari = AUParameterTree.createParameter(withIdentifier: "jawariAmount", name: "Jawari Ponte Simpática", address: ParameterAddress.jawariAmount.rawValue, min: 0, max: 1, unit: .generic, unitName: nil, flags: [.flag_IsReadable, .flag_IsWritable], valueStrings: nil, dependentParameters: nil)
        let pJawariTone = AUParameterTree.createParameter(withIdentifier: "jawariToneHz", name: "Jawari Brilho (Hz)", address: ParameterAddress.jawariToneHz.rawValue, min: 800, max: 5500, unit: .hertz, unitName: nil, flags: [.flag_IsReadable, .flag_IsWritable], valueStrings: nil, dependentParameters: nil)
        let pHarm2 = AUParameterTree.createParameter(withIdentifier: "harmVoice2Mode", name: "Harmonizador Voz 2", address: ParameterAddress.harmVoice2Mode.rawValue, min: 0, max: 5, unit: .indexed, unitName: nil, flags: [.flag_IsReadable, .flag_IsWritable], valueStrings: Self.harmModeLabels, dependentParameters: nil)
        let pDlyTime = AUParameterTree.createParameter(withIdentifier: "delayTimeMs", name: "Delay 24-TET (ms)", address: ParameterAddress.delayTimeMs.rawValue, min: 40, max: 1200, unit: .milliseconds, unitName: nil, flags: [.flag_IsReadable, .flag_IsWritable], valueStrings: nil, dependentParameters: nil)
        let pDlyFb = AUParameterTree.createParameter(withIdentifier: "delayFeedback", name: "Delay Feedback", address: ParameterAddress.delayFeedback.rawValue, min: 0, max: 0.82, unit: .generic, unitName: nil, flags: [.flag_IsReadable, .flag_IsWritable], valueStrings: nil, dependentParameters: nil)
        let pDlyMix = AUParameterTree.createParameter(withIdentifier: "delayMix", name: "Delay Mix", address: ParameterAddress.delayMix.rawValue, min: 0, max: 1, unit: .generic, unitName: nil, flags: [.flag_IsReadable, .flag_IsWritable], valueStrings: nil, dependentParameters: nil)
        let pShim = AUParameterTree.createParameter(withIdentifier: "shimmerAmount", name: "Shimmer Oitava", address: ParameterAddress.shimmerAmount.rawValue, min: 0, max: 1, unit: .generic, unitName: nil, flags: [.flag_IsReadable, .flag_IsWritable], valueStrings: nil, dependentParameters: nil)

        pHpf.value = 70
        pDePiezo.value = 0.58
        pSoft.value = 0.30
        pPhase.value = 0
        pDelay.value = 0
        pBodyPreset.value = 0
        pBodyMix.value = 0.50
        pAir.value = 1.0
        pRoot.value = 0
        pMaqam.value = 0
        pHarmMode.value = 0
        pHarmMix.value = 0.0
        pSymp.value = 0.28
        pWet.value = 0.90
        pMpeEn.value = 1
        pMpeMode.value = 0
        pMpeGrav.value = 0.35
        pMpeBend.value = 48
        pGate.value = -46
        pProfile.value = 0
        pJawari.value = 0.0
        pJawariTone.value = 2600
        pHarm2.value = 0
        pDlyTime.value = 320
        pDlyFb.value = 0.38
        pDlyMix.value = 0.0
        pShim.value = 0.0

        let allParams = [
            pHpf, pDePiezo, pSoft, pPhase, pDelay,
            pBodyPreset, pBodyMix, pAir,
            pRoot, pMaqam, pHarmMode, pHarmMix, pSymp, pWet,
            pMpeEn, pMpeMode, pMpeGrav, pMpeBend, pGate,
            pProfile, pJawari, pJawariTone, pHarm2, pDlyTime, pDlyFb, pDlyMix, pShim
        ]
        _parameterTree = AUParameterTree.createTree(withChildren: allParams)
        _parameterTree.implementorValueObserver = { [weak self] _, _ in
            self?.syncParamsToKernel()
        }
        syncParamsToKernel()
    }

    private func buildFactoryPresets() {
        let names = [
            "Oud Piezo ao Vivo (De-Piezo + Cedar)",
            "Oud Estúdio (Mic + Piezo Alinhado)",
            "Oud + Harmonizador 3ª Neutra (Rast)",
            "Oud Câmara Simpática (Bayati)",
            "Oud Sub-Oitava + Brilho (Hijaz)",
            "Audio-to-MPE Contínuo (Synth Layer)"
        ]
        _factoryPresets = names.enumerated().map { idx, name in
            let p = AUAudioUnitPreset()
            p.number = idx
            p.name = name
            return p
        }
    }

    public func applyFactoryPreset(number: Int) {
        func set(_ addr: ParameterAddress, _ val: Float) {
            _parameterTree.parameter(withAddress: addr.rawValue)?.value = val
        }
        switch number {
        case 0: // Oud Piezo ao Vivo
            set(.hpfHz, 75); set(.dePiezoAmount, 0.72); set(.transientSoften, 0.35); set(.phaseInvert, 0); set(.phaseDelayMs, 0)
            set(.bodyPreset, 0); set(.bodyMix, 0.55); set(.airGain, 1.5)
            set(.harmMode, 0); set(.harmMix, 0.0); set(.sympAmount, 0.25); set(.wetMix, 0.95)
            set(.mpeEnabled, 1); set(.mpeQuantizeMode, 0); set(.mpeBendRange, 48)
        case 1: // Oud Estúdio Mic + Piezo
            set(.hpfHz, 62); set(.dePiezoAmount, 0.42); set(.transientSoften, 0.20); set(.phaseInvert, 0); set(.phaseDelayMs, 0.45)
            set(.bodyPreset, 3); set(.bodyMix, 0.40); set(.airGain, 2.0)
            set(.harmMode, 0); set(.harmMix, 0.0); set(.sympAmount, 0.18); set(.wetMix, 0.85)
        case 2: // Harmonizador 3ª Neutra Rast
            set(.hpfHz, 70); set(.dePiezoAmount, 0.55); set(.bodyPreset, 1); set(.bodyMix, 0.48); set(.airGain, 1.0)
            set(.rootPitchClass, 0); set(.maqamIndex, 0); set(.harmMode, 1); set(.harmMix, 0.38); set(.sympAmount, 0.32); set(.wetMix, 0.92)
        case 3: // Câmara Simpática Bayati
            set(.hpfHz, 68); set(.dePiezoAmount, 0.50); set(.bodyPreset, 0); set(.bodyMix, 0.62); set(.airGain, 0.5)
            set(.rootPitchClass, 2); set(.maqamIndex, 1); set(.harmMode, 2); set(.harmMix, 0.22); set(.sympAmount, 0.58); set(.wetMix, 0.95)
        case 4: // Sub-Oitava Hijaz
            set(.hpfHz, 72); set(.dePiezoAmount, 0.60); set(.bodyPreset, 2); set(.bodyMix, 0.52); set(.airGain, 2.5)
            set(.rootPitchClass, 2); set(.maqamIndex, 2); set(.harmMode, 4); set(.harmMix, 0.34); set(.sympAmount, 0.24); set(.wetMix, 0.92)
        default: // Audio-to-MPE Contínuo
            set(.hpfHz, 65); set(.dePiezoAmount, 0.45); set(.bodyPreset, 1); set(.bodyMix, 0.35); set(.airGain, 1.0)
            set(.harmMode, 0); set(.harmMix, 0.0); set(.sympAmount, 0.15); set(.wetMix, 0.80)
            set(.mpeEnabled, 1); set(.mpeQuantizeMode, 0); set(.mpeGravity, 0.25); set(.mpeBendRange, 48); set(.gateDb, -48)
        }
        syncParamsToKernel()
    }

    private func syncParamsToKernel() {
        func val(_ addr: ParameterAddress, fallback: Float) -> Float {
            _parameterTree.parameter(withAddress: addr.rawValue)?.value ?? fallback
        }
        sayr_oud_rig_set_input(
            kernel,
            val(.hpfHz, fallback: 70),
            val(.dePiezoAmount, fallback: 0.58),
            val(.transientSoften, fallback: 0.30),
            val(.phaseInvert, fallback: 0) >= 0.5 ? 1 : 0,
            val(.phaseDelayMs, fallback: 0)
        )
        sayr_oud_rig_set_body(
            kernel,
            Int32(round(val(.bodyPreset, fallback: 0))),
            val(.bodyMix, fallback: 0.50),
            val(.airGain, fallback: 1.0)
        )
        sayr_oud_rig_set_maqam(
            kernel,
            Int32(round(val(.rootPitchClass, fallback: 0))),
            Int32(round(val(.maqamIndex, fallback: 0)))
        )
        sayr_oud_rig_set_effects(
            kernel,
            Int32(round(val(.harmMode, fallback: 0))),
            val(.harmMix, fallback: 0.0),
            val(.sympAmount, fallback: 0.28),
            val(.wetMix, fallback: 0.90)
        )
        sayr_oud_rig_set_v2_fx(
            kernel,
            val(.jawariAmount, fallback: 0.0),
            val(.jawariToneHz, fallback: 2600.0),
            Int32(round(val(.harmVoice2Mode, fallback: 0))),
            val(.delayTimeMs, fallback: 320.0),
            val(.delayFeedback, fallback: 0.38),
            val(.delayMix, fallback: 0.0),
            val(.shimmerAmount, fallback: 0.0)
        )
        sayr_oud_rig_set_mpe(
            kernel,
            val(.mpeEnabled, fallback: 1) >= 0.5 ? 1 : 0,
            Int32(round(val(.mpeQuantizeMode, fallback: 0))),
            val(.mpeGravity, fallback: 0.35),
            val(.mpeBendRange, fallback: 48),
            val(.gateDb, fallback: -46)
        )
    }

    public func currentTelemetry() -> SayrOudRigTelemetryC {
        sayr_oud_rig_get_telemetry(kernel)
    }

    // MARK: - App Group Shared Vault (Scala .scl + Custom IR .wav)
    private func sharedVaultDir() -> URL {
        if let grp = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: "group.labs.sayraudio.studio.shared") {
            return grp.appendingPathComponent("SayrSharedVault", isDirectory: true)
        }
        let appSup = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
        return appSup.appendingPathComponent("SayrAudioLabs/SayrSharedVault", isDirectory: true)
    }

    public func loadSharedVaultScalaScales() -> [SharedVaultScalaSummary] {
        let url = sharedVaultDir().appendingPathComponent("shared-scala.json")
        guard let data = try? Data(contentsOf: url),
              let arr = try? JSONSerialization.jsonObject(with: data) as? [[String: Any]] else {
            return []
        }
        return arr.compactMap { obj in
            guard let name = obj["name"] as? String, let scl = obj["sclText"] as? String else { return nil }
            return SharedVaultScalaSummary(name: name, sclText: scl)
        }
    }

    public func loadScalaScl(_ sclText: String, name: String) -> Bool {
        let lines = sclText.components(separatedBy: .newlines)
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty && !$0.hasPrefix("!") }
        guard lines.count >= 3, let count = Int(lines[1]), count >= 2, count <= 128 else { return false }
        var cents: [Double] = []
        for raw in lines.dropFirst(2).prefix(count) {
            let tok = raw.split(separator: " ").first.map(String.init) ?? raw
            if tok.contains("/") {
                let parts = tok.split(separator: "/")
                if parts.count == 2, let n = Double(parts[0]), let d = Double(parts[1]), n > 0, d > 0 {
                    cents.append(1200.0 * log2(n / d))
                }
            } else if let c = Double(tok), c.isFinite {
                cents.append(c)
            }
        }
        guard cents.count == count else { return false }
        let period = cents.last ?? 1200.0
        var table = [Double](repeating: 440.0, count: 128)
        for m in 0..<128 {
            let rel = m - 60
            let oct = Int(floor(Double(rel) / Double(count)))
            let deg = ((rel % count) + count) % count
            let cOff = Double(oct) * period + (deg == 0 ? 0.0 : cents[deg - 1])
            table[m] = 261.6255653 * pow(2.0, cOff / 1200.0)
        }
        table.withUnsafeBufferPointer { ptr in
            if let base = ptr.baseAddress {
                sayr_oud_rig_set_scala_128(kernel, base)
            }
        }
        activeScalaName = name
        return true
    }

    public func clearScalaTuning() {
        sayr_oud_rig_clear_scala(kernel)
        activeScalaName = nil
    }

    public func loadSharedVaultIRs() -> [SharedVaultIRSummary] {
        let idxUrl = sharedVaultDir().appendingPathComponent("shared-irs-index.json")
        guard let data = try? Data(contentsOf: idxUrl),
              let arr = try? JSONSerialization.jsonObject(with: data) as? [[String: Any]] else {
            return []
        }
        return arr.compactMap { obj in
            guard let name = obj["name"] as? String,
                  let path = obj["filePath"] as? String,
                  FileManager.default.fileExists(atPath: path) else { return nil }
            return SharedVaultIRSummary(name: name, filePath: path)
        }
    }

    public func loadCustomIRFromFile(_ path: String, name: String) -> Bool {
        guard let file = try? AVAudioFile(forReading: URL(fileURLWithPath: path)) else { return false }
        let frames = min(512, Int(file.length))
        guard frames > 16,
              let fmt = AVAudioFormat(commonFormat: .pcmFormatFloat32, sampleRate: file.processingFormat.sampleRate, channels: 1, interleaved: false),
              let buf = AVAudioPCMBuffer(pcmFormat: fmt, frameCapacity: AVAudioFrameCount(frames)) else { return false }
        do {
            try file.read(into: buf, frameCount: AVAudioFrameCount(frames))
        } catch {
            return false
        }
        guard let ch0 = buf.floatChannelData?[0] else { return false }
        let loaded = sayr_oud_rig_load_ir(kernel, ch0, Int32(buf.frameLength))
        if loaded > 0 {
            activeCustomIRName = name
            return true
        }
        return false
    }

    public override func allocateRenderResources() throws {
        try super.allocateRenderResources()
        sayr_oud_rig_reset(kernel)
        syncParamsToKernel()
        startMTSESPWatcher()
    }

    public override var internalRenderBlock: AUInternalRenderBlock {
        let k = self.kernel
        let midiOutBlock = self.midiOutputEventBlock

        return { [weak self] actionFlags, timestamp, frameCount, _, outputData, _, pullInputBlock in
            guard let self else { return noErr }
            let n = min(Int(frameCount), self._scratchL.count)
            guard n > 0 else { return noErr }

            if let pull = pullInputBlock {
                let status = pull(actionFlags, timestamp, frameCount, 0, outputData)
                if status != noErr { return status }
            }

            let abl = UnsafeMutableAudioBufferListPointer(outputData)
            guard abl.count >= 1, let buf0 = abl[0].mData?.assumingMemoryBound(to: Float.self) else {
                return noErr
            }
            let buf1 = (abl.count > 1) ? abl[1].mData?.assumingMemoryBound(to: Float.self) : nil

            self._scratchL.withUnsafeMutableBufferPointer { sL in
                self._scratchR.withUnsafeMutableBufferPointer { sR in
                    for i in 0..<n {
                        sL[i] = buf0[i]
                        sR[i] = buf1?[i] ?? buf0[i]
                    }
                    sayr_oud_rig_process(k, sL.baseAddress, sR.baseAddress, buf0, buf1 ?? buf0, Int32(n))
                }
            }

            // Emit parallel Audio-to-MPE MIDI Output to DAW if host provides midiOutputEventBlock
            if let emit = midiOutBlock {
                let evCount = self._mpeScratch.withUnsafeMutableBufferPointer { ptr -> Int32 in
                    sayr_oud_rig_poll_mpe_events(k, ptr.baseAddress, Int32(ptr.count))
                }
                if evCount > 0 {
                    let sampleTime = timestamp.pointee.mSampleTime
                    for i in 0..<Int(evCount) {
                        let ev = self._mpeScratch[i]
                        let ch = ev.channel & 0x0F
                        var bytes: [UInt8] = [0, 0, 0]
                        var len = 3
                        switch ev.kind {
                        case 0: // NoteOn
                            bytes[0] = 0x90 | ch; bytes[1] = ev.data1 & 0x7F; bytes[2] = ev.data2 & 0x7F
                        case 1: // NoteOff
                            bytes[0] = 0x80 | ch; bytes[1] = ev.data1 & 0x7F; bytes[2] = 0
                        case 2: // PitchBend 14-bit
                            bytes[0] = 0xE0 | ch
                            bytes[1] = UInt8(ev.bend14 & 0x7F)
                            bytes[2] = UInt8((ev.bend14 >> 7) & 0x7F)
                        case 3: // CC74 Slide
                            bytes[0] = 0xB0 | ch; bytes[1] = 74; bytes[2] = ev.data1 & 0x7F
                        case 4: // Channel Pressure
                            bytes[0] = 0xD0 | ch; bytes[1] = ev.data1 & 0x7F; len = 2
                        default:
                            continue
                        }
                        bytes.withUnsafeBufferPointer { bPtr in
                            if let base = bPtr.baseAddress {
                                _ = emit(AUEventSampleTime(sampleTime), 0, len, base)
                            }
                        }
                    }
                }
            }

            return noErr
        }
    }
}
