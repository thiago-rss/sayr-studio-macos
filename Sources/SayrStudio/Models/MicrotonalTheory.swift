import Foundation

// MARK: - 24-TET Quarter-Tone, 30 Maqamat/Modes, 5 Temperaments, 10 Iqa'at, Tunings & Dulab Repertoire (SSOT)

public enum NeckLabelMode: String, CaseIterable, Identifiable, Codable {
    case notes
    case degrees
    case cents
    case intervals

    public var id: String { rawValue }

    public var label: String {
        switch self {
        case .notes: return "Notas"
        case .degrees: return "Graus"
        case .cents: return "Cents"
        case .intervals: return "Intervalos"
        }
    }
}

public enum TemperamentProfile: String, CaseIterable, Identifiable, Codable {
    case tet24
    case cairo
    case levant
    case istanbul53
    case just5

    public var id: String { rawValue }

    public var name: String {
        switch self {
        case .tet24: return "24-TET Padrão"
        case .cairo: return "Cairo (Egípcio)"
        case .levant: return "Levante (Sírio)"
        case .istanbul53: return "Istambul (53-TET)"
        case .just5: return "Entonação Justa"
        }
    }

    public var subtitle: String {
        switch self {
        case .tet24: return "Quartos de tom simétricos de 50¢ exatos."
        case .cairo: return "3ª neutra mais brilhante (+10¢) e 2ª neutra relaxada (-10¢)."
        case .levant: return "2ª aumentada comprimida (±12¢) e 3ª neutra central (350¢)."
        case .istanbul53: return "Komas otomanos de 22,6¢ (Segah ~340¢, Ussak ~158¢)."
        case .just5: return "Quinta pura 3:2 (702¢), quarta 4:3 (498¢) e terça maior 5:4 (386¢)."
        }
    }

    /// Micro-intonation offset in cents relative to 24-TET for a given relative quarter-tone step (0..23)
    public func centsOffset(forRelativeQ relQ: Int) -> Double {
        let r = ((relQ % 24) + 24) % 24
        switch self {
        case .tet24:
            return 0.0
        case .cairo:
            switch r {
            case 3: return -10.0  // Bayati E- slightly lower
            case 7: return +10.0  // Rast E- brighter
            case 21: return +8.0  // Awj B- brighter
            default: return 0.0
            }
        case .levant:
            switch r {
            case 2: return +12.0  // Hijaz b2 slightly raised
            case 8: return -12.0  // Hijaz 3 slightly lowered (compressed aug2)
            case 3: return -12.0  // Bayati gravity
            default: return 0.0
            }
        case .istanbul53:
            switch r {
            case 3: return +8.0
            case 7: return -10.0  // Segah ~340c
            case 14: return +2.0  // 53-TET 5th = 701.9c
            case 21: return -9.0
            default: return 0.0
            }
        case .just5:
            switch r {
            case 4: return +4.0   // 9:8 = 204c
            case 6: return +16.0  // 6:5 = 316c
            case 8: return -14.0  // 5:4 = 386c
            case 10: return -2.0  // 4:3 = 498c
            case 14: return +2.0  // 3:2 = 702c
            case 18: return -16.0 // 5:3 = 884c
            case 22: return -12.0 // 15:8 = 1088c
            default: return 0.0
            }
        }
    }
}

public struct MaqamDefinition: Identifiable, Hashable {
    public let id: String
    public let name: String
    public let arabicName: String
    public let ajnas: String
    public let character: String
    public let steps24: [Int]
    public let emphasisSteps: Set<Int>

    public func contains(quarterToneFromRoot q: Int) -> Bool {
        let mod = ((q % 24) + 24) % 24
        return steps24.contains(mod)
    }

    public func isEmphasis(quarterToneFromRoot q: Int) -> Bool {
        let mod = ((q % 24) + 24) % 24
        return emphasisSteps.contains(mod)
    }

    public func degreeIndex(forRelativeQ relQ: Int) -> Int? {
        let mod = ((relQ % 24) + 24) % 24
        return steps24.firstIndex(of: mod)
    }
}

public struct RootNote: Identifiable, Hashable {
    public let id: Int
    public let label: String
    public let arabic: String
}

