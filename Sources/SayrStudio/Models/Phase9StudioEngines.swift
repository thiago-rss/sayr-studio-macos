import Foundation

// MARK: - Fase 9C: Micro-Realismo Acústico & Modelagem de Microfones/Pré-Amps

public struct SayrMicroRealismSettings: Codable, Hashable, Equatable, Sendable {
    public var amount: Double
    public var fretNoise: Double
    public var keyRelease: Double
    public var breathNoise: Double

    public init(
        amount: Double = 0.25,
        fretNoise: Double = 0.45,
        keyRelease: Double = 0.40,
        breathNoise: Double = 0.45
    ) {
        self.amount = amount
        self.fretNoise = fretNoise
        self.keyRelease = keyRelease
        self.breathNoise = breathNoise
    }
}

public enum SayrMicPreampProfile: Int, CaseIterable, Identifiable, Codable, Sendable {
    case flat = 0
    case condenserLdc = 1
    case warmRibbon = 2
    case piezoAcoustic = 3
    case tubePreamp = 4

    public var id: Int { rawValue }

    public var label: String {
        switch self {
        case .flat: return "Flat / Bypass"
        case .condenserLdc: return "Condenser LDC"
        case .warmRibbon: return "Warm Ribbon"
        case .piezoAcoustic: return "Piezo Acústico"
        case .tubePreamp: return "Tube Preamp"
        }
    }

    public var subtitle: String {
        switch self {
        case .flat: return "Resposta linear sem coloração"
        case .condenserLdc: return "Ar aberto (+4.8 kHz) e corpo sedoso"
        case .warmRibbon: return "Proximidade quente e agudos aveludados"
        case .piezoAcoustic: return "Ataque percussivo de ponte com corte sub"
        case .tubePreamp: return "Saturação assimétrica de 2ª harmônica"
        }
    }
}

public struct SayrMicPreampSettings: Codable, Hashable, Equatable, Sendable {
    public var profile: SayrMicPreampProfile
    public var drive: Double
    public var color: Double

    public init(
        profile: SayrMicPreampProfile = .flat,
        drive: Double = 0.0,
        color: Double = 0.5
    ) {
        self.profile = profile
        self.drive = drive
        self.color = color
    }
}

public struct SayrLiveMonitorSettings: Codable, Equatable, Sendable {
    public var enabled: Bool
    public var inputGain: Double
    public var wetMix: Double
    public var feedbackGuard: Bool

    public init(
        enabled: Bool = false,
        inputGain: Double = 0.65,
        wetMix: Double = 0.45,
        feedbackGuard: Bool = true
    ) {
        self.enabled = enabled
        self.inputGain = inputGain
        self.wetMix = wetMix
        self.feedbackGuard = feedbackGuard
    }
}

// MARK: - Fase 9D-1: Audio Looper Real Sincronizado ao Iqa'

public enum AudioIqaLooperTransportState: String, Codable, Sendable {
    case idle = "Pronto"
    case countIn = "Contagem"
    case recording = "Gravando"
    case playing = "Reproduzindo"
    case overdubbing = "Overdub"
}

/// Real-time safe lock-protected stereo/mono audio loop buffer synchronized to Iqa' cycles.
public final class AudioIqaLooperEngine: @unchecked Sendable {
    private let lock = NSLock()
    private var sampleRate: Double = 48000.0
    private var loopBuffer: [Float] = []
    private var maxLoopSamples: Int = 48000 * 8
    private var targetLoopSamples: Int = 48000 * 4
    private var writeCursor: Int = 0
    private var readCursor: Int = 0
    private var overdubCount: Int = 0
    private var state: AudioIqaLooperTransportState = .idle
    private var playbackGain: Float = 0.85
    private var dryMonitorGain: Float = 0.0

    public init(sampleRate: Double = 48000.0) {
        self.sampleRate = max(8000.0, sampleRate)
        self.maxLoopSamples = Int(self.sampleRate * 32.0)
        self.targetLoopSamples = Int(self.sampleRate * 4.0)
    }

