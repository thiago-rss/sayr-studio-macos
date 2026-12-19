import Foundation

// MARK: - Frente 4: Guided Study Session Flow (Structured 3-Phase Practice Routine)

public enum GuidedPracticePhase: String, CaseIterable, Identifiable, Codable, Sendable {
    case tuningAndDrone
    case modalSayrPhrasing
    case rhythmicIntegration

    public var id: String { rawValue }

    public var titlePt: String {
        switch self {
        case .tuningAndDrone: return "1. Afinação & Drone"
        case .modalSayrPhrasing: return "2. Trajetória Modal (Sayr)"
        case .rhythmicIntegration: return "3. Ciclo Rítmico (Iqa') & Improviso"
        }
    }

    public var focusHintPt: String {
        switch self {
        case .tuningAndDrone:
            return "Ative o drone na tônica, escute a estabilidade dos graus neutros e estabilize a mão direita."
        case .modalSayrPhrasing:
            return "Explore a célula inicial (Jins), alcance o pivô (Ghammaz) e resolva de volta à tônica."
        case .rhythmicIntegration:
            return "Integre o fraseado ao ciclo rítmico com aumento gradual de andamento e variações livres."
        }
    }

    public var defaultDurationSec: Int {
        switch self {
        case .tuningAndDrone: return 120
        case .modalSayrPhrasing: return 240
        case .rhythmicIntegration: return 240
        }
    }
}

public struct GuidedPracticeStep: Identifiable, Codable, Hashable, Sendable {
    public let id: String
    public let phase: GuidedPracticePhase
    public let title: String
    public let instruction: String
    public let durationSec: Int
    public let suggestedBpm: Int
    public let enableDrone: Bool
    public let enableIqa: Bool

    public init(
        phase: GuidedPracticePhase,
        title: String,
        instruction: String,
        durationSec: Int,
        suggestedBpm: Int,
        enableDrone: Bool,
        enableIqa: Bool
    ) {
        self.id = phase.rawValue
        self.phase = phase
        self.title = title
        self.instruction = instruction
        self.durationSec = durationSec
        self.suggestedBpm = suggestedBpm
        self.enableDrone = enableDrone
        self.enableIqa = enableIqa
    }
}

public struct GuidedStudySessionPlan: Identifiable, Codable, Hashable, Sendable {
    public let id: String
    public let entityName: String
    public let rootLabel: String
    public let iqaName: String
    public let steps: [GuidedPracticeStep]

    public var totalDurationSec: Int {
        steps.reduce(0) { $0 + $1.durationSec }
    }
}

public enum GuidedStudySessionEngine {
    public static func buildPlan(
        entityName: String,
        rootLabel: String,
        iqaName: String,
        baseBpm: Int
    ) -> GuidedStudySessionPlan {
        let safeBpm = max(54, min(180, baseBpm))
        let slowBpm = max(52, Int(Double(safeBpm) * 0.78))
        let midBpm = max(56, Int(Double(safeBpm) * 0.90))
        let steps: [GuidedPracticeStep] = [
            GuidedPracticeStep(
                phase: .tuningAndDrone,
                title: GuidedPracticePhase.tuningAndDrone.titlePt,
                instruction: "Toque notas longas sobre o drone em \(rootLabel) para calibrar os intervalos de \(entityName).",
                durationSec: GuidedPracticePhase.tuningAndDrone.defaultDurationSec,
                suggestedBpm: slowBpm,
                enableDrone: true,
                enableIqa: false
            ),
            GuidedPracticeStep(
                phase: .modalSayrPhrasing,
                title: GuidedPracticePhase.modalSayrPhrasing.titlePt,
                instruction: "Construa frases curtas em \(entityName) (\(rootLabel)), destacando a tônica e o pivô (Ghammaz) a \(midBpm) BPM.",
                durationSec: GuidedPracticePhase.modalSayrPhrasing.defaultDurationSec,
                suggestedBpm: midBpm,
                enableDrone: true,
                enableIqa: false
            ),
            GuidedPracticeStep(
                phase: .rhythmicIntegration,
                title: GuidedPracticePhase.rhythmicIntegration.titlePt,
                instruction: "Improvise sobre o ciclo \(iqaName) em \(safeBpm) BPM alternando fraseado livre e retorno à tônica \(rootLabel).",
                durationSec: GuidedPracticePhase.rhythmicIntegration.defaultDurationSec,
                suggestedBpm: safeBpm,
                enableDrone: true,
                enableIqa: true
            )
        ]
        return GuidedStudySessionPlan(
            id: "guided_\(entityName.lowercased())_\(rootLabel.lowercased())",
            entityName: entityName,
            rootLabel: rootLabel,
            iqaName: iqaName,
            steps: steps
        )
    }
}

