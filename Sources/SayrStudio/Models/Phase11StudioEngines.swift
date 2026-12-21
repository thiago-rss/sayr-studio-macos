import Foundation

// MARK: - Phase 11A: Expressive Articulation & True Stereo 4ch IR Settings

public struct SayrExpressiveArticulationSettings: Codable, Equatable, Sendable {
    public var legatoMode: Bool
    public var zahfaGlideMs: Double
    public var rashTremoloRateHz: Double
    public var rashTremoloDepth: Double
    public var trueStereoIRName: String
    public var trueStereoIRTaps: Int
    public var trueStereoIRChannels: Int

    public init(
        legatoMode: Bool = false,
        zahfaGlideMs: Double = 45.0,
        rashTremoloRateHz: Double = 10.5,
        rashTremoloDepth: Double = 0.0,
        trueStereoIRName: String = "Built-in Luthiery 512t",
        trueStereoIRTaps: Int = 512,
        trueStereoIRChannels: Int = 1
    ) {
        self.legatoMode = legatoMode
        self.zahfaGlideMs = zahfaGlideMs
        self.rashTremoloRateHz = rashTremoloRateHz
        self.rashTremoloDepth = rashTremoloDepth
        self.trueStereoIRName = trueStereoIRName
        self.trueStereoIRTaps = trueStereoIRTaps
        self.trueStereoIRChannels = trueStereoIRChannels
    }
}

// MARK: - Phase 11B-1: Native Pattern & Arranger Timeline (Looper + DrumLab + Takht)

public enum SayrArrangerSectionKind: String, CaseIterable, Codable, Identifiable, Sendable {
    case taqsim = "Taqsim"
    case samai = "Sama'i"
    case khana = "Khana"
    case taslim = "Taslim"
    case bridge = "Ponte Modal"
    case coda = "Coda"

    public var id: String { rawValue }
}

public struct SayrArrangerSection: Identifiable, Codable, Equatable, Sendable {
    public var id: String
    public var name: String
    public var kind: SayrArrangerSectionKind
    public var maqamId: String
    public var iqaId: String
    public var cycles: Int
    public var beatsPerCycle: Int
    public var enableLooper: Bool
    public var enableDrumLab: Bool
    public var enableTakht: Bool
    public var loopEnabled: Bool

    public init(
        id: String = UUID().uuidString,
        name: String,
        kind: SayrArrangerSectionKind,
        maqamId: String,
        iqaId: String,
        cycles: Int = 4,
        beatsPerCycle: Int = 8,
        enableLooper: Bool = true,
        enableDrumLab: Bool = true,
        enableTakht: Bool = true,
        loopEnabled: Bool = false
    ) {
        self.id = id
        self.name = name
        self.kind = kind
        self.maqamId = maqamId
        self.iqaId = iqaId
        self.cycles = max(1, min(32, cycles))
        self.beatsPerCycle = max(2, min(32, beatsPerCycle))
        self.enableLooper = enableLooper
        self.enableDrumLab = enableDrumLab
        self.enableTakht = enableTakht
        self.loopEnabled = loopEnabled
    }

    public var totalBeats: Int { cycles * beatsPerCycle }
}

public enum SayrArrangerTemplate: String, CaseIterable, Identifiable, Sendable {
    case samaiRast = "Sama'i Rast Clássico"
    case longaNahawand = "Longa Nahawand"
    case taqsimMaqsum = "Suíte Taqsim & Maqsum"

    public var id: String { rawValue }
}

public struct SayrArrangerTimelineState: Codable, Equatable, Sendable {
    public var title: String
    public var countInBars: Int
    public var activeSectionIndex: Int
    public var isPlaying: Bool
    public var sections: [SayrArrangerSection]

    public init(
        title: String = "Arranjo Sayr 24-TET",
        countInBars: Int = 1,
        activeSectionIndex: Int = 0,
        isPlaying: Bool = false,
        sections: [SayrArrangerSection] = SayrArrangerTimelineState.templateSections(.samaiRast)
    ) {
        self.title = title
        self.countInBars = max(0, min(4, countInBars))
        self.activeSectionIndex = activeSectionIndex
        self.isPlaying = isPlaying
        self.sections = sections
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.title = try c.decodeIfPresent(String.self, forKey: .title) ?? "Arranjo Sayr 24-TET"
        self.countInBars = try c.decodeIfPresent(Int.self, forKey: .countInBars) ?? 1
        self.activeSectionIndex = try c.decodeIfPresent(Int.self, forKey: .activeSectionIndex) ?? 0
        self.isPlaying = try c.decodeIfPresent(Bool.self, forKey: .isPlaying) ?? false
        self.sections = try c.decodeIfPresent([SayrArrangerSection].self, forKey: .sections) ?? Self.templateSections(.samaiRast)
    }