    public func configureCycleSync(bpm: Double, beatsPerCycle: Int, cycles: Int, sampleRate: Double = 48000.0) {
        lock.lock()
        defer { lock.unlock() }
        self.sampleRate = max(8000.0, sampleRate)
        let clampedBpm = max(30.0, min(280.0, bpm))
        let clampedBeats = max(2, min(32, beatsPerCycle))
        let clampedCycles = max(1, min(8, cycles))
        let seconds = (60.0 / clampedBpm) * Double(clampedBeats) * Double(clampedCycles)
        self.targetLoopSamples = max(4800, min(maxLoopSamples, Int((seconds * self.sampleRate).rounded())))
    }

    public func startRecording() {
        lock.lock()
        defer { lock.unlock() }
        loopBuffer = Array(repeating: 0.0, count: targetLoopSamples)
        writeCursor = 0
        readCursor = 0
        overdubCount = 0
        state = .recording
    }

    public func startOverdub() {
        lock.lock()
        defer { lock.unlock() }
        guard !loopBuffer.isEmpty else {
            loopBuffer = Array(repeating: 0.0, count: targetLoopSamples)
            writeCursor = 0
            readCursor = 0
            overdubCount = 0
            state = .recording
            return
        }
        overdubCount += 1
        state = .overdubbing
    }

    public func togglePlay() {
        lock.lock()
        defer { lock.unlock() }
        guard !loopBuffer.isEmpty else {
            state = .idle
            return
        }
        if state == .playing {
            state = .idle
        } else {
            state = .playing
        }
    }

    public func stop() {
        lock.lock()
        defer { lock.unlock() }
        if state == .recording && writeCursor > 2400 {
            // Trim to actual recorded length if stopped early, or keep cycle length
            state = .idle
        } else {
            state = .idle
        }
    }

    public func clear() {
        lock.lock()
        defer { lock.unlock() }
        loopBuffer.removeAll(keepingCapacity: false)
        writeCursor = 0
        readCursor = 0
        overdubCount = 0
        state = .idle
    }

    public func setPlaybackGain(_ gain: Double) {
        lock.lock()
        playbackGain = Float(max(0.0, min(1.5, gain)))
        lock.unlock()
    }

    public func statusSnapshot() -> (state: AudioIqaLooperTransportState, progress: Double, durationSec: Double, overdubs: Int, hasAudio: Bool) {
        lock.lock()
        defer { lock.unlock() }
        let total = max(1, loopBuffer.isEmpty ? targetLoopSamples : loopBuffer.count)
        let cursor = (state == .recording) ? writeCursor : readCursor
        let prog = Double(cursor) / Double(total)
        let dur = Double(loopBuffer.count) / max(8000.0, sampleRate)
        return (state, min(1.0, max(0.0, prog)), dur, overdubCount, !loopBuffer.isEmpty)
    }

    /// Feeds incoming live microphone/line mono samples into the loop buffer when recording or overdubbing.
    public func ingestInputSamples(_ samples: [Float]) {
        guard !samples.isEmpty else { return }
        lock.lock()
        defer { lock.unlock() }
        guard state == .recording || state == .overdubbing, !loopBuffer.isEmpty else { return }
        let count = loopBuffer.count
        for s in samples {
            let clean = s.isFinite ? max(-1.0, min(1.0, s)) : 0.0
            if state == .recording {
                loopBuffer[writeCursor] = clean
                writeCursor += 1
                if writeCursor >= count {
                    writeCursor = 0
                    readCursor = 0
                    state = .playing
                    break
                }
            } else if state == .overdubbing {
                let mixed = loopBuffer[readCursor] * 0.92 + clean * 0.85
                loopBuffer[readCursor] = tanh(mixed)
                readCursor = (readCursor + 1) % count
            }
        }
    }

    /// Renders stereo playback frames into the output buffers (called on CoreAudio render callback with tryLock to stay 100% RT-safe).
    public func renderPlayback(outLeft: UnsafeMutablePointer<Float>, outRight: UnsafeMutablePointer<Float>?, frameCount: Int) {
        guard frameCount > 0 else { return }
        guard lock.try() else {
            for i in 0..<frameCount {
                outLeft[i] = 0
                outRight?[i] = 0
            }
            return
        }
        defer { lock.unlock() }
        guard (state == .playing || state == .overdubbing), !loopBuffer.isEmpty else {
            for i in 0..<frameCount {
                outLeft[i] = 0
                outRight?[i] = 0
            }
            return
        }
        let count = loopBuffer.count
        let gain = playbackGain
        for i in 0..<frameCount {
            let sample = loopBuffer[readCursor] * gain
            outLeft[i] = sample
            outRight?[i] = sample
            readCursor = (readCursor + 1) % count
        }
    }

