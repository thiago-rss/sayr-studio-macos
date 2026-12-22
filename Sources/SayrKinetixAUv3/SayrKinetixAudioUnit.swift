import AudioToolbox
import AVFoundation
import Foundation

/// ADR-003 Fase A + Ciclo 5 (v49.0.0): Sayr Kinetix AUv3 MIDI FX (`aumi` / `sknx` / `Sayr`).
/// Sequenciador/Modulador físico determinístico multi-partícula (1..4 corpos, Euler dt=1/120),
/// sincronização de transporte e quantização rítmica na DAW, Gate Length com Note-Off temporizado,
/// Audio-Driven Physics (envelope-follower), Scala .scl / Maqam 24-TET + Bend Range MPE configurável
/// e saída contínua de CC74/CC1/CC11.
public final class SayrKinetixAudioUnit: AUAudioUnit {
    public enum ParameterAddress: AUParameterAddress {
        case scene = 0
        case gravity = 1
        case energy = 2
        case rootPitchClass = 3
        case maqamIndex = 4
        case running = 5
        case particleCount = 6
        case gateLengthSec = 7
        case bendRangeSemitones = 8
        case syncToHost = 9
        case quantizeDiv = 10
        case emitContinuousCC = 11
        case audioTriggerSensitivity = 12
        case audioTriggerThresholdDb = 13
    }

    public struct SharedVaultScalaSummary: Sendable {
        public let name: String
        public let sclText: String
    }

    public static let appGroupIdentifier = "group.labs.sayraudio.studio.shared"
    public static let sceneLabels = ["Pêndulo", "Órbita", "Colisor"]
    public static let maqamLabels = ["Rast", "Bayati", "Hijaz", "Saba", "Nahawand"]
    public static let rootLabels = ["C", "C#", "D", "Eb", "E", "F", "F#", "G", "Ab", "A", "Bb", "B"]
    public static let quantizeLabels = ["Livre", "1/4", "1/8", "1/16", "1/8T"]

    private var kernel: OpaquePointer?
    private var outputBus: AUAudioUnitBus?
    private var outputBusArray: AUAudioUnitBusArray?
    private var _parameterTree: AUParameterTree?
    private var _currentPreset: AUAudioUnitPreset?

    private var cachedRunning: Bool = true
    private var cachedSyncToHost: Bool = false
    private var cachedQuantizeDiv: Int32 = 0
    private var cachedEmitCC: Bool = true
    private var cachedSampleRate: Double = 48000.0
    private var lastHostBpm: Double = 112.0
    private var lastHostPlaying: Bool = true
    private var ccThrottleCounter: Int = 0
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

    public private(set) var latestModFrame = SayrDreamKinetixModFrame(
        cc74: 64, cc1: 64, cc11: 64,
        normX: 0.5, normY: 0.5, speed: 0.2,
        particleX: (0.45, -0.55, 0.25, -0.35),
        particleY: (-0.25, 0.42, 0.65, -0.60)
    )

