import AudioToolbox
import AVFoundation
import Foundation

/// v29.0: Audio Unit v3 (AUv3) Instrument & Effect bridge directly backed by the lock-free C++20 SayrDSPKernel.
/// Exposes microtonal 24-TET/MPE synthesis, acoustic body IRs, vibrato, portamento, hybrid soundboard resonance,
/// and soft-knee compression to macOS DAWs (Logic Pro, Ableton Live, Reaper, MainStage).
public final class SayrAUv3AudioUnit: AUAudioUnit {
    public enum ParameterAddress: AUParameterAddress {
        case timbreId = 0
        case rishaPosition = 1
        case roomAmbience = 2
        case irMix = 3
        case sympathetic = 4
        case vibratoRateHz = 5
        case vibratoDepthCents = 6
        case portamentoMs = 7
        case compThresholdDb = 8
        case compRatio = 9
        case hybridPickAttack = 10
        case hybridBodyResonance = 11
        // v38.0: Microtonal Maqam Engine & Drone Parameters
        case maqamIndex = 12
        case rootPitchClass = 13
        case temperamentId = 14
        case a4Hz = 15
        case droneEnabled = 16
        case droneVolume = 17
        // v42.0: Sustain Pedal + Modular Post-FX Rack
        case sustainPedal = 18
        case fxDelayMix = 19
        case fxChorusMix = 20
        case fxSaturationDrive = 21
        case fxShimmerMix = 22
        // v43.0: Full IR Preset, Stereo Stage & Drone Timbre Parity
        case irPresetId = 23
        case stereoWidth = 24
        case droneTimbre = 25
        // v44.0: Host-Synced Iqa' / DrumLab Sequencer
        case iqaSyncEnabled = 26
        case iqaPatternIndex = 27
        // Frente 3: Complete DAW Automation Parity (Mic Rosette-Room, 3-Band EQ, Delay Time/Feedback)
        case stereoMicPosition = 28
        case eqLowDb = 29
        case eqMidDb = 30
        case eqHighDb = 31
        case fxDelayTimeMs = 32
        case fxDelayFeedback = 33
        // Phase 6: Spectral Freeze
        case spectralFreezeEnabled = 34
        case spectralFreezeMix = 35
        // Phase 7B: FX Rack v2 (SVF, Phaser, Tremolo, Spring)
        case svfMode = 36
        case svfCutoffHz = 37
        case svfResonance = 38
        case phaserMix = 39
        case tremoloDepth = 40
        case tremoloRateHz = 41
        case springMix = 42
        // Phase 8B: Microtonal FX & Stage 2D
        case harmonizerMix = 43
        case harmonizerVoice1Cents = 44
        case harmonizerVoice2Cents = 45
        case granularMix = 46
        case granularGrainMs = 47
        case granularPitchCents = 48
        case tapeEchoMix = 49
        case tapeEchoTimeMs = 50
        case tapeEchoFeedback = 51
        case midSideWidth = 52
        case stageAzimuth = 53
        case stageDistance = 54
        // Phase 9C: Acoustic Micro-Realism & Mic/Preamp Modeling
        case microRealismAmount = 55
        case micPreampProfile = 56
        case micPreampDrive = 57
        case micPreampColor = 58
        // v42.0 Trilha A4: Expressive Articulation & True Stereo 4ch IR
        case legatoMode = 59
        case zahfaGlideMs = 60
        case rashTremoloRateHz = 61
        case rashTremoloDepth = 62
        case trueStereoIRPreset = 63
    }

    private static let iqaSyncLabels = ["Maqsum (4/4)", "Baladi (4/4)", "Saidi (4/4)", "Malfuf (2/4)", "Samai Thaqil (10/8)"]
    // Drum kind: 0 = Dum, 1 = Tak, 2 = Ka, -1 = Rest
    private static let iqaSyncPatterns: [[Int32]] = [
        [0, 1, -1, 1, 0, -1, 1, -1],          // Maqsum
        [0, 0, -1, 1, 0, -1, 1, -1],          // Baladi
        [0, 1, -1, 0, 0, -1, 1, -1],          // Saidi
        [0, -1, -1, 1, -1, -1, 1, -1],        // Malfuf
        [0, -1, -1, 1, -1, 0, 0, 1, -1, 2]    // Samai Thaqil
    ]

    private static let maqamLabels = [
        "Livre (12-TET)", "Rast", "Bayati", "Hijaz", "Saba",
        "Nahawand", "Kurd", "Sikah", "Ajam", "Huzam", "Nikriz"
    ]

    /// 24-TET quarter-tone intervals (relative to root) for each AUv3 maqam preset
    private static let maqamIntervals24: [[Double]] = [
        [],                                        // 0: Livre (12-TET chrom)
        [0, 4, 7, 10, 14, 18, 21, 24],             // 1: Rast
        [0, 3, 6, 10, 14, 16, 20, 24],             // 2: Bayati
        [0, 2, 8, 10, 14, 16, 20, 24],             // 3: Hijaz
        [0, 3, 6, 8, 12, 16, 18, 24],              // 4: Saba
        [0, 4, 6, 10, 14, 16, 22, 24],             // 5: Nahawand
        [0, 2, 6, 10, 14, 16, 20, 24],             // 6: Kurd
        [0, 3, 7, 11, 14, 17, 21, 24],             // 7: Sikah
        [0, 4, 8, 10, 14, 18, 22, 24],             // 8: Ajam
        [0, 3, 7, 9, 15, 17, 21, 24],              // 9: Huzam
        [0, 4, 6, 12, 14, 18, 20, 24]              // 10: Nikriz
    ]

    private static let rootLabels = ["C", "C#", "D", "Eb", "E", "F", "F#", "G", "Ab", "A", "Bb", "B"]
    private static let temperamentLabels = ["24-TET Árabe", "53-TET Turco", "Justo 3/4", "12-TET"]
    private static let irPresetLabels = ["Nativo (Instrumento)", "Oud Sírio (Cedro)", "Oud Turco (Abeto)", "Sala de Câmara", "Pátio de Pedra"]
    private static let trueStereoIRLabels = ["Off (IR Padrão)", "Damasco Cedar Hall 4ch", "Istambul Marble Dome 4ch", "Cairo Intimate Salon 4ch"]
    private static let droneTimbreLabels = ["Bourdon", "Tanpura", "Pad Estéreo"]
    public static let appGroupIdentifier = "group.labs.sayraudio.studio.shared"

    private var kernel: OpaquePointer?
    private var outputBus: AUAudioUnitBus?
    private var outputBusArray: AUAudioUnitBusArray?
    private var _parameterTree: AUParameterTree?
    public private(set) var hostTempoBpm: Double = 120.0
    public private(set) var hostBeatPosition: Double = 0.0
    public private(set) var hostSynced: Bool = false
    private var cachedA4Hz: Double = 440.0
    private var cachedMpeRangeSemitones: Double = 48.0
    private var cachedMaqamIndex: Int = 0
    private var cachedRootPitchClass: Int = 0
    private var cachedTemperamentId: Int = 0
    private var cachedDroneEnabled: Bool = false
    private var cachedDroneVolume: Double = 0.28
    private var cachedIqaSyncEnabled: Bool = false
    private var cachedIqaPatternIndex: Int = 0
    private var cachedLegatoMode: Bool = false
    private var activeMidiNoteCount: Int = 0
    private var lastHostStepIdx: Int = -1
    private var mpeChannelPressure: [Double] = Array(repeating: 0.0, count: 16)
    private var mpeChannelSlide: [Double] = Array(repeating: 0.0, count: 16)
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
    private var _currentPreset: AUAudioUnitPreset?

    public struct SharedVaultScalaSummary: Sendable {
        public let name: String
        public let sclText: String
    }