public enum IqaBeatKind: String, Codable, CaseIterable {
    case dum = "D"
    case tak = "T"
    case ka = "k"
    case rest = "."

    public var label: String {
        switch self {
        case .dum: return "Dum"
        case .tak: return "Tak"
        case .ka: return "Ka"
        case .rest: return "Es"
        }
    }

    public var next: IqaBeatKind {
        switch self {
        case .dum: return .tak
        case .tak: return .ka
        case .ka: return .rest
        case .rest: return .dum
        }
    }
}

public struct IqaPattern: Identifiable, Hashable {
    public let id: String
    public let name: String
    public let meterLabel: String
    public let beats: [IqaBeatKind]
}

public struct StringCourse: Identifiable, Hashable {
    public let id: Int
    public let name: String
    public let openQ: Int
}

public struct InstrumentTuning: Identifiable, Hashable {
    public let id: String
    public let name: String
    public let courses: [StringCourse]

    public var openQuarterTones: [Int] {
        courses.map { $0.openQ }
    }
}

public struct ModalChord: Identifiable, Hashable {
    public let id: String
    public let degreeRoman: String
    public let name: String
    public let quality: String
    /// Relative quarter-tone steps (mod 24) from maqam root
    public let relSteps24: [Int]
    /// Concrete quarter-tone offsets from base octave for playback
    public let voicingOffsets: [Int]
}

public struct RepertoirePhrase: Identifiable, Hashable {
    public let id: String
    public let title: String
    public let category: String
    public let maqamId: String
    public let rootQ: Int
    public let iqaId: String
    public let bpm: Int
    public let description: String
    /// Sequence of (quarterToneOffsetFromRoot, beatDurationUnits)
    public let notes: [(offsetQ: Int, beats: Double)]

    public static func == (lhs: RepertoirePhrase, rhs: RepertoirePhrase) -> Bool {
        lhs.id == rhs.id
    }

    public func hash(into hasher: inout Hasher) {
        hasher.combine(id)
    }
}

public enum MicrotonalTheory {
    public static let roots: [RootNote] = [
        RootNote(id: 0, label: "C", arabic: "Rast"),
        RootNote(id: 2, label: "C#", arabic: "Zirgulah"),
        RootNote(id: 4, label: "D", arabic: "Dukah"),
        RootNote(id: 6, label: "Eb", arabic: "Kurd"),
        RootNote(id: 8, label: "E", arabic: "Buselik"),
        RootNote(id: 10, label: "F", arabic: "Jaharkah"),
        RootNote(id: 12, label: "F#", arabic: "Hijaz"),
        RootNote(id: 14, label: "G", arabic: "Nawa"),
        RootNote(id: 16, label: "Ab", arabic: "Hisar"),
        RootNote(id: 18, label: "A", arabic: "Husayni"),
        RootNote(id: 20, label: "Bb", arabic: "Ajam"),
        RootNote(id: 22, label: "B", arabic: "Mahur")
    ]

