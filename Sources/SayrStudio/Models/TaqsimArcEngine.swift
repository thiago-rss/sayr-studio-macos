import Foundation

// MARK: - Taqsim Arc Coach Engine (4-Act Modal Improvisation State Machine)

public enum TaqsimActID: String, CaseIterable, Identifiable, Codable, Sendable {
    case istihlal
    case intiqal
    case dhirwa
    case qafla

    public var id: String { rawValue }

    public var index: Int {
        switch self {
        case .istihlal: return 0
        case .intiqal: return 1
        case .dhirwa: return 2
        case .qafla: return 3
        }
    }

    public var ratio: Double {
        switch self {
        case .istihlal: return 0.25
        case .intiqal: return 0.35
        case .dhirwa: return 0.20
        case .qafla: return 0.20
        }
    }

    public var title: String {
        switch self {
        case .istihlal: return "1. Istihlal (Abertura)"
        case .intiqal: return "2. Tawassu' / Intiqal"
        case .dhirwa: return "3. Dhirwa (Clímax)"
        case .qafla: return "4. Qafla (Resolução)"
        }
    }

    public var shortTitle: String {
        switch self {
        case .istihlal: return "Istihlal"
        case .intiqal: return "Intiqal"
        case .dhirwa: return "Dhirwa"
        case .qafla: return "Qafla"
        }
    }

    public var goal: String {
        switch self {
        case .istihlal:
            return "Apresente o Qarar (tônica) e os graus do Jins inferior com calma, estabelecendo o ethos modal."
        case .intiqal:
            return "Expanda para o Ghammaz (pivô) e explore uma modulação (Intiqal) para um Maqam vizinho."
        case .dhirwa:
            return "Alcance o clímax expressivo no Jawab (oitava aguda) com máxima tensão melódica."
        case .qafla:
            return "Retorne ao Jins de origem e resolva com segurança e estabilidade no Qarar."
        }
    }
}

public enum TaqsimDurationPreset: String, CaseIterable, Identifiable, Codable, Sendable {
    case twoMin = "2m"
    case fourMin = "4m"
    case free = "free"

    public var id: String { rawValue }

    public var label: String {
        switch self {
        case .twoMin: return "2 min"
        case .fourMin: return "4 min"
        case .free: return "Livre"
        }
    }

    public var totalSeconds: Double {
        switch self {
        case .twoMin: return 120
        case .fourMin: return 240
        case .free: return 0
        }
    }
}

public enum TaqsimSessionStatus: String, Codable, Sendable {
    case idle
    case running
    case paused
    case finished
}

public struct TaqsimSuggestedModulation: Identifiable, Hashable, Sendable {
    public let id: String
    public let name: String
    public let pivotQ: Int
}

public struct TaqsimArcBlueprint: Sendable {
    public let entityId: String
    public let entityName: String
    public let rootQ: Int
    public let intervals: [Int]
    public let lowerDegrees: [Int]
    public let ghammazQ: Int
    public let microDegrees: [Int]
    public let actTargets: [[Int]]
    public let suggestedModulations: [TaqsimSuggestedModulation]

    public static func build(for entity: ActiveEntitySnapshot, maqamId: String, rootQ: Int, catalog: [MaqamDefinition]) -> TaqsimArcBlueprint {
        let safeRoot = ((rootQ % 24) + 24) % 24
        let raw = entity.orderedIntervalsQ.isEmpty ? [0, 4, 7, 10, 14, 18, 21, 24] : entity.orderedIntervalsQ
        let intervals = Array(Set(raw.map { max(0, $0) })).sorted()

        var lower = Array(intervals.filter { $0 <= 10 }.prefix(4))
        if !lower.contains(0) { lower.insert(0, at: 0) }

        let ghammazQ: Int
        if entity.ghammazQ > 0 {
            ghammazQ = entity.ghammazQ
        } else if intervals.contains(14) {
            ghammazQ = 14
        } else if intervals.contains(10) {
            ghammazQ = 10
        } else {
            ghammazQ = intervals[min(3, max(0, intervals.count - 1))]
        }

        var mid = intervals.filter { $0 >= min(7, ghammazQ) && $0 <= 21 }
        if !mid.contains(ghammazQ) { mid.insert(ghammazQ, at: 0) }

        let micro = intervals.filter { $0 > 0 && $0 < 24 && ($0 % 2 == 1 || entity.centsDev[$0] != nil) }

        var suggested: [TaqsimSuggestedModulation] = []
        let preferred = ["hijaz", "nahawand", "bayati", "rast", "saba", "kurd"]
        for pid in preferred where pid != maqamId && !suggested.contains(where: { $0.id == pid }) {
            if let found = catalog.first(where: { $0.id == pid }) {
                suggested.append(TaqsimSuggestedModulation(id: found.id, name: found.name, pivotQ: ghammazQ))
            }
            if suggested.count >= 3 { break }
        }

        let act0 = Array(lower.prefix(4))
        var act1: [Int] = [ghammazQ]
        for d in mid.prefix(3) where !act1.contains(d) { act1.append(d) }
        act1 = Array(act1.prefix(4))

        var act2: [Int] = [24]
        let upperMid = max(18, ghammazQ + 7)
        if !act2.contains(upperMid) { act2.append(upperMid) }
        if !act2.contains(21) { act2.append(21) }

        let d2 = lower.count > 2 ? lower[2] : (lower.count > 1 ? lower[1] : 4)
        let d1 = lower.count > 1 ? lower[1] : 4
        var act3: [Int] = []
        for q in [d2, d1, 0] where !act3.contains(q) { act3.append(q) }

        return TaqsimArcBlueprint(
            entityId: maqamId,
            entityName: entity.title,
            rootQ: safeRoot,
            intervals: intervals,
            lowerDegrees: lower,
            ghammazQ: ghammazQ,
            microDegrees: micro,
            actTargets: [act0, act1, act2, act3],
            suggestedModulations: suggested
        )
    }
}

