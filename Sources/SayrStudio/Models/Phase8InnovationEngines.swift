import Foundation

// MARK: - Phase 8B: Microtonal FX, Granular Cloud, Tape Echo, Mid/Side, 6-Slot Mod Matrix & Saved Chains

public struct SayrFXModSlot: Identifiable, Codable, Hashable, Sendable {
    public var id: Int { slotIndex }
    public let slotIndex: Int
    /// 0=Off, 1=LFO1, 2=LFO2, 3=EnvFollower, 4=Velocity, 5=Keytrack
    public var sourceId: Int
    /// 0=Off, 1=SVF Cutoff, 2=Phaser Mix, 3=Tremolo Depth, 4=Tape Feedback, 5=Granular Mix, 6=Stereo Width
    public var destId: Int
    /// -1.0 .. +1.0
    public var amount: Double

    public init(slotIndex: Int, sourceId: Int = 0, destId: Int = 0, amount: Double = 0.0) {
        self.slotIndex = slotIndex
        self.sourceId = sourceId
        self.destId = destId
        self.amount = amount
    }

    public static let sourceNames: [(Int, String)] = [
        (0, "Off"), (1, "LFO 1"), (2, "LFO 2"), (3, "Envelope"), (4, "Velocity"), (5, "Keytrack 24-TET")
    ]

    public static let destNames: [(Int, String)] = [
        (0, "Off"), (1, "Corte SVF"), (2, "Phaser Mix"), (3, "Tremolo"), (4, "Tape Feedback"), (5, "Granular Cloud"), (6, "Largura M/S")
    ]
}

public struct SayrFXPhase8Settings: Codable, Hashable, Sendable {
    // Modal Harmonizer 24-TET
    public var harmonizerMix: Double
    public var harmonizerVoice1Cents: Double
    public var harmonizerVoice2Cents: Double
    // Granular Cloud
    public var granularMix: Double
    public var granularGrainMs: Double
    public var granularPitchCents: Double
    public var granularSpray: Double
    // Magnetic Tape Echo (Iqa' odd-cycle sync)
    public var tapeEchoMix: Double
    public var tapeEchoTimeMs: Double
    public var tapeEchoFeedback: Double
    public var tapeEchoWowFlutter: Double
    public var tapeEchoSyncToIqa: Bool
    // Mid/Side + Bass Mono
    public var midSideWidth: Double
    public var bassMonoHz: Double
    // Acoustic Stage 2D
    public var stageAzimuth: Double
    public var stageDistance: Double
    // 6-Slot Mod Matrix
    public var modSlots: [SayrFXModSlot]