    public static let maqamat: [MaqamDefinition] = [
        MaqamDefinition(id: "rast", name: "Rast", arabicName: "راست", ajnas: "Jins Rast + Upper Rast", character: "Nobre, luminoso · 3ª e 7ª neutras (-50¢)", steps24: [0, 4, 7, 10, 14, 18, 21], emphasisSteps: [7, 14, 21]),
        MaqamDefinition(id: "bayati", name: "Bayati", arabicName: "بياتي", ajnas: "Jins Bayati + Nahawand", character: "Íntimo, lírico · 2ª neutra (-50¢)", steps24: [0, 3, 6, 10, 14, 16, 20], emphasisSteps: [3, 10]),
        MaqamDefinition(id: "hijaz", name: "Hijaz", arabicName: "حجاز", ajnas: "Jins Hijaz + Nahawand/Rast", character: "Dramático, desértico · 2ª aumentada", steps24: [0, 2, 8, 10, 14, 16, 20], emphasisSteps: [2, 8, 10]),
        MaqamDefinition(id: "nahawand", name: "Nahawand", arabicName: "نهاوند", ajnas: "Jins Nahawand + Hijaz/Kurd", character: "Expressivo, menor harmônico/melódico", steps24: [0, 4, 6, 10, 14, 16, 22], emphasisSteps: [6, 14]),
        MaqamDefinition(id: "kurd", name: "Kurd", arabicName: "كرد", ajnas: "Jins Kurd + Nahawand", character: "Urbano, frígio contemporâneo", steps24: [0, 2, 6, 10, 14, 16, 20], emphasisSteps: [2, 10]),
        MaqamDefinition(id: "saba", name: "Saba", arabicName: "صبا", ajnas: "Jins Saba + Hijaz em 3", character: "Nostálgico · 4ª diminuta sobre Bayati", steps24: [0, 3, 6, 8, 12, 16, 20], emphasisSteps: [3, 8]),
        MaqamDefinition(id: "sikah", name: "Sikah", arabicName: "سيكاه", ajnas: "Jins Sikah + Upper Rast", character: "Suspenso · tônica em quarto de tom", steps24: [0, 3, 7, 11, 14, 17, 21], emphasisSteps: [7, 14]),
        MaqamDefinition(id: "ajam", name: "Ajam", arabicName: "عجم", ajnas: "Jins Ajam + Upper Ajam", character: "Aberto, majestoso · modo maior", steps24: [0, 4, 8, 10, 14, 18, 22], emphasisSteps: [8, 14]),
        MaqamDefinition(id: "suznak", name: "Suznak", arabicName: "سوزناك", ajnas: "Jins Rast + Hijaz na 5ª", character: "Luminoso com tensão oriental na 5ª", steps24: [0, 4, 7, 10, 14, 16, 22], emphasisSteps: [7, 14, 16]),
        MaqamDefinition(id: "hijaz_kar", name: "Hijaz Kar", arabicName: "حجاز كار", ajnas: "Jins Hijaz + Hijaz na 5ª", character: "Suntuoso · dupla 2ª aumentada simétrica", steps24: [0, 2, 8, 10, 14, 16, 22], emphasisSteps: [2, 8, 16]),
        MaqamDefinition(id: "nikriz", name: "Nikriz", arabicName: "نكريز", ajnas: "Jins Nikriz + Nahawand", character: "Misterioso · 4ª aumentada sobre menor", steps24: [0, 4, 6, 12, 14, 18, 20], emphasisSteps: [6, 12, 14]),
        MaqamDefinition(id: "nawa_athar", name: "Nawa Athar", arabicName: "نوى أثر", ajnas: "Jins Nikriz + Hijaz Kar", character: "Intenso, cigano oriental · duas 2ªs aumentadas", steps24: [0, 4, 6, 12, 14, 16, 22], emphasisSteps: [6, 12, 22]),
        MaqamDefinition(id: "huzam", name: "Huzam", arabicName: "هزام", ajnas: "Jins Sikah + Hijaz na 3ª", character: "Elegante, melancólico · família Sikah", steps24: [0, 3, 7, 9, 15, 17, 21], emphasisSteps: [3, 7, 15]),
        MaqamDefinition(id: "bastanikar", name: "Bastanikar", arabicName: "بسته نكار", ajnas: "Jins Sikah + Saba", character: "Profundo, contemplativo · Sikah + Saba", steps24: [0, 3, 7, 10, 13, 15, 20], emphasisSteps: [3, 7, 13]),
        MaqamDefinition(id: "farahfaza", name: "Farahfaza", arabicName: "فرحفزا", ajnas: "Jins Nahawand + Kurd", character: "Aveludado · Nahawand com cadência lírica", steps24: [0, 4, 6, 10, 14, 16, 20], emphasisSteps: [6, 14]),
        MaqamDefinition(id: "athar_kurd", name: "Athar Kurd", arabicName: "أثر كرد", ajnas: "Jins Athar Kurd + Hijaz", character: "Moderno · Kurd com 4ª aumentada", steps24: [0, 2, 6, 12, 14, 16, 22], emphasisSteps: [2, 12, 14]),
        // 14 Additional Canonical Maqamat & Fusion Modes (30 total)
        MaqamDefinition(id: "bayati_shuri", name: "Bayati Shuri", arabicName: "بياتي شوري", ajnas: "Jins Bayati + Hijaz na 4ª", character: "Lírico com clímax ardente em Hijaz", steps24: [0, 3, 6, 10, 12, 18, 20], emphasisSteps: [3, 10, 18]),
        MaqamDefinition(id: "saba_zamzam", name: "Saba Zamzam", arabicName: "صبا زمزم", ajnas: "Jins Saba Zamzam + Hijaz", character: "Saba sem quartos de tom · 2ª menor + 4ª dim", steps24: [0, 2, 6, 8, 12, 16, 20], emphasisSteps: [2, 8]),
        MaqamDefinition(id: "hijaz_kar_kurd", name: "Hijaz Kar Kurd", arabicName: "حجاز كار كرد", ajnas: "Jins Kurd + Hijaz na 5ª", character: "Clássico otomano · Kurd base + brilho na 5ª", steps24: [0, 2, 6, 10, 14, 16, 22], emphasisSteps: [2, 14, 22]),
        MaqamDefinition(id: "nairuz", name: "Nairuz", arabicName: "نيروز", ajnas: "Jins Rast + Bayati na 5ª", character: "Festivo · Rast com 6ª neutra na subida", steps24: [0, 4, 7, 10, 14, 17, 20], emphasisSteps: [7, 14, 17]),
        MaqamDefinition(id: "mahur", name: "Mahur", arabicName: "ماهور", ajnas: "Jins Rast + Ajam na 5ª", character: "Regal · Rast luminoso com 7ª maior", steps24: [0, 4, 7, 10, 14, 18, 22], emphasisSteps: [7, 14, 22]),
        MaqamDefinition(id: "lami", name: "Lami", arabicName: "لامي", ajnas: "Jins Kurd + Kurd na 4ª", character: "Iraquiano contemporâneo · b2 e b5 melancólicos", steps24: [0, 2, 6, 10, 12, 16, 20], emphasisSteps: [2, 10, 12]),
        MaqamDefinition(id: "jiharkah", name: "Jiharkah", arabicName: "جهاركاه", ajnas: "Jins Jiharkah + Upper Rast", character: "Radiante · Ajam base com 7ª neutra", steps24: [0, 4, 8, 10, 14, 18, 21], emphasisSteps: [8, 14, 21]),
        MaqamDefinition(id: "shawq_afza", name: "Shawq Afza", arabicName: "شوق أفزا", ajnas: "Jins Ajam + Saba na 5ª", character: "Alegre e nostálgico · Ajam + cor de Hijaz", steps24: [0, 4, 8, 10, 14, 16, 22], emphasisSteps: [8, 14, 16]),
        MaqamDefinition(id: "mustaar", name: "Musta'ar", arabicName: "مستعار", ajnas: "Jins Musta'ar + Nahawand", character: "Raro e delicado · Sikah com 2ª aumentada", steps24: [0, 5, 7, 10, 14, 17, 21], emphasisSteps: [5, 7]),
        MaqamDefinition(id: "yakah", name: "Yakah", arabicName: "يكاه", ajnas: "Jins Rast em G grave", character: "Profundo e solene · registro grave do Oud", steps24: [0, 4, 7, 10, 14, 18, 21], emphasisSteps: [7, 14]),
        MaqamDefinition(id: "lydian_b7", name: "Lídio b7 (Nordestino)", arabicName: "ليديان", ajnas: "Modo Acústico / Baião", character: "Fusão brasileira e jazz modal · #4 + b7", steps24: [0, 4, 8, 12, 14, 18, 20], emphasisSteps: [12, 20]),
        MaqamDefinition(id: "dorian_fusion", name: "Dórico Modal", arabicName: "دوري", ajnas: "Jazz Modal / Celta", character: "Sofisticado · menor com 6ª maior", steps24: [0, 4, 6, 10, 14, 18, 20], emphasisSteps: [6, 18]),
        MaqamDefinition(id: "phrygian_dom", name: "Frígio Dominante", arabicName: "فلامنكو", ajnas: "Flamenco / Al-Andalus", character: "Vigoroso · 12-TET espanhol de Ziryab", steps24: [0, 2, 8, 10, 14, 16, 20], emphasisSteps: [2, 8]),
        MaqamDefinition(id: "melodic_minor", name: "Menor Melódica", arabicName: "صغير", ajnas: "Jazz Contemporâneo", character: "Cristalino · b3 com 6ª e 7ª maiores", steps24: [0, 4, 6, 10, 14, 18, 22], emphasisSteps: [6, 22])
    ]

