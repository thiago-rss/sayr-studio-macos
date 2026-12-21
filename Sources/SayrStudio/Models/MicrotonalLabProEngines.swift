import Foundation

// MARK: - Pillar 3: Sound-Body Atmospheres (Matéria dos Sonhos)

public enum SoundBodyAtmosphere: String, CaseIterable, Identifiable, Codable, Sendable {
    case obsidianGold = "Obsidiana & Ouro"
    case blownGlass = "Vidro Soprado"
    case etherealCedar = "Cedro Etéreo"
    case silkMist = "Névoa de Seda"

    public var id: String { rawValue }

    public var shaderIndex: Float {
        switch self {
        case .obsidianGold: return 0.0
        case .blownGlass: return 1.0
        case .etherealCedar: return 2.0
        case .silkMist: return 3.0
        }
    }

    public var shortLabel: String {
        switch self {
        case .obsidianGold: return "Obsidiana"
        case .blownGlass: return "Vidro"
        case .etherealCedar: return "Cedro"
        case .silkMist: return "Seda"
        }
    }
}

// MARK: - Pillar 2: Plomp-Levelt / Sethares Acoustic Roughness Engine

public struct RoughnessPoint: Identifiable, Hashable, Sendable {
    public let id: Int
    public let cents: Double
    public let roughness: Double

    public init(id: Int, cents: Double, roughness: Double) {
        self.id = id
        self.cents = cents
        self.roughness = roughness
    }
}

public enum AcousticRoughnessEngine {
    /// Sethares / Plomp-Levelt sensory dissonance between two pure sinusoids.
    public static func sinePairRoughness(f1: Double, a1: Double, f2: Double, a2: Double) -> Double {
        let fMin = min(f1, f2)
        let fMax = max(f1, f2)
        guard fMin > 10.0, a1 > 0.0, a2 > 0.0 else { return 0.0 }
        let s = 0.24 / (0.021 * fMin + 19.0)
        let x = s * (fMax - fMin)
        let aMin = min(a1, a2)
        return aMin * (exp(-3.5 * x) - exp(-5.75 * x))
    }

    /// Sensory roughness of a dyad with harmonic timbres (e.g. Oud/Piano partials).
    public static func dyadRoughness(f1: Double, f2: Double, partials: Int = 6, rolloff: Double = 0.88) -> Double {
        guard f1 > 20.0, f2 > 20.0, partials >= 1 else { return 0.0 }
        var total = 0.0
        for i in 1...partials {
            let fi = f1 * Double(i)
            let ai = pow(rolloff, Double(i - 1))
            for j in 1...partials {
                let fj = f2 * Double(j)
                let aj = pow(rolloff, Double(j - 1))
                total += sinePairRoughness(f1: fi, a1: ai, f2: fj, a2: aj)
            }
        }
        return total
    }

    /// Evaluates the Sethares roughness curve across 0..maxCents above a tonic.
    public static func roughnessCurve(
        rootHz: Double = 261.63,
        steps: Int = 96,
        maxCents: Double = 1200.0,
        partials: Int = 6
    ) -> [RoughnessPoint] {
        let safeSteps = max(12, steps)
        var raw: [Double] = []
        raw.reserveCapacity(safeSteps + 1)
        var peak = 1e-6
        for i in 0...safeSteps {
            let c = (Double(i) / Double(safeSteps)) * maxCents
            let f2 = rootHz * pow(2.0, c / 1200.0)
            let r = dyadRoughness(f1: rootHz, f2: f2, partials: partials)
            raw.append(r)
            if r > peak { peak = r }
        }
        return raw.enumerated().map { idx, val in
            RoughnessPoint(
                id: idx,
                cents: (Double(idx) / Double(safeSteps)) * maxCents,
                roughness: min(1.0, val / peak)
            )
        }
    }

    /// Computes an overall consonance index (0..100%) for a scale defined by cents offsets.
    public static func scaleConsonanceScore(rootHz: Double = 261.63, centsOffsets: [Double], partials: Int = 6) -> Double {
        let filtered = centsOffsets.filter { $0 > 5.0 && $0 < 1195.0 }
        guard !filtered.isEmpty else { return 100.0 }
        let refMax = max(1e-6, dyadRoughness(f1: rootHz, f2: rootHz * pow(2.0, 70.0 / 1200.0), partials: partials))
        var sum = 0.0
        for c in filtered {
            let f2 = rootHz * pow(2.0, c / 1200.0)
            sum += dyadRoughness(f1: rootHz, f2: f2, partials: partials)
        }
        let avgNorm = min(1.0, (sum / Double(filtered.count)) / refMax)
        return max(0.0, min(100.0, (1.0 - avgNorm) * 100.0))
    }
}

// MARK: - Pillar 2: 2D Just Intonation Lattice (Tonnetz)

public struct JustLatticeNode: Identifiable, Hashable, Sendable {
    public let id: String
    public let x: Int // 3-limit fifth axis (3^x)
    public let y: Int // 5-limit major third axis (5^y)
    public let numerator: Int
    public let denominator: Int
    public let ratio: Double
    public let cents: Double
    public let ratioLabel: String

    public init(x: Int, y: Int, numerator: Int, denominator: Int, ratio: Double, cents: Double) {
        self.id = "\(x)_\(y)"
        self.x = x
        self.y = y
        self.numerator = numerator
        self.denominator = denominator
        self.ratio = ratio
        self.cents = cents
        self.ratioLabel = "\(numerator)/\(denominator)"
    }
}