    public init(
        harmonizerMix: Double = 0.0,
        harmonizerVoice1Cents: Double = 350.0,
        harmonizerVoice2Cents: Double = 700.0,
        granularMix: Double = 0.0,
        granularGrainMs: Double = 140.0,
        granularPitchCents: Double = 700.0,
        granularSpray: Double = 0.55,
        tapeEchoMix: Double = 0.0,
        tapeEchoTimeMs: Double = 375.0,
        tapeEchoFeedback: Double = 0.42,
        tapeEchoWowFlutter: Double = 0.28,
        tapeEchoSyncToIqa: Bool = false,
        midSideWidth: Double = 1.0,
        bassMonoHz: Double = 120.0,
        stageAzimuth: Double = 0.0,
        stageDistance: Double = 0.0,
        modSlots: [SayrFXModSlot] = (0..<6).map { SayrFXModSlot(slotIndex: $0) }
    ) {
        self.harmonizerMix = harmonizerMix
        self.harmonizerVoice1Cents = harmonizerVoice1Cents
        self.harmonizerVoice2Cents = harmonizerVoice2Cents
        self.granularMix = granularMix
        self.granularGrainMs = granularGrainMs
        self.granularPitchCents = granularPitchCents
        self.granularSpray = granularSpray
        self.tapeEchoMix = tapeEchoMix
        self.tapeEchoTimeMs = tapeEchoTimeMs
        self.tapeEchoFeedback = tapeEchoFeedback
        self.tapeEchoWowFlutter = tapeEchoWowFlutter
        self.tapeEchoSyncToIqa = tapeEchoSyncToIqa
        self.midSideWidth = midSideWidth
        self.bassMonoHz = bassMonoHz
        self.stageAzimuth = stageAzimuth
        self.stageDistance = stageDistance
        self.modSlots = modSlots.count == 6 ? modSlots : (0..<6).map { idx in
            idx < modSlots.count ? modSlots[idx] : SayrFXModSlot(slotIndex: idx)
        }
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        harmonizerMix = try c.decodeIfPresent(Double.self, forKey: .harmonizerMix) ?? 0.0
        harmonizerVoice1Cents = try c.decodeIfPresent(Double.self, forKey: .harmonizerVoice1Cents) ?? 350.0
        harmonizerVoice2Cents = try c.decodeIfPresent(Double.self, forKey: .harmonizerVoice2Cents) ?? 700.0
        granularMix = try c.decodeIfPresent(Double.self, forKey: .granularMix) ?? 0.0
        granularGrainMs = try c.decodeIfPresent(Double.self, forKey: .granularGrainMs) ?? 140.0
        granularPitchCents = try c.decodeIfPresent(Double.self, forKey: .granularPitchCents) ?? 700.0
        granularSpray = try c.decodeIfPresent(Double.self, forKey: .granularSpray) ?? 0.55
        tapeEchoMix = try c.decodeIfPresent(Double.self, forKey: .tapeEchoMix) ?? 0.0
        tapeEchoTimeMs = try c.decodeIfPresent(Double.self, forKey: .tapeEchoTimeMs) ?? 375.0
        tapeEchoFeedback = try c.decodeIfPresent(Double.self, forKey: .tapeEchoFeedback) ?? 0.42
        tapeEchoWowFlutter = try c.decodeIfPresent(Double.self, forKey: .tapeEchoWowFlutter) ?? 0.28
        tapeEchoSyncToIqa = try c.decodeIfPresent(Bool.self, forKey: .tapeEchoSyncToIqa) ?? false
        midSideWidth = try c.decodeIfPresent(Double.self, forKey: .midSideWidth) ?? 1.0
        bassMonoHz = try c.decodeIfPresent(Double.self, forKey: .bassMonoHz) ?? 120.0
        stageAzimuth = try c.decodeIfPresent(Double.self, forKey: .stageAzimuth) ?? 0.0
        stageDistance = try c.decodeIfPresent(Double.self, forKey: .stageDistance) ?? 0.0
        let decodedSlots = try c.decodeIfPresent([SayrFXModSlot].self, forKey: .modSlots) ?? []
        modSlots = (0..<6).map { idx in
            idx < decodedSlots.count ? decodedSlots[idx] : SayrFXModSlot(slotIndex: idx)
        }
    }

    /// Computes exact Tape Echo delay time in ms synchronized to odd or even Iqa' cycles (e.g. 7/8, 9/8 Aksak, 10/8 Sama'i Thaqil).
    public static func iqaSyncDelayMs(bpm: Int, beatsCount: Int, subdivision: Double = 0.5) -> Double {
        let clampedBpm = Double(max(40, min(240, bpm)))
        let stepMs = (60_000.0 / clampedBpm) * 0.5 // eighth-note Iqa' step
        let cycleSteps = Double(max(2, beatsCount))
        // For odd cycles (7, 9, 10), sync to a musical asymmetric subdivision (e.g. 3 steps or half-cycle)
        let targetSteps: Double
        if beatsCount == 7 {
            targetSteps = 3.0 * subdivision * 2.0
        } else if beatsCount == 9 {
            targetSteps = 4.0 * subdivision * 2.0
        } else if beatsCount == 10 {
            targetSteps = 3.0 * subdivision * 2.0
        } else {
            targetSteps = max(1.0, (cycleSteps * 0.25) * subdivision * 2.0)
        }
        return max(40.0, min(1750.0, stepMs * targetSteps))
    }