    /// Trilha A4: Localiza o container App Group compartilhado com o app Standalone (com fallback local ad-hoc).
    public static func sharedVaultDirectoryURL() -> URL {
        if let groupURL = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: appGroupIdentifier) {
            return groupURL.appendingPathComponent("SayrSharedVault", isDirectory: true)
        }
        let appSupport = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? FileManager.default.temporaryDirectory
        return appSupport.appendingPathComponent("SayrAudioLabs/SharedVault", isDirectory: true)
    }

    /// Carrega escalas Scala (.scl) sincronizadas pelo Sayr Studio Standalone no App Group Shared Vault.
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

    /// Carrega nomes de presets sincronizados pelo Preset Vault do app Standalone.
    public func loadSharedVaultPresetNames() -> [String] {
        let url = Self.sharedVaultDirectoryURL().appendingPathComponent("shared-presets.json")
        guard let data = try? Data(contentsOf: url),
              let raw = try? JSONSerialization.jsonObject(with: data) as? [[String: Any]] else {
            return []
        }
        return raw.compactMap { $0["name"] as? String }
    }

    private func loadTrueStereoIRPresetToKernel(_ presetIndex: Int) {
        guard let k = kernel, presetIndex >= 1 else { return }
        let taps = 512
        var ll = [Float](repeating: 0, count: taps)
        var lr = [Float](repeating: 0, count: taps)
        var rl = [Float](repeating: 0, count: taps)
        var rr = [Float](repeating: 0, count: taps)
        let decayRate: Double = presetIndex == 1 ? 6.2 : (presetIndex == 2 ? 4.4 : 8.5)
        let crossFeed: Float = presetIndex == 1 ? 0.34 : (presetIndex == 2 ? 0.46 : 0.24)
        ll[0] = 0.86; rr[0] = 0.86
        lr[3] = 0.14 * crossFeed; rl[4] = 0.14 * crossFeed
        for i in 1..<taps {
            let t = Double(i) / Double(taps)
            let env = Float(exp(-decayRate * t))
            let p1 = Float(sin(Double(i) * (presetIndex == 2 ? 0.21 : 0.17)))
            let p2 = Float(cos(Double(i) * (presetIndex == 3 ? 0.31 : 0.23)))
            ll[i] += env * 0.22 * p1
            rr[i] += env * 0.22 * p2
            lr[i] += env * 0.16 * crossFeed * p2
            rl[i] += env * 0.16 * crossFeed * p1
        }
        ll.withUnsafeBufferPointer { bLL in
            lr.withUnsafeBufferPointer { bLR in
                rl.withUnsafeBufferPointer { bRL in
                    rr.withUnsafeBufferPointer { bRR in
                        _ = sayr_dsp_load_true_stereo_ir(k, bLL.baseAddress, bLR.baseAddress, bRL.baseAddress, bRR.baseAddress, Int32(taps))
                    }
                }
            }
        }
    }

    /// Parses a Scala (.scl) tuning file string and installs its cents table into the AUv3 pitch mapper.
    @discardableResult
    public func loadScalaScl(_ content: String, name: String? = nil) -> Bool {
        guard content.utf8.count <= 512_000 else { return false }
        let lines = content.components(separatedBy: .newlines)
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty && !$0.hasPrefix("!") }
        guard lines.count >= 2 else { return false }
        let desc = lines[0]
        guard let count = Int(lines[1]), count >= 1, count <= 128 else { return false }
        var cents: [Double] = []
        cents.reserveCapacity(count)
        for raw in lines.dropFirst(2).prefix(count) {
            let token = raw.split(whereSeparator: { $0.isWhitespace }).first.map(String.init) ?? ""
            if token.contains("/") {
                let parts = token.split(separator: "/")
                guard parts.count == 2,
                      let num = Double(parts[0]), let den = Double(parts[1]),
                      num > 0, den > 0 else { return false }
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
        activeScalaName = name ?? (desc.isEmpty ? "Scala (\(cents.count) graus)" : desc)
        return true
    }

    public func clearScalaTuning() {
        customScalaCents = []
        activeScalaName = nil
    }

    public func currentMomentaryLufs() -> Float {
        guard let k = kernel else { return -60.0 }
        return sayr_dsp_get_telemetry(k).lufsMomentary
    }

    public func triggerPreviewNote(midiNote: UInt8 = 60, velocity: Float = 0.85) {
        guard let k = kernel else { return }
        let hz = frequencyForMidiNote(midiNote)
        sayr_dsp_enqueue_pluck(k, hz, Double(velocity))
    }

    public func triggerPreviewQuarterTone(quarterOffsetFromRoot: Int, velocity: Float = 0.85) {
        guard let k = kernel else { return }
        let rootMidi = 60 + cachedRootPitchClass
        var centsOffset = 0.0
        if abs(quarterOffsetFromRoot) % 2 != 0 {
            switch cachedTemperamentId {
            case 1: centsOffset = 14.0  // 53-TET Turkish elevation
            case 2: centsOffset = -12.0 // Just 3/4-tone
            case 3: centsOffset = 50.0  // 12-TET snap
            default: centsOffset = 0.0  // Pure 24-TET Arabic
            }
        }
        let effMidi = Double(rootMidi) + (Double(quarterOffsetFromRoot) * 0.5) + (centsOffset / 100.0)
        let hz = cachedA4Hz * pow(2.0, (effMidi - 69.0) / 12.0)
        sayr_dsp_enqueue_pluck(k, hz, Double(velocity))
    }

    private static let _factoryPresets: [AUAudioUnitPreset] = {
        let specs: [(Int, String)] = [
            (0, "Oud Damasco · Maqam Rast"),
            (1, "Oud Cairo · Maqam Bayati"),
            (2, "Qanun Istambul · Maqam Hijaz"),
            (3, "Ney Persa · Maqam Saba"),
            (4, "Bağlama Anatólio · 53-TET"),
            (5, "Estúdio Livre · 12-TET"),
            (6, "Kamancheh Teerã · Maqam Huzam"),
            (7, "Duduk Yerevan · Maqam Kurd")
        ]
        return specs.map { num, title in
            let p = AUAudioUnitPreset()
            p.number = num
            p.name = title
            return p
        }
    }()

    public override var factoryPresets: [AUAudioUnitPreset]? {
        Self._factoryPresets
    }

    public override var supportsUserPresets: Bool {
        true
    }

    public override var currentPreset: AUAudioUnitPreset? {
        get { _currentPreset }
        set {
            _currentPreset = newValue
            guard let num = newValue?.number else { return }
            applyFactoryPreset(number: num)
        }
    }

    private func applyFactoryPreset(number: Int) {
        func set(_ addr: ParameterAddress, _ val: AUValue) {
            _parameterTree?.parameter(withAddress: addr.rawValue)?.value = val
        }
        switch number {
        case 0: // Oud Damasco · Rast
            set(.timbreId, 0); set(.rishaPosition, 0.42); set(.roomAmbience, 0.26); set(.irMix, 0.62)
            set(.sympathetic, 0.34); set(.maqamIndex, 1); set(.rootPitchClass, 0); set(.temperamentId, 0)
            set(.a4Hz, 440); set(.droneEnabled, 1); set(.droneVolume, 0.26)
        case 1: // Oud Cairo · Bayati
            set(.timbreId, 0); set(.rishaPosition, 0.36); set(.roomAmbience, 0.30); set(.irMix, 0.65)
            set(.sympathetic, 0.38); set(.maqamIndex, 2); set(.rootPitchClass, 2); set(.temperamentId, 0)
            set(.a4Hz, 440); set(.droneEnabled, 1); set(.droneVolume, 0.28)
        case 2: // Qanun Istambul · Hijaz
            set(.timbreId, 2); set(.rishaPosition, 0.68); set(.roomAmbience, 0.34); set(.irMix, 0.56)
            set(.sympathetic, 0.44); set(.maqamIndex, 3); set(.rootPitchClass, 2); set(.temperamentId, 1)
            set(.a4Hz, 440); set(.droneEnabled, 1); set(.droneVolume, 0.22)
        case 3: // Ney Persa · Saba
            set(.timbreId, 13); set(.rishaPosition, 0.25); set(.roomAmbience, 0.45); set(.irMix, 0.50)
            set(.vibratoRateHz, 5.4); set(.vibratoDepthCents, 18); set(.maqamIndex, 4); set(.rootPitchClass, 2)
            set(.temperamentId, 2); set(.a4Hz, 432); set(.droneEnabled, 1); set(.droneVolume, 0.30)
        case 4: // Bağlama Anatólio · 53-TET
            set(.timbreId, 5); set(.rishaPosition, 0.58); set(.roomAmbience, 0.24); set(.irMix, 0.54)
            set(.sympathetic, 0.40); set(.maqamIndex, 6); set(.rootPitchClass, 9); set(.temperamentId, 1)
            set(.a4Hz, 440); set(.droneEnabled, 1); set(.droneVolume, 0.24)
        case 6: // Kamancheh Teerã · Maqam Huzam
            set(.timbreId, 9); set(.rishaPosition, 0.40); set(.roomAmbience, 0.36); set(.irMix, 0.52)
            set(.stereoMicPosition, 0.55); set(.sympathetic, 0.46); set(.vibratoRateHz, 5.8); set(.vibratoDepthCents, 16)
            set(.maqamIndex, 9); set(.rootPitchClass, 4); set(.temperamentId, 0); set(.a4Hz, 440)
            set(.droneEnabled, 1); set(.droneVolume, 0.25)
        case 7: // Duduk Yerevan · Maqam Kurd
            set(.timbreId, 14); set(.rishaPosition, 0.28); set(.roomAmbience, 0.42); set(.irMix, 0.48)
            set(.stereoMicPosition, 0.65); set(.eqLowDb, 1.5); set(.eqMidDb, 0.8); set(.eqHighDb, -1.2)
            set(.maqamIndex, 6); set(.rootPitchClass, 2); set(.temperamentId, 2); set(.a4Hz, 440)
            set(.droneEnabled, 1); set(.droneVolume, 0.32)
        default: // Estúdio Livre · 12-TET
            set(.timbreId, 0); set(.rishaPosition, 0.45); set(.roomAmbience, 0.20); set(.irMix, 0.55)
            set(.maqamIndex, 0); set(.rootPitchClass, 0); set(.temperamentId, 3)
            set(.a4Hz, 440); set(.droneEnabled, 0); set(.droneVolume, 0.0)
        }
    }

    public override init(
        componentDescription: AudioComponentDescription,
        options: AudioComponentInstantiationOptions = []
    ) throws {
        try super.init(componentDescription: componentDescription, options: options)

        guard let format = AVAudioFormat(standardFormatWithSampleRate: 48000.0, channels: 2) else {
            throw NSError(domain: "labs.sayraudio.auv3", code: -10868, userInfo: [NSLocalizedDescriptionKey: "Falha ao criar AVAudioFormat estéreo 48 kHz"])
        }
        let bus = try AUAudioUnitBus(format: format)
        outputBus = bus
        outputBusArray = AUAudioUnitBusArray(audioUnit: self, busType: .output, busses: [bus])

        let pTimbre = AUParameterTree.createParameter(withIdentifier: "timbre", name: "Acoustic Timbre", address: ParameterAddress.timbreId.rawValue, min: 0, max: 27, unit: .indexed, unitName: nil, flags: [.flag_IsReadable, .flag_IsWritable], valueStrings: nil, dependentParameters: nil)
        let pRisha = AUParameterTree.createParameter(withIdentifier: "risha", name: "Risha Position", address: ParameterAddress.rishaPosition.rawValue, min: 0, max: 1, unit: .generic, unitName: nil, flags: [.flag_IsReadable, .flag_IsWritable], valueStrings: nil, dependentParameters: nil)
        let pRoom = AUParameterTree.createParameter(withIdentifier: "room", name: "Room Ambience", address: ParameterAddress.roomAmbience.rawValue, min: 0, max: 0.85, unit: .generic, unitName: nil, flags: [.flag_IsReadable, .flag_IsWritable], valueStrings: nil, dependentParameters: nil)
        let pIR = AUParameterTree.createParameter(withIdentifier: "irMix", name: "Acoustic Body IR Mix", address: ParameterAddress.irMix.rawValue, min: 0, max: 1, unit: .generic, unitName: nil, flags: [.flag_IsReadable, .flag_IsWritable], valueStrings: nil, dependentParameters: nil)
        let pSymp = AUParameterTree.createParameter(withIdentifier: "sympathetic", name: "Sympathetic Resonance", address: ParameterAddress.sympathetic.rawValue, min: 0, max: 1, unit: .generic, unitName: nil, flags: [.flag_IsReadable, .flag_IsWritable], valueStrings: nil, dependentParameters: nil)
        let pVibRate = AUParameterTree.createParameter(withIdentifier: "vibRate", name: "Vibrato Rate", address: ParameterAddress.vibratoRateHz.rawValue, min: 0.5, max: 12, unit: .hertz, unitName: "Hz", flags: [.flag_IsReadable, .flag_IsWritable], valueStrings: nil, dependentParameters: nil)
        let pVibDepth = AUParameterTree.createParameter(withIdentifier: "vibDepth", name: "Vibrato Depth", address: ParameterAddress.vibratoDepthCents.rawValue, min: 0, max: 65, unit: .cents, unitName: "¢", flags: [.flag_IsReadable, .flag_IsWritable], valueStrings: nil, dependentParameters: nil)
        let pPort = AUParameterTree.createParameter(withIdentifier: "portamento", name: "Portamento Glide", address: ParameterAddress.portamentoMs.rawValue, min: 0, max: 260, unit: .milliseconds, unitName: "ms", flags: [.flag_IsReadable, .flag_IsWritable], valueStrings: nil, dependentParameters: nil)
        let pCompThr = AUParameterTree.createParameter(withIdentifier: "compThr", name: "Compressor Threshold", address: ParameterAddress.compThresholdDb.rawValue, min: -24, max: -1, unit: .decibels, unitName: "dB", flags: [.flag_IsReadable, .flag_IsWritable], valueStrings: nil, dependentParameters: nil)
        let pCompRat = AUParameterTree.createParameter(withIdentifier: "compRatio", name: "Compressor Ratio", address: ParameterAddress.compRatio.rawValue, min: 1, max: 12, unit: .ratio, unitName: ":1", flags: [.flag_IsReadable, .flag_IsWritable], valueStrings: nil, dependentParameters: nil)
        let pPick = AUParameterTree.createParameter(withIdentifier: "hybridPick", name: "Hybrid Pick Attack", address: ParameterAddress.hybridPickAttack.rawValue, min: 0, max: 1, unit: .generic, unitName: nil, flags: [.flag_IsReadable, .flag_IsWritable], valueStrings: nil, dependentParameters: nil)
        let pPlate = AUParameterTree.createParameter(withIdentifier: "hybridBody", name: "Soundboard Modal Resonance", address: ParameterAddress.hybridBodyResonance.rawValue, min: 0, max: 1, unit: .generic, unitName: nil, flags: [.flag_IsReadable, .flag_IsWritable], valueStrings: nil, dependentParameters: nil)

        let pMaqam = AUParameterTree.createParameter(withIdentifier: "maqam", name: "Maqam Quantization", address: ParameterAddress.maqamIndex.rawValue, min: 0, max: Float(Self.maqamLabels.count - 1), unit: .indexed, unitName: nil, flags: [.flag_IsReadable, .flag_IsWritable], valueStrings: Self.maqamLabels, dependentParameters: nil)
        let pRoot = AUParameterTree.createParameter(withIdentifier: "root", name: "Tonic Root", address: ParameterAddress.rootPitchClass.rawValue, min: 0, max: 11, unit: .indexed, unitName: nil, flags: [.flag_IsReadable, .flag_IsWritable], valueStrings: Self.rootLabels, dependentParameters: nil)
        let pTemp = AUParameterTree.createParameter(withIdentifier: "temperament", name: "Microtonal Temperament", address: ParameterAddress.temperamentId.rawValue, min: 0, max: Float(Self.temperamentLabels.count - 1), unit: .indexed, unitName: nil, flags: [.flag_IsReadable, .flag_IsWritable], valueStrings: Self.temperamentLabels, dependentParameters: nil)
        let pA4 = AUParameterTree.createParameter(withIdentifier: "a4Hz", name: "Reference A4", address: ParameterAddress.a4Hz.rawValue, min: 415, max: 466, unit: .hertz, unitName: "Hz", flags: [.flag_IsReadable, .flag_IsWritable], valueStrings: nil, dependentParameters: nil)
        let pDroneOn = AUParameterTree.createParameter(withIdentifier: "droneEnabled", name: "Drone Enabled", address: ParameterAddress.droneEnabled.rawValue, min: 0, max: 1, unit: .boolean, unitName: nil, flags: [.flag_IsReadable, .flag_IsWritable], valueStrings: nil, dependentParameters: nil)
        let pDroneVol = AUParameterTree.createParameter(withIdentifier: "droneVolume", name: "Drone Volume", address: ParameterAddress.droneVolume.rawValue, min: 0, max: 1, unit: .generic, unitName: nil, flags: [.flag_IsReadable, .flag_IsWritable], valueStrings: nil, dependentParameters: nil)
        let pSustain = AUParameterTree.createParameter(withIdentifier: "sustainPedal", name: "Sustain Pedal", address: ParameterAddress.sustainPedal.rawValue, min: 0, max: 1, unit: .boolean, unitName: nil, flags: [.flag_IsReadable, .flag_IsWritable], valueStrings: nil, dependentParameters: nil)
        let pFxDelay = AUParameterTree.createParameter(withIdentifier: "fxDelayMix", name: "Tape Delay Mix", address: ParameterAddress.fxDelayMix.rawValue, min: 0, max: 1, unit: .generic, unitName: nil, flags: [.flag_IsReadable, .flag_IsWritable], valueStrings: nil, dependentParameters: nil)
        let pFxChorus = AUParameterTree.createParameter(withIdentifier: "fxChorusMix", name: "BBD Chorus Mix", address: ParameterAddress.fxChorusMix.rawValue, min: 0, max: 1, unit: .generic, unitName: nil, flags: [.flag_IsReadable, .flag_IsWritable], valueStrings: nil, dependentParameters: nil)
        let pFxSat = AUParameterTree.createParameter(withIdentifier: "fxSaturationDrive", name: "Tube Saturation Drive", address: ParameterAddress.fxSaturationDrive.rawValue, min: 0, max: 1, unit: .generic, unitName: nil, flags: [.flag_IsReadable, .flag_IsWritable], valueStrings: nil, dependentParameters: nil)
        let pFxShimmer = AUParameterTree.createParameter(withIdentifier: "fxShimmerMix", name: "Shimmer Reverb Mix", address: ParameterAddress.fxShimmerMix.rawValue, min: 0, max: 1, unit: .generic, unitName: nil, flags: [.flag_IsReadable, .flag_IsWritable], valueStrings: nil, dependentParameters: nil)
        let pIrPreset = AUParameterTree.createParameter(withIdentifier: "irPresetId", name: "Acoustic Body IR Preset", address: ParameterAddress.irPresetId.rawValue, min: 0, max: Float(Self.irPresetLabels.count - 1), unit: .indexed, unitName: nil, flags: [.flag_IsReadable, .flag_IsWritable], valueStrings: Self.irPresetLabels, dependentParameters: nil)
        let pStereoW = AUParameterTree.createParameter(withIdentifier: "stereoWidth", name: "Stereo Width", address: ParameterAddress.stereoWidth.rawValue, min: 0, max: 1.5, unit: .generic, unitName: nil, flags: [.flag_IsReadable, .flag_IsWritable, .flag_CanRamp], valueStrings: nil, dependentParameters: nil)
        let pDroneTimbre = AUParameterTree.createParameter(withIdentifier: "droneTimbre", name: "Drone Texture", address: ParameterAddress.droneTimbre.rawValue, min: 0, max: Float(Self.droneTimbreLabels.count - 1), unit: .indexed, unitName: nil, flags: [.flag_IsReadable, .flag_IsWritable], valueStrings: Self.droneTimbreLabels, dependentParameters: nil)
        let pIqaSync = AUParameterTree.createParameter(withIdentifier: "iqaSyncEnabled", name: "Iqa Host Sync", address: ParameterAddress.iqaSyncEnabled.rawValue, min: 0, max: 1, unit: .boolean, unitName: nil, flags: [.flag_IsReadable, .flag_IsWritable], valueStrings: nil, dependentParameters: nil)
        let pIqaPattern = AUParameterTree.createParameter(withIdentifier: "iqaPatternIndex", name: "Iqa Pattern", address: ParameterAddress.iqaPatternIndex.rawValue, min: 0, max: Float(Self.iqaSyncLabels.count - 1), unit: .indexed, unitName: nil, flags: [.flag_IsReadable, .flag_IsWritable], valueStrings: Self.iqaSyncLabels, dependentParameters: nil)
        let pMicPos = AUParameterTree.createParameter(withIdentifier: "stereoMicPosition", name: "Mic Rosette-Room", address: ParameterAddress.stereoMicPosition.rawValue, min: 0, max: 1, unit: .generic, unitName: nil, flags: [.flag_IsReadable, .flag_IsWritable, .flag_CanRamp], valueStrings: nil, dependentParameters: nil)
        let pEqLow = AUParameterTree.createParameter(withIdentifier: "eqLowDb", name: "Master EQ Low", address: ParameterAddress.eqLowDb.rawValue, min: -12, max: 12, unit: .decibels, unitName: "dB", flags: [.flag_IsReadable, .flag_IsWritable, .flag_CanRamp], valueStrings: nil, dependentParameters: nil)
        let pEqMid = AUParameterTree.createParameter(withIdentifier: "eqMidDb", name: "Master EQ Mid", address: ParameterAddress.eqMidDb.rawValue, min: -12, max: 12, unit: .decibels, unitName: "dB", flags: [.flag_IsReadable, .flag_IsWritable, .flag_CanRamp], valueStrings: nil, dependentParameters: nil)
        let pEqHigh = AUParameterTree.createParameter(withIdentifier: "eqHighDb", name: "Master EQ High", address: ParameterAddress.eqHighDb.rawValue, min: -12, max: 12, unit: .decibels, unitName: "dB", flags: [.flag_IsReadable, .flag_IsWritable, .flag_CanRamp], valueStrings: nil, dependentParameters: nil)
        let pDelayTime = AUParameterTree.createParameter(withIdentifier: "fxDelayTimeMs", name: "Tape Delay Time", address: ParameterAddress.fxDelayTimeMs.rawValue, min: 35, max: 900, unit: .milliseconds, unitName: "ms", flags: [.flag_IsReadable, .flag_IsWritable, .flag_CanRamp], valueStrings: nil, dependentParameters: nil)
        let pDelayFb = AUParameterTree.createParameter(withIdentifier: "fxDelayFeedback", name: "Tape Delay Feedback", address: ParameterAddress.fxDelayFeedback.rawValue, min: 0, max: 0.85, unit: .generic, unitName: nil, flags: [.flag_IsReadable, .flag_IsWritable, .flag_CanRamp], valueStrings: nil, dependentParameters: nil)
        let pFreezeOn = AUParameterTree.createParameter(withIdentifier: "spectralFreezeEnabled", name: "Spectral Freeze", address: ParameterAddress.spectralFreezeEnabled.rawValue, min: 0, max: 1, unit: .boolean, unitName: nil, flags: [.flag_IsReadable, .flag_IsWritable], valueStrings: nil, dependentParameters: nil)
        let pFreezeMix = AUParameterTree.createParameter(withIdentifier: "spectralFreezeMix", name: "Spectral Freeze Mix", address: ParameterAddress.spectralFreezeMix.rawValue, min: 0, max: 1, unit: .generic, unitName: nil, flags: [.flag_IsReadable, .flag_IsWritable, .flag_CanRamp], valueStrings: nil, dependentParameters: nil)
        // Phase 7B / 8B / 9C Parameters
        let pSvfMode = AUParameterTree.createParameter(withIdentifier: "svfMode", name: "SVF Mode", address: ParameterAddress.svfMode.rawValue, min: 0, max: 3, unit: .indexed, unitName: nil, flags: [.flag_IsReadable, .flag_IsWritable], valueStrings: ["Bypass", "Low-Pass", "Band-Pass", "High-Pass"], dependentParameters: nil)
        let pSvfCutoff = AUParameterTree.createParameter(withIdentifier: "svfCutoffHz", name: "SVF Cutoff", address: ParameterAddress.svfCutoffHz.rawValue, min: 45, max: 18000, unit: .hertz, unitName: "Hz", flags: [.flag_IsReadable, .flag_IsWritable, .flag_CanRamp], valueStrings: nil, dependentParameters: nil)
        let pSvfRes = AUParameterTree.createParameter(withIdentifier: "svfResonance", name: "SVF Resonance", address: ParameterAddress.svfResonance.rawValue, min: 0.5, max: 8.5, unit: .generic, unitName: nil, flags: [.flag_IsReadable, .flag_IsWritable, .flag_CanRamp], valueStrings: nil, dependentParameters: nil)
        let pPhaser = AUParameterTree.createParameter(withIdentifier: "phaserMix", name: "Phaser Mix", address: ParameterAddress.phaserMix.rawValue, min: 0, max: 1, unit: .generic, unitName: nil, flags: [.flag_IsReadable, .flag_IsWritable, .flag_CanRamp], valueStrings: nil, dependentParameters: nil)
        let pTremDepth = AUParameterTree.createParameter(withIdentifier: "tremoloDepth", name: "Tremolo Depth", address: ParameterAddress.tremoloDepth.rawValue, min: 0, max: 1, unit: .generic, unitName: nil, flags: [.flag_IsReadable, .flag_IsWritable, .flag_CanRamp], valueStrings: nil, dependentParameters: nil)
        let pTremRate = AUParameterTree.createParameter(withIdentifier: "tremoloRateHz", name: "Tremolo Rate", address: ParameterAddress.tremoloRateHz.rawValue, min: 0.2, max: 16, unit: .hertz, unitName: "Hz", flags: [.flag_IsReadable, .flag_IsWritable, .flag_CanRamp], valueStrings: nil, dependentParameters: nil)
        let pSpring = AUParameterTree.createParameter(withIdentifier: "springMix", name: "Spring Reverb Mix", address: ParameterAddress.springMix.rawValue, min: 0, max: 1, unit: .generic, unitName: nil, flags: [.flag_IsReadable, .flag_IsWritable, .flag_CanRamp], valueStrings: nil, dependentParameters: nil)
        let pHarmMix = AUParameterTree.createParameter(withIdentifier: "harmonizerMix", name: "24-TET Harmonizer Mix", address: ParameterAddress.harmonizerMix.rawValue, min: 0, max: 1, unit: .generic, unitName: nil, flags: [.flag_IsReadable, .flag_IsWritable, .flag_CanRamp], valueStrings: nil, dependentParameters: nil)
        let pHarmV1 = AUParameterTree.createParameter(withIdentifier: "harmonizerVoice1Cents", name: "Harmonizer Voice 1", address: ParameterAddress.harmonizerVoice1Cents.rawValue, min: -2400, max: 2400, unit: .cents, unitName: "¢", flags: [.flag_IsReadable, .flag_IsWritable, .flag_CanRamp], valueStrings: nil, dependentParameters: nil)
        let pHarmV2 = AUParameterTree.createParameter(withIdentifier: "harmonizerVoice2Cents", name: "Harmonizer Voice 2", address: ParameterAddress.harmonizerVoice2Cents.rawValue, min: -2400, max: 2400, unit: .cents, unitName: "¢", flags: [.flag_IsReadable, .flag_IsWritable, .flag_CanRamp], valueStrings: nil, dependentParameters: nil)
        let pGranMix = AUParameterTree.createParameter(withIdentifier: "granularMix", name: "Granular Cloud Mix", address: ParameterAddress.granularMix.rawValue, min: 0, max: 1, unit: .generic, unitName: nil, flags: [.flag_IsReadable, .flag_IsWritable, .flag_CanRamp], valueStrings: nil, dependentParameters: nil)
        let pGranMs = AUParameterTree.createParameter(withIdentifier: "granularGrainMs", name: "Granular Grain Size", address: ParameterAddress.granularGrainMs.rawValue, min: 20, max: 280, unit: .milliseconds, unitName: "ms", flags: [.flag_IsReadable, .flag_IsWritable, .flag_CanRamp], valueStrings: nil, dependentParameters: nil)
        let pGranPitch = AUParameterTree.createParameter(withIdentifier: "granularPitchCents", name: "Granular Pitch", address: ParameterAddress.granularPitchCents.rawValue, min: -2400, max: 2400, unit: .cents, unitName: "¢", flags: [.flag_IsReadable, .flag_IsWritable, .flag_CanRamp], valueStrings: nil, dependentParameters: nil)
        let pTapeMix = AUParameterTree.createParameter(withIdentifier: "tapeEchoMix", name: "Tape Echo Mix", address: ParameterAddress.tapeEchoMix.rawValue, min: 0, max: 1, unit: .generic, unitName: nil, flags: [.flag_IsReadable, .flag_IsWritable, .flag_CanRamp], valueStrings: nil, dependentParameters: nil)
        let pTapeMs = AUParameterTree.createParameter(withIdentifier: "tapeEchoTimeMs", name: "Tape Echo Time", address: ParameterAddress.tapeEchoTimeMs.rawValue, min: 40, max: 1750, unit: .milliseconds, unitName: "ms", flags: [.flag_IsReadable, .flag_IsWritable, .flag_CanRamp], valueStrings: nil, dependentParameters: nil)
        let pTapeFb = AUParameterTree.createParameter(withIdentifier: "tapeEchoFeedback", name: "Tape Echo Feedback", address: ParameterAddress.tapeEchoFeedback.rawValue, min: 0, max: 0.90, unit: .generic, unitName: nil, flags: [.flag_IsReadable, .flag_IsWritable, .flag_CanRamp], valueStrings: nil, dependentParameters: nil)
        let pMsWidth = AUParameterTree.createParameter(withIdentifier: "midSideWidth", name: "Mid/Side Width", address: ParameterAddress.midSideWidth.rawValue, min: 0, max: 2.0, unit: .generic, unitName: nil, flags: [.flag_IsReadable, .flag_IsWritable, .flag_CanRamp], valueStrings: nil, dependentParameters: nil)
        let pStageAz = AUParameterTree.createParameter(withIdentifier: "stageAzimuth", name: "Stage 2D Azimuth", address: ParameterAddress.stageAzimuth.rawValue, min: -1, max: 1, unit: .generic, unitName: nil, flags: [.flag_IsReadable, .flag_IsWritable, .flag_CanRamp], valueStrings: nil, dependentParameters: nil)
        let pStageDist = AUParameterTree.createParameter(withIdentifier: "stageDistance", name: "Stage 2D Distance", address: ParameterAddress.stageDistance.rawValue, min: 0, max: 1, unit: .generic, unitName: nil, flags: [.flag_IsReadable, .flag_IsWritable, .flag_CanRamp], valueStrings: nil, dependentParameters: nil)
        let pMicroReal = AUParameterTree.createParameter(withIdentifier: "microRealismAmount", name: "Acoustic Micro-Realism", address: ParameterAddress.microRealismAmount.rawValue, min: 0, max: 1, unit: .generic, unitName: nil, flags: [.flag_IsReadable, .flag_IsWritable, .flag_CanRamp], valueStrings: nil, dependentParameters: nil)
        let pPreampProf = AUParameterTree.createParameter(withIdentifier: "micPreampProfile", name: "Mic/Preamp Profile", address: ParameterAddress.micPreampProfile.rawValue, min: 0, max: 4, unit: .indexed, unitName: nil, flags: [.flag_IsReadable, .flag_IsWritable], valueStrings: ["Flat", "Condenser LDC", "Warm Ribbon", "Piezo", "Tube Preamp"], dependentParameters: nil)
        let pPreampDrive = AUParameterTree.createParameter(withIdentifier: "micPreampDrive", name: "Mic/Preamp Drive", address: ParameterAddress.micPreampDrive.rawValue, min: 0, max: 1, unit: .generic, unitName: nil, flags: [.flag_IsReadable, .flag_IsWritable, .flag_CanRamp], valueStrings: nil, dependentParameters: nil)
        let pPreampColor = AUParameterTree.createParameter(withIdentifier: "micPreampColor", name: "Mic/Preamp Color", address: ParameterAddress.micPreampColor.rawValue, min: 0, max: 1, unit: .generic, unitName: nil, flags: [.flag_IsReadable, .flag_IsWritable, .flag_CanRamp], valueStrings: nil, dependentParameters: nil)
        let pLegato = AUParameterTree.createParameter(withIdentifier: "legatoMode", name: "Legato Mode", address: ParameterAddress.legatoMode.rawValue, min: 0, max: 1, unit: .boolean, unitName: nil, flags: [.flag_IsReadable, .flag_IsWritable], valueStrings: nil, dependentParameters: nil)
        let pZahfa = AUParameterTree.createParameter(withIdentifier: "zahfaGlideMs", name: "Zahfa Glide", address: ParameterAddress.zahfaGlideMs.rawValue, min: 0, max: 400, unit: .milliseconds, unitName: "ms", flags: [.flag_IsReadable, .flag_IsWritable, .flag_CanRamp], valueStrings: nil, dependentParameters: nil)
        let pRashRate = AUParameterTree.createParameter(withIdentifier: "rashTremoloRateHz", name: "Rash Tremolo Rate", address: ParameterAddress.rashTremoloRateHz.rawValue, min: 4, max: 22, unit: .hertz, unitName: "Hz", flags: [.flag_IsReadable, .flag_IsWritable, .flag_CanRamp], valueStrings: nil, dependentParameters: nil)
        let pRashDepth = AUParameterTree.createParameter(withIdentifier: "rashTremoloDepth", name: "Rash Tremolo Depth", address: ParameterAddress.rashTremoloDepth.rawValue, min: 0, max: 1, unit: .generic, unitName: nil, flags: [.flag_IsReadable, .flag_IsWritable, .flag_CanRamp], valueStrings: nil, dependentParameters: nil)
        let pTrueStereoIR = AUParameterTree.createParameter(withIdentifier: "trueStereoIRPreset", name: "True Stereo 4ch IR", address: ParameterAddress.trueStereoIRPreset.rawValue, min: 0, max: Float(Self.trueStereoIRLabels.count - 1), unit: .indexed, unitName: nil, flags: [.flag_IsReadable, .flag_IsWritable], valueStrings: Self.trueStereoIRLabels, dependentParameters: nil)

        pRisha.value = 0.42
        pRoom.value = 0.24
        pIR.value = 0.58
        pSymp.value = 0.32
        pVibRate.value = 5.2
        pVibDepth.value = 0.0
        pPort.value = 0.0
        pCompThr.value = -8.0
        pCompRat.value = 2.4
        pPick.value = 0.32
        pPlate.value = 0.38
        pMaqam.value = 0
        pRoot.value = 0
        pTemp.value = 0
        pA4.value = 440.0
        pDroneOn.value = 0
        pDroneVol.value = 0.28
        pSustain.value = 0
        pFxDelay.value = 0.0
        pFxChorus.value = 0.0
        pFxSat.value = 0.0
        pFxShimmer.value = 0.0
        pIrPreset.value = 0
        pStereoW.value = 1.0
        pDroneTimbre.value = 0
        pIqaSync.value = 0
        pIqaPattern.value = 0
        pMicPos.value = 0.35
        pEqLow.value = 0.0
        pEqMid.value = 0.0
        pEqHigh.value = 0.0
        pDelayTime.value = 340.0
        pDelayFb.value = 0.38
        pFreezeOn.value = 0.0
        pFreezeMix.value = 0.45
        pSvfMode.value = 0
        pSvfCutoff.value = 12000.0
        pSvfRes.value = 0.85
        pPhaser.value = 0.0
        pTremDepth.value = 0.0
        pTremRate.value = 4.2
        pSpring.value = 0.0
        pHarmMix.value = 0.0
        pHarmV1.value = 350.0
        pHarmV2.value = 700.0
        pGranMix.value = 0.0
        pGranMs.value = 85.0
        pGranPitch.value = 1200.0
        pTapeMix.value = 0.0
        pTapeMs.value = 375.0
        pTapeFb.value = 0.42
        pMsWidth.value = 1.0
        pStageAz.value = 0.0
        pStageDist.value = 0.25
        pMicroReal.value = 0.30
        pPreampProf.value = 0
        pPreampDrive.value = 0.20
        pPreampColor.value = 0.50
        pLegato.value = 0
        pZahfa.value = 45.0
        pRashRate.value = 11.5
        pRashDepth.value = 0.0
        pTrueStereoIR.value = 0

        _parameterTree = AUParameterTree.createTree(withChildren: [
            pTimbre, pRisha, pRoom, pIR, pSymp, pVibRate, pVibDepth, pPort, pCompThr, pCompRat, pPick, pPlate,
            pMaqam, pRoot, pTemp, pA4, pDroneOn, pDroneVol,
            pSustain, pFxDelay, pFxChorus, pFxSat, pFxShimmer,
            pIrPreset, pStereoW, pDroneTimbre, pIqaSync, pIqaPattern,
            pMicPos, pEqLow, pEqMid, pEqHigh, pDelayTime, pDelayFb,
            pFreezeOn, pFreezeMix,
            pSvfMode, pSvfCutoff, pSvfRes, pPhaser, pTremDepth, pTremRate, pSpring,
            pHarmMix, pHarmV1, pHarmV2, pGranMix, pGranMs, pGranPitch,
            pTapeMix, pTapeMs, pTapeFb, pMsWidth, pStageAz, pStageDist,
            pMicroReal, pPreampProf, pPreampDrive, pPreampColor,
            pLegato, pZahfa, pRashRate, pRashDepth, pTrueStereoIR
        ])

        _parameterTree?.implementorValueObserver = { [weak self] param, value in
            guard let self else { return }
            switch ParameterAddress(rawValue: param.address) {
            case .timbreId, .rishaPosition, .roomAmbience, .irMix:
                if let k = self.kernel {
                    sayr_dsp_set_acoustic_model(
                        k,
                        Int32(pTimbre.value),
                        Double(pRisha.value),
                        Double(pRoom.value),
                        Double(pIR.value)
                    )
                }
            case .sympathetic:
                if let k = self.kernel { sayr_dsp_set_sympathetic(k, Double(value)) }
            case .vibratoRateHz, .vibratoDepthCents:
                if let k = self.kernel { sayr_dsp_set_vibrato(k, Double(pVibRate.value), Double(pVibDepth.value)) }
            case .portamentoMs:
                if let k = self.kernel { sayr_dsp_set_portamento(k, Double(value)) }
            case .compThresholdDb, .compRatio:
                if let k = self.kernel { sayr_dsp_set_compressor(k, Double(pCompThr.value), Double(pCompRat.value), 0.0) }
            case .hybridPickAttack, .hybridBodyResonance:
                if let k = self.kernel { sayr_dsp_set_hybrid_body(k, Double(pPick.value), Double(pPlate.value)) }
            case .maqamIndex:
                self.cachedMaqamIndex = max(0, min(Self.maqamIntervals24.count - 1, Int(round(value))))
                self.syncSympatheticScaleToKernel()
            case .rootPitchClass:
                self.cachedRootPitchClass = max(0, min(11, Int(round(value))))
                self.syncDroneToKernel()
                self.syncSympatheticScaleToKernel()
            case .temperamentId:
                self.cachedTemperamentId = max(0, min(3, Int(round(value))))
            case .a4Hz:
                self.cachedA4Hz = max(415.0, min(466.0, Double(value)))
                self.syncDroneToKernel()
                self.syncSympatheticScaleToKernel()
            case .droneEnabled:
                self.cachedDroneEnabled = value >= 0.5
                self.syncDroneToKernel()
            case .droneVolume:
                self.cachedDroneVolume = max(0.0, min(1.0, Double(value)))
                self.syncDroneToKernel()
            case .sustainPedal:
                if let k = self.kernel { sayr_dsp_set_sustain(k, value >= 0.5 ? 1 : 0) }
            case .fxDelayMix, .fxChorusMix, .fxSaturationDrive, .fxShimmerMix, .fxDelayTimeMs, .fxDelayFeedback:
                if let k = self.kernel {
                    sayr_dsp_set_fx_rack(
                        k,
                        Double(pFxDelay.value),
                        Double(pDelayTime.value),
                        Double(pDelayFb.value),
                        Double(pFxChorus.value),
                        Double(pFxSat.value),
                        Double(pFxShimmer.value)
                    )
                }
            case .irPresetId:
                if let k = self.kernel { _ = sayr_dsp_load_ir_preset(k, Int32(round(value))) }
            case .stereoWidth, .stereoMicPosition:
                if let k = self.kernel { sayr_dsp_set_stereo_stage(k, Double(pMicPos.value), Double(pStereoW.value)) }
            case .eqLowDb, .eqMidDb, .eqHighDb:
                if let k = self.kernel { sayr_dsp_set_master_eq(k, Double(pEqLow.value), Double(pEqMid.value), Double(pEqHigh.value)) }
            case .droneTimbre:
                if let k = self.kernel { sayr_dsp_set_drone_timbre(k, Int32(round(value))) }
            case .iqaSyncEnabled:
                self.cachedIqaSyncEnabled = value >= 0.5
                if !self.cachedIqaSyncEnabled { self.lastHostStepIdx = -1 }
            case .iqaPatternIndex:
                self.cachedIqaPatternIndex = max(0, min(Self.iqaSyncPatterns.count - 1, Int(round(value))))
            case .spectralFreezeEnabled, .spectralFreezeMix:
                if let k = self.kernel {
                    sayr_dsp_set_spectral_freeze(k, pFreezeOn.value >= 0.5 ? 1 : 0, Double(pFreezeMix.value))
                }
            case .svfMode, .svfCutoffHz, .svfResonance, .phaserMix, .tremoloDepth, .tremoloRateHz, .springMix:
                if let k = self.kernel {
                    sayr_dsp_set_fx_rack_v2(
                        k,
                        Int32(round(pSvfMode.value)),
                        Double(pSvfCutoff.value),
                        Double(pSvfRes.value),
                        Double(pPhaser.value),
                        Double(pTremDepth.value),
                        Double(pTremRate.value),
                        Double(pSpring.value)
                    )
                }
            case .harmonizerMix, .harmonizerVoice1Cents, .harmonizerVoice2Cents:
                if let k = self.kernel {
                    sayr_dsp_set_harmonizer(k, Double(pHarmMix.value), Double(pHarmV1.value), Double(pHarmV2.value))
                }
            case .granularMix, .granularGrainMs, .granularPitchCents:
                if let k = self.kernel {
                    sayr_dsp_set_granular(k, Double(pGranMix.value), Double(pGranMs.value), Double(pGranPitch.value), 0.35)
                }
            case .tapeEchoMix, .tapeEchoTimeMs, .tapeEchoFeedback:
                if let k = self.kernel {
                    sayr_dsp_set_tape_echo(k, Double(pTapeMix.value), Double(pTapeMs.value), Double(pTapeFb.value), 0.25)
                }
            case .midSideWidth:
                if let k = self.kernel {
                    sayr_dsp_set_mid_side(k, Double(pMsWidth.value), 120.0)
                }
            case .stageAzimuth, .stageDistance:
                if let k = self.kernel {
                    sayr_dsp_set_stage_2d(k, Double(pStageAz.value), Double(pStageDist.value))
                }
            case .microRealismAmount:
                if let k = self.kernel {
                    sayr_dsp_set_micro_realism(k, Double(pMicroReal.value), 0.45, 0.35, 0.30)
                }
            case .micPreampProfile, .micPreampDrive, .micPreampColor:
                if let k = self.kernel {
                    sayr_dsp_set_mic_preamp(k, Int32(round(pPreampProf.value)), Double(pPreampDrive.value), Double(pPreampColor.value))
                }
            case .legatoMode, .zahfaGlideMs, .rashTremoloRateHz, .rashTremoloDepth:
                self.cachedLegatoMode = pLegato.value >= 0.5
                if let k = self.kernel {
                    sayr_dsp_set_expressive_articulation(
                        k,
                        self.cachedLegatoMode ? 1 : 0,
                        Double(pZahfa.value),
                        Double(pRashRate.value),
                        Double(pRashDepth.value)
                    )
                }
            case .trueStereoIRPreset:
                let idx = Int(round(value))
                if idx >= 1 {
                    self.loadTrueStereoIRPresetToKernel(idx)
                } else if let k = self.kernel {
                    _ = sayr_dsp_load_ir_preset(k, Int32(round(pIrPreset.value)))
                }
            case .none:
                break
            }
        }
    }

    private func syncDroneToKernel() {
        guard let k = kernel else { return }
        let rootMidi = 48 + cachedRootPitchClass // C3..B3
        let rootHz = cachedA4Hz * pow(2.0, (Double(rootMidi) - 69.0) / 12.0)
        sayr_dsp_set_drone(k, cachedDroneEnabled ? 1 : 0, rootHz, cachedDroneVolume)
    }

    private func syncSympatheticScaleToKernel() {
        guard let k = kernel else { return }
        let rootMidi = 48 + cachedRootPitchClass
        let intervals: [Double]
        if cachedMaqamIndex > 0, cachedMaqamIndex < Self.maqamIntervals24.count {
            let sc = Self.maqamIntervals24[cachedMaqamIndex]
            let pickIdx = [0, min(2, sc.count - 1), min(4, sc.count - 1), min(6, sc.count - 1), sc.count - 1]
            intervals = pickIdx.map { sc[$0] }
        } else {
            intervals = [0, 8, 14, 20, 24]
        }
        let freqs = intervals.map { q -> Double in
            let effMidi = Double(rootMidi) + q * 0.5
            return cachedA4Hz * pow(2.0, (effMidi - 69.0) / 12.0)
        }
        freqs.withUnsafeBufferPointer { ptr in
            if let base = ptr.baseAddress {
                sayr_dsp_set_sympathetic_scale(k, base, Int32(ptr.count))
            }
        }
    }

    private func pushAllParametersToKernel() {
        guard let k = kernel else { return }
        func val(_ addr: ParameterAddress, fallback: Float = 0) -> Float {
            _parameterTree?.parameter(withAddress: addr.rawValue)?.value ?? fallback
        }
        sayr_dsp_set_acoustic_model(k, Int32(val(.timbreId)), Double(val(.rishaPosition, fallback: 0.42)), Double(val(.roomAmbience, fallback: 0.24)), Double(val(.irMix, fallback: 0.58)))
        sayr_dsp_set_sympathetic(k, Double(val(.sympathetic, fallback: 0.32)))
        sayr_dsp_set_vibrato(k, Double(val(.vibratoRateHz, fallback: 5.2)), Double(val(.vibratoDepthCents)))
        sayr_dsp_set_portamento(k, Double(val(.portamentoMs)))
        sayr_dsp_set_compressor(k, Double(val(.compThresholdDb, fallback: -8.0)), Double(val(.compRatio, fallback: 2.4)), 0.0)
        sayr_dsp_set_hybrid_body(k, Double(val(.hybridPickAttack, fallback: 0.32)), Double(val(.hybridBodyResonance, fallback: 0.38)))
        sayr_dsp_set_sustain(k, val(.sustainPedal) >= 0.5 ? 1 : 0)
        sayr_dsp_set_fx_rack(
            k,
            Double(val(.fxDelayMix)),
            Double(val(.fxDelayTimeMs, fallback: 340.0)),
            Double(val(.fxDelayFeedback, fallback: 0.38)),
            Double(val(.fxChorusMix)),
            Double(val(.fxSaturationDrive)),
            Double(val(.fxShimmerMix))
        )
        sayr_dsp_set_fx_rack_v2(
            k,
            Int32(round(val(.svfMode))),
            Double(val(.svfCutoffHz, fallback: 12000.0)),
            Double(val(.svfResonance, fallback: 0.85)),
            Double(val(.phaserMix)),
            Double(val(.tremoloDepth)),
            Double(val(.tremoloRateHz, fallback: 4.2)),
            Double(val(.springMix))
        )
        sayr_dsp_set_harmonizer(k, Double(val(.harmonizerMix)), Double(val(.harmonizerVoice1Cents, fallback: 350.0)), Double(val(.harmonizerVoice2Cents, fallback: 700.0)))
        sayr_dsp_set_granular(k, Double(val(.granularMix)), Double(val(.granularGrainMs, fallback: 85.0)), Double(val(.granularPitchCents, fallback: 1200.0)), 0.35)
        sayr_dsp_set_tape_echo(k, Double(val(.tapeEchoMix)), Double(val(.tapeEchoTimeMs, fallback: 375.0)), Double(val(.tapeEchoFeedback, fallback: 0.42)), 0.25)
        sayr_dsp_set_mid_side(k, Double(val(.midSideWidth, fallback: 1.0)), 120.0)
        sayr_dsp_set_stage_2d(k, Double(val(.stageAzimuth)), Double(val(.stageDistance, fallback: 0.25)))
        sayr_dsp_set_micro_realism(k, Double(val(.microRealismAmount, fallback: 0.30)), 0.45, 0.35, 0.30)
        sayr_dsp_set_mic_preamp(k, Int32(round(val(.micPreampProfile))), Double(val(.micPreampDrive, fallback: 0.20)), Double(val(.micPreampColor, fallback: 0.50)))
        cachedLegatoMode = val(.legatoMode) >= 0.5
        sayr_dsp_set_expressive_articulation(k, cachedLegatoMode ? 1 : 0, Double(val(.zahfaGlideMs, fallback: 45.0)), Double(val(.rashTremoloRateHz, fallback: 11.5)), Double(val(.rashTremoloDepth)))
        let tsPreset = Int(round(val(.trueStereoIRPreset)))
        if tsPreset >= 1 {
            loadTrueStereoIRPresetToKernel(tsPreset)
        } else {
            _ = sayr_dsp_load_ir_preset(k, Int32(round(val(.irPresetId))))
        }
        sayr_dsp_set_stereo_stage(k, Double(val(.stereoMicPosition, fallback: 0.35)), Double(val(.stereoWidth, fallback: 1.0)))
        sayr_dsp_set_master_eq(k, Double(val(.eqLowDb)), Double(val(.eqMidDb)), Double(val(.eqHighDb)))
        sayr_dsp_set_drone_timbre(k, Int32(round(val(.droneTimbre))))
        sayr_dsp_set_spectral_freeze(k, val(.spectralFreezeEnabled) >= 0.5 ? 1 : 0, Double(val(.spectralFreezeMix, fallback: 0.45)))
        syncDroneToKernel()
        syncSympatheticScaleToKernel()
    }

    public override var fullState: [String: Any]? {
        get {
            var state = super.fullState ?? [:]
            var paramsDict: [String: Double] = [:]
            if let all = _parameterTree?.allParameters {
                for p in all { paramsDict[p.identifier] = Double(p.value) }
            }
            state["sayrParameters"] = paramsDict
            if !customScalaCents.isEmpty {
                state["sayrCustomScalaCents"] = customScalaCents
            }
            if let name = activeScalaName {
                state["sayrActiveScalaName"] = name
            }
            return state
        }
        set {
            super.fullState = newValue
            if let paramsDict = newValue?["sayrParameters"] as? [String: Double], let all = _parameterTree?.allParameters {
                for p in all {
                    if let v = paramsDict[p.identifier], v.isFinite {
                        p.value = AUValue(v)
                    }
                }
            }
            if let cents = newValue?["sayrCustomScalaCents"] as? [Double], !cents.isEmpty {
                customScalaCents = cents
                activeScalaName = (newValue?["sayrActiveScalaName"] as? String) ?? "Scala (" + String(cents.count) + " graus)"
            } else {
                customScalaCents = []
                activeScalaName = nil
            }
            pushAllParametersToKernel()
        }
    }

    /// Exports current AUv3 state as a standard Apple XML .aupreset file for Logic Pro / Ableton / Reaper.
    public func exportAUPresetData(name: String) -> Data? {
        var dict: [String: Any] = fullState ?? [:]
        dict["name"] = name
        dict["manufacturer"] = Int(0x53617972) // 'Sayr'
        dict["subtype"] = Int(0x73323474)      // 's24t'
        dict["type"] = Int(0x61756D75)         // 'aumu'
        dict["version"] = 0
        return try? PropertyListSerialization.data(fromPropertyList: dict, format: .xml, options: 0)
    }

    /// Imports an Apple XML .aupreset file and restores all parameters + custom Scala tuning.
    @discardableResult
    public func importAUPresetData(_ data: Data) -> Bool {
        guard let raw = try? PropertyListSerialization.propertyList(from: data, options: [], format: nil) as? [String: Any] else {
            return false
        }
        fullState = raw
        return true
    }

    /// Maps an incoming MIDI note number to a microtonal frequency honoring custom Scala (.scl) tuning or active Maqam, Root, Temperament & A4.
    public func frequencyForMidiNote(_ midiNote: UInt8) -> Double {
        let noteDouble = Double(midiNote)
        // Live MTS-ESP / SharedVault snapshot from Sayr Studio takes precedence when Follow Studio Tuning is enabled
        if followStudioTuning && mtsEspFrequencies128.count == 128 && customScalaCents.isEmpty {
            return mtsEspFrequencies128[Int(midiNote)]
        }
        // Custom Scala (.scl) table takes precedence when loaded
        if !customScalaCents.isEmpty {
            let n = customScalaCents.count
            let periodCents = customScalaCents.last ?? 1200.0
            let refMidi = 60 + cachedRootPitchClass
            let delta = Int(midiNote) - refMidi
            let octaves = Int(floor(Double(delta) / Double(n)))
            let deg = ((delta % n) + n) % n
            let degreeCents = deg == 0 ? 0.0 : customScalaCents[deg - 1]
            let totalCents = Double(octaves) * periodCents + degreeCents
            let refHz = cachedA4Hz * pow(2.0, (Double(refMidi) - 69.0) / 12.0)
            return refHz * pow(2.0, totalCents / 1200.0)
        }
        guard cachedMaqamIndex > 0, cachedMaqamIndex < Self.maqamIntervals24.count else {
            return cachedA4Hz * pow(2.0, (noteDouble - 69.0) / 12.0)
        }
        let scaleQ = Self.maqamIntervals24[cachedMaqamIndex]
        let relSemi = ((Int(midiNote) - cachedRootPitchClass) % 12 + 12) % 12
        let octaveBaseMidi = Int(midiNote) - relSemi
        let targetQ = Double(relSemi) * 2.0
        var nearestQ = targetQ
        var minDist = 999.0
        for q in scaleQ {
            let d = abs(q - targetQ)
            if d < minDist {
                minDist = d
                nearestQ = q
            }
        }
        // Apply temperament micro-offset on neutral degrees (odd quarter-tones)
        var centsOffset = 0.0
        if Int(round(nearestQ)) % 2 != 0 {
            switch cachedTemperamentId {
            case 1: centsOffset = 14.0  // 53-TET Turkish Rast/Uşşak slight elevation (+14c)
            case 2: centsOffset = -12.0 // Just 3/4-tone slightly lower (-12c)
            case 3: centsOffset = 50.0  // 12-TET snaps to semitone
            default: centsOffset = 0.0  // Pure 24-TET Arabic
            }
        }
        let effectiveMidi = Double(octaveBaseMidi) + (nearestQ * 0.5) + (centsOffset / 100.0)
        return cachedA4Hz * pow(2.0, (effectiveMidi - 69.0) / 12.0)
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
        let sr = outputBus?.format.sampleRate ?? 48000.0
        if let existing = kernel {
            sayr_dsp_destroy(existing)
        }
        kernel = sayr_dsp_create(sr > 8000 ? sr : 48000.0)
        pushAllParametersToKernel()
        startMTSESPWatcher()
    }

    public override func deallocateRenderResources() {
        mtsEspWatcher?.stop()
        if let existing = kernel {
            sayr_dsp_destroy(existing)
            kernel = nil
        }
        super.deallocateRenderResources()
    }

    public override var internalRenderBlock: AUInternalRenderBlock {
        let musicalContext = self.musicalContextBlock
        return { [weak self] _, _, frameCount, _, outputData, realtimeEventListHead, _ in
            guard let self, let k = self.kernel else { return noErr }

            // Sync DAW host tempo & beat position via AUHostMusicalContextBlock + Host-Synced Iqa' Sequencer
            if let ctxBlock = musicalContext {
                var tempo: Double = 0.0
                var beatPos: Double = 0.0
                if ctxBlock(&tempo, nil, nil, &beatPos, nil, nil), tempo.isFinite, tempo >= 20.0, tempo <= 320.0 {
                    self.hostTempoBpm = tempo
                    self.hostBeatPosition = beatPos
                    self.hostSynced = true
                    if self.cachedIqaSyncEnabled, beatPos.isFinite, beatPos >= 0.0 {
                        let stepIdx = Int(floor(beatPos * 2.0))
                        if stepIdx != self.lastHostStepIdx {
                            self.lastHostStepIdx = stepIdx
                            let patIdx = max(0, min(Self.iqaSyncPatterns.count - 1, self.cachedIqaPatternIndex))
                            let pattern = Self.iqaSyncPatterns[patIdx]
                            if !pattern.isEmpty {
                                let beatKind = pattern[((stepIdx % pattern.count) + pattern.count) % pattern.count]
                                if beatKind >= 0 {
                                    sayr_dsp_enqueue_drum(k, beatKind, beatKind == 0 ? 0.90 : 0.78)
                                }
                            }
                        }
                    }
                }
            }

            // Handle incoming DAW parameter automation & MIDI/MPE events
            var eventPtr = realtimeEventListHead
            while let ev = eventPtr {
                let evType = ev.pointee.head.eventType
                if evType == .parameter || evType == .parameterRamp {
                    let pEv = ev.pointee.parameter
                    if let param = self._parameterTree?.parameter(withAddress: pEv.parameterAddress) {
                        param.setValue(pEv.value, originator: nil)
                    }
                } else if evType == .MIDI {
                    let midi = ev.pointee.MIDI
                    let status = midi.data.0 & 0xF0
                    let channel = Int(midi.data.0 & 0x0F)
                    let d1 = midi.data.1
                    let d2 = midi.data.2
                    if status == 0x90 && d2 > 0 {
                        let hz = self.frequencyForMidiNote(d1)
                        let vel = Double(d2) / 127.0
                        let useLegato = self.cachedLegatoMode && self.activeMidiNoteCount > 0
                        self.activeMidiNoteCount += 1
                        if useLegato {
                            sayr_dsp_enqueue_legato_note(k, hz, vel)
                        } else if channel >= 1 {
                            sayr_dsp_enqueue_mpe_note_on(k, Int32(channel), hz, vel)
                        } else {
                            sayr_dsp_enqueue_pluck(k, hz, vel)
                        }
                    } else if status == 0x80 || (status == 0x90 && d2 == 0) {
                        self.activeMidiNoteCount = max(0, self.activeMidiNoteCount - 1)
                        if channel >= 1 {
                            sayr_dsp_enqueue_mpe_note_off(k, Int32(channel))
                        } else {
                            let hz = self.frequencyForMidiNote(d1)
                            sayr_dsp_enqueue_note_off(k, hz)
                        }
                    } else if status == 0xB0 && d1 == 64 {
                        sayr_dsp_set_sustain(k, d2 >= 64 ? 1 : 0)
                    } else if status == 0xB0 && d1 == 74 {
                        let slide = Double(d2) / 127.0
                        self.mpeChannelSlide[channel] = slide
                        if channel >= 1 {
                            sayr_dsp_set_voice_expression(k, Int32(channel), self.mpeChannelPressure[channel], slide)
                        } else {
                            sayr_dsp_set_expression(k, self.mpeChannelPressure[0], slide)
                        }
                    } else if status == 0xD0 {
                        let pressure = Double(d1) / 127.0
                        self.mpeChannelPressure[channel] = pressure
                        if channel >= 1 {
                            sayr_dsp_set_voice_expression(k, Int32(channel), pressure, self.mpeChannelSlide[channel])
                        } else {
                            sayr_dsp_set_expression(k, pressure, self.mpeChannelSlide[0])
                        }
                    } else if status == 0xE0 {
                        let val14 = (Int(d2) << 7) | Int(d1)
                        let norm = (Double(val14) - 8192.0) / 8192.0
                        let cents = norm * self.cachedMpeRangeSemitones * 100.0
                        if channel >= 1 {
                            sayr_dsp_set_voice_pitch_bend(k, Int32(channel), cents)
                        } else {
                            sayr_dsp_set_pitch_bend(k, cents)
                        }
                    }
                }
                eventPtr = UnsafePointer(ev.pointee.head.next)
            }

            let abl = UnsafeMutableAudioBufferListPointer(outputData)
            let nFrames = Int32(frameCount)
            if abl.count >= 2,
               let outL = abl[0].mData?.assumingMemoryBound(to: Float.self),
               let outR = abl[1].mData?.assumingMemoryBound(to: Float.self) {
                sayr_dsp_render(k, outL, outR, nFrames)
            } else if abl.count == 1,
                      let outL = abl[0].mData?.assumingMemoryBound(to: Float.self) {
                sayr_dsp_render(k, outL, nil, nFrames)
            }
            return noErr
        }
    }
}
