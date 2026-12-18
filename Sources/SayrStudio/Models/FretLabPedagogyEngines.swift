import Foundation

// MARK: - Pillar 1: FretLab Pro Pedagogical Engines (CAGED, 3NPS, Fret Clarity, Line Mode, Voicing, Modal Diff, Tension)

public enum FretFingeringSystem: String, CaseIterable, Identifiable, Codable, Sendable {
    case none = "Livre"
    case caged = "CAGED"
    case threeNPS = "3NPS"

    public var id: String { rawValue }
}

public enum FretClarityMode: String, CaseIterable, Identifiable, Codable, Sendable {
    case all = "Todas as Notas"
    case chordTones = "Notas do Acorde (1-3-5-7)"
    case characteristic = "Notas Características"
    case rootsAndFifths = "Tônica & Ghammaz"

    public var id: String { rawValue }
}

public struct FretNodePosition: Identifiable, Hashable, Codable, Sendable {
    public let id: String
    public let stringIndex: Int // 0 = highest string, N-1 = lowest
    public let fret: Int
    public let quarterTone: Int
    public let relativeQ: Int
    public let finger: Int // 0 = open, 1..4 = index..pinky
    public let isRoot: Bool
    public let isCharacteristic: Bool

    public init(
        stringIndex: Int,
        fret: Int,
        quarterTone: Int,
        relativeQ: Int,
        finger: Int,
        isRoot: Bool,
        isCharacteristic: Bool
    ) {
        self.id = "s\(stringIndex)_f\(fret)"
        self.stringIndex = stringIndex
        self.fret = fret
        self.quarterTone = quarterTone
        self.relativeQ = relativeQ
        self.finger = finger
        self.isRoot = isRoot
        self.isCharacteristic = isCharacteristic
    }
}

public struct FingeringBox: Identifiable, Hashable, Sendable {
    public let id: String
    public let system: FretFingeringSystem
    public let shapeName: String // "C", "A", "G", "E", "D" or "Box 1".."Box 7"
    public let startFret: Int
    public let endFret: Int
    public let positions: [FretNodePosition]
}

public enum FretLabFingeringEngine {
    /// Generates CAGED (5 boxes) or 3NPS (7 boxes) for any tuning, rootQ, and active 24-TET step set.
    public static func computeBoxes(
        system: FretFingeringSystem,
        tuning: InstrumentTuning,
        rootQ: Int,
        steps24: [Int],
        emphasisSteps: Set<Int> = [],
        maxFret: Int = 17
    ) -> [FingeringBox] {
        guard system != .none, !tuning.courses.isEmpty else { return [] }
        let stepSet = Set(steps24.map { (($0 % 24) + 24) % 24 })
        let lowCourse = tuning.courses.last!
        let lowRootFret = findFirstFret(openQ: lowCourse.openQ, targetPitchClass24: ((rootQ % 24) + 24) % 24, maxFret: 12)

        switch system {
        case .none:
            return []
        case .caged:
            // Classic CAGED shapes anchored relative to the lowest-string root
            let shapeDefs: [(name: String, offset: Int, span: Int)] = [
                ("Forma E", 0, 4),
                ("Forma D", 2, 4),
                ("Forma C", 4, 4),
                ("Forma A", 7, 4),
                ("Forma G", 9, 4)
            ]
            return shapeDefs.enumerated().map { idx, def in
                let rawStart = (lowRootFret + def.offset) % 12
                let startFret = max(0, min(maxFret - def.span, rawStart))
                let endFret = min(maxFret, startFret + def.span)
                let nodes = collectNodes(
                    tuning: tuning,
                    rootQ: rootQ,
                    stepSet: stepSet,
                    emphasisSteps: emphasisSteps,
                    startFret: startFret,
                    endFret: endFret,
                    maxPerString: nil
                )
                return FingeringBox(
                    id: "caged_\(idx)_\(def.name)",
                    system: .caged,
                    shapeName: def.name,
                    startFret: startFret,
                    endFret: endFret,
                    positions: nodes
                )
            }
        case .threeNPS:
            // 7 3-Notes-Per-String positions stepping through scale degrees on lowest string
            let orderedDegrees = Array(stepSet).sorted()
            let boxCount = max(5, min(7, orderedDegrees.count))
            return (0..<boxCount).map { degIdx in
                let degreeQ = (rootQ + orderedDegrees[degIdx % orderedDegrees.count]) % 24
                let anchorFret = findFirstFret(openQ: lowCourse.openQ, targetPitchClass24: degreeQ, maxFret: 12)
                var nodes: [FretNodePosition] = []
                var currentMinFret = anchorFret
                for sIdx in stride(from: tuning.courses.count - 1, through: 0, by: -1) {
                    let course = tuning.courses[sIdx]
                    var foundOnString: [FretNodePosition] = []
                    for f in currentMinFret...min(maxFret, currentMinFret + 6) {
                        let q = course.openQ + f * 2
                        let relQ = ((q - rootQ) % 24 + 24) % 24
                        if stepSet.contains(relQ) {
                            let finger = min(4, max(1, f - currentMinFret + 1))
                            foundOnString.append(FretNodePosition(
                                stringIndex: sIdx,
                                fret: f,
                                quarterTone: q,
                                relativeQ: relQ,
                                finger: f == 0 ? 0 : finger,
                                isRoot: relQ == 0,
                                isCharacteristic: emphasisSteps.contains(relQ)
                            ))
                            if foundOnString.count == 3 { break }
                        }
                    }
                    if let firstFret = foundOnString.first?.fret {
                        currentMinFret = max(0, firstFret - 1)
                    }
                    nodes.append(contentsOf: foundOnString)
                }
                let minF = nodes.map(\.fret).min() ?? anchorFret
                let maxF = nodes.map(\.fret).max() ?? (anchorFret + 5)
                return FingeringBox(
                    id: "3nps_\(degIdx + 1)",
                    system: .threeNPS,
                    shapeName: "3NPS Pos. \(degIdx + 1)",
                    startFret: minF,
                    endFret: maxF,
                    positions: nodes
                )
            }
        }
    }