    /// Computes microtonal harmonizer intervals (in cents) locked to the active Maqam's characteristic 3rd and 5th/Ghammaz.
    public static func modalHarmonizerIntervals(steps24: [Int], temperament: TemperamentProfile) -> (voice1Cents: Double, voice2Cents: Double) {
        let thirdQ = steps24.first(where: { $0 >= 6 && $0 <= 8 }) ?? 7
        let fifthQ = steps24.first(where: { $0 >= 12 && $0 <= 15 }) ?? 14
        let v1 = Double(thirdQ) * 50.0 + temperament.centsOffset(forRelativeQ: thirdQ)
        let v2 = Double(fifthQ) * 50.0 + temperament.centsOffset(forRelativeQ: fifthQ)
        return (v1, v2)
    }
}

public struct SayrFXChainPreset: Identifiable, Codable, Hashable, Sendable {
    public let id: String
    public var name: String
    public var fxRack: SayrFXRackSettings
    public var fxPhase8: SayrFXPhase8Settings
    public var auv3Slots: [ExternalAUv3SlotState]

    public init(
        id: String = UUID().uuidString,
        name: String,
        fxRack: SayrFXRackSettings,
        fxPhase8: SayrFXPhase8Settings,
        auv3Slots: [ExternalAUv3SlotState] = []
    ) {
        self.id = id
        self.name = name
        self.fxRack = fxRack
        self.fxPhase8 = fxPhase8
        self.auv3Slots = auv3Slots
    }
}

// MARK: - Phase 8C: Retroactive Capture Buffer ("Always-Listening" 90s Ring)

public struct RetroactiveNoteEvent: Codable, Hashable, Sendable {
    public let timestamp: TimeInterval
    public let quarterTone: Int
    public let velocity: Double
    public let frequencyHz: Double

    public init(timestamp: TimeInterval, quarterTone: Int, velocity: Double, frequencyHz: Double) {
        self.timestamp = timestamp
        self.quarterTone = quarterTone
        self.velocity = velocity
        self.frequencyHz = frequencyHz
    }
}

public final class RetroactiveCaptureBuffer {
    public let maxWindowSec: TimeInterval
    public private(set) var events: [RetroactiveNoteEvent] = []

    public init(maxWindowSec: TimeInterval = 90.0) {
        self.maxWindowSec = max(10.0, maxWindowSec)
    }

    public func record(quarterTone: Int, velocity: Double, frequencyHz: Double, now: TimeInterval = Date().timeIntervalSinceReferenceDate) {
        events.append(RetroactiveNoteEvent(timestamp: now, quarterTone: quarterTone, velocity: velocity, frequencyHz: frequencyHz))
        let cutoff = now - maxWindowSec
        if let firstValid = events.firstIndex(where: { $0.timestamp >= cutoff }), firstValid > 0 {
            events.removeFirst(firstValid)
        }
        if events.count > 2048 {
            events.removeFirst(events.count - 2048)
        }
    }

    public func clear() {
        events.removeAll()
    }

