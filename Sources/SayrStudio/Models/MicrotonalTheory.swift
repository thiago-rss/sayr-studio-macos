import Foundation

// MARK: - 24-TET Quarter-Tone, 16 Maqamat, 10 Iqa'at & Instrument Tunings (SSOT)

public struct MaqamDefinition: Identifiable, Hashable {
    public let id: String
    public let name: String
    public let arabicName: String
    public let ajnas: String
    public let character: String
    /// Quarter-tone steps (0..23) relative to tonic in 24-TET (1 step = 50 cents)
    public let steps24: [Int]
    /// Characteristic microtonal / ghammaz emphasis degrees
    public let emphasisSteps: Set<Int>

    public func contains(quarterToneFromRoot q: Int) -> Bool {
        let mod = ((q % 24) + 24) % 24
        return steps24.contains(mod)
    }

    public func isEmphasis(quarterToneFromRoot q: Int) -> Bool {
        let mod = ((q % 24) + 24) % 24
        return emphasisSteps.contains(mod)
    }
}

public struct RootNote: Identifiable, Hashable {
    public let id: Int // quarter-tone offset from C (0..22)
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
    /// Quarter-tone MIDI index where C4 = 120 (MIDI 60 * 2)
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
        MaqamDefinition(
            id: "rast", name: "Rast", arabicName: "راست",
            ajnas: "Jins Rast + Upper Rast",
            character: "Nobre, luminoso · 3ª e 7ª neutras (-50¢)",
            steps24: [0, 4, 7, 10, 14, 18, 21],
            emphasisSteps: [7, 14, 21]
        ),
        MaqamDefinition(
            id: "bayati", name: "Bayati", arabicName: "بياتي",
            ajnas: "Jins Bayati + Nahawand",
            character: "Íntimo, lírico · 2ª neutra (-50¢)",
            steps24: [0, 3, 6, 10, 14, 16, 20],
            emphasisSteps: [3, 10]
        ),
        MaqamDefinition(
            id: "hijaz", name: "Hijaz", arabicName: "حجاز",
            ajnas: "Jins Hijaz + Nahawand/Rast",
            character: "Dramático, desértico · 2ª aumentada",
            steps24: [0, 2, 8, 10, 14, 16, 20],
            emphasisSteps: [2, 8, 10]
        ),
        MaqamDefinition(
            id: "nahawand", name: "Nahawand", arabicName: "نهاوند",
            ajnas: "Jins Nahawand + Hijaz/Kurd",
            character: "Expressivo, menor harmônico/melódico",
            steps24: [0, 4, 6, 10, 14, 16, 22],
            emphasisSteps: [6, 14]
        ),
        MaqamDefinition(
            id: "kurd", name: "Kurd", arabicName: "كرد",
            ajnas: "Jins Kurd + Nahawand",
            character: "Urbano, frígio contemporâneo",
            steps24: [0, 2, 6, 10, 14, 16, 20],
            emphasisSteps: [2, 10]
        ),
        MaqamDefinition(
            id: "saba", name: "Saba", arabicName: "صبا",
            ajnas: "Jins Saba + Hijaz",
            character: "Nostálgico · 4ª diminuta sobre Bayati",
            steps24: [0, 3, 6, 8, 12, 16, 20],
            emphasisSteps: [3, 8]
        ),
        MaqamDefinition(
            id: "sikah", name: "Sikah", arabicName: "سيكاه",
            ajnas: "Jins Sikah + Upper Rast",
            character: "Suspenso · tônica em quarto de tom",
            steps24: [0, 3, 7, 11, 14, 17, 21],
            emphasisSteps: [7, 14]
        ),
        MaqamDefinition(
            id: "ajam", name: "Ajam", arabicName: "عجم",
            ajnas: "Jins Ajam + Upper Ajam",
            character: "Aberto, majestoso · modo maior",
            steps24: [0, 4, 8, 10, 14, 18, 22],
            emphasisSteps: [8, 14]
        ),
        MaqamDefinition(
            id: "suznak", name: "Suznak", arabicName: "سوزناك",
            ajnas: "Jins Rast + Hijaz na 5ª",
            character: "Luminoso com tensão oriental na 5ª",
            steps24: [0, 4, 7, 10, 14, 16, 22],
            emphasisSteps: [7, 14, 16]
        ),
        MaqamDefinition(
            id: "hijaz_kar", name: "Hijaz Kar", arabicName: "حجاز كار",
            ajnas: "Jins Hijaz + Hijaz na 5ª",
            character: "Suntuoso · dupla 2ª aumentada simétrica",
            steps24: [0, 2, 8, 10, 14, 16, 22],
            emphasisSteps: [2, 8, 16]
        ),
        MaqamDefinition(
            id: "nikriz", name: "Nikriz", arabicName: "نكريز",
            ajnas: "Jins Nikriz + Nahawand",
            character: "Misterioso · 4ª aumentada sobre menor",
            steps24: [0, 4, 6, 12, 14, 18, 20],
            emphasisSteps: [6, 12, 14]
        ),
        MaqamDefinition(
            id: "nawa_athar", name: "Nawa Athar", arabicName: "نوى أثر",
            ajnas: "Jins Nikriz + Hijaz Kar",
            character: "Intenso, cigano oriental · duas 2ªs aumentadas",
            steps24: [0, 4, 6, 12, 14, 16, 22],
            emphasisSteps: [6, 12, 22]
        ),
        MaqamDefinition(
            id: "huzam", name: "Huzam", arabicName: "هزام",
            ajnas: "Jins Sikah + Hijaz na 3ª",
            character: "Elegante, melancólico · família Sikah",
            steps24: [0, 3, 7, 9, 15, 17, 21],
            emphasisSteps: [3, 7, 15]
        ),
        MaqamDefinition(
            id: "bastanikar", name: "Bastanikar", arabicName: "بسته نكار",
            ajnas: "Jins Sikah + Saba",
            character: "Profundo, contemplativo · Sikah + Saba",
            steps24: [0, 3, 7, 10, 13, 15, 20],
            emphasisSteps: [3, 7, 13]
        ),
        MaqamDefinition(
            id: "farahfaza", name: "Farahfaza", arabicName: "فرحفزا",
            ajnas: "Jins Nahawand + Kurd",
            character: "Aveludado · Nahawand em Sol com cadência lírica",
            steps24: [0, 4, 6, 10, 14, 16, 20],
            emphasisSteps: [6, 14]
        ),
        MaqamDefinition(
            id: "athar_kurd", name: "Athar Kurd", arabicName: "أثر كرد",
            ajnas: "Jins Athar Kurd + Hijaz",
            character: "Moderno · Kurd com 4ª aumentada",
            steps24: [0, 2, 6, 12, 14, 16, 22],
            emphasisSteps: [2, 12, 14]
        )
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
        ])
    ]

    public static var oudCourses: [StringCourse] { oudTunings[0].courses }
    public static var guitarStrings: [StringCourse] { guitarTunings[0].courses }

    /// Converts a 24-TET quarter-tone index (where A4 = MIDI 69 * 2 = 138) to Hz
    public static func frequencyHz(forQuarterTone q: Double, a4Hz: Double = 440.0) -> Double {
        return a4Hz * pow(2.0, (q - 138.0) / 24.0)
    }

    /// Converts Hz back to continuous 24-TET quarter-tone index (A4 = 138.0)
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