    private static func findFirstFret(openQ: Int, targetPitchClass24: Int, maxFret: Int) -> Int {
        for f in 0...maxFret {
            let pc = ((openQ + f * 2) % 24 + 24) % 24
            if abs(pc - targetPitchClass24) <= 1 {
                return f
            }
        }
        return 0
    }

    private static func collectNodes(
        tuning: InstrumentTuning,
        rootQ: Int,
        stepSet: Set<Int>,
        emphasisSteps: Set<Int>,
        startFret: Int,
        endFret: Int,
        maxPerString: Int?
    ) -> [FretNodePosition] {
        var result: [FretNodePosition] = []
        for (sIdx, course) in tuning.courses.enumerated() {
            var count = 0
            for f in startFret...endFret {
                let q = course.openQ + f * 2
                let relQ = ((q - rootQ) % 24 + 24) % 24
                if stepSet.contains(relQ) {
                    let finger = f == 0 ? 0 : min(4, max(1, f - startFret + 1))
                    result.append(FretNodePosition(
                        stringIndex: sIdx,
                        fret: f,
                        quarterTone: q,
                        relativeQ: relQ,
                        finger: finger,
                        isRoot: relQ == 0,
                        isCharacteristic: emphasisSteps.contains(relQ)
                    ))
                    count += 1
                    if let limit = maxPerString, count >= limit { break }
                }
            }
        }
        return result
    }

    /// Evaluates visual opacity for Fret Clarity mode (1.0 = full highlight, 0.22 = dimmed passing tone)
    public static func clarityOpacity(
        mode: FretClarityMode,
        relativeQ: Int,
        ghammazQ: Int,
        emphasisSteps: Set<Int>
    ) -> Double {
        let r = ((relativeQ % 24) + 24) % 24
        switch mode {
        case .all:
            return 1.0
        case .chordTones:
            let chordDegrees: Set<Int> = [0, 6, 7, 8, 12, 14, 20, 21, 22]
            return chordDegrees.contains(r) ? 1.0 : 0.22
        case .characteristic:
            return (r == 0 || emphasisSteps.contains(r)) ? 1.0 : 0.24
        case .rootsAndFifths:
            return (r == 0 || r == ghammazQ || r == 14) ? 1.0 : 0.20
        }
    }
}

// MARK: - Line Mode (Horizontal Melodic Path Generator)

public struct LineModePath: Identifiable, Hashable, Sendable {
    public let id: String
    public let title: String
    public let stringIndices: [Int]
    public let nodes: [FretNodePosition]
}

