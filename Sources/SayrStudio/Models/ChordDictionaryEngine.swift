import Foundation

// MARK: - Chord Dictionary & Equivalents Engine (Web Parity: Oud Visualizer + FretLab)

public enum ChordCategory: String, CaseIterable, Identifiable, Sendable {
    case triads = "Tríades"
    case tetrads = "Tétrades & 7ª"
    case suspended = "Suspensos & Quartais"
    case extended = "Estendidos & 9ª"
    case microtonal = "Microtonais 24-TET & Modais"

    public var id: String { rawValue }
}

public enum ChordRecipeQuality: String, CaseIterable, Identifiable, Sendable {
    case maj = "Maior"
    case min = "Menor"
    case neutral = "Neutro (3-)"
    case dim = "Diminuto"
    case aug = "Aumentado"
    case sus2 = "sus2"
    case sus4 = "sus4"
    case power5 = "5 (Power)"
    case quartal = "Quartal (1-4-b7)"

    public var id: String { rawValue }

    public var shortSymbol: String {
        switch self {
        case .maj: return ""
        case .min: return "m"
        case .neutral: return "n"
        case .dim: return "dim"
        case .aug: return "aug"
        case .sus2: return "sus2"
        case .sus4: return "sus4"
        case .power5: return "5"
        case .quartal: return "4th"
        }
    }

    public var baseIntervalsQ: [Int] {
        switch self {
        case .maj: return [0, 8, 14]
        case .min: return [0, 6, 14]
        case .neutral: return [0, 7, 14]
        case .dim: return [0, 6, 12]
        case .aug: return [0, 8, 16]
        case .sus2: return [0, 4, 14]
        case .sus4: return [0, 10, 14]
        case .power5: return [0, 14]
        case .quartal: return [0, 10, 20]
        }
    }
}

public enum ChordRecipeSeventh: String, CaseIterable, Identifiable, Sendable {
    case none = "Sem 7ª"
    case dom7 = "b7 (7)"
    case neutral7 = "7- (Neutra)"
    case maj7 = "7 (Maj7)"
    case sixth = "6 (Sexta)"
    case dim7 = "bb7 (°7)"

    public var id: String { rawValue }

    public var intervalQ: Int? {
        switch self {
        case .none: return nil
        case .dom7: return 20
        case .neutral7: return 21
        case .maj7: return 22
        case .sixth: return 18
        case .dim7: return 18
        }
    }

    public var symbol: String {
        switch self {
        case .none: return ""
        case .dom7: return "7"
        case .neutral7: return "7-"
        case .maj7: return "maj7"
        case .sixth: return "6"
        case .dim7: return "°7"
        }
    }
}

public enum ChordRecipeExtension: String, CaseIterable, Identifiable, Sendable {
    case b9 = "b9"
    case neutral9 = "9- (¼)"
    case ninth = "9"
    case eleventh = "11"
    case sharp11 = "#11"
    case b13 = "b13"
    case thirteenth = "13"

    public var id: String { rawValue }

    public var intervalQ: Int {
        switch self {
        case .b9: return 2
        case .neutral9: return 3
        case .ninth: return 4
        case .eleventh: return 10
        case .sharp11: return 12
        case .b13: return 16
        case .thirteenth: return 18
        }
    }
}

public struct ChordIdentification: Hashable {
    public let name: String
    public let symbol: String
    public let description: String
    public let matchedCatalogId: String?
    public let isMicrotonal: Bool
    public let degrees: [String]
}

public struct ChordEquivalent: Identifiable, Hashable {
    public let id: String
    public let relation: String
    public let rootQ: Int
    public let bassQ: Int
    public let symbol: String
    public let name: String
    public let intervalsQ: [Int]
}

public struct CompatibleModeMatch: Identifiable, Hashable {
    public let id: String
    public let kind: EntityMode
    public let entityId: String
    public let name: String
    public let subtitle: String
    public let isMicrotonal: Bool
}