public enum JustIntonationLattice {
    private static func gcd(_ a: Int, _ b: Int) -> Int {
        var x = abs(a), y = abs(b)
        while y != 0 {
            let t = x % y
            x = y
            y = t
        }
        return max(1, x)
    }

    /// Computes exact octave-reduced 5-limit ratio for (3^x * 5^y) in [1, 2).
    public static func node(x: Int, y: Int) -> JustLatticeNode {
        var num = 1
        var den = 1
        if x > 0 { for _ in 0..<x { num *= 3 } } else if x < 0 { for _ in 0..<(-x) { den *= 3 } }
        if y > 0 { for _ in 0..<y { num *= 5 } } else if y < 0 { for _ in 0..<(-y) { den *= 5 } }

        while Double(num) / Double(den) >= 2.0 { den *= 2 }
        while Double(num) / Double(den) < 1.0 { num *= 2 }
        let g = gcd(num, den)
        num /= g
        den /= g
        let r = Double(num) / Double(den)
        let c = 1200.0 * log2(r)
        return JustLatticeNode(x: x, y: y, numerator: num, denominator: den, ratio: r, cents: c)
    }

    public static func grid(radiusX: Int = 2, radiusY: Int = 2) -> [JustLatticeNode] {
        var nodes: [JustLatticeNode] = []
        for y in (-radiusY...radiusY).reversed() {
            for x in -radiusX...radiusX {
                nodes.append(node(x: x, y: y))
            }
        }
        return nodes
    }

    /// Exports a selection of lattice nodes as a valid Scala `.scl` text file.
    public static func exportScalaSCL(name: String, nodes: [JustLatticeNode]) -> String {
        var unique = Array(Set(nodes.filter { $0.cents > 0.5 && $0.cents < 1199.5 }))
        unique.sort { $0.cents < $1.cents }
        var lines: [String] = [
            "! \(name.replacingOccurrences(of: " ", with: "_")).scl",
            "! Generated by Sayr Audio Labs — 2D Just Intonation Tonnetz",
            name,
            " \(unique.count + 1)",
            "!"
        ]
        for n in unique {
            lines.append(" \(n.numerator)/\(n.denominator)")
        }
        lines.append(" 2/1")
        return lines.joined(separator: "\n") + "\n"
    }
}

// MARK: - Pillar 4: Iqa' Section Arranger & Standard MIDI File (.mid) Exporter

public enum IqaCulturalSwingPreset: String, CaseIterable, Identifiable, Codable, Sendable {
    case straight = "Reto (Clássico)"
    case baladiEgypt = "Baladi Egípcio"
    case aksakTurkey = "Aksak Turco"
    case khalijiGulf = "Khaliji (Golfo)"

    public var id: String { rawValue }

    public var shortLabel: String {
        switch self {
        case .straight: return "Reto"
        case .baladiEgypt: return "Baladi"
        case .aksakTurkey: return "Aksak"
        case .khalijiGulf: return "Khaliji"
        }
    }

    public func timingOffsetFraction(step: Int, totalSteps: Int) -> Double {
        guard totalSteps > 1 else { return 0.0 }
        let idx = ((step % totalSteps) + totalSteps) % totalSteps
        switch self {
        case .straight:
            return 0.0
        case .baladiEgypt:
            if idx == 1 { return 0.075 }
            if idx == 3 { return 0.055 }
            if idx == totalSteps - 1 { return 0.040 }
            return 0.0
        case .aksakTurkey:
            if idx % 3 == 2 { return 0.085 }
            if idx == totalSteps - 2 { return 0.060 }
            return 0.0
        case .khalijiGulf:
            if idx % 2 == 1 { return 0.095 }
            if idx == 2 { return 0.035 }
            return 0.0
        }
    }
}

public struct IqaSectionItem: Identifiable, Codable, Hashable, Sendable {
    public let id: String
    public var label: String
    public var iqaId: String
    public var repeats: Int
    public var bpmOffset: Int

    public init(id: String = UUID().uuidString, label: String, iqaId: String, repeats: Int = 2, bpmOffset: Int = 0) {
        self.id = id
        self.label = label
        self.iqaId = iqaId
        self.repeats = max(1, min(16, repeats))
        self.bpmOffset = max(-40, min(40, bpmOffset))
    }
}

public struct IqaSectionArranger: Codable, Hashable, Sendable {
    public var sections: [IqaSectionItem]

    public init(sections: [IqaSectionItem] = [
        IqaSectionItem(id: "sec-intro", label: "Intro", iqaId: "maqsum", repeats: 1, bpmOffset: -6),
        IqaSectionItem(id: "sec-a", label: "Ciclo A", iqaId: "maqsum", repeats: 2, bpmOffset: 0),
        IqaSectionItem(id: "sec-fill", label: "Virada", iqaId: "baladi", repeats: 1, bpmOffset: 4),
        IqaSectionItem(id: "sec-b", label: "Ciclo B", iqaId: "saidi", repeats: 2, bpmOffset: 6)
    ]) {
        self.sections = sections
    }

    public var totalCycles: Int {
        sections.reduce(0) { $0 + max(1, $1.repeats) }
    }