public enum FretLabLineModeEngine {
    public static func buildHorizontalLine(
        tuning: InstrumentTuning,
        rootQ: Int,
        steps24: [Int],
        emphasisSteps: Set<Int>,
        primaryStringIndex: Int,
        includeAdjacentString: Bool = true,
        maxFret: Int = 17
    ) -> LineModePath {
        let stepSet = Set(steps24.map { (($0 % 24) + 24) % 24 })
        let clampedPrimary = max(0, min(tuning.courses.count - 1, primaryStringIndex))
        var targetStrings = [clampedPrimary]
        if includeAdjacentString, clampedPrimary > 0 {
            targetStrings.append(clampedPrimary - 1)
        }
        var nodes: [FretNodePosition] = []
        for sIdx in targetStrings {
            let course = tuning.courses[sIdx]
            for f in 0...maxFret {
                let q = course.openQ + f * 2
                let relQ = ((q - rootQ) % 24 + 24) % 24
                if stepSet.contains(relQ) {
                    nodes.append(FretNodePosition(
                        stringIndex: sIdx,
                        fret: f,
                        quarterTone: q,
                        relativeQ: relQ,
                        finger: f == 0 ? 0 : ((f % 4) + 1),
                        isRoot: relQ == 0,
                        isCharacteristic: emphasisSteps.contains(relQ)
                    ))
                }
            }
        }
        nodes.sort { ($0.fret, $0.stringIndex) < ($1.fret, $1.stringIndex) }
        let label = targetStrings.map { tuning.courses[$0].name }.joined(separator: " + ")
        return LineModePath(
            id: "line_\(targetStrings.map(String.init).joined(separator: "_"))",
            title: "Linha Horizontal (\(label))",
            stringIndices: targetStrings,
            nodes: nodes
        )
    }
}

// MARK: - Guitar Voicing Engine (Drop-2, Drop-3, Shell, Open/Barre)

public enum GuitarVoicingStyle: String, CaseIterable, Identifiable, Codable, Sendable {
    case drop2 = "Drop-2"
    case drop3 = "Drop-3"
    case shell = "Shell (1-3-7)"
    case openModal = "Aberto / Modal"

    public var id: String { rawValue }
}

public struct GuitarChordVoicing: Identifiable, Hashable, Sendable {
    public let id: String
    public let name: String
    public let style: GuitarVoicingStyle
    /// Fret per string index (0 = highest string, nil = muted string)
    public let fretsByString: [Int?]
    public let quarterTones: [Int]
    public let spanFrets: Int
    public let baseFret: Int

    public var tabSignature: String {
        fretsByString.reversed().map { f in
            f.map(String.init) ?? "x"
        }.joined(separator: "-")
    }
}

public enum GuitarVoicingEngine {
    /// Generates playable guitar chord voicings across the fretboard for any chord intervals & tuning.
    public static func generateVoicings(
        chordName: String,
        intervalsQ: [Int],
        rootQ: Int,
        tuning: InstrumentTuning,
        style: GuitarVoicingStyle? = nil,
        maxSpan: Int = 4,
        maxFret: Int = 15
    ) -> [GuitarChordVoicing] {
        guard tuning.courses.count >= 4, !intervalsQ.isEmpty else { return [] }
        let targetPCs = Set(intervalsQ.map { (((rootQ + $0) % 24) + 24) % 24 })
        let stylesToRun = style.map { [$0] } ?? GuitarVoicingStyle.allCases
        var voicings: [GuitarChordVoicing] = []
        var seenTabs = Set<String>()

        for st in stylesToRun {
            let stringSets = candidateStringSets(for: st, totalStrings: tuning.courses.count)
            for sSet in stringSets {
                for anchor in 0...(maxFret - maxSpan) {
                    var frets: [Int?] = Array(repeating: nil, count: tuning.courses.count)
                    var qts: [Int] = []
                    var coveredPCs = Set<Int>()
                    var valid = true

                    for sIdx in sSet {
                        let course = tuning.courses[sIdx]
                        var bestFret: Int? = nil
                        var bestScore = -1
                        let searchRange = (st == .openModal && anchor == 0) ? 0...4 : anchor...(anchor + maxSpan)
                        for f in searchRange {
                            let q = course.openQ + f * 2
                            let pc = ((q % 24) + 24) % 24
                            if targetPCs.contains(pc) {
                                let isRoot = pc == ((rootQ % 24) + 24) % 24
                                let isNew = !coveredPCs.contains(pc)
                                let isBass = (sIdx == sSet.max())
                                let score = (isNew ? 10 : 2) + (isBass && isRoot ? 8 : 0) + (f == 0 && st == .openModal ? 3 : 0)
                                if score > bestScore {
                                    bestScore = score
                                    bestFret = f
                                }
                            }
                        }
                        if let chosen = bestFret {
                            frets[sIdx] = chosen
                            let q = course.openQ + chosen * 2
                            qts.append(q)
                            coveredPCs.insert(((q % 24) + 24) % 24)
                        } else {
                            valid = false
                            break
                        }
                    }

                    let minRequired = min(3, targetPCs.count)
                    guard valid, coveredPCs.count >= minRequired else { continue }
                    let nonZeroFrets = frets.compactMap { $0 }.filter { $0 > 0 }
                    let minF = nonZeroFrets.min() ?? 0
                    let maxF = nonZeroFrets.max() ?? 0
                    let span = maxF - minF
                    guard span <= maxSpan else { continue }

                    let v = GuitarChordVoicing(
                        id: "\(st.rawValue)_\(anchor)_\(sSet.map(String.init).joined())",
                        name: "\(chordName) · \(st.rawValue)",
                        style: st,
                        fretsByString: frets,
                        quarterTones: qts.sorted(),
                        spanFrets: span,
                        baseFret: minF
                    )
                    if seenTabs.insert(v.tabSignature).inserted {
                        voicings.append(v)
                    }
                    if voicings.count >= 12 { break }
                }
            }
        }
        return Array(voicings.prefix(12))
    }

