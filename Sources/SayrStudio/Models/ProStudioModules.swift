import Foundation
import Combine

public struct PitchSample: Identifiable, Sendable {
    public let id = UUID()
    public let timestamp: TimeInterval
    public let frequencyHz: Double
    public let quarterTone: Double
    public let centsDeviation: Double
    public let noteLabel: String
    public let confidence: Double

    public init(
        timestamp: TimeInterval,
        frequencyHz: Double,
        quarterTone: Double,
        centsDeviation: Double,
        noteLabel: String,
        confidence: Double = 1.0
    ) {
        self.timestamp = timestamp
        self.frequencyHz = frequencyHz
        self.quarterTone = quarterTone
        self.centsDeviation = centsDeviation
        self.noteLabel = noteLabel
        self.confidence = max(0.0, min(1.0, confidence))
    }
}

// MARK: - v30.0 Multitrack Looper Engine (4 Tracks Synced to Iqa' Clock)

public struct LooperNoteEvent: Identifiable, Codable, Hashable, Sendable {
    public let id: UUID
    public var stepIndex: Int
    public var quarterTone: Int
    public var velocity: Double
    public var durationBeats: Double

    public init(id: UUID = UUID(), stepIndex: Int, quarterTone: Int, velocity: Double = 0.85, durationBeats: Double = 0.5) {
        self.id = id
        self.stepIndex = stepIndex
        self.quarterTone = quarterTone
        self.velocity = velocity
        self.durationBeats = durationBeats
    }
}

public struct LooperTrack: Identifiable, Codable, Hashable, Sendable {
    public let id: Int
    public var name: String
    public var roleBadge: String
    public var isArmed: Bool = false
    public var isMuted: Bool = false
    public var isSolo: Bool = false
    public var volume: Double = 0.90
    public var pan: Double = 0.0 // -1.0 L .. +1.0 R
    public var timbreId: String = "oud"
    public var cycleMultiplier: Int = 1 // 1x, 2x, or 4x Iqa' cycles
    public var events: [LooperNoteEvent] = []
    public var waveformBins: [Double] = Array(repeating: 0.08, count: 24)

    enum CodingKeys: String, CodingKey {
        case id, name, roleBadge, isArmed, isMuted, isSolo, volume, pan, timbreId, cycleMultiplier, events, waveformBins
    }

    public init(id: Int, name: String, roleBadge: String, timbreId: String = "oud", pan: Double = 0.0, cycleMultiplier: Int = 1) {
        self.id = id
        self.name = name
        self.roleBadge = roleBadge
        self.timbreId = timbreId
        self.pan = pan
        self.cycleMultiplier = max(1, min(4, cycleMultiplier))
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(Int.self, forKey: .id)
        name = try c.decode(String.self, forKey: .name)
        roleBadge = try c.decode(String.self, forKey: .roleBadge)
        isArmed = try c.decodeIfPresent(Bool.self, forKey: .isArmed) ?? false
        isMuted = try c.decodeIfPresent(Bool.self, forKey: .isMuted) ?? false
        isSolo = try c.decodeIfPresent(Bool.self, forKey: .isSolo) ?? false
        volume = try c.decodeIfPresent(Double.self, forKey: .volume) ?? 0.90
        pan = try c.decodeIfPresent(Double.self, forKey: .pan) ?? 0.0
        timbreId = try c.decodeIfPresent(String.self, forKey: .timbreId) ?? "oud"
        cycleMultiplier = max(1, min(4, try c.decodeIfPresent(Int.self, forKey: .cycleMultiplier) ?? 1))
        events = try c.decodeIfPresent([LooperNoteEvent].self, forKey: .events) ?? []
        waveformBins = try c.decodeIfPresent([Double].self, forKey: .waveformBins) ?? Array(repeating: 0.08, count: 24)
    }

    public mutating func rebuildWaveform(cycleSteps: Int) {
        let binsCount = 24
        var bins = Array(repeating: 0.06, count: binsCount)
        let denom = max(1, cycleSteps * max(1, cycleMultiplier))
        for ev in events {
            let idx = min(binsCount - 1, max(0, Int(Double(ev.stepIndex % denom) / Double(denom) * Double(binsCount))))
            bins[idx] = min(1.0, max(bins[idx], ev.velocity))
        }
        waveformBins = bins
    }
}