public enum ChordDictionaryEngine {
    public static func category(for chord: ChordDefinition) -> ChordCategory {
        if chord.intervalsQ.contains(where: { $0 % 2 != 0 }) || chord.id == "chord_hijaz" {
            return .microtonal
        }
        switch chord.id {
        case "chord_maj", "chord_min", "chord_dim", "chord_aug", "chord_power5":
            return .triads
        case "chord_sus2", "chord_sus4", "chord_quartal", "chord_7sus4":
            return .suspended
        case "chord_add9", "chord_madd9", "chord_7b9", "chord_maj7_sharp11":
            return .extended
        default:
            return .tetrads
        }
    }

    public static func categorizedCatalog() -> [(category: ChordCategory, items: [ChordDefinition])] {
        ChordCategory.allCases.compactMap { cat in
            let items = MicrotonalTheory.chordsCatalog.filter { category(for: $0) == cat }
            return items.isEmpty ? nil : (cat, items)
        }
    }

    public static func normalizeIntervals(_ raw: [Int]) -> [Int] {
        var set = Set<Int>([0])
        for q in raw {
            set.insert(((q % 24) + 24) % 24)
        }
        return Array(set).sorted()
    }

    public static func computeDegrees(_ intervalsQ: [Int]) -> [String] {
        let norm = normalizeIntervals(intervalsQ)
        return norm.map { q in
            q == 0 ? "1" : MicrotonalTheory.intervalShortLabel(forRelativeQ: q)
        }
    }

    public static func buildRecipe(
        quality: ChordRecipeQuality,
        seventh: ChordRecipeSeventh,
        extensions: Set<ChordRecipeExtension>
    ) -> [Int] {
        var list = quality.baseIntervalsQ
        if let sevQ = seventh.intervalQ {
            list.append(sevQ)
        }
        for ext in extensions {
            list.append(ext.intervalQ)
        }
        return normalizeIntervals(list)
    }

    public static func identify(intervalsQ raw: [Int], rootQ: Int) -> ChordIdentification {
        let norm = normalizeIntervals(raw)
        let degrees = computeDegrees(norm)
        let isMicro = norm.contains { $0 % 2 != 0 }
        let rootLbl = MicrotonalTheory.pitchClassLabel(forQuarterTone: rootQ)

        if let exact = MicrotonalTheory.chordsCatalog.first(where: { normalizeIntervals($0.intervalsQ) == norm }) {
            return ChordIdentification(
                name: "\(rootLbl) \(exact.name)",
                symbol: "\(rootLbl)\(exact.shortSymbol)",
                description: exact.description,
                matchedCatalogId: exact.id,
                isMicrotonal: isMicro,
                degrees: exact.degrees
            )
        }

        let hasMaj3 = norm.contains(8)
        let hasMin3 = norm.contains(6)
        let hasNeut3 = norm.contains(7)
        let hasP5 = norm.contains(14)
        let hasDim5 = norm.contains(12)
        let hasAug5 = norm.contains(16)
        let hasB7 = norm.contains(20)
        let hasN7 = norm.contains(21)
        let hasM7 = norm.contains(22)
        let has6 = norm.contains(18)
        let has4 = norm.contains(10)
        let has2 = norm.contains(4)
        let hasB2 = norm.contains(2)
        let hasN2 = norm.contains(3)

        var qualSym = ""
        var qualName = "Acorde Modal"
        if hasNeut3 {
            qualSym = "n"
            qualName = "Neutro (24-TET)"
        } else if hasMaj3 && hasAug5 {
            qualSym = "aug"
            qualName = "Aumentado"
        } else if hasMin3 && hasDim5 && !hasP5 {
            qualSym = hasB7 ? "ø" : "dim"
            qualName = hasB7 ? "Meio-Diminuto" : "Diminuto"
        } else if hasMaj3 {
            qualSym = ""
            qualName = "Maior"
        } else if hasMin3 {
            qualSym = "m"
            qualName = "Menor"
        } else if has4 && hasP5 {
            qualSym = "sus4"
            qualName = "Suspenso 4"
        } else if has2 && hasP5 {
            qualSym = "sus2"
            qualName = "Suspenso 2"
        } else if hasP5 && norm.count == 2 {
            qualSym = "5"
            qualName = "Quinta Aberta"
        }

        var sevSym = ""
        if hasM7 { sevSym = hasMin3 ? "(maj7)" : "maj7" }
        else if hasN7 { sevSym = "7-" }
        else if hasB7 { sevSym = "7" }
        else if has6 { sevSym = "6" }

        var extTags: [String] = []
        if hasB2 { extTags.append("b9") }
        if hasN2 { extTags.append("9-") }
        if has2 && (hasMaj3 || hasMin3 || hasNeut3) { extTags.append(sevSym.isEmpty ? "add9" : "9") }
        if has4 && (hasMaj3 || hasMin3 || hasNeut3) { extTags.append("11") }
        if hasDim5 && hasP5 { extTags.append("#11") }
        if hasAug5 && hasP5 { extTags.append("b13") }

        let extStr = extTags.isEmpty ? "" : "(\(extTags.joined(separator: ",")))"
        let sym = "\(rootLbl)\(qualSym)\(sevSym)\(extStr)"
        let desc = "Estrutura customizada (\(degrees.joined(separator: " – ")))"
        return ChordIdentification(
            name: "\(rootLbl) \(qualName)\(sevSym.isEmpty ? "" : " " + sevSym)",
            symbol: sym,
            description: desc,
            matchedCatalogId: nil,
            isMicrotonal: isMicro,
            degrees: degrees
        )
    }