    public var totalBeats: Int {
        sections.reduce(0) { $0 + $1.totalBeats }
    }

    public func estimatedDurationSec(bpm: Int) -> Double {
        let safeBpm = Double(max(30, min(260, bpm)))
        return (Double(totalBeats) / safeBpm) * 60.0
    }

    public static func templateSections(_ template: SayrArrangerTemplate) -> [SayrArrangerSection] {
        switch template {
        case .samaiRast:
            return [
                SayrArrangerSection(name: "Khana I (Rast)", kind: .khana, maqamId: "rast", iqaId: "samai_thaqil", cycles: 2, beatsPerCycle: 10, enableLooper: true, enableDrumLab: true, enableTakht: true),
                SayrArrangerSection(name: "Taslim (Refrão)", kind: .taslim, maqamId: "rast", iqaId: "samai_thaqil", cycles: 2, beatsPerCycle: 10, enableLooper: true, enableDrumLab: true, enableTakht: true, loopEnabled: true),
                SayrArrangerSection(name: "Khana II (Suznak)", kind: .khana, maqamId: "hijaz", iqaId: "samai_thaqil", cycles: 2, beatsPerCycle: 10, enableLooper: true, enableDrumLab: true, enableTakht: true),
                SayrArrangerSection(name: "Taslim Final", kind: .coda, maqamId: "rast", iqaId: "samai_thaqil", cycles: 2, beatsPerCycle: 10, enableLooper: true, enableDrumLab: true, enableTakht: true)
            ]
        case .longaNahawand:
            return [
                SayrArrangerSection(name: "Khana I (Nahawand)", kind: .khana, maqamId: "nahawand", iqaId: "fox", cycles: 4, beatsPerCycle: 4, enableLooper: false, enableDrumLab: true, enableTakht: true),
                SayrArrangerSection(name: "Taslim Vivo", kind: .taslim, maqamId: "nahawand", iqaId: "fox", cycles: 4, beatsPerCycle: 4, enableLooper: true, enableDrumLab: true, enableTakht: true, loopEnabled: true),
                SayrArrangerSection(name: "Khana II (Hijaz)", kind: .khana, maqamId: "hijaz", iqaId: "malfuf", cycles: 4, beatsPerCycle: 4, enableLooper: true, enableDrumLab: true, enableTakht: true),
                SayrArrangerSection(name: "Coda", kind: .coda, maqamId: "nahawand", iqaId: "fox", cycles: 2, beatsPerCycle: 4, enableLooper: false, enableDrumLab: true, enableTakht: true)
            ]
        case .taqsimMaqsum:
            return [
                SayrArrangerSection(name: "Taqsim Livre (Bayati)", kind: .taqsim, maqamId: "bayati", iqaId: "maqsum", cycles: 2, beatsPerCycle: 8, enableLooper: true, enableDrumLab: false, enableTakht: false),
                SayrArrangerSection(name: "Entrada Maqsum", kind: .samai, maqamId: "bayati", iqaId: "maqsum", cycles: 4, beatsPerCycle: 8, enableLooper: true, enableDrumLab: true, enableTakht: true, loopEnabled: true),
                SayrArrangerSection(name: "Modulação Kurd", kind: .bridge, maqamId: "kurd", iqaId: "baladi", cycles: 4, beatsPerCycle: 8, enableLooper: true, enableDrumLab: true, enableTakht: true),
                SayrArrangerSection(name: "Retorno Bayati", kind: .coda, maqamId: "bayati", iqaId: "maqsum", cycles: 2, beatsPerCycle: 8, enableLooper: true, enableDrumLab: true, enableTakht: true)
            ]
        }
    }
}

// MARK: - Phase 11B-2: Click-Free Scene Mix Snapshots

public struct SayrSceneMixSnapshot: Identifiable, Codable, Equatable, Sendable {
    public var id: String
    public var name: String
    public var category: String
    public var instrumentGain: Double
    public var percussionGain: Double
    public var droneGain: Double
    public var roomAmbience: Double
    public var irMix: Double
    public var stageAzimuth: Double
    public var stageDistance: Double
    public var crossfadeMs: Double
    public var fxRack: SayrFXRackSettings
    public var fxPhase8: SayrFXPhase8Settings
    public var microRealism: SayrMicroRealismSettings
    public var micPreamp: SayrMicPreampSettings
    public var articulation: SayrExpressiveArticulationSettings