public final class MultitrackLooperEngine: ObservableObject {
    @Published public var tracks: [LooperTrack] = [
        LooperTrack(id: 0, name: "Pista 1 · Solo Oud", roleBadge: "MELODIA", timbreId: "oud", pan: -0.15),
        LooperTrack(id: 1, name: "Pista 2 · Harmonia / Qanun", roleBadge: "TAKHT", timbreId: "qanun", pan: 0.25),
        LooperTrack(id: 2, name: "Pista 3 · Bordão / Baixo", roleBadge: "GRAVE", timbreId: "sarod", pan: 0.0),
        LooperTrack(id: 3, name: "Pista 4 · Overdub Livre", roleBadge: "OVERDUB", timbreId: "ney", pan: 0.18)
    ]
    @Published public var isLooping: Bool = false
    @Published public var quantizeToBarStart: Bool = true
    @Published public var pendingRecordArmTrackId: Int? = nil
    @Published public var activeCycleSteps: Int = 8
    @Published public var activeStep: Int = 0

    private var overdubHistory: [Int: [[LooperNoteEvent]]] = [:]

    public init() {}

    private func snapshotHistory(trackId: Int) {
        guard let idx = tracks.firstIndex(where: { $0.id == trackId }) else { return }
        var stack = overdubHistory[trackId] ?? []
        stack.append(tracks[idx].events)
        if stack.count > 12 { stack.removeFirst() }
        overdubHistory[trackId] = stack
    }

    public func canUndo(trackId: Int) -> Bool {
        !(overdubHistory[trackId]?.isEmpty ?? true)
    }

    public func undoLastOverdub(trackId: Int) {
        guard let idx = tracks.firstIndex(where: { $0.id == trackId }),
              var stack = overdubHistory[trackId],
              let prev = stack.popLast() else { return }
        overdubHistory[trackId] = stack
        tracks[idx].events = prev
        tracks[idx].rebuildWaveform(cycleSteps: activeCycleSteps)
    }

    public func cycleTrackLength(trackId: Int) {
        guard let idx = tracks.firstIndex(where: { $0.id == trackId }) else { return }
        let cur = tracks[idx].cycleMultiplier
        tracks[idx].cycleMultiplier = (cur == 1) ? 2 : (cur == 2 ? 4 : 1)
        tracks[idx].rebuildWaveform(cycleSteps: activeCycleSteps)
    }

    public func transposeTrack(trackId: Int, deltaQ: Int) {
        guard let idx = tracks.firstIndex(where: { $0.id == trackId }),
              !tracks[idx].events.isEmpty else { return }
        snapshotHistory(trackId: trackId)
        for eIdx in tracks[idx].events.indices {
            tracks[idx].events[eIdx].quarterTone = max(48, min(192, tracks[idx].events[eIdx].quarterTone + deltaQ))
        }
    }