    public static func findEquivalentsAndInversions(intervalsQ raw: [Int], rootQ: Int) -> [ChordEquivalent] {
        let norm = normalizeIntervals(raw)
        guard norm.count >= 2 else { return [] }
        let absPitchClasses = Set(norm.map { ((rootQ + $0) % 24 + 24) % 24 })
        var results: [ChordEquivalent] = []
        var seen = Set<String>()

        for offset in norm where offset != 0 {
            let altRoot = ((rootQ + offset) % 24 + 24) % 24
            let rotated = normalizeIntervals(norm.map { ((($0 - offset) % 24) + 24) % 24 })
            if let match = MicrotonalTheory.chordsCatalog.first(where: { normalizeIntervals($0.intervalsQ) == rotated }) {
                let altRootLbl = MicrotonalTheory.pitchClassLabel(forQuarterTone: altRoot)
                let bassLbl = MicrotonalTheory.pitchClassLabel(forQuarterTone: rootQ)
                let sym = "\(altRootLbl)\(match.shortSymbol)"
                let key = "eq_\(altRoot)_\(match.id)"
                if seen.insert(key).inserted {
                    results.append(ChordEquivalent(
                        id: key,
                        relation: "Equivalente (mesmas notas · baixo em \(bassLbl))",
                        rootQ: altRoot,
                        bassQ: rootQ,
                        symbol: "\(sym)/\(bassLbl)",
                        name: "\(altRootLbl) \(match.name)",
                        intervalsQ: rotated
                    ))
                }
            }
        }

        let baseId = identify(intervalsQ: norm, rootQ: rootQ)
        for (invIdx, bassOffset) in norm.dropFirst().prefix(3).enumerated() {
            let bassQ = ((rootQ + bassOffset) % 24 + 24) % 24
            let bassLbl = MicrotonalTheory.pitchClassLabel(forQuarterTone: bassQ)
            let invNum = invIdx + 1
            let key = "inv_\(invNum)_\(bassQ)"
            let invVoicing = norm.map { q -> Int in
                q < bassOffset ? q + 24 : q
            }.sorted()
            if seen.insert(key).inserted {
                results.append(ChordEquivalent(
                    id: key,
                    relation: "\(invNum)ª Inversão (baixo no \(MicrotonalTheory.intervalShortLabel(forRelativeQ: bassOffset)))",
                    rootQ: rootQ,
                    bassQ: bassQ,
                    symbol: "\(baseId.symbol)/\(bassLbl)",
                    name: "\(baseId.name) com baixo em \(bassLbl)",
                    intervalsQ: invVoicing
                ))
            }
        }

        if absPitchClasses.count >= 4 {
            for other in MicrotonalTheory.chordsCatalog where other.intervalsQ.count == 3 {
                let otherNorm = normalizeIntervals(other.intervalsQ)
                for candidateRoot in absPitchClasses where candidateRoot != ((rootQ % 24) + 24) % 24 {
                    let otherAbs = Set(otherNorm.map { ((candidateRoot + $0) % 24 + 24) % 24 })
                    if otherAbs.isSubset(of: absPitchClasses) {
                        let rLbl = MicrotonalTheory.pitchClassLabel(forQuarterTone: candidateRoot)
                        let key = "upper_\(candidateRoot)_\(other.id)"
                        if seen.insert(key).inserted {
                            results.append(ChordEquivalent(
                                id: key,
                                relation: "Estrutura Superior (Tríade embutida)",
                                rootQ: candidateRoot,
                                bassQ: rootQ,
                                symbol: "\(rLbl)\(other.shortSymbol) / \(MicrotonalTheory.pitchClassLabel(forQuarterTone: rootQ))",
                                name: "\(rLbl) \(other.name) sobre \(MicrotonalTheory.pitchClassLabel(forQuarterTone: rootQ))",
                                intervalsQ: otherNorm
                            ))
                        }
                    }
                }
            }
        }

        return results
    }