    public init(
        id: String = UUID().uuidString,
        name: String,
        category: String = "Cena",
        instrumentGain: Double = 1.0,
        percussionGain: Double = 0.85,
        droneGain: Double = 0.45,
        roomAmbience: Double = 0.24,
        irMix: Double = 0.58,
        stageAzimuth: Double = 0.0,
        stageDistance: Double = 0.15,
        crossfadeMs: Double = 180.0,
        fxRack: SayrFXRackSettings = SayrFXRackSettings(),
        fxPhase8: SayrFXPhase8Settings = SayrFXPhase8Settings(),
        microRealism: SayrMicroRealismSettings = SayrMicroRealismSettings(),
        micPreamp: SayrMicPreampSettings = SayrMicPreampSettings(),
        articulation: SayrExpressiveArticulationSettings = SayrExpressiveArticulationSettings()
    ) {
        self.id = id
        self.name = name
        self.category = category
        self.instrumentGain = instrumentGain
        self.percussionGain = percussionGain
        self.droneGain = droneGain
        self.roomAmbience = roomAmbience
        self.irMix = irMix
        self.stageAzimuth = stageAzimuth
        self.stageDistance = stageDistance
        self.crossfadeMs = max(20.0, min(1500.0, crossfadeMs))
        self.fxRack = fxRack
        self.fxPhase8 = fxPhase8
        self.microRealism = microRealism
        self.micPreamp = micPreamp
        self.articulation = articulation
    }

    public static func lerp(_ a: Double, _ b: Double, t: Double) -> Double {
        let clamped = max(0.0, min(1.0, t))
        // Raised-cosine S-curve for click-free smooth transitions
        let smooth = 0.5 - 0.5 * cos(Double.pi * clamped)
        return a + (b - a) * smooth
    }

    public static let factoryScenes: [SayrSceneMixSnapshot] = [
        SayrSceneMixSnapshot(
            id: "scene_intimate_solo",
            name: "Solo Íntimo",
            category: "Fábrica",
            instrumentGain: 1.05,
            percussionGain: 0.25,
            droneGain: 0.30,
            roomAmbience: 0.22,
            irMix: 0.64,
            stageAzimuth: 0.0,
            stageDistance: 0.12,
            crossfadeMs: 180.0,
            microRealism: SayrMicroRealismSettings(amount: 0.38, fretNoise: 0.55, keyRelease: 0.32, breathNoise: 0.15),
            micPreamp: SayrMicPreampSettings(profile: .warmRibbon, drive: 0.18, color: 0.56),
            articulation: SayrExpressiveArticulationSettings(legatoMode: true, zahfaGlideMs: 55.0, rashTremoloRateHz: 11.0, rashTremoloDepth: 0.0)
        ),
        SayrSceneMixSnapshot(
            id: "scene_concert_takht",
            name: "Takht de Concerto",
            category: "Fábrica",
            instrumentGain: 0.96,
            percussionGain: 0.92,
            droneGain: 0.48,
            roomAmbience: 0.36,
            irMix: 0.58,
            stageAzimuth: -0.14,
            stageDistance: 0.28,
            crossfadeMs: 220.0,
            microRealism: SayrMicroRealismSettings(amount: 0.28, fretNoise: 0.42, keyRelease: 0.35, breathNoise: 0.25),
            micPreamp: SayrMicPreampSettings(profile: .condenserLdc, drive: 0.14, color: 0.60)
        ),
        SayrSceneMixSnapshot(
            id: "scene_ambient_shimmer",
            name: "Shimmer Etéreo",
            category: "Fábrica",
            instrumentGain: 0.90,
            percussionGain: 0.40,
            droneGain: 0.62,
            roomAmbience: 0.58,
            irMix: 0.68,
            stageAzimuth: 0.08,
            stageDistance: 0.52,
            crossfadeMs: 320.0,
            fxRack: SayrFXRackSettings(delayMix: 0.32, delayTimeMs: 420.0, delayFeedback: 0.44, chorusMix: 0.24, saturationDrive: 0.10, shimmerMix: 0.46),
            fxPhase8: SayrFXPhase8Settings(harmonizerMix: 0.24, harmonizerVoice1Cents: 700.0, harmonizerVoice2Cents: 1200.0, granularMix: 0.28, tapeEchoMix: 0.30, stageAzimuth: 0.08, stageDistance: 0.52),
            micPreamp: SayrMicPreampSettings(profile: .tubePreamp, drive: 0.28, color: 0.62),
            articulation: SayrExpressiveArticulationSettings(legatoMode: true, zahfaGlideMs: 85.0, rashTremoloRateHz: 12.5, rashTremoloDepth: 0.22)
        ),
        SayrSceneMixSnapshot(
            id: "scene_studio_dry",
            name: "Estúdio Seco (DAW)",
            category: "Fábrica",
            instrumentGain: 1.0,
            percussionGain: 0.80,
            droneGain: 0.25,
            roomAmbience: 0.06,
            irMix: 0.42,
            stageAzimuth: 0.0,
            stageDistance: 0.04,
            crossfadeMs: 120.0,
            microRealism: SayrMicroRealismSettings(amount: 0.20, fretNoise: 0.30, keyRelease: 0.25, breathNoise: 0.10),
            micPreamp: SayrMicPreampSettings(profile: .flat, drive: 0.0, color: 0.50)
        )
    ]
}

