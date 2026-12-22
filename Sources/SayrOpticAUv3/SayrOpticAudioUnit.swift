import AudioToolbox
import AVFoundation
import Foundation

/// ADR-003 Fase A + Ciclo 5 (v49.0.0): Sayr Optic AUv3 Instrument (`aumu` / `sopt` / `Sayr`).
/// Sintetizador aditivo microtonal de 32 parciais (8 vozes, 6 paletas espectrais,
/// Per-Voice MPE completo com Pitch Bend/Slide CC74/Pressure, envelope ADSR + filtro ZDF SVF)
/// + Sidechain Spectral Filter de 16 bandas afinadas no Maqam/Scala
/// com tabela de 128 notas Scala (.scl) sincronizada via App Group Shared Vault.
public final class SayrOpticAudioUnit: AUAudioUnit {
    public enum ParameterAddress: AUParameterAddress {
        case palette = 0
        case brightness = 1
        case organicDrift = 2
        case attackMs = 3
        case releaseMs = 4
        case maqamIndex = 5
        case rootPitchClass = 6
        case decayMs = 7
        case sustainLevel = 8
        case filterCutoffHz = 9
        case filterResonance = 10
        case mpeBendRange = 11
        case sidechainMix = 12
    }

    public static let appGroupIdentifier = "group.labs.sayraudio.studio.shared"
    public static let paletteLabels = [
        "Âmbar · Senoide",
        "Ciano · Ímpares",
        "Violeta · Banda",
        "Formante Vocal",
        "Sinos Inarmônicos",
        "Corda 24-TET"
    ]
    public static let maqamLabels = [
        "Livre (12-TET)", "Rast", "Bayati", "Hijaz", "Saba", "Nahawand", "Kurd"
    ]
    public static let rootLabels = ["C", "C#", "D", "Eb", "E", "F", "F#", "G", "Ab", "A", "Bb", "B"]

    private static let maqamIntervals24: [[Double]] = [
        [],
        [0, 4, 7, 10, 14, 18, 21, 24],
        [0, 3, 6, 10, 14, 16, 20, 24],
        [0, 2, 8, 10, 14, 16, 20, 24],
        [0, 3, 6, 8, 12, 16, 18, 24],
        [0, 4, 6, 10, 14, 16, 22, 24],
        [0, 2, 6, 10, 14, 16, 20, 24]
    ]

    public struct SharedVaultScalaSummary: Sendable {
        public let name: String
        public let sclText: String
    }

    private var kernel: OpaquePointer?
    private var inputBus: AUAudioUnitBus?
    private var outputBus: AUAudioUnitBus?
    private var inputBusArray: AUAudioUnitBusArray?
    private var outputBusArray: AUAudioUnitBusArray?
    private var inputPCMBuffer: AVAudioPCMBuffer?
    private var _parameterTree: AUParameterTree?
    private var _currentPreset: AUAudioUnitPreset?