    /// Resolves a zero-based global cycle index into the active section and repeat index.
    public func section(forGlobalCycle cycleIndex: Int) -> (section: IqaSectionItem, sectionIndex: Int, repeatIndex: Int)? {
        guard !sections.isEmpty else { return nil }
        let total = max(1, totalCycles)
        var cursor = ((cycleIndex % total) + total) % total
        for (idx, sec) in sections.enumerated() {
            let reps = max(1, sec.repeats)
            if cursor < reps {
                return (sec, idx, cursor)
            }
            cursor -= reps
        }
        return (sections[0], 0, 0)
    }
}

public enum IqaMidiExporter {
    private static func appendVLQ(_ value: UInt32, to data: inout Data) {
        var buffer = value & 0x7F
        var v = value >> 7
        var bytes: [UInt8] = [UInt8(buffer)]
        while v > 0 {
            buffer = (v & 0x7F) | 0x80
            bytes.append(UInt8(buffer))
            v >>= 7
        }
        for b in bytes.reversed() {
            data.append(b)
        }
    }

    private static func appendBE16(_ v: UInt16, to data: inout Data) {
        data.append(UInt8((v >> 8) & 0xFF))
        data.append(UInt8(v & 0xFF))
    }

    private static func appendBE32(_ v: UInt32, to data: inout Data) {
        data.append(UInt8((v >> 24) & 0xFF))
        data.append(UInt8((v >> 16) & 0xFF))
        data.append(UInt8((v >> 8) & 0xFF))
        data.append(UInt8(v & 0xFF))
    }

    /// Exports an Iqa' beat pattern into a valid Standard MIDI File (SMF Format 0, Channel 10 Percussion).
    public static func exportStandardMidiFile(
        name: String,
        beats: [IqaBeatKind],
        bpm: Int,
        swingAmount: Double = 0.0,
        cycles: Int = 4,
        includeRiqq: Bool = true
    ) -> Data {
        let ppqn: UInt16 = 480
        let stepTicks = UInt32(ppqn / 2) // eighth-note grid
        let clampedBpm = max(40, min(240, bpm))
        let usPerQuarter = UInt32(60_000_000 / clampedBpm)
        let clampedSwing = max(0.0, min(0.35, swingAmount))

        struct RawEvent {
            let tick: UInt32
            let bytes: [UInt8]
        }

        var events: [RawEvent] = []
        let safeName = Array(name.utf8.prefix(48))
        events.append(RawEvent(tick: 0, bytes: [0xFF, 0x03, UInt8(safeName.count)] + safeName))
        events.append(RawEvent(tick: 0, bytes: [
            0xFF, 0x51, 0x03,
            UInt8((usPerQuarter >> 16) & 0xFF),
            UInt8((usPerQuarter >> 8) & 0xFF),
            UInt8(usPerQuarter & 0xFF)
        ]))

        let totalSteps = max(1, beats.count) * max(1, cycles)
        for s in 0..<totalSteps {
            let idx = s % max(1, beats.count)
            let kind = beats.isEmpty ? .rest : beats[idx]
            let swingShift = (idx % 2 == 1) ? UInt32(Double(stepTicks) * clampedSwing) : 0
            let tOn = UInt32(s) * stepTicks + swingShift
            let tOff = tOn + max(40, stepTicks / 2)

            if kind != .rest {
                let note: UInt8
                let vel: UInt8
                switch kind {
                case .dum: note = 64; vel = 112 // Low Conga / Dum
                case .tak: note = 63; vel = 100 // Open Hi Conga / Tak
                case .ka:  note = 62; vel = 82  // Mute Hi Conga / Ka
                case .rest: note = 0; vel = 0
                }
                events.append(RawEvent(tick: tOn, bytes: [0x99, note, vel]))
                events.append(RawEvent(tick: tOff, bytes: [0x89, note, 0x00]))
            }
            if includeRiqq && idx % 2 == 0 {
                let rVel: UInt8 = idx == 0 ? 86 : 64
                events.append(RawEvent(tick: tOn, bytes: [0x99, 54, rVel])) // Tambourine / Riqq
                events.append(RawEvent(tick: tOn + 60, bytes: [0x89, 54, 0x00]))
            }
        }

        events.sort { $0.tick < $1.tick }
        var track = Data()
        var lastTick: UInt32 = 0
        for ev in events {
            let delta = ev.tick >= lastTick ? (ev.tick - lastTick) : 0
            appendVLQ(delta, to: &track)
            track.append(contentsOf: ev.bytes)
            lastTick = ev.tick
        }
        appendVLQ(stepTicks, to: &track)
        track.append(contentsOf: [0xFF, 0x2F, 0x00]) // End of Track

        var smf = Data()
        smf.append(contentsOf: "MThd".utf8)
        appendBE32(6, to: &smf)
        appendBE16(0, to: &smf) // Format 0
        appendBE16(1, to: &smf) // 1 Track
        appendBE16(ppqn, to: &smf)
        smf.append(contentsOf: "MTrk".utf8)
        appendBE32(UInt32(track.count), to: &smf)
        smf.append(track)
        return smf
    }