// MARK: - Phase 11B-3: Simultaneous Studio Bundle Exporter (Stems WAV 24-bit + MIDI 24-TET + MusicXML + Manifest)

public struct SayrStudioBundleResult: Sendable {
    public let folderURL: URL
    public let filesWritten: [String]
    public let totalBytes: Int
    public let durationSec: Double
}

public enum SayrStudioBundleExporter {
    public static func encodeStereo24BitWav(left: [Float], right: [Float], sampleRate: Int = 48000) -> Data {
        let count = min(left.count, right.count)
        let numChannels: UInt16 = 2
        let bitsPerSample: UInt16 = 24
        let bytesPerSample: UInt16 = 3
        let blockAlign: UInt16 = numChannels * bytesPerSample
        let byteRate: UInt32 = UInt32(sampleRate) * UInt32(blockAlign)
        let dataSize: UInt32 = UInt32(count * Int(blockAlign))
        let chunkSize: UInt32 = 36 + dataSize

        var data = Data(capacity: 44 + Int(dataSize))
        func appendLE<T: FixedWidthInteger>(_ v: T) {
            var le = v.littleEndian
            withUnsafeBytes(of: &le) { data.append(contentsOf: $0) }
        }
        data.append(contentsOf: "RIFF".utf8)
        appendLE(chunkSize)
        data.append(contentsOf: "WAVE".utf8)
        data.append(contentsOf: "fmt ".utf8)
        appendLE(UInt32(16))
        appendLE(UInt16(1))
        appendLE(numChannels)
        appendLE(UInt32(sampleRate))
        appendLE(byteRate)
        appendLE(blockAlign)
        appendLE(bitsPerSample)
        data.append(contentsOf: "data".utf8)
        appendLE(dataSize)

        let scale = 8388607.0
        for i in 0..<count {
            for sample in [left[i], right[i]] {
                let clamped = max(-1.0, min(1.0, sample.isFinite ? Double(sample) : 0.0))
                let intVal = Int32(clamped * scale)
                data.append(UInt8(truncatingIfNeeded: intVal))
                data.append(UInt8(truncatingIfNeeded: intVal >> 8))
                data.append(UInt8(truncatingIfNeeded: intVal >> 16))
            }
        }
        return data
    }

    /// Generates a valid SMF-1 MIDI file with 24-TET Pitch Bend (+/- 2 semitones range) for an arrangement.
    public static func buildMicrotonalMIDI(
        sections: [SayrArrangerSection],
        bpm: Int,
        rootQ: Int
    ) -> Data {
        let ppq: UInt16 = 480
        let safeBpm = max(30, min(260, bpm))
        let usecPerBeat = UInt32(60_000_000 / safeBpm)

        func encodeVLQ(_ value: UInt32) -> [UInt8] {
            var v = value
            var bytes: [UInt8] = [UInt8(v & 0x7F)]
            v >>= 7
            while v > 0 {
                bytes.insert(UInt8((v & 0x7F) | 0x80), at: 0)
                v >>= 7
            }
            return bytes
        }

        var track = Data()
        // Tempo meta event
        track.append(contentsOf: [0x00, 0xFF, 0x51, 0x03,
                                  UInt8((usecPerBeat >> 16) & 0xFF),
                                  UInt8((usecPerBeat >> 8) & 0xFF),
                                  UInt8(usecPerBeat & 0xFF)])

        let baseQ = 96 + rootQ
        let stepTicks = UInt32(ppq)
        for sec in sections {
            let maqam = MicrotonalTheory.maqamat.first(where: { $0.id == sec.maqamId }) ?? MicrotonalTheory.maqamat[0]
            let steps = maqam.steps24.isEmpty ? [0, 4, 7, 10, 14, 18, 21, 24] : maqam.steps24
            let noteCount = min(sec.totalBeats, 32)
            for idx in 0..<noteCount {
                let q = baseQ + steps[idx % steps.count]
                let midiFloat = Double(q) / 2.0
                let midiNote = UInt8(max(24, min(108, Int(round(midiFloat)))))
                let fracSemitones = midiFloat - Double(midiNote)
                // Standard +/-2 semitone pitch bend range: 8192 = center, +/-4096 per semitone
                let pbVal = max(0, min(16383, 8192 + Int(round(fracSemitones * 4096.0))))
                let pbLsb = UInt8(pbVal & 0x7F)
                let pbMsb = UInt8((pbVal >> 7) & 0x7F)
                track.append(contentsOf: [0x00, 0xE0, pbLsb, pbMsb])
                track.append(contentsOf: [0x00, 0x90, midiNote, 0x62])
                track.append(contentsOf: encodeVLQ(stepTicks))
                track.append(contentsOf: [0x80, midiNote, 0x00])
            }
        }
        // End of track
        track.append(contentsOf: [0x00, 0xFF, 0x2F, 0x00])

        var smf = Data()
        smf.append(contentsOf: "MThd".utf8)
        smf.append(contentsOf: [0x00, 0x00, 0x00, 0x06, 0x00, 0x00, 0x00, 0x01, UInt8((ppq >> 8) & 0xFF), UInt8(ppq & 0xFF)])
        smf.append(contentsOf: "MTrk".utf8)
        let tLen = UInt32(track.count)
        smf.append(contentsOf: [UInt8((tLen >> 24) & 0xFF), UInt8((tLen >> 16) & 0xFF), UInt8((tLen >> 8) & 0xFF), UInt8(tLen & 0xFF)])
        smf.append(track)
        return smf
    }