    /// Generates a 24-TET rhythmic-modal ostinato synced to the active Iqa' cycle (Qarar, Ghammaz & characteristic degree).
    public func seedModalOstinato(trackId: Int, steps24: [Int], rootQ: Int, ghammazQ: Int, cycleSteps: Int) {
        guard let idx = tracks.firstIndex(where: { $0.id == trackId }) else { return }
        activeCycleSteps = max(4, cycleSteps)
        snapshotHistory(trackId: trackId)
        let mult = max(1, tracks[idx].cycleMultiplier)
        let totalSteps = activeCycleSteps * mult
        let baseOctave = (trackId == 2) ? 96 : 120
        let safeGhammaz = ghammazQ > 0 ? ghammazQ : (steps24.count > 4 ? steps24[4] : 14)
        let charDeg = steps24.first(where: { $0 % 2 != 0 }) ?? (steps24.count > 2 ? steps24[2] : 7)
        let secondDeg = steps24.count > 1 ? steps24[1] : 4
        let patternOffsets: [Int] = (trackId == 2)
            ? [0, 0, safeGhammaz, 0]
            : [0, charDeg, safeGhammaz, secondDeg, 0, safeGhammaz, charDeg, 0]

        var generated: [LooperNoteEvent] = []
        let stride = max(1, activeCycleSteps / 4)
        var stepCursor = 0
        var pIdx = 0
        while stepCursor < totalSteps && generated.count < 128 {
            let relQ = patternOffsets[pIdx % patternOffsets.count]
            let isDownbeat = (stepCursor % activeCycleSteps) == 0
            let vel = isDownbeat ? 0.90 : 0.74
            generated.append(LooperNoteEvent(
                stepIndex: stepCursor,
                quarterTone: baseOctave + rootQ + relQ,
                velocity: vel,
                durationBeats: isDownbeat ? 0.75 : 0.5
            ))
            stepCursor += stride
            pIdx += 1
        }
        tracks[idx].events = generated
        tracks[idx].rebuildWaveform(cycleSteps: activeCycleSteps)
    }

    public func toggleArm(trackId: Int) {
        for i in tracks.indices {
            if tracks[i].id == trackId {
                tracks[i].isArmed.toggle()
                if tracks[i].isArmed && quantizeToBarStart {
                    pendingRecordArmTrackId = trackId
                } else if !tracks[i].isArmed && pendingRecordArmTrackId == trackId {
                    pendingRecordArmTrackId = nil
                }
            } else {
                tracks[i].isArmed = false
            }
        }
    }

    public func toggleMute(trackId: Int) {
        guard let idx = tracks.firstIndex(where: { $0.id == trackId }) else { return }
        tracks[idx].isMuted.toggle()
    }

    public func toggleSolo(trackId: Int) {
        guard let idx = tracks.firstIndex(where: { $0.id == trackId }) else { return }
        tracks[idx].isSolo.toggle()
    }

    public func clearTrack(trackId: Int) {
        guard let idx = tracks.firstIndex(where: { $0.id == trackId }) else { return }
        if !tracks[idx].events.isEmpty {
            snapshotHistory(trackId: trackId)
        }
        tracks[idx].events.removeAll()
        tracks[idx].rebuildWaveform(cycleSteps: activeCycleSteps)
    }

    public func clearAll() {
        for i in tracks.indices {
            if !tracks[i].events.isEmpty {
                snapshotHistory(trackId: tracks[i].id)
            }
            tracks[i].events.removeAll()
            tracks[i].rebuildWaveform(cycleSteps: activeCycleSteps)
        }
    }

    public func recordNoteIfArmed(quarterTone: Int, velocity: Double, step: Int, cycleSteps: Int, globalCycle: Int = 0) {
        activeCycleSteps = max(4, cycleSteps)
        guard let idx = tracks.firstIndex(where: { $0.isArmed }) else { return }
        if quantizeToBarStart && pendingRecordArmTrackId == tracks[idx].id && step != 0 {
            return
        }
        if pendingRecordArmTrackId == tracks[idx].id && step == 0 {
            pendingRecordArmTrackId = nil
        }
        snapshotHistory(trackId: tracks[idx].id)
        let mult = max(1, tracks[idx].cycleMultiplier)
        let cycleOffset = ((globalCycle % mult) + mult) % mult
        let localStep = ((step % activeCycleSteps) + activeCycleSteps) % activeCycleSteps
        let normStep = cycleOffset * activeCycleSteps + localStep
        tracks[idx].events.append(LooperNoteEvent(stepIndex: normStep, quarterTone: quarterTone, velocity: velocity, durationBeats: 0.5))
        if tracks[idx].events.count > 128 {
            tracks[idx].events.removeFirst()
        }
        tracks[idx].rebuildWaveform(cycleSteps: activeCycleSteps)
    }