    /// Exports the full multi-section IqaSectionArranger (Intro -> A -> Virada -> B) into a single SMF Format 0 MIDI file with per-section tempo changes.
    public static func exportArrangerStandardMidiFile(
        arranger: IqaSectionArranger,
        catalog: [IqaPattern],
        baseBpm: Int,
        swingAmount: Double = 0.0,
        includeRiqq: Bool = true
    ) -> Data {
        let ppqn: UInt16 = 480
        let stepTicks = UInt32(ppqn / 2)
        let clampedSwing = max(0.0, min(0.35, swingAmount))
        let fallbackBeats: [IqaBeatKind] = catalog.first?.beats ?? [.dum, .tak, .rest, .tak, .dum, .rest, .tak, .rest]

        struct ArrEvent {
            let tick: UInt32
            let bytes: [UInt8]
        }

        var events: [ArrEvent] = []
        let titleBytes = Array("Sayr Arranger".utf8)
        events.append(ArrEvent(tick: 0, bytes: [0xFF, 0x03, UInt8(min(127, titleBytes.count))] + titleBytes.prefix(127)))

        var currentTick: UInt32 = 0
        for sec in arranger.sections {
            let secBpm = max(40, min(240, baseBpm + sec.bpmOffset))
            let usPerQuarter = UInt32(60_000_000 / secBpm)
            events.append(ArrEvent(tick: currentTick, bytes: [
                0xFF, 0x51, 0x03,
                UInt8((usPerQuarter >> 16) & 0xFF),
                UInt8((usPerQuarter >> 8) & 0xFF),
                UInt8(usPerQuarter & 0xFF)
            ]))
            let marker = Array(sec.label.utf8)
            events.append(ArrEvent(tick: currentTick, bytes: [0xFF, 0x06, UInt8(min(127, marker.count))] + marker.prefix(127)))

            let beats = catalog.first(where: { $0.id == sec.iqaId })?.beats ?? fallbackBeats
            let stepCount = max(1, beats.count)
            for _ in 0..<max(1, sec.repeats) {
                for s in 0..<stepCount {
                    let swingOffset: UInt32 = (s % 2 == 1) ? UInt32(Double(stepTicks) * clampedSwing) : 0
                    let onTick = currentTick + swingOffset
                    let offTick = onTick + max(40, stepTicks / 2)
                    let kind = beats[s]
                    if kind != .rest {
                        let note: UInt8
                        let vel: UInt8
                        switch kind {
                        case .dum: note = 36; vel = 112
                        case .tak: note = 38; vel = 96
                        case .ka: note = 42; vel = 82
                        case .rest: note = 0; vel = 0
                        }
                        events.append(ArrEvent(tick: onTick, bytes: [0x99, note, vel]))
                        events.append(ArrEvent(tick: offTick, bytes: [0x89, note, 0]))
                    }
                    if includeRiqq && s % 2 == 0 {
                        events.append(ArrEvent(tick: onTick, bytes: [0x99, 54, 64]))
                        events.append(ArrEvent(tick: offTick, bytes: [0x89, 54, 0]))
                    }
                    currentTick += stepTicks
                }
            }
        }

        events.sort { $0.tick < $1.tick }
        var track = Data()
        var lastTick: UInt32 = 0
        for ev in events {
            let delta = ev.tick >= lastTick ? (ev.tick - lastTick) : 0
            lastTick = ev.tick
            appendVLQ(delta, to: &track)
            track.append(contentsOf: ev.bytes)
        }
        appendVLQ(0, to: &track)
        track.append(contentsOf: [0xFF, 0x2F, 0x00])

        var data = Data()
        data.append(contentsOf: [0x4D, 0x54, 0x68, 0x64])
        appendBE32(6, to: &data)
        appendBE16(0, to: &data)
        appendBE16(1, to: &data)
        appendBE16(ppqn, to: &data)
        data.append(contentsOf: [0x4D, 0x54, 0x72, 0x6B])
        appendBE32(UInt32(track.count), to: &data)
        data.append(track)
        return data
    }
}

// MARK: - Pillar 5: Realtime Maqam Detector & Intiqal Modulation Graph

public enum RegionalIntonationSchool: String, CaseIterable, Identifiable, Codable, Sendable {
    case cairo = "Cairo (24-TET)"
    case istanbul = "Istambul (53-TET)"
    case tehran = "Teerã (Dastgah)"

    public var id: String { rawValue }

    /// Expected cents shift on neutral 3/4-tone degrees (odd quarter-tone indices) relative to pure 24-TET.
    public var neutralDegreeOffsetCents: Double {
        switch self {
        case .cairo: return 0.0
        case .istanbul: return 14.0
        case .tehran: return -16.0
        }
    }
}

public struct MaqamMatchCandidate: Identifiable, Hashable, Sendable {
    public let id: String
    public let maqamId: String
    public let name: String
    public let confidence: Double // 0..1
    public let matchedDegrees: Int
    public let totalDegrees: Int
    public let regionalNote: String
}

public final class RealtimeMaqamDetector {
    /// 24-TET pitch-class energy histogram (0..23 quarter-tones)
    public private(set) var histogram24: [Double] = Array(repeating: 0.0, count: 24)
    public private(set) var totalSamples: Int = 0
    public var school: RegionalIntonationSchool = .cairo

    public init(school: RegionalIntonationSchool = .cairo) {
        self.school = school
    }

    public func reset() {
        for i in 0..<24 { histogram24[i] = 0.0 }
        totalSamples = 0
    }