    /// Generates a MusicXML 4.0 microtonal score (supporting +/- 0.5 quarter-tone `<alter>` tags).
    public static func buildMicrotonalMusicXML(
        title: String,
        sections: [SayrArrangerSection],
        bpm: Int,
        rootQ: Int
    ) -> Data {
        let safeTitle = title
            .replacingOccurrences(of: "&", with: "&amp;")
            .replacingOccurrences(of: "<", with: "&lt;")
            .replacingOccurrences(of: ">", with: "&gt;")
        var xml = """
        <?xml version="1.0" encoding="UTF-8"?>
        <score-partwise version="4.0">
          <work><work-title>\(safeTitle)</work-title></work>
          <part-list><score-part id="P1"><part-name>Sayr 24-TET</part-name></score-part></part-list>
          <part id="P1">
        """
        let baseQ = 96 + rootQ
        let stepNames: [(String, Double)] = [
            ("C", 0.0), ("C", 0.5), ("C", 1.0), ("D", -0.5),
            ("D", 0.0), ("D", 0.5), ("E", -1.0), ("E", -0.5),
            ("E", 0.0), ("E", 0.5), ("F", 0.0), ("F", 0.5),
            ("F", 1.0), ("G", -0.5), ("G", 0.0), ("G", 0.5),
            ("A", -1.0), ("A", -0.5), ("A", 0.0), ("A", 0.5),
            ("B", -1.0), ("B", -0.5), ("B", 0.0), ("B", 0.5)
        ]
        for (mIdx, sec) in sections.enumerated() {
            let maqam = MicrotonalTheory.maqamat.first(where: { $0.id == sec.maqamId }) ?? MicrotonalTheory.maqamat[0]
            let steps = maqam.steps24.isEmpty ? [0, 4, 7, 10, 14, 18, 21, 24] : maqam.steps24
            xml += "\n    <measure number=\"\(mIdx + 1)\">"
            if mIdx == 0 {
                xml += "\n      <attributes><divisions>1</divisions><time><beats>\(sec.beatsPerCycle)</beats><beat-type>4</beat-type></time><clef><sign>G</sign><line>2</line></clef></attributes>"
                xml += "\n      <direction><sound tempo=\"\(bpm)\"/></direction>"
            }
            for step in steps.prefix(8) {
                let q = baseQ + step
                let pc = ((q % 24) + 24) % 24
                let oct = (q / 24) - 1
                let (letter, alter) = stepNames[pc]
                xml += "\n      <note><pitch><step>\(letter)</step><alter>\(alter)</alter><octave>\(oct)</octave></pitch><duration>1</duration><type>quarter</type></note>"
            }
            xml += "\n    </measure>"
        }
        xml += "\n  </part>\n</score-partwise>\n"
        return Data(xml.utf8)
    }