    private static func candidateStringSets(for style: GuitarVoicingStyle, totalStrings: Int) -> [[Int]] {
        let last = totalStrings - 1
        switch style {
        case .drop2:
            var sets: [[Int]] = []
            if totalStrings >= 4 { sets.append([0, 1, 2, 3]) }
            if totalStrings >= 5 { sets.append([1, 2, 3, 4]) }
            if totalStrings >= 6 { sets.append([2, 3, 4, 5]) }
            return sets
        case .drop3:
            var sets: [[Int]] = []
            if totalStrings >= 5 { sets.append([0, 1, 2, 4]) }
            if totalStrings >= 6 { sets.append([1, 2, 3, 5]) }
            return sets
        case .shell:
            var sets: [[Int]] = []
            if totalStrings >= 6 { sets.append([2, 3, 5]) }
            if totalStrings >= 5 { sets.append([1, 2, 4]) }
            return sets
        case .openModal:
            return [Array(0...min(4, last)), Array(max(0, last - 4)...last)]
        }
    }
}

// MARK: - Modal Diff Engine (Compare Any Two Maqamat / Scales)

public struct ModalDegreeComparison: Identifiable, Hashable, Sendable {
    public let id: Int
    public let relativeQ: Int
    public let degreeLabel: String
    public let inA: Bool
    public let inB: Bool
    public let centsDelta: Double
}

public struct ModalDiffReport: Hashable, Sendable {
    public let nameA: String
    public let nameB: String
    public let commonStepsQ: [Int]
    public let onlyInA: [Int]
    public let onlyInB: [Int]
    public let similarityPercent: Int
    public let comparisons: [ModalDegreeComparison]
    public let summary: String
}

public enum ModalDiffEngine {
    public static func compare(
        nameA: String,
        stepsA: [Int],
        nameB: String,
        stepsB: [Int]
    ) -> ModalDiffReport {
        let setA = Set(stepsA.map { (($0 % 24) + 24) % 24 })
        let setB = Set(stepsB.map { (($0 % 24) + 24) % 24 })
        let union = Array(setA.union(setB)).sorted()
        let common = Array(setA.intersection(setB)).sorted()
        let onlyA = Array(setA.subtracting(setB)).sorted()
        let onlyB = Array(setB.subtracting(setA)).sorted()
        let similarity = union.isEmpty ? 100 : Int(round(Double(common.count) / Double(union.count) * 100.0))

        let comparisons = union.map { q -> ModalDegreeComparison in
            let inA = setA.contains(q)
            let inB = setB.contains(q)
            let nearestDelta: Double
            if inA && inB {
                nearestDelta = 0.0
            } else if inA {
                let nearest = setB.min(by: { abs($0 - q) < abs($1 - q) }) ?? q
                nearestDelta = Double(nearest - q) * 50.0
            } else {
                let nearest = setA.min(by: { abs($0 - q) < abs($1 - q) }) ?? q
                nearestDelta = Double(q - nearest) * 50.0
            }
            return ModalDegreeComparison(
                id: q,
                relativeQ: q,
                degreeLabel: MicrotonalTheory.intervalShortLabel(forRelativeQ: q),
                inA: inA,
                inB: inB,
                centsDelta: nearestDelta
            )
        }

        let summary = "\(common.count) graus em comum (\(similarity)% de afinidade). Exclusivos em \(nameA): \(onlyA.map { MicrotonalTheory.intervalShortLabel(forRelativeQ: $0) }.joined(separator: ", ")); exclusivos em \(nameB): \(onlyB.map { MicrotonalTheory.intervalShortLabel(forRelativeQ: $0) }.joined(separator: ", "))."
        return ModalDiffReport(
            nameA: nameA,
            nameB: nameB,
            commonStepsQ: common,
            onlyInA: onlyA,
            onlyInB: onlyB,
            similarityPercent: similarity,
            comparisons: comparisons,
            summary: summary
        )
    }
}