    public func ingest(quarterTone: Double, centsDeviation: Double = 0.0, weight: Double = 1.0) {
        guard quarterTone.isFinite, weight > 0 else { return }
        for i in 0..<24 { histogram24[i] *= 0.992 }
        let qRounded = Int(round(quarterTone))
        let pc = ((qRounded % 24) + 24) % 24
        // Weight slightly higher when cents match the active regional school
        let expectedOffset = (pc % 2 != 0) ? school.neutralDegreeOffsetCents : 0.0
        let err = abs(centsDeviation - expectedOffset)
        let fitBoost = max(0.35, 1.0 - (err / 55.0))
        histogram24[pc] += weight * fitBoost
        totalSamples += 1
    }

    public func topMatches(catalog: [MaqamDefinition], rootQ: Int, limit: Int = 3) -> [MaqamMatchCandidate] {
        let totalEnergy = histogram24.reduce(0.0, +)
        guard totalEnergy > 0.25 else { return [] }

        var results: [MaqamMatchCandidate] = []
        let rNorm = ((rootQ % 24) + 24) % 24
        for m in catalog {
            let scalePCs = Set(m.steps24.map { (rNorm + $0) % 24 })
            guard !scalePCs.isEmpty else { continue }
            var inScaleEnergy = 0.0
            var matchedDegs = 0
            for pc in scalePCs {
                let e = histogram24[pc]
                inScaleEnergy += e
                if e > totalEnergy * 0.035 { matchedDegs += 1 }
            }
            let precision = inScaleEnergy / totalEnergy
            let coverage = Double(matchedDegs) / Double(max(1, scalePCs.count))
            let score = min(1.0, precision * 0.72 + coverage * 0.28)
            results.append(MaqamMatchCandidate(
                id: m.id,
                maqamId: m.id,
                name: m.name,
                confidence: score,
                matchedDegrees: matchedDegs,
                totalDegrees: scalePCs.count,
                regionalNote: school.rawValue
            ))
        }
        results.sort { $0.confidence > $1.confidence }
        return Array(results.prefix(max(1, limit)))
    }
}

public struct IntiqalBridge: Identifiable, Hashable, Sendable {
    public let id: String
    public let targetMaqamId: String
    public let targetName: String
    public let pivotDegreeOffset24: Int
    public let pivotLabel: String
    public let sharedDegreeCount: Int
    public let bridgeSequenceQ: [Int]
}

public enum IntiqalModulationGraph {
    /// Finds musical Intiqal (modulation) bridges sharing pivot degrees (Ghammaz / common tones) with the current Maqam.
    public static func bridges(
        from source: MaqamDefinition,
        rootQ: Int,
        catalog: [MaqamDefinition],
        limit: Int = 5
    ) -> [IntiqalBridge] {
        let srcSet = Set(source.steps24.map { $0 % 24 })
        let baseQ = 96 + rootQ
        var bridges: [IntiqalBridge] = []

        for candidate in catalog where candidate.id != source.id {
            let dstSet = Set(candidate.steps24.map { $0 % 24 })
            let shared = srcSet.intersection(dstSet)
            guard shared.count >= 4 else { continue }
            // Prefer classic Ghammaz pivots (4th=10q, 5th=14q, 3rd=6/7/8q)
            let preferredPivots = [10, 14, 7, 6, 8, 12, 0]
            let pivot = preferredPivots.first(where: { shared.contains($0) }) ?? (shared.sorted().first ?? 0)
            let pivotName = MicrotonalTheory.noteLabel(forQuarterTone: baseQ + pivot)
            // Build a 6-note audible modulation bridge: Source root -> Source approach -> Pivot -> Target color notes
            let srcApproach = source.steps24.first(where: { $0 > 0 && $0 < pivot }) ?? (source.steps24.dropFirst().first ?? 4)
            let targetAfter = candidate.steps24.filter { $0 > pivot }.prefix(2)
            var seq = [baseQ, baseQ + srcApproach, baseQ + pivot]
            for t in targetAfter { seq.append(baseQ + t) }
            seq.append(baseQ + pivot)
            bridges.append(IntiqalBridge(
                id: "\(source.id)->\(candidate.id)",
                targetMaqamId: candidate.id,
                targetName: candidate.name,
                pivotDegreeOffset24: pivot,
                pivotLabel: "Pivô \(pivotName) (+\(pivot)q)",
                sharedDegreeCount: shared.count,
                bridgeSequenceQ: seq
            ))
        }
        bridges.sort { $0.sharedDegreeCount > $1.sharedDegreeCount }
        return Array(bridges.prefix(max(1, limit)))
    }
}

// MARK: - Pillar 6: Microtonal Ear Trainer Engine & Unified .sayrproj Codec

public enum EarDrillCategory: String, CaseIterable, Identifiable, Codable, Sendable {
    case jins = "Jins"
    case maqam = "Maqam"
    case iqa = "Iqa'"
    case fineCents = "Afinação Fina"

    public var id: String { rawValue }
}

public struct EarDrillQuestion: Identifiable, Hashable, Sendable {
    public let id: String
    public let category: EarDrillCategory
    public let prompt: String
    public let options: [String]
    public let correctIndex: Int
    public let notesQ: [Int]
    public let centsShift: Double
    public let iqaId: String?
}

public struct MicrotonalEarTrainerEngine: Sendable {
    public private(set) var attempts: Int = 0
    public private(set) var correctCount: Int = 0
    public private(set) var streak: Int = 0
    public private(set) var currentQuestion: EarDrillQuestion?