    public func eventsToTrigger(atStep step: Int, cycleSteps: Int, globalCycle: Int = 0) -> [(track: LooperTrack, event: LooperNoteEvent)] {
        guard isLooping else { return [] }
        activeCycleSteps = max(4, cycleSteps)
        activeStep = ((step % activeCycleSteps) + activeCycleSteps) % activeCycleSteps
        if pendingRecordArmTrackId != nil && activeStep == 0 {
            pendingRecordArmTrackId = nil
        }
        let anySolo = tracks.contains { $0.isSolo }
        var out: [(LooperTrack, LooperNoteEvent)] = []
        for tr in tracks {
            if tr.isMuted { continue }
            if anySolo && !tr.isSolo { continue }
            let mult = max(1, tr.cycleMultiplier)
            let totalSteps = activeCycleSteps * mult
            let cycleOffset = ((globalCycle % mult) + mult) % mult
            let trackStep = cycleOffset * activeCycleSteps + activeStep
            for ev in tr.events where (ev.stepIndex % totalSteps) == trackStep {
                out.append((tr, ev))
            }
        }
        return out
    }
}

// MARK: - v31.0 Offline Maqam & Intiqal v2 Timeline Analyzer

public struct IntiqalTimelineSegment: Identifiable, Hashable {
    public let id: UUID
    public let startSec: Double
    public let endSec: Double
    public let maqamId: String
    public let maqamName: String
    public let jinsLabel: String
    public let confidencePct: Int
    public let isModulation: Bool

    public init(
        id: UUID = UUID(),
        startSec: Double,
        endSec: Double,
        maqamId: String,
        maqamName: String,
        jinsLabel: String,
        confidencePct: Int,
        isModulation: Bool
    ) {
        self.id = id
        self.startSec = startSec
        self.endSec = endSec
        self.maqamId = maqamId
        self.maqamName = maqamName
        self.jinsLabel = jinsLabel
        self.confidencePct = confidencePct
        self.isModulation = isModulation
    }
}

public struct JinsDwellSummary: Identifiable, Hashable {
    public let id: String
    public let jinsName: String
    public let maqamName: String
    public let durationSec: Double
    public let sharePct: Int
}

public struct IntiqalAnalysisReport: Hashable {
    public let segments: [IntiqalTimelineSegment]
    public let jinsDwell: [JinsDwellSummary]
    public let modulationCount: Int
    public let totalDurationSec: Double
}