// MARK: - Harmonic Tension Engine (Interval Tension, Color Tones, Resolution Vectors)

public enum TensionRole: String, Codable, Sendable {
    case stable = "Estável (Pilar)"
    case color = "Cor Característica"
    case activeTension = "Tensão Ativa"
    case microtonalGravity = "Gravidade Microtonal"
    case avoidOrPassing = "Passagem / Evitar Apoio"
}

public struct DegreeTensionProfile: Identifiable, Hashable, Sendable {
    public let id: Int
    public let relativeQ: Int
    public let intervalLabel: String
    public let tensionScore: Double // 0.0 (root) ... 1.0 (max tension)
    public let role: TensionRole
    public let resolutionTargetQ: Int
    public let resolutionHint: String
}

public struct TensionReport: Hashable, Sendable {
    public let entityName: String
    public let averageTension: Double
    public let profiles: [DegreeTensionProfile]
    public let peakTensionLabel: String
}

public enum TensionEngine {
    public static func analyze(
        entityName: String,
        steps24: [Int],
        ghammazQ: Int = 14
    ) -> TensionReport {
        let sorted = Array(Set(steps24.map { (($0 % 24) + 24) % 24 })).sorted()
        let profiles: [DegreeTensionProfile] = sorted.map { q in
            let label = MicrotonalTheory.intervalShortLabel(forRelativeQ: q)
            let isMicro = (q % 2 != 0)
            let score: Double
            let role: TensionRole
            let targetQ: Int
            let hint: String

            if q == 0 {
                score = 0.0; role = .stable; targetQ = 0; hint = "Qarar (repouso absoluto)"
            } else if q == ghammazQ || q == 14 {
                score = 0.18; role = .stable; targetQ = 0; hint = "Pilar dominante / Ghammaz"
            } else if q == 10 {
                score = 0.30; role = .stable; targetQ = 10; hint = "4ª justa estrutural"
            } else if isMicro {
                score = 0.62; role = .microtonalGravity
                targetQ = (q == 3) ? 0 : (q == 7 ? 4 : (q == 21 ? 24 : max(0, q - 1)))
                hint = "Inflexão neutra (atração → \(MicrotonalTheory.intervalShortLabel(forRelativeQ: targetQ)))"
            } else if q == 2 || q == 12 || q == 22 || q == 16 {
                score = (q == 2 || q == 12) ? 0.88 : 0.78
                role = .activeTension
                targetQ = (q == 2) ? 0 : (q == 12 ? 14 : (q == 22 ? 24 : 14))
                hint = "Tensão semitonal / trítono → resolve em \(MicrotonalTheory.intervalShortLabel(forRelativeQ: targetQ))"
            } else if q == 6 || q == 8 || q == 18 || q == 20 {
                score = 0.42; role = .color; targetQ = 0; hint = "Cor modal primária"
            } else {
                score = 0.55; role = .avoidOrPassing; targetQ = 0; hint = "Nota de passagem melódica"
            }

            return DegreeTensionProfile(
                id: q,
                relativeQ: q,
                intervalLabel: label,
                tensionScore: score,
                role: role,
                resolutionTargetQ: targetQ,
                resolutionHint: hint
            )
        }

        let avg = profiles.isEmpty ? 0.0 : profiles.map(\.tensionScore).reduce(0, +) / Double(profiles.count)
        let peak = profiles.max(by: { $0.tensionScore < $1.tensionScore })?.intervalLabel ?? "R"
        return TensionReport(
            entityName: entityName,
            averageTension: avg,
            profiles: profiles,
            peakTensionLabel: peak
        )
    }
}