    public static let iqaPatterns: [IqaPattern] = [
        IqaPattern(id: "maqsum", name: "Maqsum", meterLabel: "4/4", beats: [.dum, .tak, .rest, .tak, .dum, .rest, .tak, .rest]),
        IqaPattern(id: "baladi", name: "Baladi", meterLabel: "4/4", beats: [.dum, .dum, .rest, .tak, .dum, .rest, .tak, .rest]),
        IqaPattern(id: "samai", name: "Sama'i Thaqil", meterLabel: "10/8", beats: [.dum, .rest, .rest, .tak, .rest, .dum, .dum, .tak, .rest, .rest]),
        IqaPattern(id: "jurjina", name: "Jurjina", meterLabel: "10/8", beats: [.dum, .rest, .tak, .dum, .rest, .tak, .rest, .tak, .ka, .rest]),
        IqaPattern(id: "dawr_hindi", name: "Dawr Hindi", meterLabel: "7/8", beats: [.dum, .rest, .tak, .tak, .dum, .tak, .rest]),
        IqaPattern(id: "wahda", name: "Wahda", meterLabel: "4/4", beats: [.dum, .rest, .rest, .tak, .rest, .rest, .tak, .rest]),
        IqaPattern(id: "malfuf", name: "Malfuf", meterLabel: "2/4", beats: [.dum, .rest, .rest, .tak, .rest, .rest, .tak, .rest]),
        IqaPattern(id: "ayyub", name: "Ayyub (Zar)", meterLabel: "2/4", beats: [.dum, .rest, .rest, .ka, .dum, .rest, .tak, .rest]),
        IqaPattern(id: "fox", name: "Fox", meterLabel: "2/4", beats: [.dum, .rest, .tak, .rest, .tak, .rest, .tak, .rest]),
        IqaPattern(id: "chiftetelli", name: "Chiftetelli", meterLabel: "8/4", beats: [.dum, .rest, .tak, .rest, .tak, .rest, .tak, .rest, .dum, .rest, .dum, .rest, .tak, .rest, .rest, .rest])
    ]