    /// Captures the last `windowSec` seconds into MotifSteps and quantized LooperNoteEvents.
    public func captureLast(
        seconds windowSec: TimeInterval = 60.0,
        rootQ: Int,
        bpm: Int,
        cycleSteps: Int,
        now: TimeInterval = Date().timeIntervalSinceReferenceDate
    ) -> (motifSteps: [MotifStep], looperEvents: [LooperNoteEvent]) {
        let cutoff = now - max(2.0, windowSec)
        let recent = events.filter { $0.timestamp >= cutoff }
        guard let firstTs = recent.first?.timestamp else { return ([], []) }

        let stepDur = max(0.05, (60.0 / Double(max(40, bpm))) * 0.5)
        let safeCycle = max(4, cycleSteps)

        var motifSteps: [MotifStep] = []
        var looperEvents: [LooperNoteEvent] = []
        motifSteps.reserveCapacity(recent.count)
        looperEvents.reserveCapacity(recent.count)

        for (idx, ev) in recent.enumerated() {
            let offsetQ = ((ev.quarterTone - rootQ) % 24 + 24) % 24
            let durSec: Double
            if idx + 1 < recent.count {
                durSec = max(0.12, min(2.0, recent[idx + 1].timestamp - ev.timestamp))
            } else {
                durSec = stepDur
            }
            let durBeats = max(0.25, min(4.0, durSec / (60.0 / Double(max(40, bpm)))))
            motifSteps.append(MotifStep(offsetQ: offsetQ, beats: durBeats, velocity: ev.velocity))

            let relStep = Int(((ev.timestamp - firstTs) / stepDur).rounded()) % safeCycle
            looperEvents.append(LooperNoteEvent(stepIndex: relStep, quarterTone: ev.quarterTone, velocity: ev.velocity, durationBeats: durBeats))
        }
        return (motifSteps, looperEvents)
    }
}

// MARK: - Phase 8C: Continuous A/B Temperament Morphing Engine

public struct TemperamentMorphEngine: Codable, Hashable, Sendable {
    public var enabled: Bool
    public var profileA: TemperamentProfile
    public var profileB: TemperamentProfile
    /// 0.0 = 100% profileA, 1.0 = 100% profileB
    public var alpha: Double

    public init(
        enabled: Bool = false,
        profileA: TemperamentProfile = .cairo,
        profileB: TemperamentProfile = .istanbul53,
        alpha: Double = 0.0
    ) {
        self.enabled = enabled
        self.profileA = profileA
        self.profileB = profileB
        self.alpha = max(0.0, min(1.0, alpha))
    }

    public func morphedCentsOffset(forRelativeQ relQ: Int) -> Double {
        let a = profileA.centsOffset(forRelativeQ: relQ)
        guard enabled else { return a }
        let b = profileB.centsOffset(forRelativeQ: relQ)
        let t = max(0.0, min(1.0, alpha))
        return a + (b - a) * t
    }

    public func morphedFrequencyHz(forQuarterTone q: Double, rootQ: Int, a4Hz: Double) -> Double {
        let baseHz = MicrotonalTheory.frequencyHz(forQuarterTone: q, a4Hz: a4Hz)
        let relQ = ((Int(round(q)) - rootQ) % 24 + 24) % 24
        let cents = morphedCentsOffset(forRelativeQ: relQ)
        return baseHz * pow(2.0, cents / 1200.0)
    }

    /// Evaluates live Plomp-Levelt consonance score (0..100%) at the current morph alpha.
    public func currentConsonanceScore(rootHz: Double = 261.63, steps24: [Int]) -> Double {
        let centsOffsets = steps24.map { q in
            Double(q) * 50.0 + morphedCentsOffset(forRelativeQ: q)
        }
        return AcousticRoughnessEngine.scaleConsonanceScore(rootHz: rootHz, centsOffsets: centsOffsets)
    }
}

// MARK: - Phase 8D: Reactive Takht Companion (Waqfa Pause, Tarjama Echo & Auto-Fill)

public struct TakhtCompanionResponse: Hashable, Sendable {
    public let tarjamaNotesQ: [Int]
    public let triggerIqaFill: Bool
    public let suggestedDroneRootQ: Int?
    public let description: String
}

public final class TakhtCompanionEngine {
    public var enabled: Bool = false
    public var tarjamaEnabled: Bool = true
    public var autoFillEveryCycles: Int = 4
    public var autoDroneIntiqal: Bool = true