    /// Renders multi-bus 24-bit WAV Stems (Instrument, Percussion, Drone, Master) + MIDI 24-TET + MusicXML + JSON manifest into `folderURL`.
    public static func exportStudioBundle(
        to folderURL: URL,
        timeline: SayrArrangerTimelineState,
        bpm: Int,
        rootQ: Int,
        a4Hz: Double,
        timbreRawValue: Int,
        sampleRate: Double = 48000.0
    ) throws -> SayrStudioBundleResult {
        try FileManager.default.createDirectory(at: folderURL, withIntermediateDirectories: true)

        // Cap offline render preview to 12 seconds for fast, responsive studio export
        let durSec = min(12.0, max(2.0, timeline.estimatedDurationSec(bpm: bpm)))
        let totalFrames = Int(durSec * sampleRate)
        let blockSize = 1024

        var instL = [Float](repeating: 0, count: totalFrames)
        var instR = [Float](repeating: 0, count: totalFrames)
        var percL = [Float](repeating: 0, count: totalFrames)
        var percR = [Float](repeating: 0, count: totalFrames)
        var droneL = [Float](repeating: 0, count: totalFrames)
        var droneR = [Float](repeating: 0, count: totalFrames)
        var masterL = [Float](repeating: 0, count: totalFrames)
        var masterR = [Float](repeating: 0, count: totalFrames)

        if let k = sayr_dsp_create(sampleRate) {
            defer { sayr_dsp_destroy(k) }
            sayr_dsp_set_acoustic_model(k, Int32(max(0, min(27, timbreRawValue))), 0.42, 0.24, 0.56)
            let rootHz = MicrotonalTheory.frequencyHz(forQuarterTone: Double(96 + rootQ), a4Hz: a4Hz)
            sayr_dsp_set_drone(k, 1, rootHz, 0.36)
            sayr_dsp_set_mixer(k, 1.0, 0.85, 0.90)

            let beatFrames = max(4096, Int((60.0 / Double(max(30, bpm))) * sampleRate))
            let firstSec = timeline.sections.first
            let maqam = MicrotonalTheory.maqamat.first(where: { $0.id == (firstSec?.maqamId ?? "rast") }) ?? MicrotonalTheory.maqamat[0]
            let steps = maqam.steps24.isEmpty ? [0, 4, 7, 10, 14, 18, 21, 24] : maqam.steps24

            var offset = 0
            var nextBeatFrame = 0
            var beatIdx = 0
            while offset < totalFrames {
                let chunk = min(blockSize, totalFrames - offset)
                if offset >= nextBeatFrame {
                    let q = Double(96 + rootQ + steps[beatIdx % steps.count])
                    let hz = MicrotonalTheory.frequencyHz(forQuarterTone: q, a4Hz: a4Hz)
                    sayr_dsp_enqueue_pluck(k, hz, 0.82)
                    let drumCode: Int32 = (beatIdx % 4 == 0) ? 1 : ((beatIdx % 2 == 1) ? 2 : 3)
                    sayr_dsp_enqueue_drum(k, drumCode, 0.85)
                    beatIdx += 1
                    nextBeatFrame += beatFrames
                }
                instL.withUnsafeMutableBufferPointer { iL in
                    instR.withUnsafeMutableBufferPointer { iR in
                        percL.withUnsafeMutableBufferPointer { pL in
                            percR.withUnsafeMutableBufferPointer { pR in
                                droneL.withUnsafeMutableBufferPointer { dL in
                                    droneR.withUnsafeMutableBufferPointer { dR in
                                        sayr_dsp_render_multibus(
                                            k,
                                            iL.baseAddress!.advanced(by: offset),
                                            iR.baseAddress!.advanced(by: offset),
                                            pL.baseAddress!.advanced(by: offset),
                                            pR.baseAddress!.advanced(by: offset),
                                            dL.baseAddress!.advanced(by: offset),
                                            dR.baseAddress!.advanced(by: offset),
                                            Int32(chunk)
                                        )
                                    }
                                }
                            }
                        }
                    }
                }
                offset += chunk
            }
            for i in 0..<totalFrames {
                masterL[i] = max(-0.98, min(0.98, instL[i] + percL[i] + droneL[i]))
                masterR[i] = max(-0.98, min(0.98, instR[i] + percR[i] + droneR[i]))
            }
        }

        let files: [(String, Data)] = [
            ("00-Master-24bit.wav", encodeStereo24BitWav(left: masterL, right: masterR, sampleRate: Int(sampleRate))),
            ("01-Instrument-24bit.wav", encodeStereo24BitWav(left: instL, right: instR, sampleRate: Int(sampleRate))),
            ("02-Percussion-24bit.wav", encodeStereo24BitWav(left: percL, right: percR, sampleRate: Int(sampleRate))),
            ("03-Drone-24bit.wav", encodeStereo24BitWav(left: droneL, right: droneR, sampleRate: Int(sampleRate))),
            ("arrangement-24tet.mid", buildMicrotonalMIDI(sections: timeline.sections, bpm: bpm, rootQ: rootQ)),
            ("arrangement-24tet.musicxml", buildMicrotonalMusicXML(title: timeline.title, sections: timeline.sections, bpm: bpm, rootQ: rootQ)),
            ("arrangement.json", (try? JSONEncoder().encode(timeline)) ?? Data("{}".utf8))
        ]

        var writtenNames: [String] = []
        var totalBytes = 0
        for (name, data) in files {
            let dest = folderURL.appendingPathComponent(name)
            try data.write(to: dest, options: .atomic)
            writtenNames.append(name)
            totalBytes += data.count
        }
        return SayrStudioBundleResult(folderURL: folderURL, filesWritten: writtenNames, totalBytes: totalBytes, durationSec: durSec)
    }
}

// MARK: - Phase 11C-1: Direct DAW Drag-and-Drop Materializer (.mid / .wav)