    public static let oudTunings: [InstrumentTuning] = [
        InstrumentTuning(id: "arabic_cc", name: "Árabe Padrão (C–C)", courses: [
            StringCourse(id: 0, name: "C4", openQ: 120),
            StringCourse(id: 1, name: "G3", openQ: 110),
            StringCourse(id: 2, name: "D3", openQ: 100),
            StringCourse(id: 3, name: "A2", openQ: 90),
            StringCourse(id: 4, name: "F2", openQ: 82),
            StringCourse(id: 5, name: "C2", openQ: 72)
        ]),
        InstrumentTuning(id: "arabic_dd", name: "Árabe Agudo (D–D)", courses: [
            StringCourse(id: 0, name: "D4", openQ: 124),
            StringCourse(id: 1, name: "A3", openQ: 114),
            StringCourse(id: 2, name: "E3", openQ: 104),
            StringCourse(id: 3, name: "B2", openQ: 94),
            StringCourse(id: 4, name: "G2", openQ: 86),
            StringCourse(id: 5, name: "D2", openQ: 76)
        ]),
        InstrumentTuning(id: "iraqi_cf", name: "Iraquiano (F–C)", courses: [
            StringCourse(id: 0, name: "F4", openQ: 130),
            StringCourse(id: 1, name: "C4", openQ: 120),
            StringCourse(id: 2, name: "G3", openQ: 110),
            StringCourse(id: 3, name: "D3", openQ: 100),
            StringCourse(id: 4, name: "A2", openQ: 90),
            StringCourse(id: 5, name: "C2", openQ: 72)
        ]),
        InstrumentTuning(id: "turkish", name: "Turco (D–E)", courses: [
            StringCourse(id: 0, name: "D4", openQ: 124),
            StringCourse(id: 1, name: "A3", openQ: 114),
            StringCourse(id: 2, name: "E3", openQ: 104),
            StringCourse(id: 3, name: "B2", openQ: 94),
            StringCourse(id: 4, name: "F#2", openQ: 84),
            StringCourse(id: 5, name: "C#2", openQ: 74)
        ]),
        InstrumentTuning(id: "syrian_cf", name: "Sírio Clássico (C–F)", courses: [
            StringCourse(id: 0, name: "C4", openQ: 120),
            StringCourse(id: 1, name: "G3", openQ: 110),
            StringCourse(id: 2, name: "D3", openQ: 100),
            StringCourse(id: 3, name: "A2", openQ: 90),
            StringCourse(id: 4, name: "G2", openQ: 86),
            StringCourse(id: 5, name: "F2", openQ: 82)
        ])
    ]

