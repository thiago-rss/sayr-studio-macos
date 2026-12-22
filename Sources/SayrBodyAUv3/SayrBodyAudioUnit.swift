import AudioToolbox
import AVFoundation
import Foundation

/// ADR-003 Fase A (v45.0.0): Sayr Body AUv3 Audio Effect (`aufx` / `sbdy` / `Sayr`).
/// Escultor acústico modal de 16 modos com Modal Pitch Lock (24-TET Maqam / Scala .scl),
/// split independente Corpo (De-Piezo) vs. FDN 8 canais, excitador de impulso e exportação
/// direta de IR `.wav` para o Shared Vault (`group.labs.sayraudio.studio.shared/SayrSharedVault/shared-irs/`).
public final class SayrBodyAudioUnit: AUAudioUnit {
    public enum ParameterAddress: AUParameterAddress {
        case geometry = 0
        case sizeScale = 1
        case damping = 2
        case fdnFeedback = 3
        case wetMix = 4
        case exciteGain = 5
        case freeze = 6
        case pitchLock = 7
        case rootPitchClass = 8
        case maqamIndex = 9
        case bodyGain = 10
        case fdnGain = 11
    }

    public struct SharedVaultScalaSummary: Sendable {
        public let name: String
        public let sclText: String
    }

    public static let appGroupIdentifier = "group.labs.sayraudio.studio.shared"
    public static let geometryLabels = [
        "Monólito", "Möbius", "Medusa", "Vórtice"
    ]
    public static let cosmicMaterialLabels = [
        "Cedro Astral", "Cristal Vazio", "Oricalco", "Obsidiana", "Âmbar Fóssil"
    ]
    public static let maqamLabels = ["Rast", "Bayati", "Hijaz", "Saba", "Nahawand"]
    public static let rootLabels = ["C", "C#", "D", "Eb", "E", "F", "F#", "G", "Ab", "A", "Bb", "B"]