    /// Downsampled 64-bar peak envelope for UI visualization.
    public func waveformBars(count bars: Int = 48) -> [Double] {
        lock.lock()
        defer { lock.unlock() }
        guard !loopBuffer.isEmpty, bars > 0 else { return Array(repeating: 0.0, count: max(1, bars)) }
        let step = max(1, loopBuffer.count / bars)
        var out: [Double] = []
        out.reserveCapacity(bars)
        for b in 0..<bars {
            let start = b * step
            let end = min(loopBuffer.count, start + step)
            var peak: Float = 0.0
            if start < end {
                for i in start..<end {
                    let a = abs(loopBuffer[i])
                    if a > peak { peak = a }
                }
            }
            out.append(Double(min(1.0, peak)))
        }
        return out
    }

    /// Encodes the current loop as 24-bit PCM stereo WAV data for DAW / stem export.
    public func exportWav24Data() -> Data? {
        lock.lock()
        let samples = loopBuffer
        let sr = Int(sampleRate.rounded())
        lock.unlock()
        guard !samples.isEmpty else { return nil }
        let numChannels = 2
        let bytesPerSample = 3
        let dataSize = samples.count * numChannels * bytesPerSample
        var data = Data()
        data.reserveCapacity(44 + dataSize)

        func appendASCII(_ s: String) { data.append(contentsOf: s.utf8) }
        func appendLE32(_ v: UInt32) {
            var le = v.littleEndian
            withUnsafeBytes(of: &le) { data.append(contentsOf: $0) }
        }
        func appendLE16(_ v: UInt16) {
            var le = v.littleEndian
            withUnsafeBytes(of: &le) { data.append(contentsOf: $0) }
        }

        appendASCII("RIFF")
        appendLE32(UInt32(36 + dataSize))
        appendASCII("WAVE")
        appendASCII("fmt ")
        appendLE32(16)
        appendLE16(1) // PCM
        appendLE16(UInt16(numChannels))
        appendLE32(UInt32(sr))
        appendLE32(UInt32(sr * numChannels * bytesPerSample))
        appendLE16(UInt16(numChannels * bytesPerSample))
        appendLE16(24)
        appendASCII("data")
        appendLE32(UInt32(dataSize))

        for s in samples {
            let clamped = max(-1.0, min(1.0, Double(s)))
            let intVal = Int32((clamped * 8_388_607.0).rounded())
            let b0 = UInt8(intVal & 0xFF)
            let b1 = UInt8((intVal >> 8) & 0xFF)
            let b2 = UInt8((intVal >> 16) & 0xFF)
            // Left + Right
            data.append(b0); data.append(b1); data.append(b2)
            data.append(b0); data.append(b1); data.append(b2)
        }
        return data
    }
}

// MARK: - Fase 9D-2: MIDI Learn Universal

public enum MidiLearnTarget: String, CaseIterable, Identifiable, Codable, Sendable {
    case droneToggle = "Drone On/Off"
    case iqaPlayToggle = "Iqa' Play/Stop"
    case morphAlpha = "Morph A/B Alpha"
    case retroactiveCapture = "Captura Retroativa 60s"
    case harmonizerMix = "Harmonizer 24-TET Mix"
    case tapeEchoMix = "Tape Echo Mix"
    case stageLock = "Trava de Palco"
    case liveMicMonitor = "Monitor Ao Vivo FX"
    case microRealism = "Micro-Realismo Acústico"
    case looperRecord = "Audio Looper Rec/Play"

    public var id: String { rawValue }

    public var isToggle: Bool {
        switch self {
        case .droneToggle, .iqaPlayToggle, .retroactiveCapture, .stageLock, .liveMicMonitor, .looperRecord:
            return true
        case .morphAlpha, .harmonizerMix, .tapeEchoMix, .microRealism:
            return false
        }
    }
}

public struct MidiLearnMapping: Identifiable, Codable, Equatable, Sendable {
    public var id: String { "\(target.rawValue):\(cc)" }
    public let cc: Int
    public let channel: Int?
    public let target: MidiLearnTarget

    public init(cc: Int, channel: Int? = nil, target: MidiLearnTarget) {
        self.cc = max(0, min(127, cc))
        self.channel = channel
        self.target = target
    }
}