    public init() {}

    public var accuracyPercent: Int {
        guard attempts > 0 else { return 0 }
        return Int(round((Double(correctCount) / Double(attempts)) * 100.0))
    }

    public var adaptiveCentsTolerance: Double {
        if streak >= 6 { return 10.0 }
        if streak >= 3 { return 18.0 }
        return 28.0
    }

    public mutating func nextQuestion(category: EarDrillCategory, rootQ: Int, seed: Int? = nil) -> EarDrillQuestion {
        let baseQ = 96 + rootQ
        let rngVal = abs(seed ?? Int.random(in: 0..<100_000))
        let q: EarDrillQuestion

        switch category {
        case .jins:
            let pool: [(String, [Int])] = [
                ("Jins Rast", [0, 4, 7, 10]),
                ("Jins Bayati", [0, 3, 6, 10]),
                ("Jins Hijaz", [0, 2, 8, 10]),
                ("Jins Nahawand", [0, 4, 6, 10]),
                ("Jins Kurd", [0, 2, 6, 10]),
                ("Jins Saba", [0, 3, 6, 8])
            ]
            let idx = rngVal % pool.count
            let correct = pool[idx]
            var opts = [correct.0]
            for offset in 1..<pool.count where opts.count < 4 {
                opts.append(pool[(idx + offset) % pool.count].0)
            }
            let rot = rngVal % opts.count
            let rotated = Array(opts[rot...]) + Array(opts[..<rot])
            let correctIdx = rotated.firstIndex(of: correct.0) ?? 0
            q = EarDrillQuestion(
                id: UUID().uuidString,
                category: .jins,
                prompt: "Qual Jins (tetracorde) acabou de soar?",
                options: rotated,
                correctIndex: correctIdx,
                notesQ: correct.1.map { baseQ + $0 },
                centsShift: 0.0,
                iqaId: nil
            )

        case .maqam:
            let pool = Array(MicrotonalTheory.maqamat.prefix(8))
            let idx = rngVal % max(1, pool.count)
            let correct = pool[idx]
            var opts = [correct.name]
            for offset in 1..<pool.count where opts.count < 4 {
                opts.append(pool[(idx + offset) % pool.count].name)
            }
            let rot = rngVal % opts.count
            let rotated = Array(opts[rot...]) + Array(opts[..<rot])
            let correctIdx = rotated.firstIndex(of: correct.name) ?? 0
            q = EarDrillQuestion(
                id: UUID().uuidString,
                category: .maqam,
                prompt: "Identifique o Maqam da frase modal:",
                options: rotated,
                correctIndex: correctIdx,
                notesQ: correct.steps24.prefix(6).map { baseQ + $0 },
                centsShift: 0.0,
                iqaId: nil
            )

        case .iqa:
            let pool = Array(MicrotonalTheory.iqaPatterns.prefix(6))
            let idx = rngVal % max(1, pool.count)
            let correct = pool[idx]
            var opts = [correct.name]
            for offset in 1..<pool.count where opts.count < 4 {
                opts.append(pool[(idx + offset) % pool.count].name)
            }
            let rot = rngVal % opts.count
            let rotated = Array(opts[rot...]) + Array(opts[..<rot])
            let correctIdx = rotated.firstIndex(of: correct.name) ?? 0
            q = EarDrillQuestion(
                id: UUID().uuidString,
                category: .iqa,
                prompt: "Qual ciclo rítmico (Iqa') está tocando?",
                options: rotated,
                correctIndex: correctIdx,
                notesQ: [],
                centsShift: 0.0,
                iqaId: correct.id
            )

        case .fineCents:
            let shiftMag = adaptiveCentsTolerance
            let modes: [(String, Double)] = [
                ("Baixo (-\(Int(shiftMag))¢)", -shiftMag),
                ("Justo (0¢)", 0.0),
                ("Alto (+\(Int(shiftMag))¢)", shiftMag)
            ]
            let idx = rngVal % modes.count
            q = EarDrillQuestion(
                id: UUID().uuidString,
                category: .fineCents,
                prompt: "A segunda nota está mais baixa, justa ou mais alta que o alvo?",
                options: modes.map(\.0),
                correctIndex: idx,
                notesQ: [baseQ, baseQ + 7],
                centsShift: modes[idx].1,
                iqaId: nil
            )
        }
        currentQuestion = q
        return q
    }

    @discardableResult
    public mutating func submitAnswer(optionIndex: Int) -> Bool {
        guard let q = currentQuestion else { return false }
        attempts += 1
        let isRight = (optionIndex == q.correctIndex)
        if isRight {
            correctCount += 1
            streak += 1
        } else {
            streak = 0
        }
        return isRight
    }
}

public struct SayrFXRackSettings: Codable, Hashable, Sendable {
    public var delayMix: Double
    public var delayTimeMs: Double
    public var delayFeedback: Double
    public var chorusMix: Double
    public var saturationDrive: Double
    public var shimmerMix: Double
    // Phase 7B: Rack FX v2 + Modulation Engine (backward-compatible defaults)
    public var svfMode: Int // 0=Off, 1=LP, 2=BP, 3=HP
    public var svfCutoffHz: Double
    public var svfResonance: Double
    public var phaserMix: Double
    public var tremoloDepth: Double
    public var tremoloRateHz: Double
    public var springMix: Double
    public var lfoRateHz: Double
    public var lfoToFilter: Double
    public var envToFilter: Double
    public var tremoloStereoSpread: Double
    public var duckShimmer: Double