public struct TaqsimDegreeStat: Sendable {
    public let relQ: Int
    public let hits: Int
    public let avgAbsCents: Double
}

public struct TaqsimSessionSnapshot: Sendable {
    public let status: TaqsimSessionStatus
    public let durationPreset: TaqsimDurationPreset
    public let elapsedSec: Double
    public let totalBudgetSec: Double
    public let activeAct: TaqsimActID
    public let actTimesSec: [Double]
    public let actProgressPct: [Int]
    public let actHitTargets: [Set<Int>]
    public let totalSamples: Int
    public let accuracyPct: Int
    public let meanAbsCents: Double
    public let reachedJawab: Bool
    public let resolvedQafla: Bool
    public let modulationsUsed: [String]
    public let lastDetectedLabel: String
    public let mostStable: TaqsimDegreeStat?
    public let needsAttention: TaqsimDegreeStat?
    public let focusTip: String

    public var budgetProgressPct: Double {
        guard totalBudgetSec > 0 else { return 0 }
        return min(1.0, elapsedSec / totalBudgetSec)
    }
}

public final class TaqsimArcSession {
    public let blueprint: TaqsimArcBlueprint
    public let durationPreset: TaqsimDurationPreset

    private var status: TaqsimSessionStatus = .idle
    private var activeActIndex: Int = 0
    private var lastTickDate: Date = Date()
    private var elapsedSec: Double = 0
    private var actTimesSec: [Double] = [0, 0, 0, 0]
    private var actHitTargets: [Set<Int>] = [[], [], [], []]
    private var modulationsUsed: [String] = []

    private var totalSamples: Int = 0
    private var inTuneSamples: Int = 0
    private var absCentsSum: Double = 0
    private var maxAbsQ: Double = -Double.infinity
    private var minAbsQ: Double = Double.infinity
    private var reachedJawab: Bool = false
    private var qaflaRootRestHits: Int = 0
    private var lastDetectedLabel: String = ""
    private var degreeStats: [Int: (hits: Int, absCentsSum: Double)] = [:]

    public init(blueprint: TaqsimArcBlueprint, durationPreset: TaqsimDurationPreset = .twoMin) {
        self.blueprint = blueprint
        self.durationPreset = durationPreset
    }

    private func accumulateTime() {
        guard status == .running else { return }
        let now = Date()
        let delta = max(0, min(5.0, now.timeIntervalSince(lastTickDate)))
        elapsedSec += delta
        actTimesSec[activeActIndex] += delta
        lastTickDate = now
    }

    public func start() -> TaqsimSessionSnapshot {
        if status == .finished { return snapshot() }
        status = .running
        lastTickDate = Date()
        return snapshot()
    }

    public func pause() -> TaqsimSessionSnapshot {
        accumulateTime()
        if status == .running { status = .paused }
        return snapshot()
    }

    public func resume() -> TaqsimSessionSnapshot {
        if status == .paused {
            status = .running
            lastTickDate = Date()
        }
        return snapshot()
    }

    public func setAct(_ act: TaqsimActID) -> TaqsimSessionSnapshot {
        accumulateTime()
        activeActIndex = act.index
        return snapshot()
    }

    public func nextAct() -> TaqsimSessionSnapshot {
        if activeActIndex < 3 {
            accumulateTime()
            activeActIndex += 1
            return snapshot()
        }
        return finish()
    }

    public func recordModulation(name: String) -> TaqsimSessionSnapshot {
        accumulateTime()
        if !modulationsUsed.contains(name) {
            modulationsUsed.append(name)
        }
        if activeActIndex == 0 {
            activeActIndex = 1
        }
        return snapshot()
    }

