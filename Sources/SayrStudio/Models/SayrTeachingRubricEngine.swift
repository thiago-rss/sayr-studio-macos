import Foundation

// MARK: - v40.0.0 · .sayrpack/v3 Teaching Rubric & Automated YIN Intonation Evaluator

public struct SayrTeachingRubric: Codable, Sendable, Equatable, Identifiable {
    public let id: String
    public let schema: String
    public let title: String
    public let teacherName: String
    public let maqamId: String
    public let rootQ: Int
    public let a4Hz: Double
    public let toleranceCents: Double
    public let neutralDegreeToleranceCents: Double
    public let targetDegreesQ: [Int]
    public let passingScorePct: Double
    public let notesMarkdown: String

    public init(
        id: String = UUID().uuidString,
        title: String,
        teacherName: String,
        maqamId: String,
        rootQ: Int = 0,
        a4Hz: Double = 440.0,
        toleranceCents: Double = 18.0,
        neutralDegreeToleranceCents: Double = 15.0,
        targetDegreesQ: [Int] = [0, 4, 7, 10, 14],
        passingScorePct: Double = 80.0,
        notesMarkdown: String = ""
    ) {
        self.id = id
        self.schema = "sayrpack/v3"
        self.title = title
        self.teacherName = teacherName
        self.maqamId = maqamId
        self.rootQ = ((rootQ % 24) + 24) % 24
        self.a4Hz = max(415.0, min(446.0, a4Hz.isFinite ? a4Hz : 440.0))
        self.toleranceCents = max(5.0, min(50.0, toleranceCents.isFinite ? toleranceCents : 18.0))
        self.neutralDegreeToleranceCents = max(5.0, min(40.0, neutralDegreeToleranceCents.isFinite ? neutralDegreeToleranceCents : 15.0))
        self.targetDegreesQ = targetDegreesQ.map { (($0 % 24) + 24) % 24 }
        self.passingScorePct = max(50.0, min(100.0, passingScorePct.isFinite ? passingScorePct : 80.0))
        self.notesMarkdown = notesMarkdown
    }
}

public struct SayrPitchObservation: Sendable, Equatable {
    public let degreeQ: Int
    public let deviationCents: Double
    public let clarity: Double

    public init(degreeQ: Int, deviationCents: Double, clarity: Double = 0.92) {
        self.degreeQ = ((degreeQ % 24) + 24) % 24
        self.deviationCents = deviationCents.isFinite ? deviationCents : 0.0
        self.clarity = max(0.0, min(1.0, clarity.isFinite ? clarity : 0.0))
    }
}

public struct SayrRubricEvaluationResult: Codable, Sendable, Equatable {
    public let rubricId: String
    public let maqamId: String
    public let validSampleCount: Int
    public let passedSampleCount: Int
    public let scorePct: Double
    public let avgAbsCents: Double
    public let neutralDegreeAvgCents: Double
    public let passed: Bool

    public init(
        rubricId: String,
        maqamId: String,
        validSampleCount: Int,
        passedSampleCount: Int,
        scorePct: Double,
        avgAbsCents: Double,
        neutralDegreeAvgCents: Double,
        passed: Bool
    ) {
        self.rubricId = rubricId
        self.maqamId = maqamId
        self.validSampleCount = validSampleCount
        self.passedSampleCount = passedSampleCount
        self.scorePct = scorePct
        self.avgAbsCents = avgAbsCents
        self.neutralDegreeAvgCents = neutralDegreeAvgCents
        self.passed = passed
    }
}

public enum SayrTeachingRubricEngine {
    /// Evaluates YIN pitch observations against a conservatory teaching rubric (strict on neutral 24-TET degrees).
    public static func evaluate(rubric: SayrTeachingRubric, observations: [SayrPitchObservation]) -> SayrRubricEvaluationResult {
        let valid = observations.filter { $0.clarity >= 0.72 && $0.deviationCents.isFinite }
        guard !valid.isEmpty else {
            return SayrRubricEvaluationResult(
                rubricId: rubric.id,
                maqamId: rubric.maqamId,
                validSampleCount: 0,
                passedSampleCount: 0,
                scorePct: 0.0,
                avgAbsCents: 0.0,
                neutralDegreeAvgCents: 0.0,
                passed: false
            )
        }

        var passedCount = 0
        var sumAbs = 0.0
        var neutralSum = 0.0
        var neutralCount = 0

        for obs in valid {
            let relQ = ((obs.degreeQ - rubric.rootQ) % 24 + 24) % 24
            let isNeutral = (relQ % 2) != 0
            let absErr = abs(obs.deviationCents)
            sumAbs += absErr
            if isNeutral {
                neutralSum += absErr
                neutralCount += 1
            }
            let limit = isNeutral ? rubric.neutralDegreeToleranceCents : rubric.toleranceCents
            if absErr <= limit {
                passedCount += 1
            }
        }

        let score = (Double(passedCount) / Double(valid.count)) * 100.0
        let avgAbs = sumAbs / Double(valid.count)
        let neutralAvg = neutralCount > 0 ? (neutralSum / Double(neutralCount)) : 0.0

        return SayrRubricEvaluationResult(
            rubricId: rubric.id,
            maqamId: rubric.maqamId,
            validSampleCount: valid.count,
            passedSampleCount: passedCount,
            scorePct: (score * 10.0).rounded() / 10.0,
            avgAbsCents: (avgAbs * 10.0).rounded() / 10.0,
            neutralDegreeAvgCents: (neutralAvg * 10.0).rounded() / 10.0,
            passed: score >= rubric.passingScorePct
        )
    }

    public static func encodeRubricJSON(_ rubric: SayrTeachingRubric) throws -> Data {
        let enc = JSONEncoder()
        enc.outputFormatting = [.prettyPrinted, .sortedKeys]
        return try enc.encode(rubric)
    }

    public static func decodeRubricJSON(_ data: Data) throws -> SayrTeachingRubric {
        try JSONDecoder().decode(SayrTeachingRubric.self, from: data)
    }
}