    public init(
        delayMix: Double = 0.0,
        delayTimeMs: Double = 340.0,
        delayFeedback: Double = 0.36,
        chorusMix: Double = 0.0,
        saturationDrive: Double = 0.0,
        shimmerMix: Double = 0.0,
        svfMode: Int = 0,
        svfCutoffHz: Double = 6200.0,
        svfResonance: Double = 1.1,
        phaserMix: Double = 0.0,
        tremoloDepth: Double = 0.0,
        tremoloRateHz: Double = 4.2,
        springMix: Double = 0.0,
        lfoRateHz: Double = 0.65,
        lfoToFilter: Double = 0.0,
        envToFilter: Double = 0.0,
        tremoloStereoSpread: Double = 0.65,
        duckShimmer: Double = 0.0
    ) {
        self.delayMix = delayMix
        self.delayTimeMs = delayTimeMs
        self.delayFeedback = delayFeedback
        self.chorusMix = chorusMix
        self.saturationDrive = saturationDrive
        self.shimmerMix = shimmerMix
        self.svfMode = svfMode
        self.svfCutoffHz = svfCutoffHz
        self.svfResonance = svfResonance
        self.phaserMix = phaserMix
        self.tremoloDepth = tremoloDepth
        self.tremoloRateHz = tremoloRateHz
        self.springMix = springMix
        self.lfoRateHz = lfoRateHz
        self.lfoToFilter = lfoToFilter
        self.envToFilter = envToFilter
        self.tremoloStereoSpread = tremoloStereoSpread
        self.duckShimmer = duckShimmer
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        delayMix = try c.decodeIfPresent(Double.self, forKey: .delayMix) ?? 0.0
        delayTimeMs = try c.decodeIfPresent(Double.self, forKey: .delayTimeMs) ?? 340.0
        delayFeedback = try c.decodeIfPresent(Double.self, forKey: .delayFeedback) ?? 0.36
        chorusMix = try c.decodeIfPresent(Double.self, forKey: .chorusMix) ?? 0.0
        saturationDrive = try c.decodeIfPresent(Double.self, forKey: .saturationDrive) ?? 0.0
        shimmerMix = try c.decodeIfPresent(Double.self, forKey: .shimmerMix) ?? 0.0
        svfMode = try c.decodeIfPresent(Int.self, forKey: .svfMode) ?? 0
        svfCutoffHz = try c.decodeIfPresent(Double.self, forKey: .svfCutoffHz) ?? 6200.0
        svfResonance = try c.decodeIfPresent(Double.self, forKey: .svfResonance) ?? 1.1
        phaserMix = try c.decodeIfPresent(Double.self, forKey: .phaserMix) ?? 0.0
        tremoloDepth = try c.decodeIfPresent(Double.self, forKey: .tremoloDepth) ?? 0.0
        tremoloRateHz = try c.decodeIfPresent(Double.self, forKey: .tremoloRateHz) ?? 4.2
        springMix = try c.decodeIfPresent(Double.self, forKey: .springMix) ?? 0.0
        lfoRateHz = try c.decodeIfPresent(Double.self, forKey: .lfoRateHz) ?? 0.65
        lfoToFilter = try c.decodeIfPresent(Double.self, forKey: .lfoToFilter) ?? 0.0
        envToFilter = try c.decodeIfPresent(Double.self, forKey: .envToFilter) ?? 0.0
        tremoloStereoSpread = try c.decodeIfPresent(Double.self, forKey: .tremoloStereoSpread) ?? 0.65
        duckShimmer = try c.decodeIfPresent(Double.self, forKey: .duckShimmer) ?? 0.0
    }
}

public struct SayrProjectDocument: Codable, Hashable, Sendable {
    public var schemaVersion: String
    public var title: String
    public var createdAtISO: String
    public var maqamId: String
    public var rootQuarterTone: Int
    public var a4Hz: Double
    public var temperament: String
    public var timbre: String
    public var customEDO: Int
    public var iqaId: String
    public var bpm: Int
    public var swingAmount: Double
    public var fxRack: SayrFXRackSettings
    public var atmosphere: String
    public var scalaSclContent: String?
    public var arranger: IqaSectionArranger
    // v2.0 additions (backward-compatible with sayrproj/1.0)
    public var customCentsTable: [Double]
    public var qwertyProfileRaw: String
    public var customQwertyBindings: [String: String]
    public var culturalSwingRaw: String
    public var looperTracks: [LooperTrack]
    // Phase 8A & 8B additions (backward-compatible)
    public var fxPhase8: SayrFXPhase8Settings
    public var externalAUv3Slots: [ExternalAUv3SlotState]
    // Phase 9C additions (backward-compatible)
    public var microRealism: SayrMicroRealismSettings
    public var micPreamp: SayrMicPreampSettings