    public static let guitarTunings: [InstrumentTuning] = [
        InstrumentTuning(id: "std_e", name: "Standard (E–E)", courses: [
            StringCourse(id: 0, name: "E4", openQ: 128),
            StringCourse(id: 1, name: "B3", openQ: 118),
            StringCourse(id: 2, name: "G3", openQ: 110),
            StringCourse(id: 3, name: "D3", openQ: 100),
            StringCourse(id: 4, name: "A2", openQ: 90),
            StringCourse(id: 5, name: "E2", openQ: 80)
        ]),
        InstrumentTuning(id: "dadgad", name: "DADGAD Modal", courses: [
            StringCourse(id: 0, name: "D4", openQ: 124),
            StringCourse(id: 1, name: "A3", openQ: 114),
            StringCourse(id: 2, name: "G3", openQ: 110),
            StringCourse(id: 3, name: "D3", openQ: 100),
            StringCourse(id: 4, name: "A2", openQ: 90),
            StringCourse(id: 5, name: "D2", openQ: 76)
        ]),
        InstrumentTuning(id: "drop_d", name: "Drop D", courses: [
            StringCourse(id: 0, name: "E4", openQ: 128),
            StringCourse(id: 1, name: "B3", openQ: 118),
            StringCourse(id: 2, name: "G3", openQ: 110),
            StringCourse(id: 3, name: "D3", openQ: 100),
            StringCourse(id: 4, name: "A2", openQ: 90),
            StringCourse(id: 5, name: "D2", openQ: 76)
        ]),
        InstrumentTuning(id: "open_d", name: "Open D (DADF#AD)", courses: [
            StringCourse(id: 0, name: "D4", openQ: 124),
            StringCourse(id: 1, name: "A3", openQ: 114),
            StringCourse(id: 2, name: "F#3", openQ: 108),
            StringCourse(id: 3, name: "D3", openQ: 100),
            StringCourse(id: 4, name: "A2", openQ: 90),
            StringCourse(id: 5, name: "D2", openQ: 76)
        ]),
        InstrumentTuning(id: "all_fourths", name: "Quartas (EADGCF)", courses: [
            StringCourse(id: 0, name: "F4", openQ: 130),
            StringCourse(id: 1, name: "C4", openQ: 120),
            StringCourse(id: 2, name: "G3", openQ: 110),
            StringCourse(id: 3, name: "D3", openQ: 100),
            StringCourse(id: 4, name: "A2", openQ: 90),
            StringCourse(id: 5, name: "E2", openQ: 80)
        ])
    ]