public final class MidiLearnMappingStore {
    private static let defaultsKey = "sayr.studio.midiLearnMappings.v1"

    public private(set) var mappings: [MidiLearnMapping] = []
    public private(set) var armedTarget: MidiLearnTarget?

    public init() {
        load()
    }

    public func armLearn(for target: MidiLearnTarget?) {
        armedTarget = target
    }

    /// Processes an incoming MIDI CC (0..127). If armed, binds the CC to the armed target and persists.
    /// Otherwise returns all matched `(target, normalized 0..1)` actions.
    public func handleIncomingCC(cc: Int, value: Int, channel: Int) -> [(target: MidiLearnTarget, normalized: Double, learned: Bool)] {
        let clampedCC = max(0, min(127, cc))
        let norm = max(0.0, min(1.0, Double(value) / 127.0))

        if let target = armedTarget {
            mappings.removeAll { $0.target == target || $0.cc == clampedCC }
            mappings.append(MidiLearnMapping(cc: clampedCC, channel: nil, target: target))
            armedTarget = nil
            save()
            return [(target, norm, true)]
        }

        let matched = mappings.filter { $0.cc == clampedCC && ($0.channel == nil || $0.channel == channel) }
        return matched.map { ($0.target, norm, false) }
    }

    public func bind(cc: Int, target: MidiLearnTarget) {
        let clampedCC = max(0, min(127, cc))
        mappings.removeAll { $0.target == target || $0.cc == clampedCC }
        mappings.append(MidiLearnMapping(cc: clampedCC, channel: nil, target: target))
        save()
    }

    public func remove(target: MidiLearnTarget) {
        mappings.removeAll { $0.target == target }
        save()
    }

    public func clearAll() {
        mappings.removeAll()
        armedTarget = nil
        save()
    }

    private func save() {
        if let data = try? JSONEncoder().encode(mappings) {
            UserDefaults.standard.set(data, forKey: Self.defaultsKey)
        }
    }

    private func load() {
        guard let data = UserDefaults.standard.data(forKey: Self.defaultsKey),
              let decoded = try? JSONDecoder().decode([MidiLearnMapping].self, from: data) else {
            // Sensible default studio bindings (can be overridden by MIDI Learn)
            mappings = [
                MidiLearnMapping(cc: 20, target: .morphAlpha),
                MidiLearnMapping(cc: 21, target: .harmonizerMix),
                MidiLearnMapping(cc: 22, target: .tapeEchoMix),
                MidiLearnMapping(cc: 23, target: .microRealism)
            ]
            return
        }
        mappings = decoded
    }
}

// MARK: - Fase 9D-3: Partitura & Tablatura Microtonal 24-TET ao Vivo

public enum MicrotonalAccidental24: String, Codable, Sendable {
    case natural = ""
    case halfSharp = "‡"    // Sori / +50 cents
    case sharp = "#"
    case halfFlat = "d"     // Koron / -50 cents (Arabic half-flat)
    case flat = "b"
}

public struct MicrotonalScoreNote: Identifiable, Equatable, Sendable {
    public let id: Int
    public let quarterTone: Int
    public let noteName: String
    public let accidental: MicrotonalAccidental24
    /// Diatonic staff step relative to C4 (0 = C4, 1 = D4, 2 = E4, 4 = G4, etc.)
    public let staffStep: Int
    public let stringIndex: Int
    public let fretPositionLabel: String
    public let durationBeats: Double

    public init(
        id: Int,
        quarterTone: Int,
        noteName: String,
        accidental: MicrotonalAccidental24,
        staffStep: Int,
        stringIndex: Int,
        fretPositionLabel: String,
        durationBeats: Double = 1.0
    ) {
        self.id = id
        self.quarterTone = quarterTone
        self.noteName = noteName
        self.accidental = accidental
        self.staffStep = staffStep
        self.stringIndex = stringIndex
        self.fretPositionLabel = fretPositionLabel
        self.durationBeats = durationBeats
    }
}

public enum MicrotonalScoreEngine {
    /// Standard Arabic Oud tuning in 24-TET quarter-tones (C4 = 120):
    /// String 1 (top, C4 = 120), G3 = 110, D3 = 100, A2 = 90, F2 = 82, C2 = 72
    public static let defaultOudTuning24: [Int] = [120, 110, 100, 90, 82, 72]