    private static let _factoryPresets: [AUAudioUnitPreset] = [
        (0,  "Pêndulo Microtonal 24-TET"),
        (1,  "Órbita Gravitacional (Drone)"),
        (2,  "Câmara Percussiva (Colisões)"),
        (3,  "Vórtice Hijaz (Campo Rotacional)"),
        (4,  "Colisor Híbrido (3 Camadas)"),
        (5,  "Cristal em Gravidade Zero"),
        (6,  "Chicote Caótico (5 Elos FM)"),
        (7,  "Nebulosa Lenta (Pad Subtrativo)"),
        (8,  "Atrator Saba (4ª Diminuta)"),
        (9,  "Tempestade Binária"),
        (10, "Pêndulos Bayati (Corda)"),
        (11, "Relojoaria Cósmica (Vórtices)")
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
        case 0: // Pêndulo Microtonal 24-TET
            set(.scene, 0); set(.gravity, 0.65); set(.energy, 0.72)
            set(.rootPitchClass, 0); set(.maqamIndex, 0); set(.running, 1)
            set(.particleCount, 2); set(.gateLengthSec, 0.36); set(.bendRangeSemitones, 2)
            set(.syncToHost, 0); set(.quantizeDiv, 0); set(.emitContinuousCC, 1)
        case 1: // Órbita Gravitacional (Drone)
            set(.scene, 1); set(.gravity, 0.42); set(.energy, 0.56)
            set(.rootPitchClass, 0); set(.maqamIndex, 0); set(.running, 1)
            set(.particleCount, 3); set(.gateLengthSec, 0.95); set(.bendRangeSemitones, 48)
            set(.syncToHost, 0); set(.quantizeDiv, 0); set(.emitContinuousCC, 1)
        case 2: // Câmara Percussiva (Colisões)
            set(.scene, 2); set(.gravity, 1.18); set(.energy, 0.96)
            set(.rootPitchClass, 2); set(.maqamIndex, 1); set(.running, 1)
            set(.particleCount, 4); set(.gateLengthSec, 0.14); set(.bendRangeSemitones, 2)
            set(.syncToHost, 1); set(.quantizeDiv, 3); set(.emitContinuousCC, 1)
        case 3: // Vórtice Hijaz (Campo Rotacional)
            set(.scene, 1); set(.gravity, 0.78); set(.energy, 0.88)
            set(.rootPitchClass, 2); set(.maqamIndex, 2); set(.running, 1)
            set(.particleCount, 3); set(.gateLengthSec, 0.28); set(.bendRangeSemitones, 48)
            set(.syncToHost, 1); set(.quantizeDiv, 2); set(.emitContinuousCC, 1)
        case 4: // Colisor Híbrido (3 Camadas)
            set(.scene, 2); set(.gravity, 0.85); set(.energy, 0.92)
            set(.rootPitchClass, 0); set(.maqamIndex, 4); set(.running, 1)
            set(.particleCount, 4); set(.gateLengthSec, 0.22); set(.bendRangeSemitones, 48)
            set(.syncToHost, 1); set(.quantizeDiv, 2); set(.emitContinuousCC, 1)
        case 5: // Cristal em Gravidade Zero
            set(.scene, 1); set(.gravity, 0.16); set(.energy, 0.48)
            set(.rootPitchClass, 7); set(.maqamIndex, 0); set(.running, 1)
            set(.particleCount, 2); set(.gateLengthSec, 0.80); set(.bendRangeSemitones, 48)
            set(.syncToHost, 0); set(.quantizeDiv, 0); set(.emitContinuousCC, 1)
        case 6: // Chicote Caótico (5 Elos FM)
            set(.scene, 0); set(.gravity, 1.38); set(.energy, 1.24)
            set(.rootPitchClass, 2); set(.maqamIndex, 2); set(.running, 1)
            set(.particleCount, 3); set(.gateLengthSec, 0.18); set(.bendRangeSemitones, 48)
            set(.syncToHost, 0); set(.quantizeDiv, 3); set(.emitContinuousCC, 1)
        case 7: // Nebulosa Lenta (Pad Subtrativo)
            set(.scene, 1); set(.gravity, 0.28); set(.energy, 0.42)
            set(.rootPitchClass, 0); set(.maqamIndex, 4); set(.running, 1)
            set(.particleCount, 3); set(.gateLengthSec, 1.25); set(.bendRangeSemitones, 48)
            set(.syncToHost, 0); set(.quantizeDiv, 1); set(.emitContinuousCC, 1)
        case 8: // Atrator Saba (4ª Diminuta)
            set(.scene, 1); set(.gravity, 0.62); set(.energy, 0.70)
            set(.rootPitchClass, 2); set(.maqamIndex, 3); set(.running, 1)
            set(.particleCount, 4); set(.gateLengthSec, 0.42); set(.bendRangeSemitones, 48)
            set(.syncToHost, 0); set(.quantizeDiv, 0); set(.emitContinuousCC, 1)
        case 9: // Tempestade Binária
            set(.scene, 2); set(.gravity, 1.32); set(.energy, 1.18)
            set(.rootPitchClass, 5); set(.maqamIndex, 2); set(.running, 1)
            set(.particleCount, 2); set(.gateLengthSec, 0.16); set(.bendRangeSemitones, 2)
            set(.syncToHost, 1); set(.quantizeDiv, 3); set(.emitContinuousCC, 1)
        case 10: // Pêndulos Bayati (Corda)
            set(.scene, 0); set(.gravity, 0.72); set(.energy, 0.76)
            set(.rootPitchClass, 2); set(.maqamIndex, 1); set(.running, 1)
            set(.particleCount, 2); set(.gateLengthSec, 0.34); set(.bendRangeSemitones, 48)
            set(.syncToHost, 0); set(.quantizeDiv, 4); set(.emitContinuousCC, 1)
        case 11: // Relojoaria Cósmica (Vórtices)
            set(.scene, 1); set(.gravity, 0.92); set(.energy, 0.84)
            set(.rootPitchClass, 0); set(.maqamIndex, 0); set(.running, 1)
            set(.particleCount, 4); set(.gateLengthSec, 0.24); set(.bendRangeSemitones, 48)
            set(.syncToHost, 1); set(.quantizeDiv, 4); set(.emitContinuousCC, 1)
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
        pushAllParametersToKernel()
        return true
    }