// MARK: - Frente 4: Active Follow-Along State Machine & Adaptive Practice Engine

public struct FollowAlongEvaluation: Sendable, Equatable {
    public let matched: Bool
    public let advanced: Bool
    public let completed: Bool
    public let deltaCents: Double
    public let targetLabel: String
    public let progress: Double
    public let accuracyPct: Int
    public let streak: Int

    public init(
        matched: Bool,
        advanced: Bool,
        completed: Bool,
        deltaCents: Double,
        targetLabel: String,
        progress: Double,
        accuracyPct: Int,
        streak: Int
    ) {
        self.matched = matched
        self.advanced = advanced
        self.completed = completed
        self.deltaCents = deltaCents
        self.targetLabel = targetLabel
        self.progress = progress
        self.accuracyPct = accuracyPct
        self.streak = streak
    }
}

public struct FollowAlongSession: Sendable {
    public let etude: StudyEtude
    public let toleranceCents: Double
    public private(set) var currentNoteIndex: Int = 0
    public private(set) var hitCount: Int = 0
    public private(set) var attemptCount: Int = 0
    public private(set) var currentStreak: Int = 0
    public private(set) var bestStreak: Int = 0
    public private(set) var lastDeltaCents: Double = 0.0
    public private(set) var lastMatched: Bool = false

    public init(etude: StudyEtude, toleranceCents: Double = 28.0) {
        self.etude = etude
        self.toleranceCents = toleranceCents
    }

    public var completed: Bool {
        currentNoteIndex >= etude.notes.count
    }

    public var currentTarget: StudyEtudeNote? {
        guard !completed else { return nil }
        return etude.notes[currentNoteIndex]
    }

    public var progress: Double {
        guard !etude.notes.isEmpty else { return 1.0 }
        return Double(currentNoteIndex) / Double(etude.notes.count)
    }

    public var accuracyPct: Int {
        guard attemptCount > 0 else { return 100 }
        return Int(round(Double(hitCount) / Double(attemptCount) * 100.0))
    }

    public mutating func ingest(quarterTone: Double, centsDeviation: Double) -> FollowAlongEvaluation {
        guard let target = currentTarget else {
            return FollowAlongEvaluation(
                matched: false,
                advanced: false,
                completed: true,
                deltaCents: lastDeltaCents,
                targetLabel: etude.notes.last?.noteLabel ?? "—",
                progress: 1.0,
                accuracyPct: accuracyPct,
                streak: currentStreak
            )
        }

        let targetAbsQ = 120 + etude.rootQ + target.offsetQ
        let detectedRoundedQ = Int(round(quarterTone))
        var diffQ = ((detectedRoundedQ - targetAbsQ) % 24 + 24) % 24
        if diffQ > 12 { diffQ -= 24 }
        let deltaCents = Double(diffQ) * 50.0 + centsDeviation

        attemptCount += 1
        lastDeltaCents = deltaCents

        if abs(deltaCents) <= toleranceCents {
            hitCount += 1
            currentStreak += 1
            bestStreak = max(bestStreak, currentStreak)
            currentNoteIndex += 1
            lastMatched = true
            return FollowAlongEvaluation(
                matched: true,
                advanced: true,
                completed: completed,
                deltaCents: deltaCents,
                targetLabel: target.noteLabel,
                progress: progress,
                accuracyPct: accuracyPct,
                streak: currentStreak
            )
        } else {
            currentStreak = 0
            lastMatched = false
            return FollowAlongEvaluation(
                matched: false,
                advanced: false,
                completed: false,
                deltaCents: deltaCents,
                targetLabel: target.noteLabel,
                progress: progress,
                accuracyPct: accuracyPct,
                streak: 0
            )
        }
    }
}