    public init(
        schemaVersion: String = "sayrproj/2.2",
        title: String = "Sessão Sayr Studio",
        createdAtISO: String = ISO8601DateFormatter().string(from: Date()),
        maqamId: String = "rast",
        rootQuarterTone: Int = 0,
        a4Hz: Double = 440.0,
        temperament: String = "24-TET",
        timbre: String = "Oud",
        customEDO: Int = 24,
        iqaId: String = "maqsum",
        bpm: Int = 108,
        swingAmount: Double = 0.0,
        fxRack: SayrFXRackSettings = SayrFXRackSettings(),
        atmosphere: String = "Obsidiana & Ouro",
        scalaSclContent: String? = nil,
        arranger: IqaSectionArranger = IqaSectionArranger(),
        customCentsTable: [Double] = [],
        qwertyProfileRaw: String = "auto",
        customQwertyBindings: [String: String] = [:],
        culturalSwingRaw: String = IqaCulturalSwingPreset.straight.rawValue,
        looperTracks: [LooperTrack] = [],
        fxPhase8: SayrFXPhase8Settings = SayrFXPhase8Settings(),
        externalAUv3Slots: [ExternalAUv3SlotState] = [],
        microRealism: SayrMicroRealismSettings = SayrMicroRealismSettings(),
        micPreamp: SayrMicPreampSettings = SayrMicPreampSettings()
    ) {
        self.schemaVersion = schemaVersion
        self.title = title
        self.createdAtISO = createdAtISO
        self.maqamId = maqamId
        self.rootQuarterTone = rootQuarterTone
        self.a4Hz = a4Hz
        self.temperament = temperament
        self.timbre = timbre
        self.customEDO = customEDO
        self.iqaId = iqaId
        self.bpm = bpm
        self.swingAmount = swingAmount
        self.fxRack = fxRack
        self.atmosphere = atmosphere
        self.scalaSclContent = scalaSclContent
        self.arranger = arranger
        self.customCentsTable = customCentsTable
        self.qwertyProfileRaw = qwertyProfileRaw
        self.customQwertyBindings = customQwertyBindings
        self.culturalSwingRaw = culturalSwingRaw
        self.looperTracks = looperTracks
        self.fxPhase8 = fxPhase8
        self.externalAUv3Slots = externalAUv3Slots
        self.microRealism = microRealism
        self.micPreamp = micPreamp
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        schemaVersion = try c.decodeIfPresent(String.self, forKey: .schemaVersion) ?? "sayrproj/1.0"
        title = try c.decodeIfPresent(String.self, forKey: .title) ?? "Sessão Sayr Studio"
        createdAtISO = try c.decodeIfPresent(String.self, forKey: .createdAtISO) ?? ISO8601DateFormatter().string(from: Date())
        maqamId = try c.decodeIfPresent(String.self, forKey: .maqamId) ?? "rast"
        rootQuarterTone = try c.decodeIfPresent(Int.self, forKey: .rootQuarterTone) ?? 0
        a4Hz = try c.decodeIfPresent(Double.self, forKey: .a4Hz) ?? 440.0
        temperament = try c.decodeIfPresent(String.self, forKey: .temperament) ?? "24-TET"
        timbre = try c.decodeIfPresent(String.self, forKey: .timbre) ?? "Oud"
        customEDO = try c.decodeIfPresent(Int.self, forKey: .customEDO) ?? 24
        iqaId = try c.decodeIfPresent(String.self, forKey: .iqaId) ?? "maqsum"
        bpm = try c.decodeIfPresent(Int.self, forKey: .bpm) ?? 108
        swingAmount = try c.decodeIfPresent(Double.self, forKey: .swingAmount) ?? 0.0
        fxRack = try c.decodeIfPresent(SayrFXRackSettings.self, forKey: .fxRack) ?? SayrFXRackSettings()
        atmosphere = try c.decodeIfPresent(String.self, forKey: .atmosphere) ?? "Obsidiana & Ouro"
        scalaSclContent = try c.decodeIfPresent(String.self, forKey: .scalaSclContent)
        arranger = try c.decodeIfPresent(IqaSectionArranger.self, forKey: .arranger) ?? IqaSectionArranger()
        customCentsTable = try c.decodeIfPresent([Double].self, forKey: .customCentsTable) ?? []
        qwertyProfileRaw = try c.decodeIfPresent(String.self, forKey: .qwertyProfileRaw) ?? "auto"
        customQwertyBindings = try c.decodeIfPresent([String: String].self, forKey: .customQwertyBindings) ?? [:]
        culturalSwingRaw = try c.decodeIfPresent(String.self, forKey: .culturalSwingRaw) ?? IqaCulturalSwingPreset.straight.rawValue
        looperTracks = try c.decodeIfPresent([LooperTrack].self, forKey: .looperTracks) ?? []
        fxPhase8 = try c.decodeIfPresent(SayrFXPhase8Settings.self, forKey: .fxPhase8) ?? SayrFXPhase8Settings()
        externalAUv3Slots = try c.decodeIfPresent([ExternalAUv3SlotState].self, forKey: .externalAUv3Slots) ?? []
        microRealism = try c.decodeIfPresent(SayrMicroRealismSettings.self, forKey: .microRealism) ?? SayrMicroRealismSettings()
        micPreamp = try c.decodeIfPresent(SayrMicPreampSettings.self, forKey: .micPreamp) ?? SayrMicPreampSettings()
    }
}

public enum SayrProjectCodec {
    public static func encode(_ doc: SayrProjectDocument) throws -> Data {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        return try encoder.encode(doc)
    }

    public static func decode(_ data: Data) throws -> SayrProjectDocument {
        let decoder = JSONDecoder()
        return try decoder.decode(SayrProjectDocument.self, from: data)
    }
}