    private var cachedMaqamIndex: Int = 1
    private var cachedRootPitchClass: Int = 0
    private var cachedMpeBendRange: Double = 48.0
    private var cachedSidechainMix: Float = 0.0
    private var customScalaCents: [Double] = []
    public private(set) var activeScalaName: String? = nil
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
        if let k = kernel, followStudioTuning && customScalaCents.isEmpty {
            mtsEspFrequencies128.withUnsafeBufferPointer { ptr in
                if let base = ptr.baseAddress { sayr_dream_set_tuning_128(k, base) }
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

    private static let _factoryPresets: [AUAudioUnitPreset] = [
        (0,  "Glissando Harmônico"),
        (1,  "Nuvem Espectral (3 Camadas)"),
        (2,  "Trama Microtonal 24-TET"),
        (3,  "Prisma Hijaz 24-TET"),
        (4,  "Órgão de Catedral Harmônico"),
        (5,  "Fitas de Aurora (Vida Orgânica)"),
        (6,  "Cânone Caleidoscópico"),
        (7,  "Coro de Obsidiana"),
        (8,  "Enxame Cintilante"),
        (9,  "Véu Bayati Microtonal"),
        (10, "Rede de Pulsares"),
        (11, "Maré do Solstício")
    ].map { num, title in
        let p = AUAudioUnitPreset()
        p.number = num
        p.name = title
        return p
    }

    public override var factoryPresets: [AUAudioUnitPreset]? { Self._factoryPresets }
    public override var supportsUserPresets: Bool { true }

    public override var currentPreset: AUAudioUnitPreset? {
        get { _currentPreset }
        set {
            _currentPreset = newValue
            guard let num = newValue?.number else { return }
            applyFactoryPreset(number: num)
        }
    }

    public func applyFactoryPreset(number: Int) {
        func set(_ addr: ParameterAddress, _ val: AUValue) {
            _parameterTree?.parameter(withAddress: addr.rawValue)?.value = val
        }
        switch number {
        case 0: // Glissando Harmônico
            set(.palette, 0); set(.brightness, 0.58); set(.organicDrift, 0.24)
            set(.attackMs, 24); set(.decayMs, 220); set(.sustainLevel, 0.78); set(.releaseMs, 420)
            set(.filterCutoffHz, 7800); set(.filterResonance, 0.22); set(.maqamIndex, 1); set(.rootPitchClass, 0)
            set(.sidechainMix, 0.0)
        case 1: // Nuvem Espectral (3 Camadas)
            set(.palette, 2); set(.brightness, 0.52); set(.organicDrift, 0.44)
            set(.attackMs, 140); set(.decayMs, 380); set(.sustainLevel, 0.86); set(.releaseMs, 1100)
            set(.filterCutoffHz, 5200); set(.filterResonance, 0.34); set(.maqamIndex, 1); set(.rootPitchClass, 0)
            set(.sidechainMix, 0.0)
        case 2: // Trama Microtonal 24-TET
            set(.palette, 5); set(.brightness, 0.66); set(.organicDrift, 0.20)
            set(.attackMs, 14); set(.decayMs, 260); set(.sustainLevel, 0.62); set(.releaseMs, 560)
            set(.filterCutoffHz, 6800); set(.filterResonance, 0.26); set(.maqamIndex, 1); set(.rootPitchClass, 0)
            set(.sidechainMix, 0.0)
        case 3: // Prisma Hijaz 24-TET
            set(.palette, 1); set(.brightness, 0.70); set(.organicDrift, 0.26)
            set(.attackMs, 18); set(.decayMs, 300); set(.sustainLevel, 0.72); set(.releaseMs, 640)
            set(.filterCutoffHz, 8400); set(.filterResonance, 0.30); set(.maqamIndex, 3); set(.rootPitchClass, 2)
            set(.sidechainMix, 0.0)
        case 4: // Órgão de Catedral Harmônico
            set(.palette, 0); set(.brightness, 0.78); set(.organicDrift, 0.14)
            set(.attackMs, 45); set(.decayMs, 240); set(.sustainLevel, 0.92); set(.releaseMs, 980)
            set(.filterCutoffHz, 9400); set(.filterResonance, 0.18); set(.maqamIndex, 5); set(.rootPitchClass, 0)
            set(.sidechainMix, 0.0)
        case 5: // Fitas de Aurora (Vida Orgânica)
            set(.palette, 2); set(.brightness, 0.62); set(.organicDrift, 0.68)
            set(.attackMs, 120); set(.decayMs, 420); set(.sustainLevel, 0.84); set(.releaseMs, 1350)
            set(.filterCutoffHz, 6200); set(.filterResonance, 0.38); set(.maqamIndex, 1); set(.rootPitchClass, 7)
            set(.sidechainMix, 0.0)
        case 6: // Cânone Caleidoscópico
            set(.palette, 4); set(.brightness, 0.74); set(.organicDrift, 0.30)
            set(.attackMs, 8); set(.decayMs, 420); set(.sustainLevel, 0.42); set(.releaseMs, 860)
            set(.filterCutoffHz, 9800); set(.filterResonance, 0.22); set(.maqamIndex, 3); set(.rootPitchClass, 2)
            set(.sidechainMix, 0.0)
        case 7: // Coro de Obsidiana
            set(.palette, 3); set(.brightness, 0.48); set(.organicDrift, 0.38)
            set(.attackMs, 160); set(.decayMs, 380); set(.sustainLevel, 0.88); set(.releaseMs, 1240)
            set(.filterCutoffHz, 4200); set(.filterResonance, 0.36); set(.maqamIndex, 4); set(.rootPitchClass, 2)
            set(.sidechainMix, 0.0)
        case 8: // Enxame Cintilante
            set(.palette, 4); set(.brightness, 0.84); set(.organicDrift, 0.56)
            set(.attackMs, 6); set(.decayMs, 220); set(.sustainLevel, 0.38); set(.releaseMs, 720)
            set(.filterCutoffHz, 11800); set(.filterResonance, 0.28); set(.maqamIndex, 1); set(.rootPitchClass, 0)
            set(.sidechainMix, 0.0)
        case 9: // Véu Bayati Microtonal
            set(.palette, 3); set(.brightness, 0.56); set(.organicDrift, 0.34)
            set(.attackMs, 90); set(.decayMs, 340); set(.sustainLevel, 0.82); set(.releaseMs, 880)
            set(.filterCutoffHz, 5600); set(.filterResonance, 0.30); set(.maqamIndex, 2); set(.rootPitchClass, 2)
            set(.sidechainMix, 0.0)
        case 10: // Rede de Pulsares
            set(.palette, 1); set(.brightness, 0.76); set(.organicDrift, 0.22)
            set(.attackMs, 4); set(.decayMs, 180); set(.sustainLevel, 0.32); set(.releaseMs, 480)
            set(.filterCutoffHz, 8900); set(.filterResonance, 0.42); set(.maqamIndex, 6); set(.rootPitchClass, 2)
            set(.sidechainMix, 0.0)
        case 11: // Maré do Solstício
            set(.palette, 2); set(.brightness, 0.46); set(.organicDrift, 0.52)
            set(.attackMs, 210); set(.decayMs, 480); set(.sustainLevel, 0.88); set(.releaseMs, 1600)
            set(.filterCutoffHz, 4400); set(.filterResonance, 0.34); set(.maqamIndex, 5); set(.rootPitchClass, 0)
            set(.sidechainMix, 0.0)
        default:
            break
        }
        pushAllParametersToKernel()
    }

    public static func sharedVaultDirectoryURL() -> URL {
        if let groupURL = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: appGroupIdentifier) {
            return groupURL.appendingPathComponent("SayrSharedVault", isDirectory: true)
        }
        let appSupport = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? FileManager.default.temporaryDirectory
        return appSupport.appendingPathComponent("SayrAudioLabs/SharedVault", isDirectory: true)
    }

    public func loadSharedVaultScalaScales() -> [SharedVaultScalaSummary] {
        let url = Self.sharedVaultDirectoryURL().appendingPathComponent("shared-scala.json")
        guard let data = try? Data(contentsOf: url),
              let raw = try? JSONSerialization.jsonObject(with: data) as? [[String: Any]] else {
            return []
        }
        return raw.compactMap { item in
            guard let name = item["name"] as? String, let scl = item["sclText"] as? String else { return nil }
            return SharedVaultScalaSummary(name: name, sclText: scl)
        }
    }

    @discardableResult
    public func loadScalaScl(_ content: String, name: String? = nil) -> Bool {
        guard content.utf8.count <= 512_000 else { return false }
        let lines = content.components(separatedBy: .newlines)
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty && !$0.hasPrefix("!") }
        guard lines.count >= 2, let count = Int(lines[1]), count >= 1, count <= 128 else { return false }
        var cents: [Double] = []
        cents.reserveCapacity(count)
        for raw in lines.dropFirst(2).prefix(count) {
            let token = raw.split(whereSeparator: { $0.isWhitespace }).first.map(String.init) ?? ""
            if token.contains("/") {
                let parts = token.split(separator: "/")
                guard parts.count == 2, let num = Double(parts[0]), let den = Double(parts[1]), num > 0, den > 0 else { return false }
                let c = 1200.0 * log2(num / den)
                guard c.isFinite else { return false }
                cents.append(c)
            } else if let c = Double(token), c.isFinite {
                cents.append(c)
            } else {
                return false
            }
        }
        guard !cents.isEmpty else { return false }
        customScalaCents = cents
        activeScalaName = name ?? (lines[0].isEmpty ? "Scala (\(cents.count) graus)" : lines[0])
        pushTuningTableToKernel()
        return true
    }