    public static let repertoirePhrases: [RepertoirePhrase] = [
        RepertoirePhrase(
            id: "dulab_rast", title: "Dulab Rast Clássico", category: "Dulab",
            maqamId: "rast", rootQ: 0, iqaId: "maqsum", bpm: 96,
            description: "Abertura tradicional que apresenta o Jins Rast (C–D–E-–F–G) e a descida cadencial via Bb.",
            notes: [(0, 1.0), (4, 0.5), (7, 0.5), (10, 0.5), (14, 1.5), (18, 0.5), (21, 0.5), (24, 1.0), (20, 0.5), (18, 0.5), (14, 1.0), (10, 0.5), (7, 0.5), (4, 0.5), (0, 2.0)]
        ),
        RepertoirePhrase(
            id: "dulab_bayati", title: "Dulab Bayati em D", category: "Dulab",
            maqamId: "bayati", rootQ: 4, iqaId: "samai", bpm: 90,
            description: "Frase lírica centrada no 2º grau neutro E- com atração descendente para o Qarar D.",
            notes: [(10, 1.0), (6, 0.5), (3, 0.5), (0, 1.0), (3, 0.5), (6, 0.5), (10, 1.0), (14, 1.0), (16, 0.5), (14, 0.5), (10, 1.0), (6, 0.5), (3, 0.5), (0, 2.0)]
        ),
        RepertoirePhrase(
            id: "dulab_hijaz", title: "Dulab Hijaz (Levante)", category: "Dulab",
            maqamId: "hijaz", rootQ: 4, iqaId: "maqsum", bpm: 104,
            description: "Entrada clássica descendo do Ghammaz (G) através da 2ª aumentada (F# → Eb → D).",
            notes: [(10, 1.0), (8, 0.5), (2, 0.5), (0, 1.0), (2, 0.5), (8, 0.5), (10, 1.0), (14, 1.0), (16, 0.5), (14, 0.5), (10, 0.5), (8, 0.5), (2, 0.5), (0, 2.0)]
        ),
        RepertoirePhrase(
            id: "taqsim_saba", title: "Istihlal Maqam Saba", category: "Taqsim",
            maqamId: "saba", rootQ: 4, iqaId: "wahda", bpm: 76,
            description: "Ato 1 contemplativo destacando a 4ª diminuta (Gb → F) e o lamento do Huzn.",
            notes: [(0, 1.5), (3, 0.75), (6, 1.0), (8, 0.75), (6, 1.5), (12, 0.75), (8, 0.75), (6, 1.0), (3, 0.75), (0, 2.0)]
        ),
        RepertoirePhrase(
            id: "longa_nahawand", title: "Motivo Longa Nahawand", category: "Longa",
            maqamId: "nahawand", rootQ: 0, iqaId: "malfuf", bpm: 122,
            description: "Agilidade rítmica em 2/4 explorando a sensível B natural e o salto dramático Ab–B.",
            notes: [(0, 0.5), (4, 0.5), (6, 0.5), (10, 0.5), (14, 1.0), (16, 0.5), (14, 0.5), (22, 0.5), (24, 1.0), (22, 0.5), (16, 0.5), (14, 0.5), (10, 0.5), (6, 0.5), (4, 0.5), (0, 1.5)]
        ),
        RepertoirePhrase(
            id: "cadencia_andaluza", title: "Cadência Andaluza (Ziryab)", category: "Fusão",
            maqamId: "phrygian_dom", rootQ: 4, iqaId: "maqsum", bpm: 112,
            description: "Descida harmônica iv–bIII–bII–I ligando Córdoba ao violão flamenco.",
            notes: [(10, 1.0), (14, 0.5), (10, 0.5), (8, 1.0), (10, 0.5), (8, 0.5), (2, 1.0), (8, 0.5), (2, 0.5), (0, 2.0)]
        ),
        RepertoirePhrase(
            id: "blue_maqam_riff", title: "Blue Maqam & Terça Neutra", category: "Fusão",
            maqamId: "rast", rootQ: 4, iqaId: "ayyub", bpm: 100,
            description: "Diálogo entre a blue note real de 350¢ e o groove hipnótico do Iqa' Ayyub.",
            notes: [(0, 0.75), (7, 0.75), (10, 0.5), (14, 1.0), (21, 0.5), (14, 0.5), (10, 0.5), (7, 0.75), (4, 0.5), (0, 1.5)]
        ),
        RepertoirePhrase(
            id: "baiao_lidio", title: "Frase Lídio b7 (Nordeste)", category: "Fusão",
            maqamId: "lydian_b7", rootQ: 0, iqaId: "fox", bpm: 114,
            description: "Modo acústico brasileiro (#4 + b7) idiomático em quartas no Oud e DADGAD.",
            notes: [(0, 0.5), (4, 0.5), (8, 0.5), (12, 0.5), (14, 1.0), (20, 0.5), (18, 0.5), (14, 0.5), (12, 0.5), (8, 0.5), (4, 0.5), (0, 1.5)]
        )
    ]