    private var kernel: OpaquePointer?
    private var inputBus: AUAudioUnitBus?
    private var outputBus: AUAudioUnitBus?
    private var inputBusArray: AUAudioUnitBusArray?
    private var outputBusArray: AUAudioUnitBusArray?
    private var _parameterTree: AUParameterTree?
    private var inputPCMBuffer: AVAudioPCMBuffer?
    private var _currentPreset: AUAudioUnitPreset?
    private var cachedSampleRate: Double = 48000.0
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
        (0,  "Santuário de Cedro Astral"),
        (1,  "Halo do Cristal do Vazio"),
        (2,  "Catedral de Oricalco"),
        (3,  "Tímpano da Medusa Abissal"),
        (4,  "Obsidiana Cantante (Arco)"),
        (5,  "Lâmina de Möbius (Shimmer)"),
        (6,  "Vaso de Âmbar (Fendas)"),
        (7,  "Vórtice de Klein (Dispersão)"),
        (8,  "Fornalha Abissal (Drive)"),
        (9,  "Oráculo Reverso"),
        (10, "Câmara de Al-Ude"),
        (11, "Monólito Congelado (LFO)")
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
        case 0: // Santuário de Cedro Astral
            set(.geometry, 0); set(.sizeScale, 1.05); set(.damping, 0.42)
            set(.fdnFeedback, 0.46); set(.wetMix, 0.52); set(.exciteGain, 0.92); set(.freeze, 0)
            set(.pitchLock, 0); set(.bodyGain, 0.96); set(.fdnGain, 0.34)
        case 1: // Halo do Cristal do Vazio
            set(.geometry, 0); set(.sizeScale, 1.38); set(.damping, 0.18)
            set(.fdnFeedback, 0.78); set(.wetMix, 0.66); set(.exciteGain, 0.88); set(.freeze, 0)
            set(.pitchLock, 1); set(.rootPitchClass, 0); set(.maqamIndex, 0)
            set(.bodyGain, 0.82); set(.fdnGain, 0.68)
        case 2: // Catedral de Oricalco
            set(.geometry, 1); set(.sizeScale, 1.72); set(.damping, 0.24)
            set(.fdnFeedback, 0.82); set(.wetMix, 0.68); set(.exciteGain, 0.95); set(.freeze, 0)
            set(.pitchLock, 1); set(.rootPitchClass, 2); set(.maqamIndex, 2)
            set(.bodyGain, 0.78); set(.fdnGain, 0.74)
        case 3: // Tímpano da Medusa Abissal
            set(.geometry, 2); set(.sizeScale, 0.96); set(.damping, 0.28)
            set(.fdnFeedback, 0.58); set(.wetMix, 0.54); set(.exciteGain, 1.15); set(.freeze, 0)
            set(.pitchLock, 0); set(.bodyGain, 0.92); set(.fdnGain, 0.40)
        case 4: // Obsidiana Cantante (Arco)
            set(.geometry, 0); set(.sizeScale, 1.44); set(.damping, 0.16)
            set(.fdnFeedback, 0.84); set(.wetMix, 0.72); set(.exciteGain, 1.25); set(.freeze, 0)
            set(.pitchLock, 1); set(.rootPitchClass, 2); set(.maqamIndex, 3)
            set(.bodyGain, 0.86); set(.fdnGain, 0.64)
        case 5: // Lâmina de Möbius (Shimmer)
            set(.geometry, 1); set(.sizeScale, 1.22); set(.damping, 0.20)
            set(.fdnFeedback, 0.80); set(.wetMix, 0.64); set(.exciteGain, 0.90); set(.freeze, 0)
            set(.pitchLock, 1); set(.rootPitchClass, 0); set(.maqamIndex, 0)
            set(.bodyGain, 0.74); set(.fdnGain, 0.72)
        case 6: // Vaso de Âmbar (Fendas)
            set(.geometry, 3); set(.sizeScale, 0.86); set(.damping, 0.36)
            set(.fdnFeedback, 0.52); set(.wetMix, 0.56); set(.exciteGain, 1.05); set(.freeze, 0)
            set(.pitchLock, 1); set(.rootPitchClass, 2); set(.maqamIndex, 1)
            set(.bodyGain, 1.02); set(.fdnGain, 0.36)
        case 7: // Vórtice de Klein (Dispersão)
            set(.geometry, 3); set(.sizeScale, 1.62); set(.damping, 0.22)
            set(.fdnFeedback, 0.76); set(.wetMix, 0.66); set(.exciteGain, 0.92); set(.freeze, 0)
            set(.pitchLock, 0); set(.bodyGain, 0.76); set(.fdnGain, 0.68)
        case 8: // Fornalha Abissal (Drive)
            set(.geometry, 2); set(.sizeScale, 1.85); set(.damping, 0.48)
            set(.fdnFeedback, 0.70); set(.wetMix, 0.62); set(.exciteGain, 1.65); set(.freeze, 0)
            set(.pitchLock, 0); set(.bodyGain, 1.15); set(.fdnGain, 0.54)
        case 9: // Oráculo Reverso
            set(.geometry, 1); set(.sizeScale, 1.50); set(.damping, 0.26)
            set(.fdnFeedback, 0.86); set(.wetMix, 0.74); set(.exciteGain, 0.96); set(.freeze, 0)
            set(.pitchLock, 1); set(.rootPitchClass, 2); set(.maqamIndex, 2)
            set(.bodyGain, 0.80); set(.fdnGain, 0.78)
        case 10: // Câmara de Al-Ude
            set(.geometry, 0); set(.sizeScale, 0.98); set(.damping, 0.44)
            set(.fdnFeedback, 0.34); set(.wetMix, 0.46); set(.exciteGain, 0.90); set(.freeze, 0)
            set(.pitchLock, 1); set(.rootPitchClass, 0); set(.maqamIndex, 0)
            set(.bodyGain, 1.00); set(.fdnGain, 0.24)
        case 11: // Monólito Congelado (LFO)
            set(.geometry, 0); set(.sizeScale, 1.68); set(.damping, 0.16)
            set(.fdnFeedback, 0.88); set(.wetMix, 0.78); set(.exciteGain, 0.90); set(.freeze, 1)
            set(.pitchLock, 1); set(.rootPitchClass, 2); set(.maqamIndex, 2)
            set(.bodyGain, 0.72); set(.fdnGain, 0.76)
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
        activeScalaName = name ?? (lines[0].isEmpty ? "Scala (\(cents.count))" : lines[0])
        pushTuningTableToKernel()
        _parameterTree?.parameter(withAddress: ParameterAddress.pitchLock.rawValue)?.value = 1.0
        pushAllParametersToKernel()
        return true
    }

    public func clearScalaTuning() {
        customScalaCents = []
        activeScalaName = nil
        pushAllParametersToKernel()
    }

    public func triggerImpulse(velocity: Float = 0.90) {
        guard let k = kernel else { return }
        sayr_dream_body_excite_impulse(k, velocity)
    }

    public func currentPeakLevel() -> Float {
        guard let k = kernel else { return 0.0 }
        return sayr_dream_body_get_peak(k)
    }

    public func currentModeEnergies() -> [Float] {
        guard let k = kernel else { return Array(repeating: 0, count: 16) }
        var out = [Float](repeating: 0, count: 16)
        out.withUnsafeMutableBufferPointer { ptr in
            if let base = ptr.baseAddress {
                sayr_dream_body_get_mode_energies(k, base)
            }
        }
        return out
    }

    /// Exporta a resposta ao impulso (IR) modal atual em WAV 24-bit mono direto para o Shared Vault (`shared-irs/`).
    @discardableResult
    public func exportCurrentIRToSharedVault(name: String) -> URL? {
        guard let k = kernel else { return nil }
        let taps: Int32 = 2048
        var mono = [Float](repeating: 0, count: Int(taps))
        let rendered = mono.withUnsafeMutableBufferPointer { ptr -> Int32 in
            guard let base = ptr.baseAddress else { return 0 }
            return sayr_dream_body_render_ir(k, base, taps)
        }
        guard rendered > 0 else { return nil }

        let wavData = Self.encodeMono24BitWav(samples: Array(mono.prefix(Int(rendered))), sampleRate: Int(cachedSampleRate))
        let vaultDir = Self.sharedVaultDirectoryURL()
        let irDir = vaultDir.appendingPathComponent("shared-irs", isDirectory: true)
        do {
            try FileManager.default.createDirectory(at: irDir, withIntermediateDirectories: true)
            let safeName = name
                .trimmingCharacters(in: .whitespacesAndNewlines)
                .replacingOccurrences(of: "[^A-Za-z0-9._-]", with: "_", options: .regularExpression)
            let base = safeName.isEmpty ? "SayrBody_IR" : safeName
            let filename = base.hasSuffix(".wav") ? base : "\(base).wav"
            let fileURL = irDir.appendingPathComponent(filename)
            try wavData.write(to: fileURL, options: .atomic)

            // Atualiza índice compatível com SayrAppGroupVaultSync (`shared-irs-index.json`)
            let indexURL = vaultDir.appendingPathComponent("shared-irs-index.json")
            var existing: [[String: Any]] = []
            if let data = try? Data(contentsOf: indexURL),
               let arr = try? JSONSerialization.jsonObject(with: data) as? [[String: Any]] {
                existing = arr.filter { ($0["fileName"] as? String) != filename }
            }
            existing.insert([
                "id": UUID().uuidString,
                "name": name,
                "fileName": filename,
                "byteCount": wavData.count,
                "savedAt": Date().timeIntervalSinceReferenceDate
            ], at: 0)
            if let idxData = try? JSONSerialization.data(withJSONObject: existing, options: [.prettyPrinted]) {
                try? idxData.write(to: indexURL, options: .atomic)
            }
            return fileURL
        } catch {
            return nil
        }
    }

    private static func encodeMono24BitWav(samples: [Float], sampleRate: Int) -> Data {
        let sr = max(8000, sampleRate)
        let dataBytes = samples.count * 3
        var data = Data(capacity: 44 + dataBytes)
        func appendU32(_ v: UInt32) {
            var le = v.littleEndian
            withUnsafeBytes(of: &le) { data.append(contentsOf: $0) }
        }
        func appendU16(_ v: UInt16) {
            var le = v.littleEndian
            withUnsafeBytes(of: &le) { data.append(contentsOf: $0) }
        }
        data.append(contentsOf: [0x52, 0x49, 0x46, 0x46]) // RIFF
        appendU32(UInt32(36 + dataBytes))
        data.append(contentsOf: [0x57, 0x41, 0x56, 0x45]) // WAVE
        data.append(contentsOf: [0x66, 0x6D, 0x74, 0x20]) // fmt
        appendU32(16)
        appendU16(1) // PCM
        appendU16(1) // Mono
        appendU32(UInt32(sr))
        appendU32(UInt32(sr * 3))
        appendU16(3)
        appendU16(24)
        data.append(contentsOf: [0x64, 0x61, 0x74, 0x61]) // data
        appendU32(UInt32(dataBytes))
        for s in samples {
            let clamped = max(-1.0, min(1.0, s.isFinite ? s : 0.0))
            let i24 = Int32(clamped * 8_388_607.0)
            data.append(UInt8(truncatingIfNeeded: i24 & 0xFF))
            data.append(UInt8(truncatingIfNeeded: (i24 >> 8) & 0xFF))
            data.append(UInt8(truncatingIfNeeded: (i24 >> 16) & 0xFF))
        }
        return data
    }

    public override var fullState: [String: Any]? {
        get {
            var state = super.fullState ?? [:]
            var paramsDict: [String: Double] = [:]
            if let all = _parameterTree?.allParameters {
                for p in all { paramsDict[p.identifier] = Double(p.value) }
            }
            state["sayrBodyParameters"] = paramsDict
            if !customScalaCents.isEmpty { state["sayrBodyScalaCents"] = customScalaCents }
            if let name = activeScalaName { state["sayrBodyScalaName"] = name }
            return state
        }
        set {
            super.fullState = newValue
            if let paramsDict = newValue?["sayrBodyParameters"] as? [String: Double],
               let all = _parameterTree?.allParameters {
                for p in all {
                    if let v = paramsDict[p.identifier], v.isFinite {
                        p.value = AUValue(v)
                    }
                }
            }
            if let cents = newValue?["sayrBodyScalaCents"] as? [Double], !cents.isEmpty {
                customScalaCents = cents
                activeScalaName = (newValue?["sayrBodyScalaName"] as? String) ?? "Scala (\(cents.count))"
                pushTuningTableToKernel()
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
            throw NSError(domain: "labs.sayraudio.body.auv3", code: -10868, userInfo: [NSLocalizedDescriptionKey: "Falha ao criar AVAudioFormat estéreo 48 kHz"])
        }
        let inBus = try AUAudioUnitBus(format: format)
        let outBus = try AUAudioUnitBus(format: format)
        inputBus = inBus
        outputBus = outBus
        inputBusArray = AUAudioUnitBusArray(audioUnit: self, busType: .input, busses: [inBus])
        outputBusArray = AUAudioUnitBusArray(audioUnit: self, busType: .output, busses: [outBus])

        let pGeom = AUParameterTree.createParameter(withIdentifier: "geometry", name: "Cavity Geometry", address: ParameterAddress.geometry.rawValue, min: 0, max: Float(Self.geometryLabels.count - 1), unit: .indexed, unitName: nil, flags: [.flag_IsReadable, .flag_IsWritable], valueStrings: Self.geometryLabels, dependentParameters: nil)
        let pSize = AUParameterTree.createParameter(withIdentifier: "sizeScale", name: "Cavity Size", address: ParameterAddress.sizeScale.rawValue, min: 0.4, max: 2.5, unit: .generic, unitName: "x", flags: [.flag_IsReadable, .flag_IsWritable, .flag_CanRamp], valueStrings: nil, dependentParameters: nil)
        let pDamp = AUParameterTree.createParameter(withIdentifier: "damping", name: "Wood / Air Damping", address: ParameterAddress.damping.rawValue, min: 0.05, max: 0.95, unit: .generic, unitName: nil, flags: [.flag_IsReadable, .flag_IsWritable, .flag_CanRamp], valueStrings: nil, dependentParameters: nil)
        let pFdn = AUParameterTree.createParameter(withIdentifier: "fdnFeedback", name: "8ch FDN Decay", address: ParameterAddress.fdnFeedback.rawValue, min: 0.0, max: 0.92, unit: .generic, unitName: nil, flags: [.flag_IsReadable, .flag_IsWritable, .flag_CanRamp], valueStrings: nil, dependentParameters: nil)
        let pWet = AUParameterTree.createParameter(withIdentifier: "wetMix", name: "Dry / Wet Mix", address: ParameterAddress.wetMix.rawValue, min: 0.0, max: 1.0, unit: .generic, unitName: nil, flags: [.flag_IsReadable, .flag_IsWritable, .flag_CanRamp], valueStrings: nil, dependentParameters: nil)
        let pExcite = AUParameterTree.createParameter(withIdentifier: "exciteGain", name: "Modal Excite", address: ParameterAddress.exciteGain.rawValue, min: 0.1, max: 2.0, unit: .generic, unitName: nil, flags: [.flag_IsReadable, .flag_IsWritable, .flag_CanRamp], valueStrings: nil, dependentParameters: nil)
        let pFreeze = AUParameterTree.createParameter(withIdentifier: "freeze", name: "Spectral Freeze", address: ParameterAddress.freeze.rawValue, min: 0.0, max: 1.0, unit: .boolean, unitName: nil, flags: [.flag_IsReadable, .flag_IsWritable], valueStrings: nil, dependentParameters: nil)
        let pPitchLock = AUParameterTree.createParameter(withIdentifier: "pitchLock", name: "Modal Pitch Lock", address: ParameterAddress.pitchLock.rawValue, min: 0.0, max: 1.0, unit: .boolean, unitName: nil, flags: [.flag_IsReadable, .flag_IsWritable], valueStrings: nil, dependentParameters: nil)
        let pRoot = AUParameterTree.createParameter(withIdentifier: "rootPitchClass", name: "Modal Tonic", address: ParameterAddress.rootPitchClass.rawValue, min: 0, max: 11, unit: .indexed, unitName: nil, flags: [.flag_IsReadable, .flag_IsWritable], valueStrings: Self.rootLabels, dependentParameters: nil)
        let pMaqam = AUParameterTree.createParameter(withIdentifier: "maqamIndex", name: "Modal Maqam", address: ParameterAddress.maqamIndex.rawValue, min: 0, max: Float(Self.maqamLabels.count - 1), unit: .indexed, unitName: nil, flags: [.flag_IsReadable, .flag_IsWritable], valueStrings: Self.maqamLabels, dependentParameters: nil)
        let pBodyGain = AUParameterTree.createParameter(withIdentifier: "bodyGain", name: "Body / De-Piezo Gain", address: ParameterAddress.bodyGain.rawValue, min: 0.0, max: 1.8, unit: .generic, unitName: nil, flags: [.flag_IsReadable, .flag_IsWritable, .flag_CanRamp], valueStrings: nil, dependentParameters: nil)
        let pFdnGain = AUParameterTree.createParameter(withIdentifier: "fdnGain", name: "FDN Tail Gain", address: ParameterAddress.fdnGain.rawValue, min: 0.0, max: 1.8, unit: .generic, unitName: nil, flags: [.flag_IsReadable, .flag_IsWritable, .flag_CanRamp], valueStrings: nil, dependentParameters: nil)

        pGeom.value = 0
        pSize.value = 1.0
        pDamp.value = 0.40
        pFdn.value = 0.50
        pWet.value = 0.52
        pExcite.value = 0.90
        pFreeze.value = 0.0
        pPitchLock.value = 0.0
        pRoot.value = 0
        pMaqam.value = 0
        pBodyGain.value = 0.65
        pFdnGain.value = 0.30

        _parameterTree = AUParameterTree.createTree(withChildren: [
            pGeom, pSize, pDamp, pFdn, pWet, pExcite, pFreeze,
            pPitchLock, pRoot, pMaqam, pBodyGain, pFdnGain
        ])

        _parameterTree?.implementorValueObserver = { [weak self] _, _ in
            self?.pushAllParametersToKernel()
        }
    }

    private func pushTuningTableToKernel() {
        guard let k = kernel, !customScalaCents.isEmpty else { return }
        let rootPc = Int(round(_parameterTree?.parameter(withAddress: ParameterAddress.rootPitchClass.rawValue)?.value ?? 0))
        let n = customScalaCents.count
        let periodCents = customScalaCents.last ?? 1200.0
        let refMidi = 60 + rootPc
        let refHz = 440.0 * pow(2.0, (Double(refMidi) - 69.0) / 12.0)
        var freqs = [Double](repeating: 440.0, count: 128)
        for note in 0..<128 {
            let delta = note - refMidi
            let octaves = Int(floor(Double(delta) / Double(n)))
            let deg = ((delta % n) + n) % n
            let degCents = deg == 0 ? 0.0 : customScalaCents[deg - 1]
            freqs[note] = refHz * pow(2.0, (Double(octaves) * periodCents + degCents) / 1200.0)
        }
        freqs.withUnsafeBufferPointer { ptr in
            if let base = ptr.baseAddress { sayr_dream_set_tuning_128(k, base) }
        }
    }

    private func pushAllParametersToKernel() {
        guard let k = kernel else { return }
        func val(_ addr: ParameterAddress, fallback: Float = 0) -> Float {
            _parameterTree?.parameter(withAddress: addr.rawValue)?.value ?? fallback
        }
        sayr_dream_body_set_params(
            k,
            Int32(round(val(.geometry))),
            val(.sizeScale, fallback: 1.0),
            val(.damping, fallback: 0.40),
            val(.fdnFeedback, fallback: 0.50),
            val(.wetMix, fallback: 0.52),
            val(.exciteGain, fallback: 0.90),
            val(.freeze, fallback: 0.0) >= 0.5 ? 1 : 0
        )
        sayr_dream_body_set_split_gains(
            k,
            val(.bodyGain, fallback: 0.65),
            val(.fdnGain, fallback: 0.30)
        )
        sayr_dream_body_set_pitch_lock(
            k,
            val(.pitchLock, fallback: 0.0) >= 0.5 ? 1 : 0,
            Int32(round(val(.rootPitchClass, fallback: 0.0))),
            Int32(round(val(.maqamIndex, fallback: 0.0)))
        )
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
        cachedSampleRate = sr > 8000 ? sr : 48000.0
        if let existing = kernel {
            sayr_dream_destroy(existing)
        }
        kernel = sayr_dream_create(cachedSampleRate)
        if !customScalaCents.isEmpty {
            pushTuningTableToKernel()
        } else if followStudioTuning && mtsEspFrequencies128.count == 128, let k = kernel {
            mtsEspFrequencies128.withUnsafeBufferPointer { ptr in
                if let base = ptr.baseAddress { sayr_dream_set_tuning_128(k, base) }
            }
        }
        pushAllParametersToKernel()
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
                    if status == 0x90 && midi.data.2 > 0 {
                        sayr_dream_body_excite_impulse(k, Float(midi.data.2) / 127.0)
                    }
                }
                eventPtr = UnsafePointer(ev.pointee.head.next)
            }

            let nFrames = Int32(frameCount)
            let outAbl = UnsafeMutableAudioBufferListPointer(outputData)
            guard let outL = outAbl.first?.mData?.assumingMemoryBound(to: Float.self) else {
                return noErr
            }
            let outR: UnsafeMutablePointer<Float>? = outAbl.count >= 2
                ? outAbl[1].mData?.assumingMemoryBound(to: Float.self)
                : nil

            if let pull = pullInputBlock, let inBuf = self.inputPCMBuffer, frameCount <= inBuf.frameCapacity {
                inBuf.frameLength = frameCount
                var pullFlags: AudioUnitRenderActionFlags = []
                let status = pull(&pullFlags, timestamp, frameCount, 0, inBuf.mutableAudioBufferList)
                if status == noErr {
                    let inAbl = UnsafeMutableAudioBufferListPointer(inBuf.mutableAudioBufferList)
                    let inL = inAbl.first?.mData?.assumingMemoryBound(to: Float.self)
                    let inR: UnsafePointer<Float>? = inAbl.count >= 2
                        ? UnsafePointer(inAbl[1].mData?.assumingMemoryBound(to: Float.self))
                        : UnsafePointer(inL)
                    sayr_dream_body_process(k, inL, inR, outL, outR, nFrames)
                    return noErr
                }
            }

            for i in 0..<Int(nFrames) {
                outL[i] = 0.0
                outR?[i] = 0.0
            }
            return noErr
        }
    }
}