    public func clearScalaTuning() {
        customScalaCents = []
        activeScalaName = nil
        pushTuningTableToKernel()
    }

    public func triggerPreviewNote(midiNote: UInt8 = 60, velocity: Float = 0.85) {
        guard let k = kernel else { return }
        sayr_dream_optic_mpe_note_on(k, 1, midiNote, velocity)
    }

    public func releasePreviewNote(midiNote: UInt8 = 60) {
        guard let k = kernel else { return }
        sayr_dream_optic_mpe_note_off(k, 1, midiNote)
    }

    public func currentPeakLevel() -> Float {
        guard let k = kernel else { return 0.0 }
        return sayr_dream_optic_get_peak(k)
    }

    public func activeVoiceCount() -> Int {
        guard let k = kernel else { return 0 }
        return Int(sayr_dream_optic_get_active_voices(k))
    }

    public override var fullState: [String: Any]? {
        get {
            var state = super.fullState ?? [:]
            var paramsDict: [String: Double] = [:]
            if let all = _parameterTree?.allParameters {
                for p in all { paramsDict[p.identifier] = Double(p.value) }
            }
            state["sayrOpticParameters"] = paramsDict
            if !customScalaCents.isEmpty { state["sayrOpticScalaCents"] = customScalaCents }
            if let name = activeScalaName { state["sayrOpticScalaName"] = name }
            return state
        }
        set {
            super.fullState = newValue
            if let paramsDict = newValue?["sayrOpticParameters"] as? [String: Double],
               let all = _parameterTree?.allParameters {
                for p in all {
                    if let v = paramsDict[p.identifier], v.isFinite {
                        p.value = AUValue(v)
                    }
                }
            }
            if let cents = newValue?["sayrOpticScalaCents"] as? [Double], !cents.isEmpty {
                customScalaCents = cents
                activeScalaName = (newValue?["sayrOpticScalaName"] as? String) ?? "Scala (\(cents.count))"
            } else {
                customScalaCents = []
                activeScalaName = nil
            }
            pushAllParametersToKernel()
        }
    }