    public private(set) var recentNotesQ: [Int] = []
    public private(set) var lastNoteTimestamp: TimeInterval = 0
    public private(set) var cycleCounter: Int = 0

    public init() {}

    public func ingestNote(quarterTone: Int, now: TimeInterval = Date().timeIntervalSinceReferenceDate) {
        recentNotesQ.append(quarterTone)
        if recentNotesQ.count > 24 { recentNotesQ.removeFirst(recentNotesQ.count - 24) }
        lastNoteTimestamp = now
    }

    /// Checks whether a phrasing pause (waqfa >= 1.1s) occurred and generates a modal Tarjama echo response.
    public func evaluatePause(
        now: TimeInterval = Date().timeIntervalSinceReferenceDate,
        steps24: [Int],
        rootQ: Int,
        ghammazQ: Int
    ) -> TakhtCompanionResponse? {
        guard enabled, tarjamaEnabled, !recentNotesQ.isEmpty else { return nil }
        guard now - lastNoteTimestamp >= 1.1 else { return nil }

        let tail = Array(recentNotesQ.suffix(3))
        recentNotesQ.removeAll()
        let baseOct = ((tail.last ?? 120) / 24) * 24
        let ghammazNote = baseOct + ((rootQ + ghammazQ) % 24)
        let tonicNote = baseOct + (rootQ % 24)

        // Build a tasteful 3-note modal answer resolving toward tonic or ghammaz
        let firstEcho = tail.last ?? ghammazNote
        let stepMid = steps24.count > 2 ? (baseOct + ((rootQ + steps24[2]) % 24)) : ghammazNote
        let responseNotes = [firstEcho, stepMid, tonicNote]

        let suggestedRoot: Int? = autoDroneIntiqal ? (abs(firstEcho - ghammazNote) <= 1 ? (rootQ + ghammazQ) % 24 : nil) : nil
        return TakhtCompanionResponse(
            tarjamaNotesQ: responseNotes,
            triggerIqaFill: false,
            suggestedDroneRootQ: suggestedRoot,
            description: "Tarjama modal (\(responseNotes.count) notas)"
        )
    }

    /// Advances rhythmic cycle counter and signals when an automatic Iqa' fill turnaround is due.
    public func onIqaCycleBoundary() -> Bool {
        guard enabled, autoFillEveryCycles > 0 else { return false }
        cycleCounter += 1
        return (cycleCounter % autoFillEveryCycles) == 0
    }
}

// MARK: - Phase 8D: Microtonal Ornament & Articulation Lab (Zahfa, Vibrato, Mordent, Tremolo)

public enum OrnamentKind: String, CaseIterable, Identifiable, Codable, Sendable {
    case zahfaSlide = "Zahfa (Deslizamento)"
    case modalVibrato = "Vibrato Modal"
    case mordent = "Mordente Microtonal"
    case quarterToneAppoggiatura = "Apojatura de 1/4 Tom"
    case rishaTremolo = "Risha / Tremolo"

    public var id: String { rawValue }

    public var description: String {
        switch self {
        case .zahfaSlide: return "Ataque -38¢ deslizando suavemente até o grau neutro alvo."
        case .modalVibrato: return "Oscilação expressiva simétrica (±18¢ a ~5 Hz) centrada no grau."
        case .mordent: return "Toque rápido no grau superior (+150¢) retornando ao repouso."
        case .quarterToneAppoggiatura: return "Apoio breve +50¢ (1/4 de tom acima) resolvendo no grau."
        case .rishaTremolo: return "Sustentação contínua estável (±8¢) sob palhetada rápida."
        }
    }