public struct AdaptiveDrillRecommendation: Sendable, Equatable {
    public let maqamId: String
    public let maqamName: String
    public let rootQ: Int
    public let etudeKind: StudyEtudeKind
    public let targetBpm: Int
    public let rationalePt: String
    public let focusMetricLabel: String
    public let isFromHistory: Bool

    public init(
        maqamId: String,
        maqamName: String,
        rootQ: Int,
        etudeKind: StudyEtudeKind,
        targetBpm: Int,
        rationalePt: String,
        focusMetricLabel: String,
        isFromHistory: Bool
    ) {
        self.maqamId = maqamId
        self.maqamName = maqamName
        self.rootQ = rootQ
        self.etudeKind = etudeKind
        self.targetBpm = targetBpm
        self.rationalePt = rationalePt
        self.focusMetricLabel = focusMetricLabel
        self.isFromHistory = isFromHistory
    }
}

public enum AdaptivePracticeEngine {
    public static func recommendDrill(
        history: [IntonationSessionRecord],
        catalog: [MaqamDefinition],
        fallbackMaqamId: String,
        rootQ: Int
    ) -> AdaptiveDrillRecommendation {
        guard !history.isEmpty else {
            let fallback = catalog.first(where: { $0.id == fallbackMaqamId }) ?? catalog.first
            return AdaptiveDrillRecommendation(
                maqamId: fallback?.id ?? fallbackMaqamId,
                maqamName: fallback?.name ?? fallbackMaqamId.capitalized,
                rootQ: rootQ,
                etudeKind: .jinsArpeggio,
                targetBpm: 84,
                rationalePt: "Sem sessões registradas no Melograph ainda — comece consolidando o Jins Inferior neste maqam.",
                focusMetricLabel: "Base inicial · 84 BPM",
                isFromHistory: false
            )
        }

        let grouped = Dictionary(grouping: history, by: { $0.maqamId })
        struct Aggregate {
            let maqamId: String
            let maqamName: String
            let avgAccuracy: Double
            let avgAbsCents: Double
            let count: Int
            let compositeScore: Double
        }

        let aggregates: [Aggregate] = grouped.map { mId, records in
            let avgAcc = Double(records.reduce(0) { $0 + $1.accuracyPct }) / Double(records.count)
            let avgCents = records.reduce(0.0) { $0 + $1.avgAbsCents } / Double(records.count)
            let score = avgAcc - (avgCents * 1.5)
            let resolvedName = catalog.first(where: { $0.id == mId })?.name
                ?? records.last?.maqamName
                ?? mId.capitalized
            return Aggregate(
                maqamId: mId,
                maqamName: resolvedName,
                avgAccuracy: avgAcc,
                avgAbsCents: avgCents,
                count: records.count,
                compositeScore: score
            )
        }

        let weakest = aggregates.min { a, b in
            if abs(a.compositeScore - b.compositeScore) > 0.0001 {
                return a.compositeScore < b.compositeScore
            }
            return a.maqamId < b.maqamId
        }!

        let kind: StudyEtudeKind
        let bpm: Int
        let rationale: String
        let roundedAcc = Int(round(weakest.avgAccuracy))
        let roundedCents = Int(round(weakest.avgAbsCents))

        if weakest.avgAbsCents > 16.0 {
            kind = .zahfaOrnament
            bpm = 76
            rationale = "Desvio médio de ±\(roundedCents)¢ nas últimas sessões. Treino lento de microtons e zahfa para estabilizar a afinação."
        } else if weakest.avgAccuracy < 78.0 {
            kind = .characteristicLeap
            bpm = 84
            rationale = "Precisão média de \(roundedAcc)%. Foco nos saltos característicos e intervalos definidores do maqam."
        } else {
            kind = .sayrCadence
            bpm = 96
            rationale = "Afinação sólida (\(roundedAcc)%, ±\(roundedCents)¢). Avance para cadências completas de Sayr em andamento fluente."
        }

        return AdaptiveDrillRecommendation(
            maqamId: weakest.maqamId,
            maqamName: weakest.maqamName,
            rootQ: rootQ,
            etudeKind: kind,
            targetBpm: bpm,
            rationalePt: rationale,
            focusMetricLabel: "\(roundedAcc)% · ±\(roundedCents)¢ · \(weakest.count) sess.",
            isFromHistory: true
        )
    }
}

