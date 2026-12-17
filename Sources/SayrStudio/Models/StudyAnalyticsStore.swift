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

private struct AnalyticsPayload: Codable {
    var intonation: [IntonationSessionRecord]
    var rhythm: [RhythmSessionRecord]
}

@MainActor
public final class StudyAnalyticsStore: ObservableObject {
    @Published public private(set) var intonationSessions: [IntonationSessionRecord] = []
    @Published public private(set) var rhythmSessions: [RhythmSessionRecord] = []

    private let fileURL: URL

    public init() {
        let appSupport = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? URL(fileURLWithPath: NSTemporaryDirectory())
        let dir = appSupport.appendingPathComponent("SayrStudio", isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        self.fileURL = dir.appendingPathComponent("analytics.json")
        load()
    }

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

    private func load() {
        guard let data = try? Data(contentsOf: fileURL),
              let payload = try? JSONDecoder().decode(AnalyticsPayload.self, from: data) else {
            return
        }
        intonationSessions = payload.intonation
        rhythmSessions = payload.rhythm
    }

    private func save() {
        let payload = AnalyticsPayload(intonation: intonationSessions, rhythm: rhythmSessions)
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted]
        if let data = try? encoder.encode(payload) {
            try? data.write(to: fileURL, options: .atomic)
        }
    }
}