    public static func findCompatibleModes(intervalsQ raw: [Int], maqamat: [MaqamDefinition] = MicrotonalTheory.maqamat) -> [CompatibleModeMatch] {
        let chordSet = Set(normalizeIntervals(raw))
        var matches: [CompatibleModeMatch] = []

        for m in maqamat {
            let scaleSet = Set(m.steps24.map { (($0 % 24) + 24) % 24 })
            if chordSet.isSubset(of: scaleSet) {
                let isMicro = m.steps24.contains { $0 % 2 != 0 }
                matches.append(CompatibleModeMatch(
                    id: "maqam_\(m.id)",
                    kind: .maqam,
                    entityId: m.id,
                    name: "Maqam \(m.name)",
                    subtitle: m.ajnas,
                    isMicrotonal: isMicro
                ))
            }
        }

        for sc in MicrotonalTheory.scalesCatalog {
            let scaleSet = Set(sc.intervalsQ.map { (($0 % 24) + 24) % 24 })
            if chordSet.isSubset(of: scaleSet) {
                let isMicro = sc.intervalsQ.contains { $0 % 2 != 0 }
                matches.append(CompatibleModeMatch(
                    id: "scale_\(sc.id)",
                    kind: .scale,
                    entityId: sc.id,
                    name: sc.name,
                    subtitle: sc.bridgeText,
                    isMicrotonal: isMicro
                ))
            }
        }

        return matches
    }
}

public enum PercussionKitCategory: String, CaseIterable, Identifiable, Codable, Sendable {
    case arabicLevant
    case persianOttomanIndia
    case brazilianAfroLatin
    case drumLab

    public var id: String { rawValue }

    public var label: String {
        switch self {
        case .arabicLevant: return "Árabe & Levante"
        case .persianOttomanIndia: return "Pérsia, Turquia & Índia"
        case .brazilianAfroLatin: return "Brasil & Afro-Latino"
        case .drumLab: return "Bateria DrumLab"
        }
    }
}

public enum PercussionKitProfile: String, CaseIterable, Identifiable, Codable, Sendable {
    case egyptianDarbuka
    case turkishDarbuka
    case clayDoholla
    case classicRiqq
    case sufiBendirDaf
    case persianTombak
    case tablaBaya
    case mridangam
    case cajonPalmas
    case pandeiroZabumba
    case atabaqueAgogo
    case congaClave
    case drumLabAcoustic
    case drumLabJazzBrush
    case drumLabFunkDry
    case drumLabElectronic

    public var id: String { rawValue }