    public static func modalChords(for maqam: MaqamDefinition, rootQ: Int) -> [ModalChord] {
        let steps = maqam.steps24
        guard steps.count >= 5 else { return [] }
        let romans = ["I", "II", "III", "IV", "V", "VI", "VII"]
        var result: [ModalChord] = []

        for i in 0..<min(7, steps.count) {
            let s0 = steps[i]
            let s2 = steps[(i + 2) % steps.count] + ((i + 2) >= steps.count ? 24 : 0)
            let s4 = steps[(i + 4) % steps.count] + ((i + 4) >= steps.count ? 24 : 0)

            let thirdSpan = s2 - s0
            let fifthSpan = s4 - s0
            let quality: String
            if thirdSpan == 8 && fifthSpan == 14 { quality = "Maior" }
            else if thirdSpan == 6 && fifthSpan == 14 { quality = "Menor" }
            else if thirdSpan == 7 { quality = "Neutro (3-)" }
            else if fifthSpan == 12 { quality = "Dim (b5)" }
            else if fifthSpan == 16 { quality = "Aum (#5)" }
            else { quality = "Modal" }

            let chordRootLabel = pitchClassLabel(forQuarterTone: rootQ + s0)
            result.append(ModalChord(
                id: "triad_\(i)",
                degreeRoman: romans[i],
                name: "\(chordRootLabel) \(quality)",
                quality: quality,
                relSteps24: [s0 % 24, s2 % 24, s4 % 24],
                voicingOffsets: [s0, s2, s4]
            ))
        }

        // Add Signature Quartal Voicing (I - IV - VII/bVII) — iconic for Oud & DADGAD
        if steps.count >= 7 {
            let q0 = steps[0]
            let q3 = steps[3]
            let q6 = steps[6]
            let rootLbl = pitchClassLabel(forQuarterTone: rootQ + q0)
            result.append(ModalChord(
                id: "quartal_i",
                degreeRoman: "Q4",
                name: "\(rootLbl) Quartal",
                quality: "1–4–7",
                relSteps24: [q0 % 24, q3 % 24, q6 % 24],
                voicingOffsets: [q0, q3, q6]
            ))
        }

        return result
    }

    public static func intervalShortLabel(forRelativeQ relQ: Int) -> String {
        let r = ((relQ % 24) + 24) % 24
        let map: [Int: String] = [
            0: "R", 1: "¼", 2: "b2", 3: "2-", 4: "2", 5: "2+", 6: "b3", 7: "3-",
            8: "3", 9: "3+", 10: "4", 11: "4+", 12: "#4", 13: "5-", 14: "5",
            15: "5+", 16: "b6", 17: "6-", 18: "6", 19: "6+", 20: "b7", 21: "7-",
            22: "7", 23: "7+"
        ]
        return map[r] ?? "\(r)q"
    }

    public static var oudCourses: [StringCourse] { oudTunings[0].courses }
    public static var guitarStrings: [StringCourse] { guitarTunings[0].courses }

    /// Converts a 24-TET quarter-tone index (A4 = 138) to Hz with optional regional temperament offset
    public static func frequencyHz(
        forQuarterTone q: Double,
        rootQ: Int = 0,
        temperament: TemperamentProfile = .tet24,
        a4Hz: Double = 440.0
    ) -> Double {
        let relQ = ((Int(round(q)) - rootQ) % 24 + 24) % 24
        let extraCents = temperament.centsOffset(forRelativeQ: relQ)
        let totalCentsFromA4 = (q - 138.0) * 50.0 + extraCents
        return a4Hz * pow(2.0, totalCentsFromA4 / 1200.0)
    }

    public static func quarterTone(fromHz hz: Double, a4Hz: Double = 440.0) -> Double {
        guard hz > 20.0 else { return 138.0 }
        return 138.0 + 24.0 * log2(hz / a4Hz)
    }

    public static func noteLabel(forQuarterTone qInt: Int) -> String {
        let names = [
            "C", "C+", "C#", "Db-", "D", "D+", "Eb", "E-", "E", "E+",
            "F", "F+", "F#", "Gb-", "G", "G+", "Ab", "A-", "A", "A+",
            "Bb", "B-", "B", "B+"
        ]
        let idx = ((qInt % 24) + 24) % 24
        let octave = (qInt / 24) - 1
        return "\(names[idx])\(octave)"
    }

    public static func pitchClassLabel(forQuarterTone qInt: Int) -> String {
        let names = [
            "C", "C+", "C#", "D-", "D", "D+", "Eb", "E-", "E", "E+",
            "F", "F+", "F#", "G-", "G", "G+", "Ab", "A-", "A", "A+",
            "Bb", "B-", "B", "B+"
        ]
        let idx = ((qInt % 24) + 24) % 24
        return names[idx]
    }
}