public enum SayrDAWDragExportHelper {
    public static var dragStagingDirectory: URL {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent("SayrDAWDrag", isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir
    }

    public static func sanitizeFilename(_ raw: String, ext: String) -> String {
        let allowed = CharacterSet.alphanumerics.union(CharacterSet(charactersIn: "-_"))
        let cleaned = raw.unicodeScalars.map { allowed.contains($0) ? Character($0) : "-" }
        let base = String(cleaned).trimmingCharacters(in: CharacterSet(charactersIn: "-"))
        return "\(base.isEmpty ? "sayr-clip" : base).\(ext)"
    }

    public static func materializeMIDIForDAWDrag(
        clipName: String,
        sections: [SayrArrangerSection],
        bpm: Int,
        rootQ: Int
    ) -> URL? {
        let data = SayrStudioBundleExporter.buildMicrotonalMIDI(sections: sections, bpm: bpm, rootQ: rootQ)
        let url = dragStagingDirectory.appendingPathComponent(sanitizeFilename(clipName, ext: "mid"))
        do {
            try data.write(to: url, options: .atomic)
            return url
        } catch {
            return nil
        }
    }

    public static func materializeWAVForDAWDrag(clipName: String, wavData: Data) -> URL? {
        guard !wavData.isEmpty else { return nil }
        let url = dragStagingDirectory.appendingPathComponent(sanitizeFilename(clipName, ext: "wav"))
        do {
            try wavData.write(to: url, options: .atomic)
            return url
        } catch {
            return nil
        }
    }

    public static func itemProvider(for fileURL: URL) -> NSItemProvider {
        NSItemProvider(contentsOf: fileURL) ?? NSItemProvider(object: fileURL as NSURL)
    }
}

// MARK: - Phase 11C-2: Shared App Group Vault Sync (Standalone <-> 7 AUv3 Extensions & Sayr Dream Suite)

public struct SayrSharedScalaEntry: Identifiable, Codable, Equatable, Sendable {
    public var id: String
    public var name: String
    public var sclText: String
    public var updatedAt: Date

    public init(id: String = UUID().uuidString, name: String, sclText: String, updatedAt: Date = Date()) {
        self.id = id
        self.name = name
        self.sclText = sclText
        self.updatedAt = updatedAt
    }
}

public struct SayrSharedIREntry: Identifiable, Codable, Equatable, Sendable {
    public var id: String
    public var name: String
    public var fileName: String
    public var filePath: String
    public var byteCount: Int
    public var updatedAt: Date

    public init(
        id: String = UUID().uuidString,
        name: String,
        fileName: String,
        filePath: String,
        byteCount: Int,
        updatedAt: Date = Date()
    ) {
        self.id = id
        self.name = name
        self.fileName = fileName
        self.filePath = filePath
        self.byteCount = byteCount
        self.updatedAt = updatedAt
    }
}

public struct SayrAppGroupSyncStatus: Sendable {
    public let containerPath: String
    public let isNativeAppGroup: Bool
    public let syncedPresetCount: Int
    public let syncedScalaCount: Int
    public let syncedIRCount: Int
    public let lastSyncedAt: Date

    public init(
        containerPath: String,
        isNativeAppGroup: Bool,
        syncedPresetCount: Int,
        syncedScalaCount: Int,
        syncedIRCount: Int = 0,
        lastSyncedAt: Date = Date()
    ) {
        self.containerPath = containerPath
        self.isNativeAppGroup = isNativeAppGroup
        self.syncedPresetCount = syncedPresetCount
        self.syncedScalaCount = syncedScalaCount
        self.syncedIRCount = syncedIRCount
        self.lastSyncedAt = lastSyncedAt
    }
}

public enum SayrAppGroupVaultSync {
    public static let appGroupIdentifier = "group.labs.sayraudio.studio.shared"

    public static func resolvedContainerDirectory() -> (url: URL, isNativeAppGroup: Bool) {
        if let groupURL = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: appGroupIdentifier) {
            let vault = groupURL.appendingPathComponent("SayrSharedVault", isDirectory: true)
            try? FileManager.default.createDirectory(at: vault, withIntermediateDirectories: true)
            return (vault, true)
        }
        let appSupport = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? FileManager.default.temporaryDirectory
        let fallback = appSupport.appendingPathComponent("SayrAudioLabs/SharedVault", isDirectory: true)
        try? FileManager.default.createDirectory(at: fallback, withIntermediateDirectories: true)
        return (fallback, false)
    }

    public static func sharedIRDirectory(customContainer: URL? = nil) -> URL {
        let dir = customContainer ?? resolvedContainerDirectory().url
        let irDir = dir.appendingPathComponent("shared-irs", isDirectory: true)
        try? FileManager.default.createDirectory(at: irDir, withIntermediateDirectories: true)
        return irDir
    }