    public override init(
        componentDescription: AudioComponentDescription,
        options: AudioComponentInstantiationOptions = []
    ) throws {
        try super.init(componentDescription: componentDescription, options: options)

        guard let format = AVAudioFormat(standardFormatWithSampleRate: 48000.0, channels: 2) else {
            throw NSError(domain: "labs.sayraudio.optic.auv3", code: -10868, userInfo: [NSLocalizedDescriptionKey: "Falha ao criar AVAudioFormat estéreo 48 kHz"])
        }
        let inBus = try AUAudioUnitBus(format: format)
        let outBus = try AUAudioUnitBus(format: format)
        inputBus = inBus
        outputBus = outBus
        inputBusArray = AUAudioUnitBusArray(audioUnit: self, busType: .input, busses: [inBus])
        outputBusArray = AUAudioUnitBusArray(audioUnit: self, busType: .output, busses: [outBus])

        let pPalette = AUParameterTree.createParameter(withIdentifier: "palette", name: "Spectral Palette", address: ParameterAddress.palette.rawValue, min: 0, max: Float(Self.paletteLabels.count - 1), unit: .indexed, unitName: nil, flags: [.flag_IsReadable, .flag_IsWritable], valueStrings: Self.paletteLabels, dependentParameters: nil)
        let pBright = AUParameterTree.createParameter(withIdentifier: "brightness", name: "Partial Brightness", address: ParameterAddress.brightness.rawValue, min: 0.0, max: 1.0, unit: .generic, unitName: nil, flags: [.flag_IsReadable, .flag_IsWritable, .flag_CanRamp], valueStrings: nil, dependentParameters: nil)
        let pDrift = AUParameterTree.createParameter(withIdentifier: "organicDrift", name: "Organic Drift", address: ParameterAddress.organicDrift.rawValue, min: 0.0, max: 1.0, unit: .generic, unitName: nil, flags: [.flag_IsReadable, .flag_IsWritable, .flag_CanRamp], valueStrings: nil, dependentParameters: nil)
        let pAttack = AUParameterTree.createParameter(withIdentifier: "attackMs", name: "Attack Time", address: ParameterAddress.attackMs.rawValue, min: 1.0, max: 1500.0, unit: .milliseconds, unitName: "ms", flags: [.flag_IsReadable, .flag_IsWritable, .flag_CanRamp], valueStrings: nil, dependentParameters: nil)
        let pRelease = AUParameterTree.createParameter(withIdentifier: "releaseMs", name: "Release Time", address: ParameterAddress.releaseMs.rawValue, min: 15.0, max: 4000.0, unit: .milliseconds, unitName: "ms", flags: [.flag_IsReadable, .flag_IsWritable, .flag_CanRamp], valueStrings: nil, dependentParameters: nil)
        let pMaqam = AUParameterTree.createParameter(withIdentifier: "maqamIndex", name: "24-TET Maqam", address: ParameterAddress.maqamIndex.rawValue, min: 0, max: Float(Self.maqamLabels.count - 1), unit: .indexed, unitName: nil, flags: [.flag_IsReadable, .flag_IsWritable], valueStrings: Self.maqamLabels, dependentParameters: nil)
        let pRoot = AUParameterTree.createParameter(withIdentifier: "rootPitchClass", name: "Tonic Root", address: ParameterAddress.rootPitchClass.rawValue, min: 0, max: 11, unit: .indexed, unitName: nil, flags: [.flag_IsReadable, .flag_IsWritable], valueStrings: Self.rootLabels, dependentParameters: nil)
        let pDecay = AUParameterTree.createParameter(withIdentifier: "decayMs", name: "Decay Time", address: ParameterAddress.decayMs.rawValue, min: 10.0, max: 3000.0, unit: .milliseconds, unitName: "ms", flags: [.flag_IsReadable, .flag_IsWritable, .flag_CanRamp], valueStrings: nil, dependentParameters: nil)
        let pSustain = AUParameterTree.createParameter(withIdentifier: "sustainLevel", name: "Sustain Level", address: ParameterAddress.sustainLevel.rawValue, min: 0.05, max: 1.0, unit: .generic, unitName: nil, flags: [.flag_IsReadable, .flag_IsWritable, .flag_CanRamp], valueStrings: nil, dependentParameters: nil)
        let pCutoff = AUParameterTree.createParameter(withIdentifier: "filterCutoffHz", name: "ZDF SVF Cutoff", address: ParameterAddress.filterCutoffHz.rawValue, min: 140.0, max: 16000.0, unit: .hertz, unitName: "Hz", flags: [.flag_IsReadable, .flag_IsWritable, .flag_CanRamp], valueStrings: nil, dependentParameters: nil)
        let pReso = AUParameterTree.createParameter(withIdentifier: "filterResonance", name: "ZDF SVF Resonance", address: ParameterAddress.filterResonance.rawValue, min: 0.0, max: 0.92, unit: .generic, unitName: nil, flags: [.flag_IsReadable, .flag_IsWritable, .flag_CanRamp], valueStrings: nil, dependentParameters: nil)
        let pBendRange = AUParameterTree.createParameter(withIdentifier: "mpeBendRange", name: "MPE Bend Range", address: ParameterAddress.mpeBendRange.rawValue, min: 2.0, max: 48.0, unit: .relativeSemiTones, unitName: "st", flags: [.flag_IsReadable, .flag_IsWritable], valueStrings: nil, dependentParameters: nil)
        let pSidechainMix = AUParameterTree.createParameter(withIdentifier: "sidechainMix", name: "Sidechain Spectral Filter", address: ParameterAddress.sidechainMix.rawValue, min: 0.0, max: 1.0, unit: .generic, unitName: nil, flags: [.flag_IsReadable, .flag_IsWritable, .flag_CanRamp], valueStrings: nil, dependentParameters: nil)

        pPalette.value = 0
        pBright.value = 0.58
        pDrift.value = 0.24
        pAttack.value = 25.0
        pRelease.value = 420.0
        pMaqam.value = 1
        pRoot.value = 0
        pDecay.value = 180.0
        pSustain.value = 0.78
        pCutoff.value = 7200.0
        pReso.value = 0.25
        pBendRange.value = 48.0
        pSidechainMix.value = 0.0

        _parameterTree = AUParameterTree.createTree(withChildren: [
            pPalette, pBright, pDrift, pAttack, pRelease, pMaqam, pRoot,
            pDecay, pSustain, pCutoff, pReso, pBendRange, pSidechainMix
        ])

        _parameterTree?.implementorValueObserver = { [weak self] _, _ in
            self?.pushAllParametersToKernel()
        }
    }

