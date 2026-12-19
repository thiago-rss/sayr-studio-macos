import Foundation

public struct IntonationSessionRecord: Codable, Identifiable {
    public let id: UUID
    public let date: Date
    public let maqamId: String
    public let maqamName: String
    public let rootLabel: String
    public let accuracyPct: Int
    public let avgAbsCents: Double
    public let sampleCount: Int
    public let vibratoHz: Double?

    public init(
        id: UUID = UUID(),
        date: Date = Date(),
        maqamId: String,
        maqamName: String,
        rootLabel: String,
        accuracyPct: Int,
        avgAbsCents: Double,
        sampleCount: Int,
        vibratoHz: Double? = nil
    ) {
        self.id = id
        self.date = date
        self.maqamId = maqamId
        self.maqamName = maqamName
        self.rootLabel = rootLabel
        self.accuracyPct = accuracyPct
        self.avgAbsCents = avgAbsCents
        self.sampleCount = sampleCount
        self.vibratoHz = vibratoHz
    }
}

public struct RhythmSessionRecord: Codable, Identifiable {
    public let id: UUID
    public let date: Date
    public let iqaId: String
    public let iqaName: String
    public let bpm: Int
    public let accuracyPct: Int
    public let avgErrorMs: Double
    public let tapCount: Int

    public init(
        id: UUID = UUID(),
        date: Date = Date(),
        iqaId: String,
        iqaName: String,
        bpm: Int,
        accuracyPct: Int,
        avgErrorMs: Double,
        tapCount: Int
    ) {
        self.id = id
        self.date = date
        self.iqaId = iqaId
        self.iqaName = iqaName
        self.bpm = bpm
        self.accuracyPct = accuracyPct
        self.avgErrorMs = avgErrorMs
        self.tapCount = tapCount
    }
}

public enum StudyMasteryStage: String, Codable, CaseIterable, Identifiable {
    case started = "STARTED"
    case practicing = "PRACTICING"
    case mastered = "MASTERED"

    public var id: String { rawValue }

    public var labelPt: String {
        switch self {
        case .started: return "Iniciado"
        case .practicing: return "Em Prática"
        case .mastered: return "Dominado"
        }
    }

    public var sfSymbol: String {
        switch self {
        case .started: return "leaf"
        case .practicing: return "music.note"
        case .mastered: return "checkmark.seal.fill"
        }
    }

    public var reviewIntervalDays: Double {
        switch self {
        case .started: return 2.0
        case .practicing: return 4.0
        case .mastered: return 10.0
        }
    }
}

public struct LessonProgressRecord: Codable, Hashable {
    public var stage: StudyMasteryStage
    public var completed: Bool
    public var note: String
    public var sessions: Int
    public var lastPracticedAt: Date?
    public var bestAvgCents: Double?
    public var lastAvgCents: Double?

    public init(
        stage: StudyMasteryStage = .started,
        completed: Bool = false,
        note: String = "",
        sessions: Int = 0,
        lastPracticedAt: Date? = nil,
        bestAvgCents: Double? = nil,
        lastAvgCents: Double? = nil
    ) {
        self.stage = stage
        self.completed = completed
        self.note = note
        self.sessions = sessions
        self.lastPracticedAt = lastPracticedAt
        self.bestAvgCents = bestAvgCents
        self.lastAvgCents = lastAvgCents
    }
}

public struct PracticeJournal: Codable, Hashable {
    public var studyDays: [String]
    public var totalMinutes: Int
    public var totalSessions: Int
    public var lastLessonId: String?

    public init(studyDays: [String] = [], totalMinutes: Int = 0, totalSessions: Int = 0, lastLessonId: String? = nil) {
        self.studyDays = studyDays
        self.totalMinutes = totalMinutes
        self.totalSessions = totalSessions
        self.lastLessonId = lastLessonId
    }
}

public struct SpacedReviewInfo: Hashable {
    public let lessonId: String
    public let stage: StudyMasteryStage
    public let intervalDays: Double
    public let daysSince: Double?
    public let isDue: Bool
    public let overdueDays: Double
    public let nextReviewInDays: Int?
}

public enum SpacedReviewEngine {
    public static func compute(
        lessonId: String,
        record: LessonProgressRecord?,
        now: Date = Date()
    ) -> SpacedReviewInfo {
        let stage = record?.stage ?? (record?.completed == true ? .mastered : .started)
        let interval = stage.reviewIntervalDays
        guard let last = record?.lastPracticedAt else {
            return SpacedReviewInfo(
                lessonId: lessonId,
                stage: stage,
                intervalDays: interval,
                daysSince: nil,
                isDue: false,
                overdueDays: 0,
                nextReviewInDays: nil
            )
        }
        let daysSince = max(0, now.timeIntervalSince(last) / 86400.0)
        let isDue = daysSince >= interval
        let overdue = isDue ? max(0, daysSince - interval) : 0
        let nextIn = isDue ? 0 : Int(ceil(interval - daysSince))
        return SpacedReviewInfo(
            lessonId: lessonId,
            stage: stage,
            intervalDays: interval,
            daysSince: daysSince,
            isDue: isDue,
            overdueDays: overdue,
            nextReviewInDays: nextIn
        )
    }