    public static func syncPresetsToSharedVault(_ presets: [SayrUnifiedPreset], customContainer: URL? = nil) -> SayrAppGroupSyncStatus {
        let resolved = customContainer.map { ($0, false) } ?? resolvedContainerDirectory()
        try? FileManager.default.createDirectory(at: resolved.0, withIntermediateDirectories: true)
        let presetsFile = resolved.0.appendingPathComponent("shared-presets.json")
        if let data = try? JSONEncoder().encode(presets) {
            try? data.write(to: presetsFile, options: .atomic)
        }
        let scales = loadSharedScalaScales(customContainer: resolved.0)
        let irs = loadSharedIRs(customContainer: resolved.0)
        return SayrAppGroupSyncStatus(
            containerPath: resolved.0.path,
            isNativeAppGroup: resolved.1,
            syncedPresetCount: presets.count,
            syncedScalaCount: scales.count,
            syncedIRCount: irs.count,
            lastSyncedAt: Date()
        )
    }

    public static func loadSharedPresets(customContainer: URL? = nil) -> [SayrUnifiedPreset] {
        let dir = customContainer ?? resolvedContainerDirectory().url
        let presetsFile = dir.appendingPathComponent("shared-presets.json")
        guard let data = try? Data(contentsOf: presetsFile),
              let decoded = try? JSONDecoder().decode([SayrUnifiedPreset].self, from: data) else {
            return []
        }
        return decoded
    }

    public static func saveSharedScalaScale(_ entry: SayrSharedScalaEntry, customContainer: URL? = nil) -> [SayrSharedScalaEntry] {
        let dir = customContainer ?? resolvedContainerDirectory().url
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        var list = loadSharedScalaScales(customContainer: dir)
        list.removeAll { $0.id == entry.id || $0.name.lowercased() == entry.name.lowercased() }
        list.insert(entry, at: 0)
        let file = dir.appendingPathComponent("shared-scala.json")
        if let data = try? JSONEncoder().encode(list) {
            try? data.write(to: file, options: .atomic)
        }
        let rawScl = dir.appendingPathComponent(SayrDAWDragExportHelper.sanitizeFilename(entry.name, ext: "scl"))
        try? Data(entry.sclText.utf8).write(to: rawScl, options: .atomic)
        return list
    }

    public static func loadSharedScalaScales(customContainer: URL? = nil) -> [SayrSharedScalaEntry] {
        let dir = customContainer ?? resolvedContainerDirectory().url
        let file = dir.appendingPathComponent("shared-scala.json")
        guard let data = try? Data(contentsOf: file),
              let decoded = try? JSONDecoder().decode([SayrSharedScalaEntry].self, from: data) else {
            return []
        }
        return decoded
    }

    /// Etapa 2 (Sayr Dream Suite <-> Sayr Studio): Salva um IR acústico .wav no container App Group `shared-irs/`.
    @discardableResult
    public static func saveSharedIR(
        name: String,
        wavData: Data,
        customContainer: URL? = nil
    ) -> SayrSharedIREntry? {
        guard !wavData.isEmpty else { return nil }
        let irDir = sharedIRDirectory(customContainer: customContainer)
        let fileName = SayrDAWDragExportHelper.sanitizeFilename(name, ext: "wav")
        let destURL = irDir.appendingPathComponent(fileName)
        do {
            try wavData.write(to: destURL, options: .atomic)
            return SayrSharedIREntry(
                id: fileName,
                name: name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? fileName : name,
                fileName: fileName,
                filePath: destURL.path,
                byteCount: wavData.count,
                updatedAt: Date()
            )
        } catch {
            return nil
        }
    }

    /// Descobre todos os arquivos IR `.wav` presentes em `SayrSharedVault/shared-irs/` (ex.: exportados pelo Sayr Body).
    public static func loadSharedIRs(customContainer: URL? = nil) -> [SayrSharedIREntry] {
        let irDir = sharedIRDirectory(customContainer: customContainer)
        guard let urls = try? FileManager.default.contentsOfDirectory(
            at: irDir,
            includingPropertiesForKeys: [.fileSizeKey, .contentModificationDateKey],
            options: [.skipsHiddenFiles]
        ) else {
            return []
        }
        return urls
            .filter { $0.pathExtension.lowercased() == "wav" }
            .compactMap { url in
                let values = try? url.resourceValues(forKeys: [.fileSizeKey, .contentModificationDateKey])
                let size = values?.fileSize ?? 0
                guard size > 44 else { return nil }
                let modDate = values?.contentModificationDate ?? Date()
                let baseName = url.deletingPathExtension().lastPathComponent
                return SayrSharedIREntry(
                    id: url.lastPathComponent,
                    name: baseName,
                    fileName: url.lastPathComponent,
                    filePath: url.path,
                    byteCount: size,
                    updatedAt: modDate
                )
            }
            .sorted { $0.updatedAt > $1.updatedAt }
    }
}