    private func pushTuningTableToKernel() {
        guard let k = kernel else { return }
        var freqs = [Double](repeating: 440.0, count: 128)
        for note in 0..<128 {
            if !customScalaCents.isEmpty {
                let n = customScalaCents.count
                let periodCents = customScalaCents.last ?? 1200.0
                let refMidi = 60 + cachedRootPitchClass
                let delta = note - refMidi
                let octaves = Int(floor(Double(delta) / Double(n)))
                let deg = ((delta % n) + n) % n
                let degCents = deg == 0 ? 0.0 : customScalaCents[deg - 1]
                let totalCents = Double(octaves) * periodCents + degCents
                let refHz = 440.0 * pow(2.0, (Double(refMidi) - 69.0) / 12.0)
                freqs[note] = refHz * pow(2.0, totalCents / 1200.0)
            } else if cachedMaqamIndex > 0, cachedMaqamIndex < Self.maqamIntervals24.count {
                let scaleQ = Self.maqamIntervals24[cachedMaqamIndex]
                let relSemi = ((note - cachedRootPitchClass) % 12 + 12) % 12
                let octaveBase = note - relSemi
                let targetQ = Double(relSemi) * 2.0
                var nearestQ = targetQ
                var bestDist = 999.0
                for q in scaleQ {
                    let d = abs(q - targetQ)
                    if d < bestDist {
                        bestDist = d
                        nearestQ = q
                    }
                }
                let effMidi = Double(octaveBase) + nearestQ * 0.5
                freqs[note] = 440.0 * pow(2.0, (effMidi - 69.0) / 12.0)
            } else {
                freqs[note] = 440.0 * pow(2.0, (Double(note) - 69.0) / 12.0)
            }
        }
        freqs.withUnsafeBufferPointer { ptr in
            if let base = ptr.baseAddress {
                sayr_dream_set_tuning_128(k, base)
            }
        }
    }