    public func clearScalaTuning() {
        customScalaCents = []
        activeScalaName = nil
        pushAllParametersToKernel()
    }

    public override var fullState: [String: Any]? {
        get {
            var state = super.fullState ?? [:]
            var paramsDict: [String: Double] = [:]
            if let all = _parameterTree?.allParameters {
                for p in all { paramsDict[p.identifier] = Double(p.value) }
            }
            state["sayrKinetixParameters"] = paramsDict
            if !customScalaCents.isEmpty { state["sayrKinetixScalaCents"] = customScalaCents }
            if let name = activeScalaName { state["sayrKinetixScalaName"] = name }
            return state
        }
        set {
            super.fullState = newValue
            if let paramsDict = newValue?["sayrKinetixParameters"] as? [String: Double],
               let all = _parameterTree?.allParameters {
                for p in all {
                    if let v = paramsDict[p.identifier], v.isFinite {
                        p.value = AUValue(v)
                    }
                }
            }
            if let cents = newValue?["sayrKinetixScalaCents"] as? [Double], !cents.isEmpty {
                customScalaCents = cents
                activeScalaName = (newValue?["sayrKinetixScalaName"] as? String) ?? "Scala (\(cents.count))"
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
            throw NSError(domain: "labs.sayraudio.kinetix.auv3", code: -10868, userInfo: [NSLocalizedDescriptionKey: "Falha ao criar AVAudioFormat estéreo 48 kHz"])
        }
        let outBus = try AUAudioUnitBus(format: format)
        outputBus = outBus
        outputBusArray = AUAudioUnitBusArray(audioUnit: self, busType: .output, busses: [outBus])

        let pScene = AUParameterTree.createParameter(withIdentifier: "scene", name: "Physics Scene", address: ParameterAddress.scene.rawValue, min: 0, max: Float(Self.sceneLabels.count - 1), unit: .indexed, unitName: nil, flags: [.flag_IsReadable, .flag_IsWritable], valueStrings: Self.sceneLabels, dependentParameters: nil)
        let pGravity = AUParameterTree.createParameter(withIdentifier: "gravity", name: "Gravity", address: ParameterAddress.gravity.rawValue, min: 0.08, max: 1.5, unit: .generic, unitName: "g", flags: [.flag_IsReadable, .flag_IsWritable, .flag_CanRamp], valueStrings: nil, dependentParameters: nil)
        let pEnergy = AUParameterTree.createParameter(withIdentifier: "energy", name: "Kinetic Energy", address: ParameterAddress.energy.rawValue, min: 0.1, max: 1.4, unit: .generic, unitName: nil, flags: [.flag_IsReadable, .flag_IsWritable, .flag_CanRamp], valueStrings: nil, dependentParameters: nil)
        let pRoot = AUParameterTree.createParameter(withIdentifier: "rootPitchClass", name: "Tonic Root", address: ParameterAddress.rootPitchClass.rawValue, min: 0, max: 11, unit: .indexed, unitName: nil, flags: [.flag_IsReadable, .flag_IsWritable], valueStrings: Self.rootLabels, dependentParameters: nil)
        let pMaqam = AUParameterTree.createParameter(withIdentifier: "maqamIndex", name: "24-TET Maqam", address: ParameterAddress.maqamIndex.rawValue, min: 0, max: Float(Self.maqamLabels.count - 1), unit: .indexed, unitName: nil, flags: [.flag_IsReadable, .flag_IsWritable], valueStrings: Self.maqamLabels, dependentParameters: nil)
        let pRunning = AUParameterTree.createParameter(withIdentifier: "running", name: "Simulation Active", address: ParameterAddress.running.rawValue, min: 0, max: 1, unit: .boolean, unitName: nil, flags: [.flag_IsReadable, .flag_IsWritable], valueStrings: nil, dependentParameters: nil)
        let pParticles = AUParameterTree.createParameter(withIdentifier: "particleCount", name: "Particles", address: ParameterAddress.particleCount.rawValue, min: 1, max: 4, unit: .generic, unitName: nil, flags: [.flag_IsReadable, .flag_IsWritable], valueStrings: nil, dependentParameters: nil)
        let pGate = AUParameterTree.createParameter(withIdentifier: "gateLengthSec", name: "Gate Length", address: ParameterAddress.gateLengthSec.rawValue, min: 0.05, max: 2.0, unit: .seconds, unitName: "s", flags: [.flag_IsReadable, .flag_IsWritable, .flag_CanRamp], valueStrings: nil, dependentParameters: nil)
        let pBend = AUParameterTree.createParameter(withIdentifier: "bendRangeSemitones", name: "MPE Bend Range", address: ParameterAddress.bendRangeSemitones.rawValue, min: 2, max: 48, unit: .relativeSemiTones, unitName: "st", flags: [.flag_IsReadable, .flag_IsWritable], valueStrings: nil, dependentParameters: nil)
        let pSync = AUParameterTree.createParameter(withIdentifier: "syncToHost", name: "Sync DAW Transport", address: ParameterAddress.syncToHost.rawValue, min: 0, max: 1, unit: .boolean, unitName: nil, flags: [.flag_IsReadable, .flag_IsWritable], valueStrings: nil, dependentParameters: nil)
        let pQuant = AUParameterTree.createParameter(withIdentifier: "quantizeDiv", name: "Grid Quantize", address: ParameterAddress.quantizeDiv.rawValue, min: 0, max: Float(Self.quantizeLabels.count - 1), unit: .indexed, unitName: nil, flags: [.flag_IsReadable, .flag_IsWritable], valueStrings: Self.quantizeLabels, dependentParameters: nil)
        let pEmitCC = AUParameterTree.createParameter(withIdentifier: "emitContinuousCC", name: "Continuous CC74/1/11", address: ParameterAddress.emitContinuousCC.rawValue, min: 0, max: 1, unit: .boolean, unitName: nil, flags: [.flag_IsReadable, .flag_IsWritable], valueStrings: nil, dependentParameters: nil)
        let pAudioSens = AUParameterTree.createParameter(withIdentifier: "audioTriggerSensitivity", name: "Audio-Trigger Sensitivity", address: ParameterAddress.audioTriggerSensitivity.rawValue, min: 0.0, max: 1.0, unit: .generic, unitName: nil, flags: [.flag_IsReadable, .flag_IsWritable, .flag_CanRamp], valueStrings: nil, dependentParameters: nil)
        let pAudioThresh = AUParameterTree.createParameter(withIdentifier: "audioTriggerThresholdDb", name: "Audio-Trigger Threshold", address: ParameterAddress.audioTriggerThresholdDb.rawValue, min: -60.0, max: 0.0, unit: .decibels, unitName: "dB", flags: [.flag_IsReadable, .flag_IsWritable, .flag_CanRamp], valueStrings: nil, dependentParameters: nil)

        pScene.value = 1
        pGravity.value = 0.58
        pEnergy.value = 0.78
        pRoot.value = 0
        pMaqam.value = 0
        pRunning.value = 1
        pParticles.value = 2
        pGate.value = 0.28
        pBend.value = 2.0
        pSync.value = 0
        pQuant.value = 0
        pEmitCC.value = 1
        pAudioSens.value = 0.0
        pAudioThresh.value = -30.0

        _parameterTree = AUParameterTree.createTree(withChildren: [
            pScene, pGravity, pEnergy, pRoot, pMaqam, pRunning,
            pParticles, pGate, pBend, pSync, pQuant, pEmitCC,
            pAudioSens, pAudioThresh
        ])

        _parameterTree?.implementorValueObserver = { [weak self] _, _ in
            self?.pushAllParametersToKernel()
        }
    }

    public func resetSimulation() {
        if let k = kernel {
            sayr_dream_kinetix_reset(k)
        }
    }

    @discardableResult
    public func feedExternalAudio(left: UnsafePointer<Float>, right: UnsafePointer<Float>?, frameCount: Int32) -> Int32 {
        guard let k = kernel, frameCount > 0 else { return 0 }
        return sayr_dream_kinetix_feed_audio(k, left, right, frameCount, cachedSampleRate)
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
        func val(_ addr: ParameterAddress, fallback: Float = 0) -> Float {
            _parameterTree?.parameter(withAddress: addr.rawValue)?.value ?? fallback
        }
        cachedRunning = val(.running, fallback: 1.0) >= 0.5
        cachedSyncToHost = val(.syncToHost, fallback: 0.0) >= 0.5
        cachedQuantizeDiv = Int32(round(val(.quantizeDiv, fallback: 0.0)))
        cachedEmitCC = val(.emitContinuousCC, fallback: 1.0) >= 0.5
        guard let k = kernel else { return }
        sayr_dream_kinetix_set_params(
            k,
            Int32(round(val(.scene, fallback: 1))),
            val(.gravity, fallback: 0.58),
            val(.energy, fallback: 0.78),
            Int32(round(val(.rootPitchClass))),
            Int32(round(val(.maqamIndex)))
        )
        sayr_dream_kinetix_set_extended(
            k,
            Int32(max(1, min(4, Int(round(val(.particleCount, fallback: 2)))))),
            val(.gateLengthSec, fallback: 0.28),
            val(.bendRangeSemitones, fallback: 2.0),
            customScalaCents.isEmpty ? 0 : 1
        )
        sayr_dream_kinetix_set_transport(
            k,
            cachedSyncToHost ? 1 : 0,
            lastHostPlaying ? 1 : 0,
            lastHostBpm,
            cachedQuantizeDiv
        )
        sayr_dream_kinetix_set_audio_trigger(
            k,
            val(.audioTriggerSensitivity, fallback: 0.0),
            val(.audioTriggerThresholdDb, fallback: -30.0)
        )
    }

    public override var outputBusses: AUAudioUnitBusArray {
        outputBusArray ?? AUAudioUnitBusArray(audioUnit: self, busType: .output, busses: [])
    }
    public override var parameterTree: AUParameterTree? {
        get { _parameterTree }
        set { _parameterTree = newValue }
    }
    public override var midiOutputNames: [String] { ["Sayr Kinetix 24-TET MPE + CC Out"] }

    public override func allocateRenderResources() throws {
        try super.allocateRenderResources()
        let sr = outputBus?.format.sampleRate ?? 48000.0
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
        if let existing = kernel {
            sayr_dream_destroy(existing)
            kernel = nil
        }
        super.deallocateRenderResources()
    }

    public override var internalRenderBlock: AUInternalRenderBlock {
        return { [weak self] _, timestamp, frameCount, _, _, realtimeEventListHead, _ in
            guard let self, let k = self.kernel, let midiOut = self.midiOutputEventBlock else { return noErr }

            if let musicalCtx = self.musicalContextBlock {
                var tempo: Double = self.lastHostBpm
                if musicalCtx(&tempo, nil, nil, nil, nil, nil), tempo.isFinite, tempo >= 30.0, tempo <= 280.0 {
                    self.lastHostBpm = tempo
                }
            }
            if self.cachedSyncToHost, let transportBlock = self.transportStateBlock {
                var flags = AUHostTransportStateFlags()
                if transportBlock(&flags, nil, nil, nil) {
                    self.lastHostPlaying = flags.contains(.moving)
                }
                sayr_dream_kinetix_set_transport(k, 1, self.lastHostPlaying ? 1 : 0, self.lastHostBpm, self.cachedQuantizeDiv)
            }

            var eventPtr = realtimeEventListHead
            while let ev = eventPtr {
                let evType = ev.pointee.head.eventType
                if evType == .parameter || evType == .parameterRamp {
                    let pEv = ev.pointee.parameter
                    self._parameterTree?.parameter(withAddress: pEv.parameterAddress)?.setValue(pEv.value, originator: nil)
                } else if evType == .MIDI {
                    let midi = ev.pointee.MIDI
                    var raw: [UInt8] = [midi.data.0, midi.data.1, midi.data.2]
                    _ = midiOut(midi.eventSampleTime, 0, Int(midi.length), &raw)
                }
                eventPtr = UnsafePointer(ev.pointee.head.next)
            }

            guard self.cachedRunning else { return noErr }

            let deltaSec = Double(frameCount) / self.cachedSampleRate
            var events = [SayrDreamKinetixEventV2](
                repeating: SayrDreamKinetixEventV2(isNoteOn: 0, midiNote: 60, velocity: 0, pitchBend14: 8192, slideCC74: 64, mpeChannel: 1, particleIndex: 0),
                count: 16
            )
            var mod = self.latestModFrame
            let count = events.withUnsafeMutableBufferPointer { ptr -> Int32 in
                guard let base = ptr.baseAddress else { return 0 }
                return sayr_dream_kinetix_step_v2(k, deltaSec, base, 16, &mod)
            }
            self.latestModFrame = mod
            let sampleTime = Int64(timestamp.pointee.mSampleTime)

            for i in 0..<Int(count) {
                let ev = events[i]
                let ch = ev.mpeChannel & 0x0F
                let note = min(UInt8(127), ev.midiNote)
                if ev.isNoteOn != 0 {
                    let lsb = UInt8(ev.pitchBend14 & 0x7F)
                    let msb = UInt8((ev.pitchBend14 >> 7) & 0x7F)
                    var pbMsg: [UInt8] = [0xE0 | ch, lsb, msb]
                    _ = midiOut(sampleTime, 0, 3, &pbMsg)

                    var cc74: [UInt8] = [0xB0 | ch, 74, ev.slideCC74 & 0x7F]
                    _ = midiOut(sampleTime, 0, 3, &cc74)

                    let vel = max(UInt8(1), min(UInt8(127), ev.velocity))
                    var noteOn: [UInt8] = [0x90 | ch, note, vel]
                    _ = midiOut(sampleTime, 0, 3, &noteOn)
                } else {
                    var noteOff: [UInt8] = [0x80 | ch, note, 0]
                    _ = midiOut(sampleTime, 0, 3, &noteOff)
                }
            }

            // Stream contínuo de modulação CC74/CC1/CC11 no Master Channel (canal 0) com throttle seguro (~40 Hz)
            if self.cachedEmitCC {
                self.ccThrottleCounter += 1
                if self.ccThrottleCounter >= 4 {
                    self.ccThrottleCounter = 0
                    var m74: [UInt8] = [0xB0, 74, mod.cc74 & 0x7F]
                    var m1: [UInt8] = [0xB0, 1, mod.cc1 & 0x7F]
                    var m11: [UInt8] = [0xB0, 11, mod.cc11 & 0x7F]
                    _ = midiOut(sampleTime, 0, 3, &m74)
                    _ = midiOut(sampleTime, 0, 3, &m1)
                    _ = midiOut(sampleTime, 0, 3, &m11)
                }
            }

            return noErr
        }
    }
}
