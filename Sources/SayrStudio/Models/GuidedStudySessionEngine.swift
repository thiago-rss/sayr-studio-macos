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