    private func pushAllParametersToKernel() {
        func val(_ addr: ParameterAddress, fallback: Float = 0) -> Float {
            _parameterTree?.parameter(withAddress: addr.rawValue)?.value ?? fallback
        }
        cachedMaqamIndex = max(0, min(Self.maqamIntervals24.count - 1, Int(round(val(.maqamIndex, fallback: 1)))))
        cachedRootPitchClass = max(0, min(11, Int(round(val(.rootPitchClass)))))
        cachedMpeBendRange = Double(max(2.0, min(48.0, val(.mpeBendRange, fallback: 48.0))))
        cachedSidechainMix = max(0.0, min(1.0, val(.sidechainMix, fallback: 0.0)))
        guard let k = kernel else { return }
        let atk = val(.attackMs, fallback: 25.0)
        let rel = val(.releaseMs, fallback: 420.0)
        sayr_dream_optic_set_params(
            k,
            Int32(round(val(.palette))),
            val(.brightness, fallback: 0.58),
            val(.organicDrift, fallback: 0.24),
            atk,
            rel
        )
        sayr_dream_optic_set_adsr(
            k,
            atk,
            val(.decayMs, fallback: 180.0),
            val(.sustainLevel, fallback: 0.78),
            rel
        )
        sayr_dream_optic_set_filter(
            k,
            val(.filterCutoffHz, fallback: 7200.0),
            val(.filterResonance, fallback: 0.25)
        )
        sayr_dream_optic_set_sidechain(
            k,
            cachedSidechainMix,
            Int32(cachedRootPitchClass),
            Int32(max(0, cachedMaqamIndex - 1))
        )
        pushTuningTableToKernel()
    }

    public override var inputBusses: AUAudioUnitBusArray {
        inputBusArray ?? AUAudioUnitBusArray(audioUnit: self, busType: .input, busses: [])
    }
    public override var outputBusses: AUAudioUnitBusArray {
        outputBusArray ?? AUAudioUnitBusArray(audioUnit: self, busType: .output, busses: [])
    }
    public override var parameterTree: AUParameterTree? {
        get { _parameterTree }
        set { _parameterTree = newValue }
    }