    /// Maps a 24-TET quarter-tone index (where C4 = 120) to diatonic staff step, accidental, and best Oud/Fret string+position.
    public static func buildNotes(
        quarterTones: [Double],
        stringRoots24: [Int] = defaultOudTuning24,
        durations: [Double] = []
    ) -> [MicrotonalScoreNote] {
        // 24 steps per octave: (letter, accidental, diatonicOffset 0..6)
        let table: [(String, MicrotonalAccidental24, Int)] = [
            ("C", .natural, 0),    // 0
            ("C", .halfSharp, 0),  // 1
            ("C", .sharp, 0),      // 2
            ("D", .halfFlat, 1),   // 3
            ("D", .natural, 1),    // 4
            ("D", .halfSharp, 1),  // 5
            ("E", .flat, 2),       // 6
            ("E", .halfFlat, 2),   // 7  (Sikah / E half-flat)
            ("E", .natural, 2),    // 8
            ("E", .halfSharp, 2),  // 9
            ("F", .natural, 3),    // 10
            ("F", .halfSharp, 3),  // 11
            ("F", .sharp, 3),      // 12
            ("G", .halfFlat, 4),   // 13
            ("G", .natural, 4),    // 14
            ("G", .halfSharp, 4),  // 15
            ("A", .flat, 5),       // 16
            ("A", .halfFlat, 5),   // 17
            ("A", .natural, 5),    // 18
            ("A", .halfSharp, 5),  // 19
            ("B", .flat, 6),       // 20
            ("B", .halfFlat, 6),   // 21 (B half-flat)
            ("B", .natural, 6),    // 22
            ("B", .halfSharp, 6)   // 23
        ]

        var result: [MicrotonalScoreNote] = []
        result.reserveCapacity(quarterTones.count)

        for (idx, qRaw) in quarterTones.enumerated() {
            let q = Int(qRaw.rounded())
            let relFromC4 = q - 120
            let octaveShift = Int(floor(Double(relFromC4) / 24.0))
            let deg24 = ((relFromC4 % 24) + 24) % 24
            let entry = table[deg24]
            let octaveNum = 4 + octaveShift
            let staffStep = octaveShift * 7 + entry.2
            let label = "\(entry.0)\(entry.1.rawValue)\(octaveNum)"

            // Choose best string (smallest non-negative quarter-tone distance)
            var bestString = 0
            var bestDelta = 999
            for (sIdx, openQ) in stringRoots24.enumerated() {
                let d = q - openQ
                if d >= 0 && d < bestDelta {
                    bestDelta = d
                    bestString = sIdx
                }
            }
            if bestDelta == 999 {
                bestString = max(0, stringRoots24.count - 1)
                bestDelta = max(0, q - (stringRoots24.last ?? 72))
            }
            let semitones = Double(bestDelta) * 0.5
            let fretStr: String
            if bestDelta % 2 == 0 {
                fretStr = "\(bestDelta / 2)"
            } else {
                fretStr = String(format: "%.1f", semitones)
            }
            let dur = idx < durations.count ? durations[idx] : 1.0
            result.append(MicrotonalScoreNote(
                id: idx,
                quarterTone: q,
                noteName: label,
                accidental: entry.1,
                staffStep: staffStep,
                stringIndex: bestString,
                fretPositionLabel: fretStr,
                durationBeats: dur
            ))
        }
        return result
    }
}

// MARK: - Fase 9D-4: Preset Vault Unificado (.sayrpreset)

public struct SayrUnifiedPreset: Identifiable, Codable, Equatable, Sendable {
    public let id: String
    public var name: String
    public var category: String
    public var tags: [String]
    public var timbreRawValue: String
    public var maqamId: String
    public var rootPitchClass: Int
    public var tuningSchoolRaw: String
    public var fxRack: SayrFXRackSettings
    public var fxPhase8: SayrFXPhase8Settings
    public var microRealism: SayrMicroRealismSettings
    public var micPreamp: SayrMicPreampSettings
    public var createdAt: Date