    public static func relativeAgePt(daysSince: Double?) -> String {
        guard let d = daysSince, d.isFinite else { return "Nunca praticada" }
        let whole = Int(floor(d))
        if whole <= 0 { return "Hoje" }
        if whole == 1 { return "Ontem" }
        return "há \(whole)d"
    }
}

private struct AnalyticsPayload: Codable {
    var intonation: [IntonationSessionRecord]
    var rhythm: [RhythmSessionRecord]
    var lessonProgress: [String: LessonProgressRecord]?
    var journal: PracticeJournal?
}

@MainActor
public final class StudyAnalyticsStore: ObservableObject {
    @Published public private(set) var intonationSessions: [IntonationSessionRecord] = []
    @Published public private(set) var rhythmSessions: [RhythmSessionRecord] = []
    @Published public private(set) var lessonProgress: [String: LessonProgressRecord] = [:]
    @Published public private(set) var journal: PracticeJournal = PracticeJournal()

    private let fileURL: URL

    public init() {
        let appSupport = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? URL(fileURLWithPath: NSTemporaryDirectory())
        let dir = appSupport.appendingPathComponent("SayrStudio", isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        self.fileURL = dir.appendingPathComponent("analytics.json")
        load()
    }

    // MARK: - Deep Study Progress & Spaced Review (Web Parity v17.0)

    public func progress(for lessonId: String) -> LessonProgressRecord {
        lessonProgress[lessonId] ?? LessonProgressRecord()
    }

    public func setLessonStage(_ lessonId: String, stage: StudyMasteryStage) {
        var rec = progress(for: lessonId)
        rec.stage = stage
        if stage == .mastered { rec.completed = true }
        rec.lastPracticedAt = Date()
        lessonProgress[lessonId] = rec
        touchJournal(addMinutes: 0, countSession: false, lessonId: lessonId)
        save()
    }

    public func toggleLessonCompleted(_ lessonId: String) {
        var rec = progress(for: lessonId)
        rec.completed.toggle()
        if rec.completed && rec.stage == .started {
            rec.stage = .mastered
        }
        rec.lastPracticedAt = Date()
        lessonProgress[lessonId] = rec
        touchJournal(addMinutes: rec.completed ? 5 : 0, countSession: rec.completed, lessonId: lessonId)
        save()
    }

    public func setLessonNote(_ lessonId: String, note: String) {
        var rec = progress(for: lessonId)
        rec.note = String(note.prefix(600))
        lessonProgress[lessonId] = rec
        save()
    }

    public func recordLessonPractice(_ lessonId: String, avgCents: Double? = nil, addMinutes: Int = 5) {
        var rec = progress(for: lessonId)
        rec.sessions += 1
        rec.lastPracticedAt = Date()
        if rec.stage == .started {
            rec.stage = .practicing
        }
        if let c = avgCents, c.isFinite {
            let rounded = (c * 10.0).rounded() / 10.0
            rec.lastAvgCents = rounded
            if let best = rec.bestAvgCents {
                rec.bestAvgCents = min(best, rounded)
            } else {
                rec.bestAvgCents = rounded
            }
        }
        lessonProgress[lessonId] = rec
        touchJournal(addMinutes: addMinutes, countSession: true, lessonId: lessonId)
        save()
    }

    public func logPracticeMinutes(_ minutes: Int, lessonId: String? = nil) {
        touchJournal(addMinutes: max(1, minutes), countSession: true, lessonId: lessonId)
        save()
    }

    public func reviewInfo(for lessonId: String, now: Date = Date()) -> SpacedReviewInfo {
        SpacedReviewEngine.compute(lessonId: lessonId, record: lessonProgress[lessonId], now: now)
    }

    public func dueReviews(in lessons: [StudyDossier], now: Date = Date()) -> [(lesson: StudyDossier, info: SpacedReviewInfo)] {
        lessons.compactMap { les in
            let info = reviewInfo(for: les.id, now: now)
            return info.isDue ? (les, info) : nil
        }
        .sorted { $0.info.overdueDays > $1.info.overdueDays }
    }

    public func completedCount(in lessons: [StudyDossier]) -> Int {
        lessons.reduce(0) { acc, les in
            acc + (lessonProgress[les.id]?.completed == true ? 1 : 0)
        }
    }

    public func masteredCount(in lessons: [StudyDossier]) -> Int {
        lessons.reduce(0) { acc, les in
            acc + (lessonProgress[les.id]?.stage == .mastered ? 1 : 0)
        }
    }

    public func recommendedNextLesson(in lessons: [StudyDossier]) -> StudyDossier? {
        if let due = dueReviews(in: lessons).first {
            return due.lesson
        }
        if let lastId = journal.lastLessonId,
           let last = lessons.first(where: { $0.id == lastId }),
           lessonProgress[lastId]?.completed != true {
            return last
        }
        return lessons.first(where: { lessonProgress[$0.id]?.completed != true }) ?? lessons.first
    }

    private func touchJournal(addMinutes: Int, countSession: Bool, lessonId: String?) {
        let df = DateFormatter()
        df.dateFormat = "yyyy-MM-dd"
        let today = df.string(from: Date())
        if !journal.studyDays.contains(today) {
            journal.studyDays.append(today)
            if journal.studyDays.count > 365 {
                journal.studyDays.removeFirst(journal.studyDays.count - 365)
            }
        }
        if countSession {
            journal.totalSessions += 1
        }
        if addMinutes > 0 {
            journal.totalMinutes += addMinutes
        }
        if let id = lessonId {
            journal.lastLessonId = id
        }
    }

    // MARK: - Intonation & Rhythm Telemetry

    public func recordIntonation(
        maqamId: String,
        maqamName: String,
        rootLabel: String,
        accuracyPct: Int,
        avgAbsCents: Double,
        sampleCount: Int,
        vibratoHz: Double? = nil
    ) {
        guard sampleCount >= 4 else { return }
        let rec = IntonationSessionRecord(
            maqamId: maqamId,
            maqamName: maqamName,
            rootLabel: rootLabel,
            accuracyPct: accuracyPct,
            avgAbsCents: avgAbsCents,
            sampleCount: sampleCount,
            vibratoHz: vibratoHz
        )
        intonationSessions.insert(rec, at: 0)
        if intonationSessions.count > 120 {
            intonationSessions.removeLast(intonationSessions.count - 120)
        }
        save()
    }

    public func recordRhythm(
        iqaId: String,
        iqaName: String,
        bpm: Int,
        accuracyPct: Int,
        avgErrorMs: Double,
        tapCount: Int
    ) {
        guard tapCount >= 4 else { return }
        let rec = RhythmSessionRecord(
            iqaId: iqaId,
            iqaName: iqaName,
            bpm: bpm,
            accuracyPct: accuracyPct,
            avgErrorMs: avgErrorMs,
            tapCount: tapCount
        )
        rhythmSessions.insert(rec, at: 0)
        if rhythmSessions.count > 120 {
            rhythmSessions.removeLast(rhythmSessions.count - 120)
        }
        save()
    }

    public func intonationSummary(for maqamId: String) -> (sessions: Int, avgAccuracy: Int, bestAccuracy: Int) {
        let matching = intonationSessions.filter { $0.maqamId == maqamId }
        guard !matching.isEmpty else { return (0, 0, 0) }
        let avg = Int(round(Double(matching.reduce(0) { $0 + $1.accuracyPct }) / Double(matching.count)))
        let best = matching.map(\.accuracyPct).max() ?? 0
        return (matching.count, avg, best)
    }

    public func rhythmSummary(for iqaId: String) -> (sessions: Int, avgErrorMs: Double, bestAccuracy: Int) {
        let matching = rhythmSessions.filter { $0.iqaId == iqaId }
        guard !matching.isEmpty else { return (0, 0.0, 0) }
        let avgMs = matching.reduce(0.0) { $0 + $1.avgErrorMs } / Double(matching.count)
        let best = matching.map(\.accuracyPct).max() ?? 0
        return (matching.count, avgMs, best)
    }

    // MARK: - Student Progress Backup Export / Import (v18.0)

    public func exportBackupJSON() -> Data? {
        let payload = AnalyticsPayload(
            intonation: intonationSessions,
            rhythm: rhythmSessions,
            lessonProgress: lessonProgress,
            journal: journal
        )
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        return try? encoder.encode(payload)
    }

    @discardableResult
    public func importBackupJSON(_ data: Data) -> Bool {
        guard let payload = try? JSONDecoder().decode(AnalyticsPayload.self, from: data) else {
            return false
        }
        intonationSessions = payload.intonation
        rhythmSessions = payload.rhythm
        lessonProgress = payload.lessonProgress ?? [:]
        journal = payload.journal ?? PracticeJournal()
        save()
        return true
    }

    private func load() {
        guard let attrs = try? FileManager.default.attributesOfItem(atPath: fileURL.path),
              let size = attrs[.size] as? Int, size <= 10_485_760,
              let data = try? Data(contentsOf: fileURL),
              let payload = try? JSONDecoder().decode(AnalyticsPayload.self, from: data) else {
            return
        }
        intonationSessions = payload.intonation
        rhythmSessions = payload.rhythm
        lessonProgress = payload.lessonProgress ?? [:]
        journal = payload.journal ?? PracticeJournal()
    }

    private func save() {
        let payload = AnalyticsPayload(
            intonation: intonationSessions,
            rhythm: rhythmSessions,
            lessonProgress: lessonProgress,
            journal: journal
        )
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted]
        if let data = try? encoder.encode(payload) {
            try? data.write(to: fileURL, options: .atomic)
        }
    }
}