    public override func allocateRenderResources() throws {
        try super.allocateRenderResources()
        let format = outputBus?.format ?? AVAudioFormat(standardFormatWithSampleRate: 48000.0, channels: 2)!
        let maxFrames = max(maximumFramesToRender, 4096)
        inputPCMBuffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: maxFrames)
        let sr = format.sampleRate
        if let existing = kernel {
            sayr_dream_destroy(existing)
        }
        kernel = sayr_dream_create(sr > 8000 ? sr : 48000.0)
        pushAllParametersToKernel()
        if followStudioTuning && customScalaCents.isEmpty && mtsEspFrequencies128.count == 128, let k = kernel {
            mtsEspFrequencies128.withUnsafeBufferPointer { ptr in
                if let base = ptr.baseAddress { sayr_dream_set_tuning_128(k, base) }
            }
        }
        startMTSESPWatcher()
    }

    public override func deallocateRenderResources() {
        mtsEspWatcher?.stop()
        inputPCMBuffer = nil
        if let existing = kernel {
            sayr_dream_destroy(existing)
            kernel = nil
        }
        super.deallocateRenderResources()
    }

    public override var internalRenderBlock: AUInternalRenderBlock {
        return { [weak self] _, timestamp, frameCount, _, outputData, realtimeEventListHead, pullInputBlock in
            guard let self, let k = self.kernel else { return noErr }

            var eventPtr = realtimeEventListHead
            while let ev = eventPtr {
                let evType = ev.pointee.head.eventType
                if evType == .parameter || evType == .parameterRamp {
                    let pEv = ev.pointee.parameter
                    self._parameterTree?.parameter(withAddress: pEv.parameterAddress)?.setValue(pEv.value, originator: nil)
                } else if evType == .MIDI {
                    let midi = ev.pointee.MIDI
                    let status = midi.data.0 & 0xF0
                    let ch = midi.data.0 & 0x0F
                    let d1 = midi.data.1
                    let d2 = midi.data.2
                    if status == 0x90 && d2 > 0 {
                        sayr_dream_optic_mpe_note_on(k, ch, d1, Float(d2) / 127.0)
                    } else if status == 0x80 || (status == 0x90 && d2 == 0) {
                        sayr_dream_optic_mpe_note_off(k, ch, d1)
                    } else if status == 0xE0 {
                        let pb14 = Int(d1) | (Int(d2) << 7)
                        let norm = Double(pb14 - 8192) / 8192.0
                        sayr_dream_optic_mpe_pitch_bend(k, ch, norm * self.cachedMpeBendRange * 100.0)
                    } else if status == 0xB0 && d1 == 74 {
                        sayr_dream_optic_mpe_slide(k, ch, Float(d2) / 127.0)
                    } else if status == 0xD0 {
                        sayr_dream_optic_mpe_pressure(k, ch, Float(d1) / 127.0)
                    } else if status == 0xB0 && (d1 == 120 || d1 == 123) {
                        sayr_dream_optic_panic(k)
                    }
                }
                eventPtr = UnsafePointer(ev.pointee.head.next)
            }

            let abl = UnsafeMutableAudioBufferListPointer(outputData)
            let nFrames = Int32(frameCount)
            if self.cachedSidechainMix > 0.001,
               let pull = pullInputBlock,
               let inBuf = self.inputPCMBuffer,
               frameCount <= inBuf.frameCapacity,
               let outL = abl.first?.mData?.assumingMemoryBound(to: Float.self) {
                inBuf.frameLength = frameCount
                var pullFlags: AudioUnitRenderActionFlags = []
                if pull(&pullFlags, timestamp, frameCount, 0, inBuf.mutableAudioBufferList) == noErr {
                    let inAbl = UnsafeMutableAudioBufferListPointer(inBuf.mutableAudioBufferList)
                    let inL = inAbl.first?.mData?.assumingMemoryBound(to: Float.self)
                    let inR: UnsafePointer<Float>? = inAbl.count >= 2
                        ? UnsafePointer(inAbl[1].mData?.assumingMemoryBound(to: Float.self))
                        : UnsafePointer(inL)
                    let outR: UnsafeMutablePointer<Float>? = abl.count >= 2
                        ? abl[1].mData?.assumingMemoryBound(to: Float.self)
                        : nil
                    sayr_dream_optic_process_sidechain(k, inL, inR, outL, outR, nFrames)
                    return noErr
                }
            }

            if abl.count >= 2,
               let outL = abl[0].mData?.assumingMemoryBound(to: Float.self),
               let outR = abl[1].mData?.assumingMemoryBound(to: Float.self) {
                sayr_dream_optic_render(k, outL, outR, nFrames)
            } else if abl.count == 1,
                      let outL = abl[0].mData?.assumingMemoryBound(to: Float.self) {
                sayr_dream_optic_render(k, outL, nil, nFrames)
            }
            return noErr
        }
    }
}