    public init(
        id: String = UUID().uuidString,
        name: String,
        category: String = "Estúdio",
        tags: [String] = [],
        timbreRawValue: String = "Oud (Árabe)",
        maqamId: String = "rast",
        rootPitchClass: Int = 0,
        tuningSchoolRaw: String = "24-TET Árabe",
        fxRack: SayrFXRackSettings = SayrFXRackSettings(),
        fxPhase8: SayrFXPhase8Settings = SayrFXPhase8Settings(),
        microRealism: SayrMicroRealismSettings = SayrMicroRealismSettings(),
        micPreamp: SayrMicPreampSettings = SayrMicPreampSettings(),
        createdAt: Date = Date()
    ) {
        self.id = id
        self.name = name
        self.category = category
        self.tags = tags
        self.timbreRawValue = timbreRawValue
        self.maqamId = maqamId
        self.rootPitchClass = rootPitchClass
        self.tuningSchoolRaw = tuningSchoolRaw
        self.fxRack = fxRack
        self.fxPhase8 = fxPhase8
        self.microRealism = microRealism
        self.micPreamp = micPreamp
        self.createdAt = createdAt
    }
}

public final class SayrPresetVaultStore {
    public private(set) var presets: [SayrUnifiedPreset] = []
    private let storageURL: URL

    public init(customURL: URL? = nil) {
        if let customURL {
            self.storageURL = customURL
        } else {
            let appSupport = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
                ?? FileManager.default.temporaryDirectory
            let dir = appSupport.appendingPathComponent("SayrStudio", isDirectory: true)
            try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
            self.storageURL = dir.appendingPathComponent("PresetVault.json")
        }
        load()
    }

    public static func factoryPresets() -> [SayrUnifiedPreset] {
        var cairoFx8 = SayrFXPhase8Settings()
        cairoFx8.harmonizerMix = 0.28
        cairoFx8.harmonizerVoice1Cents = 350.0
        cairoFx8.harmonizerVoice2Cents = 700.0
        cairoFx8.tapeEchoMix = 0.22
        cairoFx8.tapeEchoTimeMs = 360.0

        var sufiFx8 = SayrFXPhase8Settings()
        sufiFx8.granularMix = 0.36
        sufiFx8.granularGrainMs = 175.0
        sufiFx8.granularPitchCents = 700.0
        sufiFx8.tapeEchoMix = 0.30

        var fusionFx8 = SayrFXPhase8Settings()
        fusionFx8.tapeEchoMix = 0.28
        fusionFx8.tapeEchoWowFlutter = 0.42
        fusionFx8.midSideWidth = 1.25

        return [
            SayrUnifiedPreset(
                id: "factory-oud-damasco",
                name: "Oud Damasco · Estúdio LDC",
                category: "Tradicional",
                tags: ["Oud", "Rast", "Acústico", "LDC"],
                timbreRawValue: "Oud (Árabe)",
                maqamId: "rast",
                rootPitchClass: 0,
                microRealism: SayrMicroRealismSettings(amount: 0.38, fretNoise: 0.55, keyRelease: 0.2, breathNoise: 0.1),
                micPreamp: SayrMicPreampSettings(profile: .condenserLdc, drive: 0.12, color: 0.55)
            ),
            SayrUnifiedPreset(
                id: "factory-takht-cairo",
                name: "Takht Cairo · Harmonizer 24-TET",
                category: "Modal Pro",
                tags: ["Oud", "Bayati", "Harmonizer", "Tape"],
                timbreRawValue: "Oud (Árabe)",
                maqamId: "bayati",
                rootPitchClass: 2,
                fxPhase8: cairoFx8,
                microRealism: SayrMicroRealismSettings(amount: 0.30, fretNoise: 0.48, keyRelease: 0.2, breathNoise: 0.1),
                micPreamp: SayrMicPreampSettings(profile: .warmRibbon, drive: 0.18, color: 0.65)
            ),
            SayrUnifiedPreset(
                id: "factory-ney-sufi",
                name: "Ney Sufi · Nuvem Granular",
                category: "Ambiental",
                tags: ["Ney", "Saba", "Granular", "Contemplativo"],
                timbreRawValue: "Ney (Árabe)",
                maqamId: "saba",
                rootPitchClass: 2,
                fxPhase8: sufiFx8,
                microRealism: SayrMicroRealismSettings(amount: 0.48, fretNoise: 0.1, keyRelease: 0.1, breathNoise: 0.72),
                micPreamp: SayrMicPreampSettings(profile: .warmRibbon, drive: 0.10, color: 0.70)
            ),
            SayrUnifiedPreset(
                id: "factory-qanun-istambul",
                name: "Qanun Istambul · Ribbon Quente",
                category: "Tradicional",
                tags: ["Qanun", "Hijaz", "53-TET", "Ribbon"],
                timbreRawValue: "Qanun (Turco)",
                maqamId: "hijaz",
                rootPitchClass: 2,
                tuningSchoolRaw: "53-TET Turco",
                microRealism: SayrMicroRealismSettings(amount: 0.32, fretNoise: 0.40, keyRelease: 0.35, breathNoise: 0.1),
                micPreamp: SayrMicPreampSettings(profile: .warmRibbon, drive: 0.15, color: 0.60)
            ),
            SayrUnifiedPreset(
                id: "factory-bass-tube",
                name: "BassLab Fretless · Tube Preamp",
                category: "Fusão",
                tags: ["Baixo", "Nahawand", "Tube", "Fretless"],
                timbreRawValue: "Fretless Bass",
                maqamId: "nahawand",
                rootPitchClass: 0,
                microRealism: SayrMicroRealismSettings(amount: 0.42, fretNoise: 0.65, keyRelease: 0.1, breathNoise: 0.1),
                micPreamp: SayrMicPreampSettings(profile: .tubePreamp, drive: 0.38, color: 0.68)
            ),
            SayrUnifiedPreset(
                id: "factory-oud-piezo-echo",
                name: "Oud Elétrico · Piezo + Tape Echo",
                category: "Palco",
                tags: ["Oud", "Kurd", "Piezo", "Tape Echo"],
                timbreRawValue: "Oud (Árabe)",
                maqamId: "kurd",
                rootPitchClass: 2,
                fxPhase8: fusionFx8,
                microRealism: SayrMicroRealismSettings(amount: 0.22, fretNoise: 0.35, keyRelease: 0.1, breathNoise: 0.1),
                micPreamp: SayrMicPreampSettings(profile: .piezoAcoustic, drive: 0.26, color: 0.58)
            )
        ]
    }

