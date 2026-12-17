import Foundation

// MARK: - 24-TET Quarter-Tone & Maqam Engine (SSOT compatible with Sayr Web)

public struct MaqamDefinition: Identifiable, Hashable {
    public let id: String
    public let name: String
    public let arabicName: String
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

public enum IqaBeatKind: String, Codable {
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
            character: "Nobre, luminoso · 3ª e 7ª neutras (-50¢)",
            steps24: [0, 4, 7, 10, 14, 18, 21],
            emphasisSteps: [7, 14, 21]
        ),
        MaqamDefinition(
            id: "bayati", name: "Bayati", arabicName: "بياتي",
            character: "Íntimo, lírico · 2ª neutra (-50¢)",
            steps24: [0, 3, 6, 10, 14, 16, 20],
            emphasisSteps: [3, 10]
        ),
        MaqamDefinition(
            id: "hijaz", name: "Hijaz", arabicName: "حجاز",
            character: "Dramático, desértico · 2ª aumentada",
            steps24: [0, 2, 8, 10, 14, 16, 20],
            emphasisSteps: [2, 8, 10]
        ),
        MaqamDefinition(
            id: "nahawand", name: "Nahawand", arabicName: "نهاوند",
            character: "Expressivo, menor harmônico/melódico",
            steps24: [0, 4, 6, 10, 14, 16, 22],
            emphasisSteps: [6, 14]
        ),
        MaqamDefinition(
            id: "kurd", name: "Kurd", arabicName: "كرد",
            character: "Urbano, frígio contemporâneo",
            steps24: [0, 2, 6, 10, 14, 16, 20],
            emphasisSteps: [2, 10]
        ),
        MaqamDefinition(
            id: "saba", name: "Saba", arabicName: "صبا",
            character: "Nostálgico, 4ª diminuta sobre Bayati",
            steps24: [0, 3, 6, 8, 12, 16, 20],
            emphasisSteps: [3, 8]
        ),
        MaqamDefinition(
            id: "sikah", name: "Sikah", arabicName: "سيكاه",
            character: "Suspenso, tônica em quarto de tom",
            steps24: [0, 3, 7, 11, 14, 17, 21],
            emphasisSteps: [7, 14]
        ),
        MaqamDefinition(
            id: "ajam", name: "Ajam", arabicName: "عجم",
            character: "Aberto, majestoso · modo maior",
            steps24: [0, 4, 8, 10, 14, 18, 22],
            emphasisSteps: [8, 14]
        )
    ]

    public static let iqaPatterns: [IqaPattern] = [
        IqaPattern(id: "maqsum", name: "Maqsum", meterLabel: "4/4", beats: [.dum, .tak, .rest, .tak, .dum, .rest, .tak, .rest]),
        IqaPattern(id: "baladi", name: "Baladi", meterLabel: "4/4", beats: [.dum, .dum, .rest, .tak, .dum, .rest, .tak, .rest]),
        IqaPattern(id: "samai", name: "Sama'i Thaqil", meterLabel: "10/8", beats: [.dum, .rest, .rest, .tak, .rest, .dum, .dum, .tak, .rest, .rest]),
        IqaPattern(id: "wahda", name: "Wahda", meterLabel: "4/4", beats: [.dum, .rest, .rest, .tak, .rest, .rest, .tak, .rest]),
        IqaPattern(id: "malfuf", name: "Malfuf", meterLabel: "2/4", beats: [.dum, .rest, .rest, .tak, .rest, .rest, .tak, .rest]),
        IqaPattern(id: "chiftetelli", name: "Chiftetelli", meterLabel: "8/4", beats: [.dum, .rest, .tak, .rest, .tak, .rest, .tak, .rest, .dum, .rest, .dum, .rest, .tak, .rest, .rest, .rest])
    ]

    /// Standard Arabic Oud tuning (low to high: C2, F2, A2, D3, G3, C4) in 24-TET MIDI*2
    public static let oudCourses: [StringCourse] = [
        StringCourse(id: 0, name: "C4", openQ: 120),
        StringCourse(id: 1, name: "G3", openQ: 110),
        StringCourse(id: 2, name: "D3", openQ: 100),
        StringCourse(id: 3, name: "A2", openQ: 90),
        StringCourse(id: 4, name: "F2", openQ: 82),
        StringCourse(id: 5, name: "C2", openQ: 72)
    ]

    /// Standard 6-string Guitar tuning (high E4 down to low E2) in 24-TET MIDI*2
    public static let guitarStrings: [StringCourse] = [
        StringCourse(id: 0, name: "E4", openQ: 128),
        StringCourse(id: 1, name: "B3", openQ: 118),
        StringCourse(id: 2, name: "G3", openQ: 110),
        StringCourse(id: 3, name: "D3", openQ: 100),
        StringCourse(id: 4, name: "A2", openQ: 90),
        StringCourse(id: 5, name: "E2", openQ: 80)
    ]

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