    public var label: String {
        switch self {
        case .egyptianDarbuka: return "Darbuka Egípcia (Alumínio)"
        case .turkishDarbuka: return "Darbuka Turca (Cobre Seco)"
        case .clayDoholla: return "Doholla de Barro (Grave)"
        case .classicRiqq: return "Riq Clássico (Platinelas)"
        case .sufiBendirDaf: return "Bendir & Daf Sufi"
        case .persianTombak: return "Tombak Persa (Madeira)"
        case .tablaBaya: return "Tabla & Baya (Hindustani)"
        case .mridangam: return "Mridangam (Carnático)"
        case .cajonPalmas: return "Cajón & Palmas (Flamenco)"
        case .pandeiroZabumba: return "Pandeiro & Zabumba (Brasil)"
        case .atabaqueAgogo: return "Atabaque & Agogô (Ijexá)"
        case .congaClave: return "Conga & Clave (Afro-Cubano)"
        case .drumLabAcoustic: return "DrumLab Acústica (Estúdio)"
        case .drumLabJazzBrush: return "DrumLab Jazz (Vassourinhas)"
        case .drumLabFunkDry: return "DrumLab Funk (Caixa Seca)"
        case .drumLabElectronic: return "DrumLab Eletrônica (808/909)"
        }
    }

    public var shortLabel: String {
        switch self {
        case .egyptianDarbuka: return "Darbuka Eg."
        case .turkishDarbuka: return "Darbuka Tr."
        case .clayDoholla: return "Doholla"
        case .classicRiqq: return "Riq"
        case .sufiBendirDaf: return "Bendir/Daf"
        case .persianTombak: return "Tombak"
        case .tablaBaya: return "Tabla"
        case .mridangam: return "Mridangam"
        case .cajonPalmas: return "Cajón"
        case .pandeiroZabumba: return "Zabumba"
        case .atabaqueAgogo: return "Atabaque"
        case .congaClave: return "Conga"
        case .drumLabAcoustic: return "DrumLab Ac."
        case .drumLabJazzBrush: return "DrumLab Jazz"
        case .drumLabFunkDry: return "DrumLab Funk"
        case .drumLabElectronic: return "DrumLab 808"
        }
    }

    public var category: PercussionKitCategory {
        switch self {
        case .egyptianDarbuka, .turkishDarbuka, .clayDoholla, .classicRiqq, .sufiBendirDaf:
            return .arabicLevant
        case .persianTombak, .tablaBaya, .mridangam:
            return .persianOttomanIndia
        case .cajonPalmas, .pandeiroZabumba, .atabaqueAgogo, .congaClave:
            return .brazilianAfroLatin
        case .drumLabAcoustic, .drumLabJazzBrush, .drumLabFunkDry, .drumLabElectronic:
            return .drumLab
        }
    }

    public static func kits(in category: PercussionKitCategory) -> [PercussionKitProfile] {
        allCases.filter { $0.category == category }
    }
}

public struct ActiveEntitySnapshot {
    public let mode: EntityMode
    public let title: String
    public let shortName: String
    public let subtitle: String
    public let description: String
    public let steps24: [Int]
    public let orderedIntervalsQ: [Int]
    public let degrees: [String]
    public let ghammazQ: Int
    public let traditionalRootQ: Int
    public let centsDev: [Int: Double]
    public let bridgeMaqamId: String?
    public let bridgeText: String?
    public let cadence: CadenceDefinition?
    public let activeCadenceStep: CadenceStep?
    public let activeRootOffsetQ: Int

    public func contains(quarterToneFromRoot q: Int) -> Bool {
        let mod = ((q % 24) + 24) % 24
        return steps24.contains(mod)
    }

    public func degreeLabel(forRelativeQ relQ: Int) -> String? {
        let mod = ((relQ % 24) + 24) % 24
        if let idx = steps24.firstIndex(of: mod) {
            if idx < degrees.count { return degrees[idx] }
            return "\(idx + 1)" + (mod % 2 != 0 ? "-" : "")
        }
        return nil
    }
}