    public func filtered(query: String, tag: String? = nil) -> [SayrUnifiedPreset] {
        let q = query.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        return presets.filter { p in
            let tagOK = (tag == nil || tag == "Todos") || p.tags.contains(where: { $0.caseInsensitiveCompare(tag!) == .orderedSame }) || p.category.caseInsensitiveCompare(tag!) == .orderedSame
            guard tagOK else { return false }
            if q.isEmpty { return true }
            return p.name.lowercased().contains(q)
                || p.category.lowercased().contains(q)
                || p.timbreRawValue.lowercased().contains(q)
                || p.maqamId.lowercased().contains(q)
                || p.tags.contains(where: { $0.lowercased().contains(q) })
        }
    }

    public func allTags() -> [String] {
        var set = Set<String>()
        for p in presets {
            set.insert(p.category)
            for t in p.tags { set.insert(t) }
        }
        return ["Todos"] + set.sorted()
    }

    public func savePreset(_ preset: SayrUnifiedPreset) {
        presets.removeAll { $0.id == preset.id }
        presets.insert(preset, at: 0)
        persist()
    }

    public func deletePreset(id: String) {
        presets.removeAll { $0.id == id }
        persist()
    }

    public func exportPresetJSON(_ preset: SayrUnifiedPreset) -> Data? {
        let enc = JSONEncoder()
        enc.outputFormatting = [.prettyPrinted, .sortedKeys]
        enc.dateEncodingStrategy = .iso8601
        return try? enc.encode(preset)
    }

    @discardableResult
    public func importPresetJSON(_ data: Data) -> SayrUnifiedPreset? {
        let dec = JSONDecoder()
        dec.dateDecodingStrategy = .iso8601
        guard let preset = try? dec.decode(SayrUnifiedPreset.self, from: data) else { return nil }
        savePreset(preset)
        return preset
    }

    private func persist() {
        let enc = JSONEncoder()
        enc.outputFormatting = [.prettyPrinted, .sortedKeys]
        enc.dateEncodingStrategy = .iso8601
        if let data = try? enc.encode(presets) {
            try? data.write(to: storageURL, options: .atomic)
        }
    }

    private func load() {
        let dec = JSONDecoder()
        dec.dateDecodingStrategy = .iso8601
        if let data = try? Data(contentsOf: storageURL),
           let decoded = try? dec.decode([SayrUnifiedPreset].self, from: data),
           !decoded.isEmpty {
            presets = decoded
        } else {
            presets = Self.factoryPresets()
            persist()
        }
    }
}