    public func feedNote(absQ: Double?, relQ: Int?, cents: Double, label: String?) -> TaqsimSessionSnapshot {
        guard status == .running else { return snapshot() }
        accumulateTime()

        let resolvedRelQ: Int
        if let rq = relQ {
            resolvedRelQ = ((rq % 24) + 24) % 24
        } else if let aq = absQ {
            let diff = Int(aq.rounded()) - blueprint.rootQ
            resolvedRelQ = ((diff % 24) + 24) % 24
        } else {
            return snapshot()
        }

        if let label, !label.isEmpty { lastDetectedLabel = label }

        let absCents = abs(cents)
        totalSamples += 1
        absCentsSum += absCents
        let isGood = absCents <= 18.0
        if isGood { inTuneSamples += 1 }

        let prev = degreeStats[resolvedRelQ] ?? (0, 0)
        degreeStats[resolvedRelQ] = (prev.hits + 1, prev.absCentsSum + absCents)

        if let aq = absQ {
            if aq > maxAbsQ { maxAbsQ = aq }
            if aq < minAbsQ { minAbsQ = aq }
            if (maxAbsQ - minAbsQ) >= 20.0 || aq >= 44.0 {
                reachedJawab = true
            }
        }

        let targets = blueprint.actTargets[activeActIndex]
        for tq in targets {
            let tMod = ((tq % 24) + 24) % 24
            if resolvedRelQ == tMod {
                if activeActIndex == 2 && tq == 24 {
                    if reachedJawab || absQ == nil || (absQ ?? 0) >= 42.0 {
                        actHitTargets[2].insert(tq)
                    }
                } else {
                    actHitTargets[activeActIndex].insert(tq)
                }
            }
        }
        if activeActIndex == 2 && reachedJawab {
            actHitTargets[2].insert(24)
        }
        if activeActIndex == 3 && resolvedRelQ == 0 && isGood {
            qaflaRootRestHits += 1
        }

        return snapshot()
    }

    public func finish() -> TaqsimSessionSnapshot {
        accumulateTime()
        status = .finished
        return snapshot()
    }

    public func snapshot() -> TaqsimSessionSnapshot {
        accumulateTime()
        let actProgress = (0..<4).map { idx -> Int in
            let targets = blueprint.actTargets[idx]
            guard !targets.isEmpty else { return 0 }
            return min(100, Int((Double(actHitTargets[idx].count) / Double(targets.count) * 100.0).rounded()))
        }
        let accuracyPct = totalSamples > 0 ? Int((Double(inTuneSamples) / Double(totalSamples) * 100.0).rounded()) : 100
        let meanAbsCents = totalSamples > 0 ? (absCentsSum / Double(totalSamples) * 10.0).rounded() / 10.0 : 0

        let ranked = degreeStats.map { (relQ, st) in
            TaqsimDegreeStat(relQ: relQ, hits: st.hits, avgAbsCents: (st.absCentsSum / Double(max(1, st.hits)) * 10.0).rounded() / 10.0)
        }.sorted { lhs, rhs in
            if lhs.avgAbsCents != rhs.avgAbsCents { return lhs.avgAbsCents < rhs.avgAbsCents }
            return lhs.hits > rhs.hits
        }

        let resolvedQafla = qaflaRootRestHits >= 1
        let focusTip: String
        if !resolvedQafla {
            focusTip = "Finalize a Qafla pousando com calma e sustentação no Qarar (tônica) para selar a resolução."
        } else if !reachedJawab {
            focusTip = "Explore o registro agudo (Jawab, +1 oitava) durante a Dhirwa para criar um arco dramático completo."
        } else if meanAbsCents > 16.0 {
            focusTip = "Desacelere nos quartos de tom característicos e use o drone para estabilizar a afinação abaixo de ±12 cents."
        } else {
            focusTip = "Excelente estabilidade microtonal e equilíbrio entre os 4 atos do Taqsim."
        }

        return TaqsimSessionSnapshot(
            status: status,
            durationPreset: durationPreset,
            elapsedSec: elapsedSec,
            totalBudgetSec: durationPreset.totalSeconds,
            activeAct: TaqsimActID.allCases[activeActIndex],
            actTimesSec: actTimesSec,
            actProgressPct: actProgress,
            actHitTargets: actHitTargets,
            totalSamples: totalSamples,
            accuracyPct: accuracyPct,
            meanAbsCents: meanAbsCents,
            reachedJawab: reachedJawab,
            resolvedQafla: resolvedQafla,
            modulationsUsed: modulationsUsed,
            lastDetectedLabel: lastDetectedLabel,
            mostStable: ranked.first,
            needsAttention: ranked.count > 1 ? ranked.last : nil,
            focusTip: focusTip
        )
    }
}