public enum MaqamIntiqalAnalyzer {
    /// Segments a pitch contour into Sayr windows, detecting dominant Maqam/Jins and Intiqal modulation points.
    public static func analyze(
        samples: [PitchSample],
        rootQ: Int,
        catalog: [MaqamDefinition],
        windowSec: Double = 2.4
    ) -> IntiqalAnalysisReport {
        guard samples.count >= 6, !catalog.isEmpty else {
            return IntiqalAnalysisReport(segments: [], jinsDwell: [], modulationCount: 0, totalDurationSec: 0)
        }

        guard let firstSample = samples.first, let lastSample = samples.last else {
            return IntiqalAnalysisReport(segments: [], jinsDwell: [], modulationCount: 0, totalDurationSec: 0)
        }
        let t0 = firstSample.timestamp
        let tEnd = max(t0 + 0.5, lastSample.timestamp)
        let totalDur = tEnd - t0
        let win = max(1.0, min(windowSec, max(1.2, totalDur / 2.0)))

        var rawSegments: [IntiqalTimelineSegment] = []
        var cursor = t0
        while cursor < tEnd {
            let nextT = min(tEnd, cursor + win)
            let chunk = samples.filter { $0.timestamp >= cursor && $0.timestamp <= nextT }
            if chunk.count >= 3 {
                var hist = Array(repeating: 0, count: 24)
                for s in chunk {
                    let rel = ((Int(round(s.quarterTone)) - rootQ) % 24 + 24) % 24
                    hist[rel] += 1
                }
                var bestMaqam = catalog[0]
                var bestScore = -1.0
                for m in catalog {
                    let set = Set(m.steps24.map { (($0 % 24) + 24) % 24 })
                    var hits = 0
                    var emph = 0
                    for q in set where hist[q] > 0 {
                        hits += hist[q]
                        if m.emphasisSteps.contains(q) { emph += hist[q] }
                    }
                    let sc = (Double(hits) / Double(chunk.count)) + (Double(emph) / Double(chunk.count)) * 0.14
                    if sc > bestScore {
                        bestScore = sc
                        bestMaqam = m
                    }
                }
                let conf = max(15, min(100, Int(round(bestScore * 100.0))))
                rawSegments.append(IntiqalTimelineSegment(
                    startSec: max(0, cursor - t0),
                    endSec: max(0, nextT - t0),
                    maqamId: bestMaqam.id,
                    maqamName: bestMaqam.name,
                    jinsLabel: bestMaqam.lowerJins,
                    confidencePct: conf,
                    isModulation: false
                ))
            }
            cursor = nextT
        }

        // Merge consecutive identical maqam segments and flag Intiqal modulation transitions
        var merged: [IntiqalTimelineSegment] = []
        for seg in rawSegments {
            if let last = merged.last, last.maqamId == seg.maqamId {
                let updated = IntiqalTimelineSegment(
                    id: last.id,
                    startSec: last.startSec,
                    endSec: seg.endSec,
                    maqamId: last.maqamId,
                    maqamName: last.maqamName,
                    jinsLabel: last.jinsLabel,
                    confidencePct: (last.confidencePct + seg.confidencePct) / 2,
                    isModulation: last.isModulation
                )
                merged[merged.count - 1] = updated
            } else {
                let isMod = !merged.isEmpty
                merged.append(IntiqalTimelineSegment(
                    startSec: seg.startSec,
                    endSec: seg.endSec,
                    maqamId: seg.maqamId,
                    maqamName: seg.maqamName,
                    jinsLabel: seg.jinsLabel,
                    confidencePct: seg.confidencePct,
                    isModulation: isMod
                ))
            }
        }

        // Dwell time summary by Jins
        var dwellMap: [String: (jins: String, maqam: String, dur: Double)] = [:]
        for seg in merged {
            let d = max(0.1, seg.endSec - seg.startSec)
            let cur = dwellMap[seg.maqamId] ?? (seg.jinsLabel, seg.maqamName, 0.0)
            dwellMap[seg.maqamId] = (cur.jins, cur.maqam, cur.dur + d)
        }
        let sumDur = max(0.1, dwellMap.values.reduce(0.0) { $0 + $1.dur })
        let dwellList = dwellMap.map { key, val in
            JinsDwellSummary(
                id: key,
                jinsName: val.jins,
                maqamName: val.maqam,
                durationSec: val.dur,
                sharePct: max(1, min(100, Int(round((val.dur / sumDur) * 100.0))))
            )
        }.sorted { $0.durationSec > $1.durationSec }

        let mods = merged.filter(\.isModulation).count
        return IntiqalAnalysisReport(segments: merged, jinsDwell: dwellList, modulationCount: mods, totalDurationSec: totalDur)
    }
}

// MARK: - v32.0 Native MusicXML 4.0 24-TET Importer

public final class MusicXMLImporter: NSObject, XMLParserDelegate {
    private var currentElement = ""
    private var currentText = ""
    private var title: String = "Partitura MusicXML"
    private var divisions: Double = 4.0
    private var measureNumber: Int = 0
    private var inNote = false
    private var isRest = false
    private var stepChar = "C"
    private var octaveVal = 4
    private var alterVal = 0.0
    private var durationVal = 4.0

    private var currentMeasureNotes: [RepertoireNote] = []
    private var measures: [RepertoireMeasure] = []
    private var baseRootQ: Int = 0

    private var totalParsedNotes: Int = 0
    private static let maxXMLBytes = 10 * 1024 * 1024 // 10 MB DoS cap
    private static let maxMeasures = 512
    private static let maxNotes = 8192