    /// Normalized target pitch contour: (t in 0...1, centsOffset relative to target degree).
    public func targetContour(points: Int = 24) -> [(t: Double, cents: Double)] {
        let n = max(8, points)
        return (0..<n).map { i in
            let t = Double(i) / Double(n - 1)
            let c: Double
            switch self {
            case .zahfaSlide:
                c = -38.0 * exp(-t * 5.2)
            case .modalVibrato:
                c = sin(t * Double.pi * 6.0) * 18.0 * min(1.0, t * 4.0)
            case .mordent:
                c = (t > 0.15 && t < 0.35) ? 150.0 * sin(((t - 0.15) / 0.20) * Double.pi) : 0.0
            case .quarterToneAppoggiatura:
                c = t < 0.28 ? 50.0 : 50.0 * exp(-(t - 0.28) * 12.0)
            case .rishaTremolo:
                c = sin(t * Double.pi * 10.0) * 6.0
            }
            return (t, c)
        }
    }
}

public struct OrnamentEvaluationResult: Hashable, Sendable {
    public let ornament: OrnamentKind
    public let accuracyPct: Int
    public let meanCentsError: Double
    public let verdict: String
}

public enum OrnamentLabEngine {
    public static func evaluate(
        ornament: OrnamentKind,
        samples: [PitchSample],
        targetQuarterTone: Int
    ) -> OrnamentEvaluationResult {
        guard samples.count >= 4 else {
            return OrnamentEvaluationResult(
                ornament: ornament,
                accuracyPct: 0,
                meanCentsError: 0,
                verdict: "Toque ou cante o ornamento no microfone para avaliar a curva."
            )
        }
        let contour = ornament.targetContour(points: samples.count)
        var sumErr = 0.0
        for (idx, s) in samples.enumerated() {
            let actualCents = (s.quarterTone - Double(targetQuarterTone)) * 50.0 + s.centsDeviation
            // Fold octave error if player is an octave away
            let folded = actualCents.truncatingRemainder(dividingBy: 1200.0)
            let wrapped = folded > 600 ? folded - 1200 : (folded < -600 ? folded + 1200 : folded)
            sumErr += abs(wrapped - contour[idx].cents)
        }
        let meanErr = sumErr / Double(samples.count)
        let acc = Int(max(0.0, min(100.0, 100.0 - meanErr * 1.6)).rounded())
        let verdict: String
        if acc >= 85 {
            verdict = "Excelente contorno expressivo (±\(String(format: "%.1f", meanErr))¢)."
        } else if acc >= 65 {
            verdict = "Bom direcionamento — refine o ponto de repouso (±\(String(format: "%.1f", meanErr))¢)."
        } else {
            verdict = "Desvio acentuado (±\(String(format: "%.1f", meanErr))¢) — repita mais devagar."
        }
        return OrnamentEvaluationResult(ornament: ornament, accuracyPct: acc, meanCentsError: meanErr, verdict: verdict)
    }
}

// MARK: - Phase 8D: Acoustic Stage 2D Chamber Layout

public struct Stage2DPosition: Identifiable, Codable, Hashable, Sendable {
    public let id: String
    public var label: String
    /// -1.0 (left) .. 0.0 (center) .. +1.0 (right)
    public var azimuth: Double
    /// 0.0 (front/close) .. 1.0 (rear/chamber)
    public var distance: Double

    public init(id: String, label: String, azimuth: Double, distance: Double) {
        self.id = id
        self.label = label
        self.azimuth = max(-1.0, min(1.0, azimuth))
        self.distance = max(0.0, min(1.0, distance))
    }

    public static let defaultTakhtChamber: [Stage2DPosition] = [
        Stage2DPosition(id: "oud", label: "Oud / Solo", azimuth: -0.22, distance: 0.18),
        Stage2DPosition(id: "qanun", label: "Qanun / Teclas", azimuth: -0.68, distance: 0.32),
        Stage2DPosition(id: "ney", label: "Ney / Sopro", azimuth: 0.58, distance: 0.28),
        Stage2DPosition(id: "iqa", label: "Iqa' / Percussão", azimuth: 0.08, distance: 0.58),
        Stage2DPosition(id: "bass", label: "Baixo / Drone", azimuth: -0.10, distance: 0.62)
    ]
}