    public static func parse(xmlString: String, fallbackTitle: String = "Partitura MusicXML", rootQ: Int = 0, maqamId: String = "rast", iqaId: String = "maqsum", bpm: Int = 104) -> RepertoirePiece? {
        guard xmlString.utf8.count <= maxXMLBytes,
              let data = xmlString.data(using: .utf8) else { return nil }
        let importer = MusicXMLImporter()
        importer.title = fallbackTitle
        importer.baseRootQ = rootQ
        let parser = XMLParser(data: data)
        // Security: disable external entity resolution & DTD expansion to prevent XXE / SSRF / Billion Laughs
        parser.shouldResolveExternalEntities = false
        parser.shouldProcessNamespaces = false
        parser.shouldReportNamespacePrefixes = false
        parser.delegate = importer
        guard parser.parse(), !importer.measures.isEmpty else { return nil }

        return RepertoirePiece(
            id: "mxml_\(UUID().uuidString.prefix(8))",
            title: importer.title,
            composer: "Importação 24-TET (.musicxml)",
            form: "MusicXML 4.0",
            maqamId: maqamId,
            rootQ: rootQ,
            iqaId: iqaId,
            bpm: bpm,
            summary: "Partitura MusicXML 4.0 importada com suporte a acidentes de quarto de tom (<alter> ±0.5 / ±1.5).",
            measures: importer.measures
        )
    }

    public func parser(_ parser: XMLParser, didStartElement elementName: String, namespaceURI: String?, qualifiedName qName: String?, attributes attributeDict: [String: String] = [:]) {
        currentElement = elementName
        currentText = ""
        if elementName == "measure" {
            guard measures.count < Self.maxMeasures else {
                parser.abortParsing()
                return
            }
            measureNumber = Int(attributeDict["number"] ?? "") ?? (measures.count + 1)
            currentMeasureNotes = []
        } else if elementName == "note" {
            inNote = true
            isRest = false
            stepChar = "C"
            octaveVal = 4
            alterVal = 0.0
            durationVal = divisions
        } else if elementName == "rest" && inNote {
            isRest = true
        }
    }

    public func parser(_ parser: XMLParser, foundCharacters string: String) {
        if currentText.count < 512 {
            currentText += string
        }
    }

    public func parser(_ parser: XMLParser, didEndElement elementName: String, namespaceURI: String?, qualifiedName qName: String?) {
        let trimmed = currentText.trimmingCharacters(in: .whitespacesAndNewlines)
        switch elementName {
        case "work-title", "movement-title":
            if !trimmed.isEmpty { title = String(trimmed.prefix(120)) }
        case "divisions":
            if let d = Double(trimmed), d.isFinite, d > 0, d <= 1024 { divisions = d }
        case "step":
            if inNote && !trimmed.isEmpty { stepChar = String(trimmed.prefix(1)).uppercased() }
        case "octave":
            if inNote, let o = Int(trimmed) { octaveVal = max(0, min(9, o)) }
        case "alter":
            if inNote, let a = Double(trimmed), a.isFinite { alterVal = max(-2.0, min(2.0, a)) }
        case "duration":
            if inNote, let d = Double(trimmed), d.isFinite, d > 0 { durationVal = min(16384.0, d) }
        case "note":
            if inNote && !isRest && totalParsedNotes < Self.maxNotes {
                let stepSemis: [String: Int] = ["C": 0, "D": 2, "E": 4, "F": 5, "G": 7, "A": 9, "B": 11]
                let semi = stepSemis[stepChar] ?? 0
                let absQ = (octaveVal + 1) * 24 + semi * 2 + Int(round(alterVal * 2.0))
                let offsetQ = max(-72, min(72, absQ - (120 + baseRootQ)))
                let beats = max(0.25, min(4.0, durationVal / max(1.0, divisions)))
                let isAccent = currentMeasureNotes.isEmpty
                currentMeasureNotes.append(RepertoireNote(offsetQ, beats, isAccent ? 0.92 : 0.78))
                totalParsedNotes += 1
            }
            inNote = false
        case "measure":
            if !currentMeasureNotes.isEmpty && measures.count < Self.maxMeasures {
                measures.append(RepertoireMeasure(id: measureNumber, sectionLabel: "Compasso \(measureNumber)", hint: "Partitura MusicXML 4.0 sincronizada ao palco.", notes: currentMeasureNotes))
            }
        default:
            break
        }
        currentText = ""
    }
}
