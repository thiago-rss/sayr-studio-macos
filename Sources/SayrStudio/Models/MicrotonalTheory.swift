import Foundation

// MARK: - 24-TET Quarter-Tone, 18+ Maqamat, 9 Ajnas, 15 Scales, 26 Chords, 6 Cadences, 19 Rhythms (SSOT)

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

public enum EntityMode: String, CaseIterable, Identifiable, Codable {
    case free
    case maqam
    case jins
    case scale
    case chord
    case cadence

    public var id: String { rawValue }

    public var label: String {
        switch self {
        case .free: return "Livre (Sem Escala)"
        case .maqam: return "Maqamat"
        case .jins: return "Blocos (Ajnas)"
        case .scale: return "Escalas & Modos"
        case .chord: return "Acordes"
        case .cadence: return "Cadências"
        }
    }

    public var shortLabel: String {
        switch self {
        case .free: return "Livre"
        case .maqam: return "Maqam"
        case .jins: return "Bloco"
        case .scale: return "Escala"
        case .chord: return "Acorde"
        case .cadence: return "Cadência"
        }
    }
}

public enum TemperamentProfile: String, CaseIterable, Identifiable, Codable, Sendable {
    case tet24
    case cairo
    case levant
    case istanbul53
    case just5
    case pythagorean
    case meantoneQuarter
    case werckmeisterIII
    case kirnbergerIII
    case vallotti
    case youngII
    case just7Limit
    case justZalzal
    case edo32

    public var id: String { rawValue }

    public var name: String {
        switch self {
        case .tet24: return "24-TET Padrão (12/24)"
        case .cairo: return "Cairo (Egípcio)"
        case .levant: return "Levante (Sírio)"
        case .istanbul53: return "Otomano 53-TET (Holdrian)"
        case .just5: return "Entonação Justa (5-Limit)"
        case .pythagorean: return "Pitagórico (Quintas 3/2)"
        case .meantoneQuarter: return "Meantone 1/4-Coma (Renascença)"
        case .werckmeisterIII: return "Werckmeister III (1691)"
        case .kirnbergerIII: return "Kirnberger III (Escola de Bach)"
        case .vallotti: return "Vallotti (Barroco Tardio)"
        case .youngII: return "Young II (Clássico 1799)"
        case .just7Limit: return "Entonação Justa (7-Limit / Blue)"
        case .justZalzal: return "Justo / Zalzal (11/9 · 12/11)"
        case .edo32: return "32-TET (32 Notas · 37,5¢)"
        }
    }

    public var subtitle: String {
        switch self {
        case .tet24: return "Quartos de tom simétricos de 50¢ exatos (12-TET/24-TET)."
        case .cairo: return "3ª neutra mais brilhante (+10¢) e 2ª neutra relaxada (-10¢)."
        case .levant: return "2ª aumentada comprimida (±12¢) e 3ª neutra central (350¢)."
        case .istanbul53: return "Komas otomanos de 22,6¢ (Segah ~340¢, Ussak ~158¢)."
        case .just5: return "Quinta pura 3:2 (702¢), quarta 4:3 (498¢) e terça maior 5:4 (386¢)."
        case .pythagorean: return "Cadeia de quintas puras 3:2 (701,96¢); terças maiores vivas (407,8¢)."
        case .meantoneQuarter: return "Terças maiores puras 5:4 (386,3¢) com batimento quase nulo; quinta do lobo em G#–Eb."
        case .werckmeisterIII: return "Bem-temperado de 1691: quatro quintas temperadas em 1/4 de coma pitagórica."
        case .kirnbergerIII: return "Bem-temperado da escola de Bach: terça C–E pura (5/4) e tonalidades com cores próprias."
        case .vallotti: return "Barroco tardio: seis quintas temperadas em 1/6 de coma e seis quintas puras."
        case .youngII: return "Temperamento clássico (1799) equilibrado para repertório de câmara e teclado."
        case .just7Limit: return "Inclui sétima harmônica 7/4 (-31,2¢) e terça septimal 7/6 (-33,1¢)."
        case .justZalzal: return "Intervalos neutros históricos de Mansur Zalzal (11/9 ≈ 347,4¢ e 12/11 ≈ 150,6¢)."
        case .edo32: return "Divisão igual em 32 passos de 37,5¢ — aproxima 5-limit e 7-limit simultaneamente."
        }
    }

    public var wolfInterval: String? {
        switch self {
        case .pythagorean: return "G#–Eb (-23,5¢)"
        case .meantoneQuarter: return "G#–Eb (+35,7¢)"
        case .just5, .just7Limit, .justZalzal: return "D–A (-21,5¢)"
        case .istanbul53: return "G#–Eb (-22,6¢)"
        default: return nil
        }
    }

    public func centsOffset(forRelativeQ relQ: Int) -> Double {
        let r = ((relQ % 24) + 24) % 24
        let pc12 = (r / 2) % 12
        switch self {
        case .tet24, .edo32:
            return 0.0
        case .cairo:
            switch r {
            case 3: return -10.0
            case 7: return +10.0
            case 21: return +8.0
            default: return 0.0
            }
        case .levant:
            switch r {
            case 2: return +12.0
            case 8: return -12.0
            case 3: return -12.0
            default: return 0.0
            }
        case .istanbul53:
            switch r {
            case 3: return +8.0
            case 7: return -10.0
            case 14: return +2.0
            case 21: return -9.0
            default:
                let t: [Double] = [0, 13.21, 3.77, -5.66, 7.55, -1.89, 11.32, 1.89, 15.09, 5.66, -3.77, 9.43]
                return r % 2 == 0 ? t[pc12] : 0.0
            }
        case .just5:
            let t: [Double] = [0, 11.73, 3.91, 15.64, -13.69, -1.96, -9.78, 1.96, 13.69, -15.64, 17.6, -11.73]
            return r % 2 == 0 ? t[pc12] : 0.0
        case .pythagorean:
            let t: [Double] = [0, 13.69, 3.91, -5.87, 7.82, -1.96, 11.73, 1.96, 15.64, 5.87, -3.91, 9.78]
            return r % 2 == 0 ? t[pc12] : 0.0
        case .meantoneQuarter:
            let t: [Double] = [0, -23.95, -6.84, 10.26, -13.69, 3.42, -20.53, -3.42, -27.37, -10.26, 6.84, -17.11]
            return r % 2 == 0 ? t[pc12] : 0.0
        case .werckmeisterIII:
            let t: [Double] = [0, -9.78, -7.82, -5.87, -9.78, -1.96, -11.73, -3.91, -7.82, -11.73, -3.91, -7.82]
            return r % 2 == 0 ? t[pc12] : 0.0
        case .kirnbergerIII:
            let t: [Double] = [0, -9.78, -6.84, -5.87, -13.69, -1.96, -9.78, -3.42, -7.82, -10.26, -3.91, -11.73]
            return r % 2 == 0 ? t[pc12] : 0.0
        case .vallotti:
            let t: [Double] = [0, -5.87, -3.91, -1.96, -7.82, 1.96, -7.82, -1.96, -3.91, -5.87, 0.0, -9.78]
            return r % 2 == 0 ? t[pc12] : 0.0
        case .youngII:
            let t: [Double] = [0, -9.78, -3.91, -5.87, -7.82, -1.96, -11.73, -1.96, -7.82, -5.87, -3.91, -9.78]
            return r % 2 == 0 ? t[pc12] : 0.0
        case .just7Limit:
            let t: [Double] = [0, 11.73, 3.91, -33.13, -13.69, -1.96, -17.49, 1.96, 13.69, -15.64, -31.17, -11.73]
            return r % 2 == 0 ? t[pc12] : 0.0
        case .justZalzal:
            let t: [Double] = [0, 11.73, 3.91, 15.64, -52.59, -1.96, -9.78, 1.96, 13.69, -15.64, 17.6, -50.64]
            if r == 3 { return +0.64 }
            if r == 7 { return -2.59 }
            if r == 21 { return -0.64 }
            return r % 2 == 0 ? t[pc12] : 0.0
        }
    }
}

public struct PitchClass24: Identifiable, Hashable {
    public let q: Int
    public let flat: String
    public let traditionalName: String
    public let micro: Bool

    public var id: Int { q }
}

public struct SayrPhraseStep: Hashable, Sendable {
    public let intervalQ: Int
    public let durMs: Int
    public let accent: Bool

    public init(intervalQ: Int, durMs: Int, accent: Bool = false) {
        self.intervalQ = intervalQ
        self.durMs = durMs
        self.accent = accent
    }
}

public struct SayrPhrase: Identifiable, Hashable, Sendable {
    public let id: String
    public let title: String
    public let summary: String
    public let steps: [SayrPhraseStep]

    public init(id: String, title: String, summary: String, steps: [SayrPhraseStep]) {
        self.id = id
        self.title = title
        self.summary = summary
        self.steps = steps
    }
}

public struct MaqamDefinition: Identifiable, Hashable, Sendable {
    public let id: String
    public let name: String
    public let arabicName: String
    public let ajnas: String
    public let character: String
    public let steps24: [Int]
    public let emphasisSteps: Set<Int>
    // Expanded v9.0 Web-Parity fields
    public let traditionalRootQ: Int
    public let ghammazQ: Int
    public let lowerJins: String
    public let upperJinsAsc: String
    public let upperJinsDesc: String
    public let intervalsDesc24: [Int]
    public let degreesAsc: [String]
    public let degreesDesc: [String]
    public let centsDev: [Int: Double]
    public let linkedCadenceId: String?
    public let sayrPhrases: [SayrPhrase]

    public init(
        id: String,
        name: String,
        arabicName: String = "",
        ajnas: String,
        character: String,
        steps24: [Int],
        emphasisSteps: Set<Int>,
        traditionalRootQ: Int = 0,
        ghammazQ: Int = 14,
        lowerJins: String = "",
        upperJinsAsc: String = "",
        upperJinsDesc: String = "",
        intervalsDesc24: [Int]? = nil,
        degreesAsc: [String] = [],
        degreesDesc: [String] = [],
        centsDev: [Int: Double] = [:],
        linkedCadenceId: String? = nil,
        sayrPhrases: [SayrPhrase] = []
    ) {
        self.id = id
        self.name = name
        self.arabicName = arabicName
        self.ajnas = ajnas
        self.character = character
        self.steps24 = steps24
        self.emphasisSteps = emphasisSteps
        self.traditionalRootQ = traditionalRootQ
        self.ghammazQ = ghammazQ
        self.lowerJins = lowerJins.isEmpty ? ajnas : lowerJins
        self.upperJinsAsc = upperJinsAsc
        self.upperJinsDesc = upperJinsDesc.isEmpty ? upperJinsAsc : upperJinsDesc
        self.intervalsDesc24 = intervalsDesc24 ?? steps24
        self.degreesAsc = degreesAsc
        self.degreesDesc = degreesDesc.isEmpty ? degreesAsc : degreesDesc
        self.centsDev = centsDev
        self.linkedCadenceId = linkedCadenceId
        self.sayrPhrases = sayrPhrases
    }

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

public struct JinsDefinition: Identifiable, Hashable {
    public let id: String
    public let name: String
    public let description: String
    public let traditionalRootQ: Int
    public let ghammazQ: Int
    public let intervalsQ: [Int]
    public let degrees: [String]
    public let centsDev: [Double]
}

public struct ScaleModeDefinition: Identifiable, Hashable {
    public let id: String
    public let name: String
    public let description: String
    public let traditionalRootQ: Int
    public let intervalsQ: [Int]
    public let degrees: [String]
    public let ghammazQ: [Int]
    public let bridgeMaqamId: String
    public let bridgeText: String
}

public struct ChordDefinition: Identifiable, Hashable {
    public let id: String
    public let name: String
    public let shortSymbol: String
    public let description: String
    public let traditionalRootQ: Int
    public let intervalsQ: [Int]
    public let degrees: [String]
    public let centsDev: [Int: Double]
    public let bridgeMaqamId: String
    public let bridgeText: String
}

public struct CadenceStep: Hashable {
    public let roman: String
    public let chordId: String
    public let offsetQ: Int
    public let role: String
}

public struct CadenceDefinition: Identifiable, Hashable {
    public let id: String
    public let name: String
    public let description: String
    public let traditionalRootQ: Int
    public let bridgeMaqamId: String
    public let bridgeText: String
    public let steps: [CadenceStep]
}

public struct RootNote: Identifiable, Hashable {
    public let id: Int
    public let label: String
    public let arabic: String
}

public enum IqaBeatKind: String, Codable, CaseIterable, Sendable {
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

public struct CulturalRegionOption: Identifiable, Hashable {
    public let id: String
    public let label: String
}

public struct IqaPattern: Identifiable, Hashable {
    public let id: String
    public let name: String
    public let meterLabel: String
    public let beats: [IqaBeatKind]
    public let region: String
    public let subdiv: String
    public let defaultBpm: Int
    public let notePt: String

    public init(
        id: String,
        name: String,
        meterLabel: String,
        beats: [IqaBeatKind],
        region: String = "arabic_levant",
        subdiv: String = "",
        defaultBpm: Int = 96,
        notePt: String = ""
    ) {
        self.id = id
        self.name = name
        self.meterLabel = meterLabel
        self.beats = beats
        self.region = region
        self.subdiv = subdiv
        self.defaultBpm = defaultBpm
        self.notePt = notePt
    }
}

public struct StringCourse: Identifiable, Hashable {
    public let id: Int
    public let name: String
    public let openQ: Int
}

public struct InstrumentTuning: Identifiable, Hashable {
    public let id: String
    public let name: String
    public let shortName: String
    public let group: String
    public let description: String
    public let courses: [StringCourse]

    public init(
        id: String,
        name: String,
        shortName: String? = nil,
        group: String = "",
        description: String = "",
        courses: [StringCourse]
    ) {
        self.id = id
        self.name = name
        self.shortName = shortName ?? name
        self.group = group
        self.description = description
        self.courses = courses
    }

    public var stringCount: Int {
        courses.count
    }

    public var openQuarterTones: [Int] {
        courses.map { $0.openQ }
    }

    /// Open string notes ordered lowest-to-highest (guitarist convention, e.g. "E A D G B E")
    public var lowToHighSignature: String {
        courses.reversed().map { MicrotonalTheory.pitchClassLabel(forQuarterTone: $0.openQ) }.joined(separator: " ")
    }
}

public struct ModalChord: Identifiable, Hashable {
    public let id: String
    public let degreeRoman: String
    public let name: String
    public let quality: String
    public let relSteps24: [Int]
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
    public let notes: [(offsetQ: Int, beats: Double)]

    public static func == (lhs: RepertoirePhrase, rhs: RepertoirePhrase) -> Bool {
        lhs.id == rhs.id
    }

    public func hash(into hasher: inout Hasher) {
        hasher.combine(id)
    }
}

public enum MicrotonalTheory {
    // All 24 Pitch Classes (exact from App-Oud-Visualizer/js/core/database.js)
    public static let pitchClasses24: [PitchClass24] = [
        PitchClass24(q: 0, flat: "C", traditionalName: "Rast", micro: false),
        PitchClass24(q: 1, flat: "C+", traditionalName: "Nim Zirkulah", micro: true),
        PitchClass24(q: 2, flat: "Db", traditionalName: "Zirkulah", micro: false),
        PitchClass24(q: 3, flat: "D-", traditionalName: "Tik Zirkulah", micro: true),
        PitchClass24(q: 4, flat: "D", traditionalName: "Dukah", micro: false),
        PitchClass24(q: 5, flat: "D+", traditionalName: "Nim Kurdi", micro: true),
        PitchClass24(q: 6, flat: "Eb", traditionalName: "Kurd", micro: false),
        PitchClass24(q: 7, flat: "E-", traditionalName: "Sikah", micro: true),
        PitchClass24(q: 8, flat: "E", traditionalName: "Buselik", micro: false),
        PitchClass24(q: 9, flat: "F-", traditionalName: "Tik Buselik", micro: true),
        PitchClass24(q: 10, flat: "F", traditionalName: "Jaharkah", micro: false),
        PitchClass24(q: 11, flat: "F+", traditionalName: "Nim Hijaz", micro: true),
        PitchClass24(q: 12, flat: "F#", traditionalName: "Hijaz", micro: false),
        PitchClass24(q: 13, flat: "G-", traditionalName: "Tik Hijaz", micro: true),
        PitchClass24(q: 14, flat: "G", traditionalName: "Nawa", micro: false),
        PitchClass24(q: 15, flat: "G+", traditionalName: "Nim Hisar", micro: true),
        PitchClass24(q: 16, flat: "Ab", traditionalName: "Hisar", micro: false),
        PitchClass24(q: 17, flat: "A-", traditionalName: "Tik Hisar", micro: true),
        PitchClass24(q: 18, flat: "A", traditionalName: "Husayni", micro: false),
        PitchClass24(q: 19, flat: "A+", traditionalName: "Nim Ajam", micro: true),
        PitchClass24(q: 20, flat: "Bb", traditionalName: "Ajam", micro: false),
        PitchClass24(q: 21, flat: "B-", traditionalName: "Awj", micro: true),
        PitchClass24(q: 22, flat: "B", traditionalName: "Mahur", micro: false),
        PitchClass24(q: 23, flat: "B+", traditionalName: "Tik Mahur", micro: true)
    ]

    public static let roots: [RootNote] = [
        RootNote(id: 0, label: "C", arabic: "Rast"),
        RootNote(id: 2, label: "Db", arabic: "Zirkulah"),
        RootNote(id: 4, label: "D", arabic: "Dukah"),
        RootNote(id: 6, label: "Eb", arabic: "Kurd"),
        RootNote(id: 7, label: "E-", arabic: "Sikah"),
        RootNote(id: 8, label: "E", arabic: "Buselik"),
        RootNote(id: 10, label: "F", arabic: "Jaharkah"),
        RootNote(id: 12, label: "F#", arabic: "Hijaz"),
        RootNote(id: 14, label: "G", arabic: "Nawa"),
        RootNote(id: 16, label: "Ab", arabic: "Hisar"),
        RootNote(id: 18, label: "A", arabic: "Husayni"),
        RootNote(id: 20, label: "Bb", arabic: "Ajam"),
        RootNote(id: 21, label: "B-", arabic: "Awj"),
        RootNote(id: 22, label: "B", arabic: "Mahur")
    ]

    public static let culturalRegions: [CulturalRegionOption] = [
        CulturalRegionOption(id: "all", label: "Todos"),
        CulturalRegionOption(id: "arabic_levant", label: "Árabe & Levante"),
        CulturalRegionOption(id: "ottoman_balkan", label: "Otomano & Balcãs"),
        CulturalRegionOption(id: "afro_maghreb", label: "África & Magrebe"),
        CulturalRegionOption(id: "afro_latin", label: "Afro-Cubano & Latino"),
        CulturalRegionOption(id: "brazilian", label: "Brasil & Nordeste"),
        CulturalRegionOption(id: "indian_global", label: "Indiano & Global"),
        CulturalRegionOption(id: "jazz_fusion", label: "Jazz, Funk & Ímpares"),
        CulturalRegionOption(id: "metronome", label: "Metrônomo & Polirritmia")
    ]

    // 18+ Maqamat from database.js + preserved fusion modes
    public static let maqamat: [MaqamDefinition] = [
        MaqamDefinition(
            id: "rast", name: "Rast", arabicName: "Rast",
            ajnas: "Jins Rast (1–2–3-–4–5) + Rast Superior",
            character: "Matriz fundamental do sistema modal. Caráter nobre e equilibrado, definido pela terça neutra (3-) na subida e pelo 7º grau menor (b7) na descida.",
            steps24: [0, 4, 7, 10, 14, 18, 21], emphasisSteps: [7, 14, 21],
            traditionalRootQ: 0, ghammazQ: 14,
            lowerJins: "Bloco Rast (1 – 2 – 3- – 4 – 5)",
            upperJinsAsc: "Bloco Rast Superior (5 – 6 – 7- – 8)",
            upperJinsDesc: "Bloco Nahawand (5 – 6 – b7 – 8)",
            intervalsDesc24: [0, 4, 7, 10, 14, 18, 20],
            degreesAsc: ["1", "2", "3-", "4", "5", "6", "7-", "8"],
            degreesDesc: ["1", "2", "3-", "4", "5", "6", "b7", "8"],
            centsDev: [7: -8, 21: -8],
            linkedCadenceId: "cad_rast_classic",
            sayrPhrases: [
                SayrPhrase(id: "rast_1", title: "1. Abertura — Afirmação do Bloco Rast", summary: "Apresenta a tônica tocando a subtônica b7 inferior e repousando sobre a terça neutra (3-).", steps: [
                    SayrPhraseStep(intervalQ: 0, durMs: 480, accent: true), SayrPhraseStep(intervalQ: 4, durMs: 340),
                    SayrPhraseStep(intervalQ: 7, durMs: 440, accent: true), SayrPhraseStep(intervalQ: 10, durMs: 320),
                    SayrPhraseStep(intervalQ: 7, durMs: 360), SayrPhraseStep(intervalQ: 4, durMs: 340),
                    SayrPhraseStep(intervalQ: 0, durMs: 620, accent: true)
                ]),
                SayrPhrase(id: "rast_2", title: "2. Desenvolvimento — Ascensão à Dominante (5)", summary: "Estabelece o 5º grau como novo centro de gravidade e insinua o 7º grau neutro (7-) rumo à oitava.", steps: [
                    SayrPhraseStep(intervalQ: 14, durMs: 460, accent: true), SayrPhraseStep(intervalQ: 18, durMs: 320),
                    SayrPhraseStep(intervalQ: 21, durMs: 420), SayrPhraseStep(intervalQ: 24, durMs: 520, accent: true),
                    SayrPhraseStep(intervalQ: 21, durMs: 320), SayrPhraseStep(intervalQ: 18, durMs: 320),
                    SayrPhraseStep(intervalQ: 14, durMs: 580, accent: true)
                ]),
                SayrPhrase(id: "rast_3", title: "3. Fechamento — Descida com b7 à Tônica", summary: "Usa o 7º grau abaixado (b7) na descida clássica, atravessando o 3- até a resolução definitiva.", steps: [
                    SayrPhraseStep(intervalQ: 24, durMs: 420, accent: true), SayrPhraseStep(intervalQ: 20, durMs: 360),
                    SayrPhraseStep(intervalQ: 18, durMs: 320), SayrPhraseStep(intervalQ: 14, durMs: 420, accent: true),
                    SayrPhraseStep(intervalQ: 10, durMs: 320), SayrPhraseStep(intervalQ: 7, durMs: 400),
                    SayrPhraseStep(intervalQ: 4, durMs: 320), SayrPhraseStep(intervalQ: 0, durMs: 720, accent: true)
                ])
            ]
        ),
        MaqamDefinition(
            id: "bayati", name: "Bayati", arabicName: "Bayati",
            ajnas: "Bloco Bayati (1–2-–b3–4) + Nahawand",
            character: "Um dos modos mais populares e líricos do repertório. Sua assinatura é o 2º grau neutro (2-), criando uma abertura íntima e expressiva.",
            steps24: [0, 3, 6, 10, 14, 16, 20], emphasisSteps: [3, 10],
            traditionalRootQ: 4, ghammazQ: 10,
            lowerJins: "Bloco Bayati (1 – 2- – b3 – 4)",
            upperJinsAsc: "Bloco Nahawand / Rast (4 – 5 – b6 – b7 – 8)",
            upperJinsDesc: "Bloco Nahawand (4 – 5 – b6 – b7 – 8)",
            degreesAsc: ["1", "2-", "b3", "4", "5", "b6", "b7", "8"],
            centsDev: [3: -12],
            linkedCadenceId: "cad_bayati_classic",
            sayrPhrases: [
                SayrPhrase(id: "bay_1", title: "1. Abertura no Tetracorde Bayati", summary: "Expõe o intervalo característico 1 – 2- – b3 com apoio suave no 4º grau.", steps: [
                    SayrPhraseStep(intervalQ: 0, durMs: 460, accent: true), SayrPhraseStep(intervalQ: 3, durMs: 360),
                    SayrPhraseStep(intervalQ: 6, durMs: 380), SayrPhraseStep(intervalQ: 10, durMs: 520, accent: true),
                    SayrPhraseStep(intervalQ: 6, durMs: 340), SayrPhraseStep(intervalQ: 3, durMs: 360),
                    SayrPhraseStep(intervalQ: 0, durMs: 620, accent: true)
                ]),
                SayrPhrase(id: "bay_2", title: "2. Desenvolvimento no 4º Grau", summary: "Pivota sobre a 4ª justa (G) abrindo o bloco menor rumo ao 5º e b6º graus.", steps: [
                    SayrPhraseStep(intervalQ: 10, durMs: 460, accent: true), SayrPhraseStep(intervalQ: 14, durMs: 360),
                    SayrPhraseStep(intervalQ: 16, durMs: 420), SayrPhraseStep(intervalQ: 20, durMs: 400),
                    SayrPhraseStep(intervalQ: 16, durMs: 320), SayrPhraseStep(intervalQ: 14, durMs: 340),
                    SayrPhraseStep(intervalQ: 10, durMs: 560, accent: true)
                ]),
                SayrPhrase(id: "bay_3", title: "3. Cadência Lírica pelo b3 e 2-", summary: "Resolve do 5º grau descendo com calma sobre o 2º grau neutro até a tônica.", steps: [
                    SayrPhraseStep(intervalQ: 14, durMs: 420, accent: true), SayrPhraseStep(intervalQ: 10, durMs: 360),
                    SayrPhraseStep(intervalQ: 6, durMs: 360), SayrPhraseStep(intervalQ: 3, durMs: 440),
                    SayrPhraseStep(intervalQ: 6, durMs: 280), SayrPhraseStep(intervalQ: 3, durMs: 340),
                    SayrPhraseStep(intervalQ: 0, durMs: 720, accent: true)
                ])
            ]
        ),
        MaqamDefinition(
            id: "hijaz", name: "Hijaz", arabicName: "Hijaz",
            ajnas: "Bloco Hijaz (1–b2–3–4) + Rast/Nahawand",
            character: "Imediatamente reconhecível pelo salto de segunda aumentada entre o b2 e a terça maior (3), combinando tensão e dramatismo.",
            steps24: [0, 2, 8, 10, 14, 17, 20], emphasisSteps: [2, 8, 10],
            traditionalRootQ: 4, ghammazQ: 10,
            lowerJins: "Bloco Hijaz (1 – b2 – 3 – 4)",
            upperJinsAsc: "Bloco Rast (4 – 5 – 6- – b7 – 8)",
            upperJinsDesc: "Bloco Nahawand (4 – 5 – b6 – b7 – 8)",
            intervalsDesc24: [0, 2, 8, 10, 14, 16, 20],
            degreesAsc: ["1", "b2", "3", "4", "5", "6-", "b7", "8"],
            degreesDesc: ["1", "b2", "3", "4", "5", "b6", "b7", "8"],
            centsDev: [2: 10, 8: -10, 17: -8],
            linkedCadenceId: "cad_hijaz_classic",
            sayrPhrases: [
                SayrPhrase(id: "hij_1", title: "1. Salto Característico b2–3", summary: "Destaca o coração do bloco Hijaz entre o 4º grau (dominante) e a tônica.", steps: [
                    SayrPhraseStep(intervalQ: 10, durMs: 480, accent: true), SayrPhraseStep(intervalQ: 8, durMs: 420),
                    SayrPhraseStep(intervalQ: 2, durMs: 440), SayrPhraseStep(intervalQ: 0, durMs: 560, accent: true),
                    SayrPhraseStep(intervalQ: 2, durMs: 320), SayrPhraseStep(intervalQ: 8, durMs: 360),
                    SayrPhraseStep(intervalQ: 10, durMs: 540, accent: true)
                ]),
                SayrPhrase(id: "hij_2", title: "2. Extensão Rast sobre o 4º Grau", summary: "Sobe além da dominante revelando a sexta neutra (6-) até a oitava.", steps: [
                    SayrPhraseStep(intervalQ: 10, durMs: 420, accent: true), SayrPhraseStep(intervalQ: 14, durMs: 360),
                    SayrPhraseStep(intervalQ: 17, durMs: 420), SayrPhraseStep(intervalQ: 20, durMs: 380),
                    SayrPhraseStep(intervalQ: 24, durMs: 520, accent: true), SayrPhraseStep(intervalQ: 20, durMs: 340),
                    SayrPhraseStep(intervalQ: 14, durMs: 480)
                ]),
                SayrPhrase(id: "hij_3", title: "3. Resolução Descendente (b6 → 3 → b2 → 1)", summary: "Fecha com o b6 menor na descida, recaindo sobre o salto b2–3 até o repouso final.", steps: [
                    SayrPhraseStep(intervalQ: 16, durMs: 400), SayrPhraseStep(intervalQ: 14, durMs: 360),
                    SayrPhraseStep(intervalQ: 10, durMs: 420, accent: true), SayrPhraseStep(intervalQ: 8, durMs: 400),
                    SayrPhraseStep(intervalQ: 2, durMs: 420), SayrPhraseStep(intervalQ: 0, durMs: 720, accent: true)
                ])
            ]
        ),
        MaqamDefinition(
            id: "nahawand", name: "Nahawand", arabicName: "Nahawand",
            ajnas: "Bloco Nahawand (1–2–b3–4–5) + Hijaz/Kurd",
            character: "Correspondente modal do universo menor harmônico/natural (12-TET). Combina lirismo ocidental com fraseado cadencial sobre a 5ª justa.",
            steps24: [0, 4, 6, 10, 14, 16, 22], emphasisSteps: [6, 14],
            traditionalRootQ: 0, ghammazQ: 14,
            lowerJins: "Bloco Nahawand (1 – 2 – b3 – 4 – 5)",
            upperJinsAsc: "Bloco Hijaz (5 – b6 – 7 – 8)",
            upperJinsDesc: "Bloco Kurd (5 – b6 – b7 – 8)",
            intervalsDesc24: [0, 4, 6, 10, 14, 16, 20],
            degreesAsc: ["1", "2", "b3", "4", "5", "b6", "7", "8"],
            degreesDesc: ["1", "2", "b3", "4", "5", "b6", "b7", "8"],
            linkedCadenceId: "cad_nahawand_classic",
            sayrPhrases: [
                SayrPhrase(id: "nah_1", title: "1. Pentacorde Menor", summary: "Desenha a base 1 – 2 – b3 – 4 – 5 afirmando a doçura melancólica do Nahawand.", steps: [
                    SayrPhraseStep(intervalQ: 0, durMs: 460, accent: true), SayrPhraseStep(intervalQ: 4, durMs: 320),
                    SayrPhraseStep(intervalQ: 6, durMs: 420, accent: true), SayrPhraseStep(intervalQ: 10, durMs: 340),
                    SayrPhraseStep(intervalQ: 14, durMs: 520, accent: true), SayrPhraseStep(intervalQ: 10, durMs: 320),
                    SayrPhraseStep(intervalQ: 6, durMs: 380), SayrPhraseStep(intervalQ: 0, durMs: 600, accent: true)
                ]),
                SayrPhrase(id: "nah_2", title: "2. Tensão Hijaz no 5º Grau", summary: "Introduz a sensível (7º grau maior) no tetracorde superior rumo à oitava.", steps: [
                    SayrPhraseStep(intervalQ: 14, durMs: 460, accent: true), SayrPhraseStep(intervalQ: 16, durMs: 380),
                    SayrPhraseStep(intervalQ: 22, durMs: 440), SayrPhraseStep(intervalQ: 24, durMs: 540, accent: true),
                    SayrPhraseStep(intervalQ: 22, durMs: 320), SayrPhraseStep(intervalQ: 16, durMs: 360),
                    SayrPhraseStep(intervalQ: 14, durMs: 540, accent: true)
                ]),
                SayrPhrase(id: "nah_3", title: "3. Descida Natural pelo b7", summary: "Retorna de forma fluida usando o 7º grau menor (b7) até o repouso na tônica.", steps: [
                    SayrPhraseStep(intervalQ: 24, durMs: 400, accent: true), SayrPhraseStep(intervalQ: 20, durMs: 360),
                    SayrPhraseStep(intervalQ: 16, durMs: 340), SayrPhraseStep(intervalQ: 14, durMs: 420, accent: true),
                    SayrPhraseStep(intervalQ: 10, durMs: 320), SayrPhraseStep(intervalQ: 6, durMs: 360),
                    SayrPhraseStep(intervalQ: 4, durMs: 320), SayrPhraseStep(intervalQ: 0, durMs: 720, accent: true)
                ])
            ]
        ),
        MaqamDefinition(
            id: "kurd", name: "Kurd", arabicName: "Kurd",
            ajnas: "Bloco Kurd (1–b2–b3–4) + Nahawand",
            character: "Escala sem quartos de tom (equivalente ao modo Frígio), muito presente na música contemporânea e em canções líricas.",
            steps24: [0, 2, 6, 10, 14, 16, 20], emphasisSteps: [2, 10],
            traditionalRootQ: 4, ghammazQ: 10,
            lowerJins: "Bloco Kurd (1 – b2 – b3 – 4)",
            upperJinsAsc: "Bloco Nahawand (4 – 5 – b6 – b7 – 8)",
            degreesAsc: ["1", "b2", "b3", "4", "5", "b6", "b7", "8"],
            linkedCadenceId: "cad_kurd_classic",
            sayrPhrases: [
                SayrPhrase(id: "kur_1", title: "1. Gravidade do Semitom b2", summary: "Expõe o contraste entre o 4º grau e o b2 que puxa para a tônica.", steps: [
                    SayrPhraseStep(intervalQ: 0, durMs: 440, accent: true), SayrPhraseStep(intervalQ: 2, durMs: 340),
                    SayrPhraseStep(intervalQ: 6, durMs: 420), SayrPhraseStep(intervalQ: 10, durMs: 520, accent: true),
                    SayrPhraseStep(intervalQ: 6, durMs: 340), SayrPhraseStep(intervalQ: 2, durMs: 380),
                    SayrPhraseStep(intervalQ: 0, durMs: 620, accent: true)
                ]),
                SayrPhrase(id: "kur_2", title: "2. Extensão no 4º e 5º Graus", summary: "Constrói um arco lírico no registro superior através do bloco menor.", steps: [
                    SayrPhraseStep(intervalQ: 10, durMs: 440, accent: true), SayrPhraseStep(intervalQ: 14, durMs: 380),
                    SayrPhraseStep(intervalQ: 16, durMs: 420), SayrPhraseStep(intervalQ: 20, durMs: 380),
                    SayrPhraseStep(intervalQ: 16, durMs: 320), SayrPhraseStep(intervalQ: 14, durMs: 480, accent: true)
                ]),
                SayrPhrase(id: "kur_3", title: "3. Fechamento Frígio", summary: "Desce do b6 até repousar na resolução típica b2 → 1.", steps: [
                    SayrPhraseStep(intervalQ: 14, durMs: 400, accent: true), SayrPhraseStep(intervalQ: 10, durMs: 360),
                    SayrPhraseStep(intervalQ: 6, durMs: 380), SayrPhraseStep(intervalQ: 2, durMs: 440),
                    SayrPhraseStep(intervalQ: 0, durMs: 720, accent: true)
                ])
            ]
        ),
        MaqamDefinition(
            id: "saba", name: "Saba", arabicName: "Saba",
            ajnas: "Bloco Saba (1–2-–b3–b4) + Hijaz no b3",
            character: "Expressão máxima de saudade e intensidade emocional. Sua quarta diminuta (b4) gera uma escala assimétrica.",
            steps24: [0, 3, 6, 8, 14, 16, 20], emphasisSteps: [3, 8],
            traditionalRootQ: 4, ghammazQ: 6,
            lowerJins: "Bloco Saba (1 – 2- – b3 – b4)",
            upperJinsAsc: "Bloco Hijaz no b3 (b3 – b4 – 5 – b6)",
            degreesAsc: ["1", "2-", "b3", "b4", "5", "b6", "b7", "b8"],
            centsDev: [3: -12, 8: -6],
            sayrPhrases: [
                SayrPhrase(id: "sab_1", title: "1. Tensão da Quarta Diminuta (b4)", summary: "Apresenta a célula central do Saba apoiada no b3 e na nota b4.", steps: [
                    SayrPhraseStep(intervalQ: 0, durMs: 460, accent: true), SayrPhraseStep(intervalQ: 3, durMs: 360),
                    SayrPhraseStep(intervalQ: 6, durMs: 460, accent: true), SayrPhraseStep(intervalQ: 8, durMs: 480),
                    SayrPhraseStep(intervalQ: 6, durMs: 360), SayrPhraseStep(intervalQ: 3, durMs: 380),
                    SayrPhraseStep(intervalQ: 0, durMs: 640, accent: true)
                ]),
                SayrPhrase(id: "sab_2", title: "2. Clímax Hijaz sobre o b3", summary: "Expande o bloco Hijaz superposto entre b3, b4, 5 e b6.", steps: [
                    SayrPhraseStep(intervalQ: 6, durMs: 440, accent: true), SayrPhraseStep(intervalQ: 8, durMs: 380),
                    SayrPhraseStep(intervalQ: 14, durMs: 460, accent: true), SayrPhraseStep(intervalQ: 16, durMs: 420),
                    SayrPhraseStep(intervalQ: 14, durMs: 360), SayrPhraseStep(intervalQ: 8, durMs: 380),
                    SayrPhraseStep(intervalQ: 6, durMs: 560, accent: true)
                ]),
                SayrPhrase(id: "sab_3", title: "3. Recolhimento à Tônica", summary: "Retorna do b4 suspirando sobre b3 e 2- até repousar no 1º grau.", steps: [
                    SayrPhraseStep(intervalQ: 14, durMs: 400), SayrPhraseStep(intervalQ: 8, durMs: 420),
                    SayrPhraseStep(intervalQ: 6, durMs: 400, accent: true), SayrPhraseStep(intervalQ: 3, durMs: 440),
                    SayrPhraseStep(intervalQ: 0, durMs: 740, accent: true)
                ])
            ]
        ),
        MaqamDefinition(
            id: "sikah", name: "Sikah", arabicName: "Sikah",
            ajnas: "Tricorde Sikah (1–2–3) + Rast Superior",
            character: "Baseado diretamente em uma tônica microtonal (E-). Seu primeiro bloco é um tricorde luminoso de caráter contemplativo.",
            steps24: [0, 3, 7, 11, 14, 17, 21], emphasisSteps: [7, 14],
            traditionalRootQ: 7, ghammazQ: 7,
            lowerJins: "Bloco Sikah (1 – 2 – 3)",
            upperJinsAsc: "Bloco Rast Superior (3 – 4 – 5 – 6 – 7)",
            degreesAsc: ["1", "2", "3", "4", "5", "6", "7", "8"],
            centsDev: [0: -8, 14: -8],
            sayrPhrases: [
                SayrPhrase(id: "sik_1", title: "1. Tricorde Sikah", summary: "Estabelece a nota microtonal E- como centro estável com apoio no 3º grau (G).", steps: [
                    SayrPhraseStep(intervalQ: 0, durMs: 520, accent: true), SayrPhraseStep(intervalQ: 3, durMs: 360),
                    SayrPhraseStep(intervalQ: 7, durMs: 480, accent: true), SayrPhraseStep(intervalQ: 3, durMs: 360),
                    SayrPhraseStep(intervalQ: 0, durMs: 620, accent: true)
                ]),
                SayrPhrase(id: "sik_2", title: "2. Abertura Rast no 3º Grau", summary: "Sobe pelo 4º e 5º graus explorando o brilho do registro superior.", steps: [
                    SayrPhraseStep(intervalQ: 7, durMs: 460, accent: true), SayrPhraseStep(intervalQ: 11, durMs: 360),
                    SayrPhraseStep(intervalQ: 14, durMs: 460, accent: true), SayrPhraseStep(intervalQ: 17, durMs: 380),
                    SayrPhraseStep(intervalQ: 14, durMs: 360), SayrPhraseStep(intervalQ: 7, durMs: 540, accent: true)
                ])
            ]
        ),
        MaqamDefinition(
            id: "huzam", name: "Huzam", arabicName: "Huzam",
            ajnas: "Tricorde Sikah + Hijaz no 3º Grau",
            character: "Representante célebre da família Sikah: une o tricorde inicial microtonal ao bloco Hijaz no 3º grau.",
            steps24: [0, 3, 7, 9, 15, 17, 21], emphasisSteps: [3, 7, 15],
            traditionalRootQ: 7, ghammazQ: 7,
            lowerJins: "Bloco Sikah (1 – 2 – 3)",
            upperJinsAsc: "Bloco Hijaz (3 – b4 – 5 – 6)",
            degreesAsc: ["1", "2", "3", "b4", "5", "6", "7", "8"],
            centsDev: [0: -8],
            sayrPhrases: [
                SayrPhrase(id: "huz_1", title: "1. Base Sikah", summary: "Ancora o tricorde inicial antes de revelar o colorido Hijaz.", steps: [
                    SayrPhraseStep(intervalQ: 0, durMs: 480, accent: true), SayrPhraseStep(intervalQ: 3, durMs: 360),
                    SayrPhraseStep(intervalQ: 7, durMs: 500, accent: true), SayrPhraseStep(intervalQ: 3, durMs: 340),
                    SayrPhraseStep(intervalQ: 0, durMs: 580, accent: true)
                ]),
                SayrPhrase(id: "huz_2", title: "2. Brilho Hijaz no 3º Grau", summary: "Expõe o salto de segunda aumentada entre o 4º grau bemol e o 5º grau.", steps: [
                    SayrPhraseStep(intervalQ: 7, durMs: 440, accent: true), SayrPhraseStep(intervalQ: 9, durMs: 400),
                    SayrPhraseStep(intervalQ: 15, durMs: 460, accent: true), SayrPhraseStep(intervalQ: 17, durMs: 480),
                    SayrPhraseStep(intervalQ: 15, durMs: 360), SayrPhraseStep(intervalQ: 9, durMs: 360),
                    SayrPhraseStep(intervalQ: 7, durMs: 540, accent: true)
                ])
            ]
        ),
        MaqamDefinition(
            id: "nikriz", name: "Nikriz", arabicName: "Nikriz",
            ajnas: "Bloco Nikriz (1–2–b3–#4–5) + Nahawand",
            character: "Combina pentacorde menor com quarta aumentada (#4), gerando um salto de segunda aumentada entre b3 e #4.",
            steps24: [0, 4, 6, 12, 14, 18, 20], emphasisSteps: [6, 12, 14],
            traditionalRootQ: 0, ghammazQ: 14,
            lowerJins: "Bloco Nikriz (1 – 2 – b3 – #4 – 5)",
            upperJinsAsc: "Bloco Nahawand (5 – 6 – b7 – 8)",
            degreesAsc: ["1", "2", "b3", "#4", "5", "6", "b7", "8"],
            sayrPhrases: [
                SayrPhrase(id: "nik_1", title: "1. Salto b3–#4 do Nikriz", summary: "Destaca a tensão cromática entre a terça menor e a quarta aumentada.", steps: [
                    SayrPhraseStep(intervalQ: 0, durMs: 460, accent: true), SayrPhraseStep(intervalQ: 4, durMs: 340),
                    SayrPhraseStep(intervalQ: 6, durMs: 420), SayrPhraseStep(intervalQ: 12, durMs: 440),
                    SayrPhraseStep(intervalQ: 14, durMs: 540, accent: true), SayrPhraseStep(intervalQ: 12, durMs: 340),
                    SayrPhraseStep(intervalQ: 6, durMs: 380), SayrPhraseStep(intervalQ: 0, durMs: 600, accent: true)
                ])
            ]
        ),
        MaqamDefinition(
            id: "nawa_athar", name: "Nawa Athar", arabicName: "Nawa Athar",
            ajnas: "Bloco Nikriz + Hijaz Superior",
            character: "Modo dramático e simétrico com dois saltos de segunda aumentada (b3–#4 e b6–7), célebre em obras instrumentais.",
            steps24: [0, 4, 6, 12, 14, 16, 22], emphasisSteps: [6, 12, 22],
            traditionalRootQ: 0, ghammazQ: 14,
            lowerJins: "Bloco Nikriz (1 – 2 – b3 – #4 – 5)",
            upperJinsAsc: "Bloco Hijaz (5 – b6 – 7 – 8)",
            degreesAsc: ["1", "2", "b3", "#4", "5", "b6", "7", "8"],
            sayrPhrases: [
                SayrPhrase(id: "naw_1", title: "1. Pentacorde Nikriz + Hijaz", summary: "Encadeia os dois saltos característicos na subida e descida.", steps: [
                    SayrPhraseStep(intervalQ: 0, durMs: 460, accent: true), SayrPhraseStep(intervalQ: 4, durMs: 320),
                    SayrPhraseStep(intervalQ: 6, durMs: 400), SayrPhraseStep(intervalQ: 12, durMs: 420),
                    SayrPhraseStep(intervalQ: 14, durMs: 540, accent: true), SayrPhraseStep(intervalQ: 16, durMs: 380),
                    SayrPhraseStep(intervalQ: 22, durMs: 460), SayrPhraseStep(intervalQ: 24, durMs: 540, accent: true)
                ])
            ]
        ),
        MaqamDefinition(
            id: "ajam", name: "Ajam", arabicName: "Ajam",
            ajnas: "Bloco Ajam (1–2–3–4–5) + Ajam Superior",
            character: "Correspondente do modo Maior (12-TET), luminoso e festivo, tradicionalmente estruturado sobre Bb ou C.",
            steps24: [0, 4, 8, 10, 14, 18, 22], emphasisSteps: [8, 14],
            traditionalRootQ: 20, ghammazQ: 14,
            lowerJins: "Bloco Ajam (1 – 2 – 3 – 4 – 5)",
            upperJinsAsc: "Bloco Ajam Superior (5 – 6 – 7 – 8)",
            upperJinsDesc: "Bloco Nahawand (5 – 6 – b7 – 8)",
            intervalsDesc24: [0, 4, 8, 10, 14, 18, 20],
            degreesAsc: ["1", "2", "3", "4", "5", "6", "7", "8"],
            degreesDesc: ["1", "2", "3", "4", "5", "6", "b7", "8"],
            linkedCadenceId: "cad_ajam_classic",
            sayrPhrases: [
                SayrPhrase(id: "aja_1", title: "1. Clareza do Pentacorde Ajam", summary: "Afirma a terça maior (3) e a quinta justa (5) com caráter solar e direto.", steps: [
                    SayrPhraseStep(intervalQ: 0, durMs: 460, accent: true), SayrPhraseStep(intervalQ: 4, durMs: 320),
                    SayrPhraseStep(intervalQ: 8, durMs: 420, accent: true), SayrPhraseStep(intervalQ: 10, durMs: 320),
                    SayrPhraseStep(intervalQ: 14, durMs: 520, accent: true), SayrPhraseStep(intervalQ: 8, durMs: 360),
                    SayrPhraseStep(intervalQ: 0, durMs: 580, accent: true)
                ])
            ]
        ),
        MaqamDefinition(
            id: "hijaz_kar", name: "Hijaz Kar", arabicName: "Hijaz Kar",
            ajnas: "Bloco Hijaz (1–b2–3–4) + Hijaz Superior",
            character: "Modo simétrico que espelha o bloco Hijaz na base (C) e na dominante (G), com dois saltos de 2ª aumentada.",
            steps24: [0, 2, 8, 10, 14, 16, 22], emphasisSteps: [2, 8, 16],
            traditionalRootQ: 0, ghammazQ: 14,
            lowerJins: "Bloco Hijaz (1 – b2 – 3 – 4)",
            upperJinsAsc: "Bloco Hijaz Superior (5 – b6 – 7 – 8)",
            degreesAsc: ["1", "b2", "3", "4", "5", "b6", "7", "8"],
            centsDev: [2: 10, 8: -8, 16: 10, 22: -8]
        ),
        MaqamDefinition(
            id: "bayati_shuri", name: "Bayati Shuri", arabicName: "Bayati Shuri",
            ajnas: "Bloco Bayati + Hijaz na 4ª",
            character: "Variação apaixonada do Bayati que combina base Bayati (D) com Hijaz sobre o 4º grau (G).",
            steps24: [0, 3, 6, 10, 12, 18, 20], emphasisSteps: [3, 10, 18],
            traditionalRootQ: 4, ghammazQ: 10,
            lowerJins: "Bloco Bayati (1 – 2- – b3 – 4)",
            upperJinsAsc: "Bloco Hijaz na 4ª (4 – b5 – 6 – b7)",
            degreesAsc: ["1", "2-", "b3", "4", "b5", "6", "b7", "8"],
            centsDev: [3: -12, 12: 10, 18: -8]
        ),
        MaqamDefinition(
            id: "suznak", name: "Suznak", arabicName: "Suznak",
            ajnas: "Bloco Rast + Hijaz na 5ª",
            character: "Membro nobre da família Rast: combina pentacorde Rast (C) com brilho Hijaz a partir da quinta (G).",
            steps24: [0, 4, 7, 10, 14, 16, 22], emphasisSteps: [7, 14, 16],
            traditionalRootQ: 0, ghammazQ: 14,
            lowerJins: "Bloco Rast (1 – 2 – 3- – 4 – 5)",
            upperJinsAsc: "Bloco Hijaz na 5ª (5 – b6 – 7 – 8)",
            degreesAsc: ["1", "2", "3-", "4", "5", "b6", "7", "8"],
            centsDev: [7: -8, 16: 10, 22: -8]
        ),
        MaqamDefinition(
            id: "jiharkah", name: "Jiharkah", arabicName: "Jiharkah",
            ajnas: "Bloco Jiharkah + Rast Superior",
            character: "Modo alegre centrado em Fá, com base diatônica maior e 7º grau neutro (7-) na subida.",
            steps24: [0, 4, 8, 10, 14, 18, 21], emphasisSteps: [8, 14, 21],
            traditionalRootQ: 10, ghammazQ: 14,
            lowerJins: "Bloco Jiharkah (1 – 2 – 3 – 4 – 5)",
            upperJinsAsc: "Bloco Rast Superior (5 – 6 – 7- – 8)",
            upperJinsDesc: "Bloco Nahawand (5 – 6 – b7 – 8)",
            intervalsDesc24: [0, 4, 8, 10, 14, 18, 20],
            degreesAsc: ["1", "2", "3", "4", "5", "6", "7-", "8"],
            degreesDesc: ["1", "2", "3", "4", "5", "6", "b7", "8"],
            centsDev: [21: -8]
        ),
        MaqamDefinition(
            id: "athar_kurd", name: "Athar Kurd", arabicName: "Athar Kurd",
            ajnas: "Bloco Athar Kurd + Hijaz Superior",
            character: "Modo moderno cinematográfico que une base Kurd com 4ª aumentada (#4) e Hijaz superior.",
            steps24: [0, 2, 6, 12, 14, 16, 22], emphasisSteps: [2, 12, 14],
            traditionalRootQ: 0, ghammazQ: 14,
            lowerJins: "Bloco Athar Kurd (1 – b2 – b3 – #4 – 5)",
            upperJinsAsc: "Bloco Hijaz Superior (5 – b6 – 7 – 8)",
            degreesAsc: ["1", "b2", "b3", "#4", "5", "b6", "7", "8"],
            centsDev: [16: 8, 22: -6]
        ),
        MaqamDefinition(
            id: "nahawand_murassah", name: "Nahawand Murassah", arabicName: "Murassah",
            ajnas: "Bloco Nahawand + Hijaz na 4ª (b5)",
            character: "Nahawand com 5ª diminuta (Gb): base menor clássica + bloco Hijaz sobre o 4º grau.",
            steps24: [0, 4, 6, 10, 12, 18, 20], emphasisSteps: [6, 10, 12, 18],
            traditionalRootQ: 0, ghammazQ: 10,
            lowerJins: "Bloco Nahawand (1 – 2 – b3 – 4)",
            upperJinsAsc: "Bloco Hijaz na 4ª (4 – b5 – 6 – b7)",
            degreesAsc: ["1", "2", "b3", "4", "b5", "6", "b7", "8"],
            centsDev: [12: 8, 18: -6]
        ),
        MaqamDefinition(
            id: "saba_zamzam", name: "Saba Zamzam", arabicName: "Saba Zamzam",
            ajnas: "Bloco Saba Zamzam + Hijaz no b3",
            character: "Versão 12-TET do Saba: substitui a 2ª neutra por b2 mantendo o caráter íntimo da quarta diminuta (b4).",
            steps24: [0, 2, 6, 8, 14, 16, 20], emphasisSteps: [2, 6, 8],
            traditionalRootQ: 4, ghammazQ: 6,
            lowerJins: "Bloco Saba Zamzam (1 – b2 – b3 – b4)",
            upperJinsAsc: "Bloco Hijaz no b3 (b3 – b4 – 5 – b6)",
            degreesAsc: ["1", "b2", "b3", "b4", "5", "b6", "b7", "8"]
        ),
        // Additional preserved canonical & fusion modes
        MaqamDefinition(id: "bastanikar", name: "Bastanikar", ajnas: "Bloco Sikah + Saba", character: "Profundo e contemplativo · Sikah + Saba", steps24: [0, 3, 7, 10, 13, 15, 20], emphasisSteps: [3, 7, 13]),
        MaqamDefinition(id: "farahfaza", name: "Farahfaza", ajnas: "Bloco Nahawand + Kurd", character: "Aveludado · Nahawand com cadência lírica", steps24: [0, 4, 6, 10, 14, 16, 20], emphasisSteps: [6, 14]),
        MaqamDefinition(id: "nairuz", name: "Nairuz", ajnas: "Bloco Rast + Bayati na 5ª", character: "Festivo · Rast com 6ª neutra na subida", steps24: [0, 4, 7, 10, 14, 17, 20], emphasisSteps: [7, 14, 17]),
        MaqamDefinition(id: "mahur", name: "Mahur", ajnas: "Bloco Rast + Ajam na 5ª", character: "Regal · Rast luminoso com 7ª maior", steps24: [0, 4, 7, 10, 14, 18, 22], emphasisSteps: [7, 14, 22]),
        MaqamDefinition(id: "lami", name: "Lami", ajnas: "Bloco Kurd + Kurd na 4ª", character: "Iraquiano contemporâneo · b2 e b5 melancólicos", steps24: [0, 2, 6, 10, 12, 16, 20], emphasisSteps: [2, 10, 12]),
        MaqamDefinition(id: "lydian_b7", name: "Lídio b7 (Nordestino)", ajnas: "Modo Acústico / Baião", character: "Fusão brasileira e jazz modal · #4 + b7", steps24: [0, 4, 8, 12, 14, 18, 20], emphasisSteps: [12, 20]),
        MaqamDefinition(id: "dorian_fusion", name: "Dórico Modal", ajnas: "Jazz Modal / Celta", character: "Sofisticado · menor com 6ª maior", steps24: [0, 4, 6, 10, 14, 18, 20], emphasisSteps: [6, 18]),
        MaqamDefinition(id: "phrygian_dom", name: "Frígio Dominante", ajnas: "Flamenco / Al-Andalus", character: "Vigoroso · 12-TET ibérico", steps24: [0, 2, 8, 10, 14, 16, 20], emphasisSteps: [2, 8]),
        MaqamDefinition(id: "melodic_minor", name: "Menor Melódica", ajnas: "Jazz Contemporâneo", character: "Cristalino · b3 com 6ª e 7ª maiores", steps24: [0, 4, 6, 10, 14, 18, 22], emphasisSteps: [6, 22]),
        // v15.1 Expanded Arabic, Ottoman, Persian Dastgah & Indian Raga Catalog
        MaqamDefinition(id: "huzzam", name: "Hüzzam (Otomano)", arabicName: "هزام", ajnas: "Bloco Sikah + Hijaz no 3º grau + Rast", character: "Clássico otomano nostálgico e luminoso sobre E- (Segah).", steps24: [0, 3, 7, 9, 15, 17, 21], emphasisSteps: [3, 7, 15], traditionalRootQ: 7, ghammazQ: 7, lowerJins: "Bloco Sikah (1 – 2- – 3-)", upperJinsAsc: "Bloco Hijaz no 3º grau", degreesAsc: ["1", "2-", "3-", "4-", "5+", "6+", "7+", "8"]),
        MaqamDefinition(id: "ferahnak", name: "Ferahnak", arabicName: "فرحناك", ajnas: "Bloco Sikah + Rast na 3ª + Ajam", character: "Solene e expansivo da corte otomana · inicia em F#- (Irak).", steps24: [0, 3, 7, 11, 14, 17, 21], emphasisSteps: [7, 14, 21], traditionalRootQ: 11, ghammazQ: 7, lowerJins: "Bloco Sikah", upperJinsAsc: "Bloco Rast Superior", degreesAsc: ["1", "2-", "3-", "4+", "5", "6+", "7+", "8"]),
        MaqamDefinition(id: "sultani_yegah", name: "Sultani Yegah", arabicName: "سلطاني يكاه", ajnas: "Bloco Nahawand grave + Hijaz na 5ª", character: "Majestoso e dramático · Nahawand transposto para Yegah (D grave).", steps24: [0, 4, 6, 10, 14, 16, 22], emphasisSteps: [6, 14, 22], traditionalRootQ: 4, ghammazQ: 14, lowerJins: "Bloco Nahawand", upperJinsAsc: "Bloco Hijaz na 5ª", degreesAsc: ["1", "2", "b3", "4", "5", "b6", "7", "8"]),
        MaqamDefinition(id: "shadd_araban", name: "Shadd Araban", arabicName: "شد عربان", ajnas: "Bloco Hijaz Kar em G + Hijaz na 5ª", character: "Intenso e teatral · simetria dupla de segundos aumentados.", steps24: [0, 2, 8, 10, 14, 16, 22], emphasisSteps: [2, 8, 14, 22], traditionalRootQ: 14, ghammazQ: 14, lowerJins: "Bloco Hijaz", upperJinsAsc: "Bloco Hijaz na 5ª", degreesAsc: ["1", "b2", "3", "4", "5", "b6", "7", "8"]),
        MaqamDefinition(id: "suzidil", name: "Suzidil", arabicName: "سوزدل", ajnas: "Bloco Kurd + Hijaz na 5ª + Hijaz no b2", character: "Ardente e poético da escola de Istambul · começa no registro agudo.", steps24: [0, 2, 6, 10, 14, 16, 22], emphasisSteps: [2, 14, 22], traditionalRootQ: 18, ghammazQ: 14, lowerJins: "Bloco Kurd", upperJinsAsc: "Bloco Hijaz na 5ª", degreesAsc: ["1", "b2", "b3", "4", "5", "b6", "7", "8"]),
        MaqamDefinition(id: "hijazkar_kurd", name: "Hijazkar Kurd", arabicName: "حجازكار كرد", ajnas: "Bloco Kurd + Kurd na 5ª", character: "Urbano, doce e cinematográfico · base de clássicos modernos do Cairo e Beirute.", steps24: [0, 2, 6, 10, 14, 16, 20], emphasisSteps: [2, 6, 14], traditionalRootQ: 0, ghammazQ: 14, lowerJins: "Bloco Kurd", upperJinsAsc: "Bloco Kurd na 5ª", degreesAsc: ["1", "b2", "b3", "4", "5", "b6", "b7", "8"]),
        MaqamDefinition(id: "shawq_afza", name: "Shawq Afza", arabicName: "شوق أفزا", ajnas: "Bloco Ajam + Hijaz na 5ª", character: "Solar com reviravolta dramática na segunda metade da oitava.", steps24: [0, 4, 8, 10, 14, 16, 22], emphasisSteps: [8, 14, 16, 22], traditionalRootQ: 0, ghammazQ: 14, lowerJins: "Bloco Ajam", upperJinsAsc: "Bloco Hijaz na 5ª", degreesAsc: ["1", "2", "3", "4", "5", "b6", "7", "8"]),
        MaqamDefinition(id: "nikriz_turk", name: "Nikriz (Istambul 53-TET)", arabicName: "نكريز", ajnas: "Bloco Nikriz + Rast na 5ª", character: "Brilhante e virtuosístico · #4 incisivo seguido de 6ª maior e 7ª menor.", steps24: [0, 4, 6, 12, 14, 18, 20], emphasisSteps: [6, 12, 14], traditionalRootQ: 0, ghammazQ: 14, lowerJins: "Bloco Nikriz", upperJinsAsc: "Bloco Rast/Nahawand na 5ª", degreesAsc: ["1", "2", "b3", "#4", "5", "6", "b7", "8"]),
        MaqamDefinition(id: "dastgah_shur", name: "Dastgah-e Shur (Persa)", arabicName: "دستگاه شور", ajnas: "Sistema Radif Persa · Koron no 2º grau", character: "Mãe dos modos persas · 2ª koron (~140¢) profundamente contemplativa.", steps24: [0, 3, 6, 10, 14, 16, 20], emphasisSteps: [3, 10, 14], traditionalRootQ: 4, ghammazQ: 10, lowerJins: "Tetracorde Shur (1 – 2p – b3 – 4)", upperJinsAsc: "Gusha Salmak / Shahnaz", degreesAsc: ["1", "2p", "b3", "4", "5", "b6", "b7", "8"], centsDev: [3: -10]),
        MaqamDefinition(id: "dastgah_homayun", name: "Dastgah-e Homayun (Persa)", arabicName: "دستگاه همایون", ajnas: "Radif Persa · 2ª Koron + 3ª Maior", character: "Nobre e melancólico · intervalo característico 2p–3 (250¢) do repertório iraniano.", steps24: [0, 3, 8, 10, 14, 16, 20], emphasisSteps: [3, 8, 10], traditionalRootQ: 14, ghammazQ: 10, lowerJins: "Chakavak / Bidad", upperJinsAsc: "Shushtari / Bakhtiari", degreesAsc: ["1", "2p", "3", "4", "5", "b6", "b7", "8"], centsDev: [3: -12]),
        MaqamDefinition(id: "dastgah_chahargah", name: "Dastgah-e Chahargah (Persa)", arabicName: "دستگاه چهارگاه", ajnas: "Radif Persa · 2ª Koron + 3ª + 6ª Koron + 7ª", character: "Heroico e radiante · simetria de dois intervalos de 5/4 de tom (250¢).", steps24: [0, 3, 8, 10, 14, 17, 22], emphasisSteps: [3, 8, 17, 22], traditionalRootQ: 0, ghammazQ: 14, lowerJins: "Daramad Chahargah", upperJinsAsc: "Zabol / Mokhalef", degreesAsc: ["1", "2p", "3", "4", "5", "6p", "7", "8"], centsDev: [3: -10, 17: -10]),
        MaqamDefinition(id: "dastgah_segah", name: "Dastgah-e Segah (Persa)", arabicName: "دستگاه سه‌گاه", ajnas: "Radif Persa · tônica em grau Koron", character: "Íntimo e suspenso · cadência característica de terça neutra do Tar e Setar.", steps24: [0, 3, 7, 10, 14, 17, 21], emphasisSteps: [3, 7, 14], traditionalRootQ: 7, ghammazQ: 14, lowerJins: "Daramad Segah", upperJinsAsc: "Zabol / Hesar", degreesAsc: ["1", "2-", "3-", "4", "5", "6-", "7-", "8"]),
        MaqamDefinition(id: "raga_yaman", name: "Raga Yaman (Kalyan Thaat)", arabicName: "राग यमन", ajnas: "Hindustani Noturno · Tivra Ma (#4)", character: "Sereno e devocional do início da noite · 4ª aumentada lídia luminosa.", steps24: [0, 4, 8, 12, 14, 18, 22], emphasisSteps: [8, 12, 22], traditionalRootQ: 0, ghammazQ: 14, lowerJins: "Ni–Re–Ga–Ma#", upperJinsAsc: "Pa–Dha–Ni–Sa", degreesAsc: ["Sa", "Re", "Ga", "Ma#", "Pa", "Dha", "Ni", "Sa'"]),
        MaqamDefinition(id: "raga_bhairav", name: "Raga Bhairav (Aurora)", arabicName: "राग भैरव", ajnas: "Hindustani Matinal · Komal Re & Dha", character: "Grave e meditativo do amanhecer · oscilações (andolan) em b2 e b6.", steps24: [0, 2, 8, 10, 14, 16, 22], emphasisSteps: [2, 16, 22], traditionalRootQ: 0, ghammazQ: 14, lowerJins: "Sa–re–Ga–Ma", upperJinsAsc: "Pa–dha–Ni–Sa", degreesAsc: ["Sa", "re", "Ga", "Ma", "Pa", "dha", "Ni", "Sa'"]),
        MaqamDefinition(id: "raga_kafi", name: "Raga Kafi (Thumri)", arabicName: "राग काफी", ajnas: "Hindustani Primaveril · Komal Ga & Ni", character: "Folclórico e expressivo · corresponde ao modo dórico com micro-inflexões.", steps24: [0, 4, 6, 10, 14, 18, 20], emphasisSteps: [6, 14, 20], traditionalRootQ: 0, ghammazQ: 14, lowerJins: "Sa–Re–ga–Ma", upperJinsAsc: "Pa–Dha–ni–Sa", degreesAsc: ["Sa", "Re", "ga", "Ma", "Pa", "Dha", "ni", "Sa'"]),
        MaqamDefinition(id: "raga_todi", name: "Raga Miyan ki Todi", arabicName: "राग तोड़ी", ajnas: "Hindustani · re, ga, Ma#, dha", character: "Profundamente patético e solene · b2, b3, #4 e b6 com 7ª maior.", steps24: [0, 2, 6, 12, 14, 16, 22], emphasisSteps: [6, 12, 16], traditionalRootQ: 0, ghammazQ: 14, lowerJins: "Sa–re–ga–Ma#", upperJinsAsc: "Pa–dha–Ni–Sa", degreesAsc: ["Sa", "re", "ga", "Ma#", "Pa", "dha", "Ni", "Sa'"])
    ]

    // 9 Ajnas / Blocos (exact from database.js)
    public static let ajnasList: [JinsDefinition] = [
        JinsDefinition(id: "jins_rast", name: "Bloco Rast (Pentacorde)", description: "Bloco fundamental de 5 notas com terça neutra microtonal (1 – 2 – 3- – 4 – 5).", traditionalRootQ: 0, ghammazQ: 14, intervalsQ: [0, 4, 7, 10, 14], degrees: ["1", "2", "3-", "4", "5"], centsDev: [0, 0, -8, 0, 0]),
        JinsDefinition(id: "jins_bayati", name: "Bloco Bayati (Tetracorde)", description: "Tetracorde lírico definido pela segunda neutra (1 – 2- – b3 – 4).", traditionalRootQ: 4, ghammazQ: 10, intervalsQ: [0, 3, 6, 10], degrees: ["1", "2-", "b3", "4"], centsDev: [0, -12, 0, 0]),
        JinsDefinition(id: "jins_hijaz", name: "Bloco Hijaz (Tetracorde)", description: "Tetracorde com salto de segunda aumentada entre o 2º e o 3º graus (1 – b2 – 3 – 4).", traditionalRootQ: 4, ghammazQ: 10, intervalsQ: [0, 2, 8, 10], degrees: ["1", "b2", "3", "4"], centsDev: [0, 10, -10, 0]),
        JinsDefinition(id: "jins_nahawand", name: "Bloco Nahawand (Pentacorde)", description: "Pentacorde menor puro (1 – 2 – b3 – 4 – 5), base para modulações suaves.", traditionalRootQ: 0, ghammazQ: 14, intervalsQ: [0, 4, 6, 10, 14], degrees: ["1", "2", "b3", "4", "5"], centsDev: [0, 0, 0, 0, 0]),
        JinsDefinition(id: "jins_kurd", name: "Bloco Kurd (Tetracorde)", description: "Tetracorde frígio em 12-TET (1 – b2 – b3 – 4).", traditionalRootQ: 4, ghammazQ: 10, intervalsQ: [0, 2, 6, 10], degrees: ["1", "b2", "b3", "4"], centsDev: [0, 0, 0, 0]),
        JinsDefinition(id: "jins_ajam", name: "Bloco Ajam (Pentacorde)", description: "Pentacorde maior luminoso (1 – 2 – 3 – 4 – 5).", traditionalRootQ: 20, ghammazQ: 14, intervalsQ: [0, 4, 8, 10, 14], degrees: ["1", "2", "3", "4", "5"], centsDev: [0, 0, 0, 0, 0]),
        JinsDefinition(id: "jins_sikah", name: "Bloco Sikah (Tricorde)", description: "Tricorde ancorado em nota microtonal de 3 quartos de tom (1 – 2 – 3).", traditionalRootQ: 7, ghammazQ: 7, intervalsQ: [0, 3, 7], degrees: ["1", "2", "3"], centsDev: [-8, 0, 0]),
        JinsDefinition(id: "jins_saba", name: "Bloco Saba (Tetracorde Dim.)", description: "Tetracorde expressivo com segunda neutra e quarta diminuta (1 – 2- – b3 – b4).", traditionalRootQ: 4, ghammazQ: 6, intervalsQ: [0, 3, 6, 8], degrees: ["1", "2-", "b3", "b4"], centsDev: [0, -12, 0, -6]),
        JinsDefinition(id: "jins_nikriz", name: "Bloco Nikriz (Pentacorde)", description: "Pentacorde menor com quarta aumentada (1 – 2 – b3 – #4 – 5).", traditionalRootQ: 0, ghammazQ: 14, intervalsQ: [0, 4, 6, 12, 14], degrees: ["1", "2", "b3", "#4", "5"], centsDev: [0, 0, 0, 0, 0])
    ]

    // 15 Scales / Modes (exact from database.js)
    public static let scalesCatalog: [ScaleModeDefinition] = [
        ScaleModeDefinition(id: "scale_ionian", name: "Modo Jônio (Maior)", description: "Escala maior diatônica (12-TET), correspondente estrutural ao Maqam Ajam.", traditionalRootQ: 0, intervalsQ: [0, 4, 8, 10, 14, 18, 22, 24], degrees: ["1", "2", "3", "4", "5", "6", "7", "8"], ghammazQ: [14], bridgeMaqamId: "ajam", bridgeText: "Maqam Ajam"),
        ScaleModeDefinition(id: "scale_dorian", name: "Modo Dórico", description: "Modo menor com 6ª maior natural, muito usado na fusão com jazz modal.", traditionalRootQ: 4, intervalsQ: [0, 4, 6, 10, 14, 18, 20, 24], degrees: ["1", "2", "b3", "4", "5", "6", "b7", "8"], ghammazQ: [14], bridgeMaqamId: "nahawand", bridgeText: "Maqam Nahawand"),
        ScaleModeDefinition(id: "scale_phrygian", name: "Modo Frígio", description: "Escala menor com 2ª menor (b2), idêntica em alturas ao Maqam Kurd.", traditionalRootQ: 4, intervalsQ: [0, 2, 6, 10, 14, 16, 20, 24], degrees: ["1", "b2", "b3", "4", "5", "b6", "b7", "8"], ghammazQ: [10], bridgeMaqamId: "kurd", bridgeText: "Maqam Kurd"),
        ScaleModeDefinition(id: "scale_phrygian_dom", name: "Frígio Dominante", description: "Equivalente temperado do Maqam Hijaz (1 – b2 – 3 – 4 – 5 – b6 – b7).", traditionalRootQ: 4, intervalsQ: [0, 2, 8, 10, 14, 16, 20, 24], degrees: ["1", "b2", "3", "4", "5", "b6", "b7", "8"], ghammazQ: [10], bridgeMaqamId: "hijaz", bridgeText: "Maqam Hijaz"),
        ScaleModeDefinition(id: "scale_aeolian", name: "Modo Eólio (Menor Natural)", description: "Corresponde à descida do Maqam Nahawand (1 – 2 – b3 – 4 – 5 – b6 – b7).", traditionalRootQ: 0, intervalsQ: [0, 4, 6, 10, 14, 16, 20, 24], degrees: ["1", "2", "b3", "4", "5", "b6", "b7", "8"], ghammazQ: [14], bridgeMaqamId: "nahawand", bridgeText: "Maqam Nahawand"),
        ScaleModeDefinition(id: "scale_harmonic_minor", name: "Menor Harmônica", description: "Corresponde à subida clássica do Maqam Nahawand com sensível maior (7).", traditionalRootQ: 0, intervalsQ: [0, 4, 6, 10, 14, 16, 22, 24], degrees: ["1", "2", "b3", "4", "5", "b6", "7", "8"], ghammazQ: [14], bridgeMaqamId: "nahawand", bridgeText: "Maqam Nahawand"),
        ScaleModeDefinition(id: "scale_pentatonic_minor", name: "Pentatônica Menor", description: "Escala universal de 5 notas sem semitons; base do Blues, Folk e improvisação aberta.", traditionalRootQ: 4, intervalsQ: [0, 6, 10, 14, 20, 24], degrees: ["1", "b3", "4", "5", "b7", "8"], ghammazQ: [14], bridgeMaqamId: "nahawand", bridgeText: "Maqam Nahawand"),
        ScaleModeDefinition(id: "scale_pentatonic_major", name: "Pentatônica Maior", description: "Escala luminosa de 5 notas presente na música folk global, celta e brasileira.", traditionalRootQ: 0, intervalsQ: [0, 4, 8, 14, 18, 24], degrees: ["1", "2", "3", "5", "6", "8"], ghammazQ: [14], bridgeMaqamId: "ajam", bridgeText: "Maqam Ajam"),
        ScaleModeDefinition(id: "scale_blues", name: "Escala Blues", description: "Pentatônica menor acrescida da blue note b5 (trítono).", traditionalRootQ: 4, intervalsQ: [0, 6, 10, 12, 14, 20, 24], degrees: ["1", "b3", "4", "b5", "5", "b7", "8"], ghammazQ: [14], bridgeMaqamId: "nahawand", bridgeText: "Maqam Nahawand"),
        ScaleModeDefinition(id: "scale_blues_micro", name: "Blues Microtonal 24-TET", description: "Explora o braço sem trastes para tocar terça e sétima neutras reais (3- & 7-).", traditionalRootQ: 0, intervalsQ: [0, 7, 10, 12, 14, 21, 24], degrees: ["1", "3-", "4", "b5", "5", "7-", "8"], ghammazQ: [14], bridgeMaqamId: "rast", bridgeText: "Maqam Rast"),
        ScaleModeDefinition(id: "scale_lydian_b7", name: "Lídio b7 (Nordestino)", description: "Escala com #4 e b7, assinatura da rabeca nordestina, Baião e Jazz moderno.", traditionalRootQ: 0, intervalsQ: [0, 4, 8, 12, 14, 18, 20, 24], degrees: ["1", "2", "3", "#4", "5", "6", "b7", "8"], ghammazQ: [14], bridgeMaqamId: "ajam", bridgeText: "Maqam Ajam"),
        ScaleModeDefinition(id: "scale_melodic_minor", name: "Menor Melódica (Jazz Minor)", description: "Modo menor com 6ª e 7ª maiores, base da harmonia moderna e do Jazz contemporâneo.", traditionalRootQ: 0, intervalsQ: [0, 4, 6, 10, 14, 18, 22, 24], degrees: ["1", "2", "b3", "4", "5", "6", "7", "8"], ghammazQ: [14], bridgeMaqamId: "nahawand", bridgeText: "Maqam Nahawand"),
        ScaleModeDefinition(id: "scale_flamenco", name: "Flamenco / Hijaz 12-TET", description: "5º modo da menor harmônica, ponte direta entre Hijaz, Flamenco e Rebetiko.", traditionalRootQ: 4, intervalsQ: [0, 2, 8, 10, 14, 16, 20, 24], degrees: ["1", "b2", "3", "4", "5", "b6", "b7", "8"], ghammazQ: [10], bridgeMaqamId: "hijaz", bridgeText: "Maqam Hijaz"),
        ScaleModeDefinition(id: "scale_persian_shur", name: "Dastgah Shur (Persa)", description: "Matriz modal persa com 2º grau neutro (2-) e caráter meditativo.", traditionalRootQ: 4, intervalsQ: [0, 3, 6, 10, 14, 16, 20, 24], degrees: ["1", "2-", "b3", "4", "5", "b6", "b7", "8"], ghammazQ: [10], bridgeMaqamId: "bayati", bridgeText: "Maqam Bayati"),
        ScaleModeDefinition(id: "scale_raga_bhairav", name: "Raga Bhairav / Chahargah", description: "Escala dupla harmônica devocional (1 – b2 – 3 – 4 – 5 – b6 – 7).", traditionalRootQ: 0, intervalsQ: [0, 2, 8, 10, 14, 16, 22, 24], degrees: ["1", "b2", "3", "4", "5", "b6", "7", "8"], ghammazQ: [14], bridgeMaqamId: "hijaz_kar", bridgeText: "Maqam Hijaz Kar"),
        ScaleModeDefinition(id: "scale_whole_tone", name: "Tons Inteiros (Hexafônica)", description: "Escala simétrica de seis tons inteiros (1 – 2 – 3 – #4 – #5 – b7), sem centro gravitacional fixo.", traditionalRootQ: 0, intervalsQ: [0, 4, 8, 12, 16, 20, 24], degrees: ["1", "2", "3", "#4", "#5", "b7", "8"], ghammazQ: [12], bridgeMaqamId: "ajam", bridgeText: "Simetria Impressionista"),
        ScaleModeDefinition(id: "scale_diminished_hw", name: "Diminuta Meio-Tom / Tom", description: "Escala octatônica simétrica (1 – b2 – b3 – 3 – #4 – 5 – 6 – b7) usada sobre dominantes 7(b9).", traditionalRootQ: 0, intervalsQ: [0, 2, 6, 8, 12, 14, 18, 20, 24], degrees: ["1", "b2", "b3", "3", "#4", "5", "6", "b7", "8"], ghammazQ: [14], bridgeMaqamId: "hijaz", bridgeText: "Dominante 7(b9)"),
        ScaleModeDefinition(id: "scale_chromatic", name: "Cromática 12-TET", description: "Todos os 12 semitons temperados da oitava (100¢ cada) para comparação com sistemas microtonais.", traditionalRootQ: 0, intervalsQ: [0, 2, 4, 6, 8, 10, 12, 14, 16, 18, 20, 22, 24], degrees: ["1", "b2", "2", "b3", "3", "4", "#4", "5", "b6", "6", "b7", "7", "8"], ghammazQ: [14], bridgeMaqamId: "rast", bridgeText: "Grade 12-TET")
    ]

    // 26 Chords (exact from database.js)
    public static let chordsCatalog: [ChordDefinition] = [
        ChordDefinition(id: "chord_maj", name: "Tríade Maior", shortSymbol: "", description: "Tríade maior estável (1 – 3 – 5).", traditionalRootQ: 0, intervalsQ: [0, 8, 14], degrees: ["1", "3", "5"], centsDev: [:], bridgeMaqamId: "ajam", bridgeText: "Maqam Ajam"),
        ChordDefinition(id: "chord_min", name: "Tríade Menor", shortSymbol: "m", description: "Tríade menor (1 – b3 – 5).", traditionalRootQ: 0, intervalsQ: [0, 6, 14], degrees: ["1", "b3", "5"], centsDev: [:], bridgeMaqamId: "nahawand", bridgeText: "Maqam Nahawand"),
        ChordDefinition(id: "chord_neutral", name: "Tríade Neutra (Rast)", shortSymbol: "n", description: "Tríade microtonal com terça neutra (1 – 3- – 5).", traditionalRootQ: 0, intervalsQ: [0, 7, 14], degrees: ["1", "3-", "5"], centsDev: [7: -8], bridgeMaqamId: "rast", bridgeText: "Maqam Rast"),
        ChordDefinition(id: "chord_power5", name: "Quinta Aberta (Power 5)", shortSymbol: "5", description: "Intervalo puro de tônica e quinta (1 – 5).", traditionalRootQ: 0, intervalsQ: [0, 14], degrees: ["1", "5"], centsDev: [:], bridgeMaqamId: "bayati", bridgeText: "Maqam Bayati"),
        ChordDefinition(id: "chord_sus4", name: "Acorde Suspenso (sus4)", shortSymbol: "sus4", description: "Suspensão modal (1 – 4 – 5).", traditionalRootQ: 0, intervalsQ: [0, 10, 14], degrees: ["1", "4", "5"], centsDev: [:], bridgeMaqamId: "rast", bridgeText: "Maqam Rast"),
        ChordDefinition(id: "chord_dom7", name: "Dominante (7)", shortSymbol: "7", description: "Tétrade dominante (1 – 3 – 5 – b7).", traditionalRootQ: 14, intervalsQ: [0, 8, 14, 20], degrees: ["1", "3", "5", "b7"], centsDev: [:], bridgeMaqamId: "nahawand", bridgeText: "Maqam Nahawand"),
        ChordDefinition(id: "chord_min7", name: "Menor com Sétima (m7)", shortSymbol: "m7", description: "Tétrade menor suave (1 – b3 – 5 – b7).", traditionalRootQ: 4, intervalsQ: [0, 6, 14, 20], degrees: ["1", "b3", "5", "b7"], centsDev: [:], bridgeMaqamId: "kurd", bridgeText: "Maqam Kurd"),
        ChordDefinition(id: "chord_maj7", name: "Maior com 7ª (Maj7)", shortSymbol: "maj7", description: "Acorde maior com 7ª maior (1 – 3 – 5 – 7).", traditionalRootQ: 0, intervalsQ: [0, 8, 14, 22], degrees: ["1", "3", "5", "7"], centsDev: [:], bridgeMaqamId: "ajam", bridgeText: "Maqam Ajam"),
        ChordDefinition(id: "chord_dim", name: "Tríade Diminuta", shortSymbol: "dim", description: "Tríade diminuta tensa (1 – b3 – b5).", traditionalRootQ: 0, intervalsQ: [0, 6, 12], degrees: ["1", "b3", "b5"], centsDev: [:], bridgeMaqamId: "nikriz", bridgeText: "Maqam Nikriz"),
        ChordDefinition(id: "chord_aug", name: "Tríade Aumentada", shortSymbol: "aug", description: "Tríade simétrica com 5ª aumentada (1 – 3 – #5).", traditionalRootQ: 0, intervalsQ: [0, 8, 16], degrees: ["1", "3", "#5"], centsDev: [:], bridgeMaqamId: "ajam", bridgeText: "Maqam Ajam"),
        ChordDefinition(id: "chord_sus2", name: "Acorde Suspenso (sus2)", shortSymbol: "sus2", description: "Sonoridade aberta sem terça (1 – 2 – 5).", traditionalRootQ: 0, intervalsQ: [0, 4, 14], degrees: ["1", "2", "5"], centsDev: [:], bridgeMaqamId: "rast", bridgeText: "Maqam Rast"),
        ChordDefinition(id: "chord_quartal", name: "Acorde Quartal Modal", shortSymbol: "4th", description: "Empilhamento de quartas justas (1 – 4 – b7).", traditionalRootQ: 4, intervalsQ: [0, 10, 20], degrees: ["1", "4", "b7"], centsDev: [:], bridgeMaqamId: "nahawand", bridgeText: "Modo Dórico"),
        ChordDefinition(id: "chord_m7b5", name: "Meio-Diminuto (m7b5)", shortSymbol: "ø7", description: "Tétrade menor com quinta diminuta (1 – b3 – b5 – b7).", traditionalRootQ: 4, intervalsQ: [0, 6, 12, 20], degrees: ["1", "b3", "b5", "b7"], centsDev: [:], bridgeMaqamId: "nahawand", bridgeText: "Maqam Nahawand"),
        ChordDefinition(id: "chord_dim7", name: "Diminuto com 7ª", shortSymbol: "°7", description: "Tétrade simétrica de terças menores.", traditionalRootQ: 0, intervalsQ: [0, 6, 12, 18], degrees: ["1", "b3", "b5", "bb7"], centsDev: [:], bridgeMaqamId: "hijaz", bridgeText: "Maqam Hijaz"),
        ChordDefinition(id: "chord_mmaj7", name: "Menor com 7ª Maior", shortSymbol: "m(Maj7)", description: "Tétrade dramática (1 – b3 – 5 – 7).", traditionalRootQ: 0, intervalsQ: [0, 6, 14, 22], degrees: ["1", "b3", "5", "7"], centsDev: [:], bridgeMaqamId: "nahawand", bridgeText: "Maqam Nahawand"),
        ChordDefinition(id: "chord_6", name: "Maior com 6ª", shortSymbol: "6", description: "Acorde maior cálido (1 – 3 – 5 – 6).", traditionalRootQ: 0, intervalsQ: [0, 8, 14, 18], degrees: ["1", "3", "5", "6"], centsDev: [:], bridgeMaqamId: "ajam", bridgeText: "Maqam Ajam"),
        ChordDefinition(id: "chord_min6", name: "Menor com 6ª", shortSymbol: "m6", description: "Acorde menor dórico (1 – b3 – 5 – 6).", traditionalRootQ: 4, intervalsQ: [0, 6, 14, 18], degrees: ["1", "b3", "5", "6"], centsDev: [:], bridgeMaqamId: "nahawand", bridgeText: "Modo Dórico"),
        ChordDefinition(id: "chord_7sus4", name: "Dominante Suspenso", shortSymbol: "7sus4", description: "Dominante modal aberta (1 – 4 – 5 – b7).", traditionalRootQ: 14, intervalsQ: [0, 10, 14, 20], degrees: ["1", "4", "5", "b7"], centsDev: [:], bridgeMaqamId: "rast", bridgeText: "Maqam Rast"),
        ChordDefinition(id: "chord_add9", name: "Maior com 9ª (add9)", shortSymbol: "add9", description: "Tríade maior colorida pela 9ª (1 – 2 – 3 – 5).", traditionalRootQ: 0, intervalsQ: [0, 4, 8, 14], degrees: ["1", "2", "3", "5"], centsDev: [:], bridgeMaqamId: "ajam", bridgeText: "Maqam Ajam"),
        ChordDefinition(id: "chord_madd9", name: "Menor com 9ª", shortSymbol: "m(add9)", description: "Tríade menor lírica com 9ª (1 – 2 – b3 – 5).", traditionalRootQ: 0, intervalsQ: [0, 4, 6, 14], degrees: ["1", "2", "b3", "5"], centsDev: [:], bridgeMaqamId: "nahawand", bridgeText: "Maqam Nahawand"),
        ChordDefinition(id: "chord_7b9", name: "Dominante 7(b9)", shortSymbol: "7(b9)", description: "Acorde dominante com 9ª menor (1 – b2 – 3 – 5 – b7).", traditionalRootQ: 4, intervalsQ: [0, 2, 8, 14, 20], degrees: ["1", "b2", "3", "5", "b7"], centsDev: [:], bridgeMaqamId: "hijaz", bridgeText: "Maqam Hijaz"),
        ChordDefinition(id: "chord_maj7_sharp11", name: "Lídio Maj7(#11)", shortSymbol: "Maj7(#11)", description: "Tétrade luminosa com 4ª aumentada (#11).", traditionalRootQ: 0, intervalsQ: [0, 8, 12, 14, 22], degrees: ["1", "3", "#4", "5", "7"], centsDev: [:], bridgeMaqamId: "ajam", bridgeText: "Modo Lídio"),
        ChordDefinition(id: "chord_rast7", name: "Tétrade Neutra Rast7", shortSymbol: "Rast7", description: "Terça e sétima neutras 24-TET (1 – 3- – 5 – 7-).", traditionalRootQ: 0, intervalsQ: [0, 7, 14, 21], degrees: ["1", "3-", "5", "7-"], centsDev: [7: -8, 21: -8], bridgeMaqamId: "rast", bridgeText: "Maqam Rast"),
        ChordDefinition(id: "chord_sikah", name: "Acorde Sikah 24-TET", shortSymbol: "Sikah", description: "Tríade microtonal de repouso (1 – 3- – 5-).", traditionalRootQ: 7, intervalsQ: [0, 7, 13], degrees: ["1", "3-", "5-"], centsDev: [7: -6, 13: -6], bridgeMaqamId: "sikah", bridgeText: "Maqam Sikah"),
        ChordDefinition(id: "chord_bayati", name: "Acorde Modal Bayati", shortSymbol: "Bayati", description: "Voicing suspenso com 2ª neutra (1 – 2- – 4 – 5).", traditionalRootQ: 4, intervalsQ: [0, 3, 10, 14], degrees: ["1", "2-", "4", "5"], centsDev: [3: -12], bridgeMaqamId: "bayati", bridgeText: "Maqam Bayati"),
        ChordDefinition(id: "chord_hijaz", name: "Acorde Modal Hijaz", shortSymbol: "Hijaz", description: "Voicing destacando a tensão b2–3 (1 – b2 – 3 – 5).", traditionalRootQ: 4, intervalsQ: [0, 2, 8, 14], degrees: ["1", "b2", "3", "5"], centsDev: [:], bridgeMaqamId: "hijaz", bridgeText: "Maqam Hijaz"),
        ChordDefinition(id: "chord_harmonic_7", name: "Acorde Harmônico (4:5:6:7)", shortSymbol: "7h", description: "Tétrade espectral justa com sétima harmônica 7/4 (-31,2¢) e batimento praticamente nulo.", traditionalRootQ: 0, intervalsQ: [0, 8, 14, 20], degrees: ["1", "3(5/4)", "5(3/2)", "7h(7/4)"], centsDev: [8: -13.69, 14: 1.96, 20: -31.17], bridgeMaqamId: "rast", bridgeText: "Série Harmônica 7-Limit")
    ]

    // 6 Cadences (exact from database.js)
    public static let cadencesCatalog: [CadenceDefinition] = [
        CadenceDefinition(id: "cad_rast_classic", name: "Cadência em Maqam Rast", description: "Progressão modal que respeita a terça neutra (3-) e utiliza a subtônica b7.", traditionalRootQ: 0, bridgeMaqamId: "rast", bridgeText: "Maqam Rast", steps: [
            CadenceStep(roman: "I (n)", chordId: "chord_neutral", offsetQ: 0, role: "Abertura na tônica com terça neutra (3-)"),
            CadenceStep(roman: "IV", chordId: "chord_maj", offsetQ: 10, role: "Afastamento luminoso no 4º grau"),
            CadenceStep(roman: "v (5)", chordId: "chord_power5", offsetQ: 14, role: "Apoio aberto na dominante (5º grau)"),
            CadenceStep(roman: "bVII", chordId: "chord_maj", offsetQ: 20, role: "Subtônica descendente"),
            CadenceStep(roman: "I (n)", chordId: "chord_neutral", offsetQ: 0, role: "Repouso definitivo na tônica")
        ]),
        CadenceDefinition(id: "cad_bayati_classic", name: "Cadência em Maqam Bayati", description: "Acompanhamento aberto evitando choques com o 2º grau neutro (2-).", traditionalRootQ: 4, bridgeMaqamId: "bayati", bridgeText: "Maqam Bayati", steps: [
            CadenceStep(roman: "i (5)", chordId: "chord_power5", offsetQ: 0, role: "Base aberta sem terça sobre a tônica"),
            CadenceStep(roman: "iv", chordId: "chord_min", offsetQ: 10, role: "Repouso expressivo no 4º grau"),
            CadenceStep(roman: "bVII", chordId: "chord_maj", offsetQ: 20, role: "Preparação cadencial pela subtônica"),
            CadenceStep(roman: "i", chordId: "chord_min", offsetQ: 0, role: "Fechamento lírico na tônica")
        ]),
        CadenceDefinition(id: "cad_hijaz_classic", name: "Cadência em Maqam Hijaz", description: "Alternância magnética entre a tônica maior (I) e o acorde sobre b2 (bII).", traditionalRootQ: 4, bridgeMaqamId: "hijaz", bridgeText: "Maqam Hijaz", steps: [
            CadenceStep(roman: "I", chordId: "chord_maj", offsetQ: 0, role: "Afirmação da terça maior do Hijaz"),
            CadenceStep(roman: "bII", chordId: "chord_maj", offsetQ: 2, role: "Tensão característica do 2º grau bemol"),
            CadenceStep(roman: "iv", chordId: "chord_min", offsetQ: 10, role: "Desenvolvimento sobre o 4º grau"),
            CadenceStep(roman: "bII", chordId: "chord_maj", offsetQ: 2, role: "Retorno tenso preparando a resolução"),
            CadenceStep(roman: "I", chordId: "chord_maj", offsetQ: 0, role: "Resolução na tônica")
        ]),
        CadenceDefinition(id: "cad_nahawand_classic", name: "Cadência em Maqam Nahawand", description: "Cadência menor clássica com dominante V7 ativando a sensível maior.", traditionalRootQ: 0, bridgeMaqamId: "nahawand", bridgeText: "Maqam Nahawand", steps: [
            CadenceStep(roman: "i", chordId: "chord_min", offsetQ: 0, role: "Tônica menor"),
            CadenceStep(roman: "iv", chordId: "chord_min", offsetQ: 10, role: "Subdominante menor"),
            CadenceStep(roman: "V7", chordId: "chord_dom7", offsetQ: 14, role: "Dominante com sensível (7)"),
            CadenceStep(roman: "i", chordId: "chord_min", offsetQ: 0, role: "Resolução definitiva")
        ]),
        CadenceDefinition(id: "cad_kurd_classic", name: "Cadência Andaluza / Kurd", description: "Descida modal clássica i – bVII – bVI – bII – i.", traditionalRootQ: 4, bridgeMaqamId: "kurd", bridgeText: "Maqam Kurd", steps: [
            CadenceStep(roman: "i", chordId: "chord_min", offsetQ: 0, role: "Tônica Kurd"),
            CadenceStep(roman: "bVII", chordId: "chord_maj", offsetQ: 20, role: "Passagem pelo 7º grau menor"),
            CadenceStep(roman: "bVI", chordId: "chord_maj", offsetQ: 16, role: "Expansão no b6"),
            CadenceStep(roman: "bII", chordId: "chord_maj", offsetQ: 2, role: "Tensão frígia no b2"),
            CadenceStep(roman: "i", chordId: "chord_min", offsetQ: 0, role: "Resolução na tônica")
        ]),
        CadenceDefinition(id: "cad_ajam_classic", name: "Cadência em Maqam Ajam", description: "Progressão solar no modo maior (I – IV – V7 – I).", traditionalRootQ: 20, bridgeMaqamId: "ajam", bridgeText: "Maqam Ajam", steps: [
            CadenceStep(roman: "I", chordId: "chord_maj", offsetQ: 0, role: "Tônica maior Ajam"),
            CadenceStep(roman: "IV", chordId: "chord_maj", offsetQ: 10, role: "Subdominante"),
            CadenceStep(roman: "V7", chordId: "chord_dom7", offsetQ: 14, role: "Dominante"),
            CadenceStep(roman: "I", chordId: "chord_maj", offsetQ: 0, role: "Resolução na tônica")
        ]),
        CadenceDefinition(id: "cad_saba_classic", name: "Cadência em Maqam Saba", description: "Movimento suspenso ao redor da 4ª diminuta (b4) sem destruir a 2ª neutra.", traditionalRootQ: 4, bridgeMaqamId: "saba", bridgeText: "Maqam Saba", steps: [
            CadenceStep(roman: "i (5)", chordId: "chord_power5", offsetQ: 0, role: "Apoio aberto em D"),
            CadenceStep(roman: "bIII", chordId: "chord_maj", offsetQ: 6, role: "Pousada expressiva no F (3º grau)"),
            CadenceStep(roman: "bIV (b5)", chordId: "chord_min", offsetQ: 8, role: "Tensão central do Gb (b4)"),
            CadenceStep(roman: "i (5)", chordId: "chord_power5", offsetQ: 0, role: "Resolução introspectiva")
        ]),
        CadenceDefinition(id: "cad_sikah_classic", name: "Cadência em Sikah / Huzam", description: "Base modal sobre a tônica neutra (E-) destacando o 3º grau G.", traditionalRootQ: 7, bridgeMaqamId: "huzzam", bridgeText: "Maqam Hüzzam", steps: [
            CadenceStep(roman: "I (n)", chordId: "chord_neutral", offsetQ: 0, role: "Tônica Sikah"),
            CadenceStep(roman: "III", chordId: "chord_maj", offsetQ: 7, role: "Ghammaz em G"),
            CadenceStep(roman: "bVI", chordId: "chord_min", offsetQ: 15, role: "Cor dramática do Hijaz superior"),
            CadenceStep(roman: "I (n)", chordId: "chord_neutral", offsetQ: 0, role: "Retorno à terça neutra")
        ]),
        CadenceDefinition(id: "cad_hijaz_kar", name: "Cadência Hijaz Kar Simétrica", description: "Tensão dupla entre b2 e b6 preparando o retorno magnético à tônica.", traditionalRootQ: 0, bridgeMaqamId: "hijaz_kar", bridgeText: "Maqam Hijaz Kar", steps: [
            CadenceStep(roman: "I", chordId: "chord_maj", offsetQ: 0, role: "Tônica maior"),
            CadenceStep(roman: "bII", chordId: "chord_maj", offsetQ: 2, role: "Tensão b2"),
            CadenceStep(roman: "bVI", chordId: "chord_maj", offsetQ: 16, role: "Tensão b6 superior"),
            CadenceStep(roman: "V", chordId: "chord_maj", offsetQ: 14, role: "Dominante"),
            CadenceStep(roman: "I", chordId: "chord_maj", offsetQ: 0, role: "Resolução")
        ]),
        CadenceDefinition(id: "cad_nikriz_classic", name: "Cadência Nikriz / Nawa Athar", description: "Realce da quarta aumentada (#4) e resolução menor dramática.", traditionalRootQ: 0, bridgeMaqamId: "nawa_athar", bridgeText: "Maqam Nawa Athar", steps: [
            CadenceStep(roman: "i", chordId: "chord_min", offsetQ: 0, role: "Tônica menor"),
            CadenceStep(roman: "II", chordId: "chord_maj", offsetQ: 4, role: "Acorde maior sobre o 2º grau (#4)"),
            CadenceStep(roman: "V", chordId: "chord_maj", offsetQ: 14, role: "Dominante com sensível"),
            CadenceStep(roman: "i", chordId: "chord_min", offsetQ: 0, role: "Resolução")
        ]),
        CadenceDefinition(id: "cad_shur_persian", name: "Cadência Dastgah-e Shur", description: "Apoio quartal respeitando a 2ª Koron persa.", traditionalRootQ: 4, bridgeMaqamId: "dastgah_shur", bridgeText: "Dastgah-e Shur", steps: [
            CadenceStep(roman: "i (5)", chordId: "chord_power5", offsetQ: 0, role: "Shahed (tônica aberta)"),
            CadenceStep(roman: "iv", chordId: "chord_min", offsetQ: 10, role: "Ist (repouso na 4ª)"),
            CadenceStep(roman: "bVII", chordId: "chord_maj", offsetQ: 20, role: "Subtônica cadencial"),
            CadenceStep(roman: "i (5)", chordId: "chord_power5", offsetQ: 0, role: "Forud (fechamento persa)")
        ]),
        CadenceDefinition(id: "cad_lydian_b7", name: "Cadência Lídio b7 (Baião Modal)", description: "Alternância solar entre I e II maior (ativando #4) com retorno via bVII.", traditionalRootQ: 0, bridgeMaqamId: "lydian_b7", bridgeText: "Lídio b7", steps: [
            CadenceStep(roman: "I7", chordId: "chord_dom7", offsetQ: 0, role: "Tônica com b7"),
            CadenceStep(roman: "II", chordId: "chord_maj", offsetQ: 4, role: "Cor lídia (#4)"),
            CadenceStep(roman: "bVII", chordId: "chord_maj", offsetQ: 20, role: "Balanço nordestino"),
            CadenceStep(roman: "I7", chordId: "chord_dom7", offsetQ: 0, role: "Retorno")
        ]),
        CadenceDefinition(id: "cad_dorian_chamber", name: "Cadência Dórica de Câmara", description: "Diálogo entre i menor e IV maior (destacando a 6ª maior).", traditionalRootQ: 4, bridgeMaqamId: "dorian_fusion", bridgeText: "Dórico Modal", steps: [
            CadenceStep(roman: "i", chordId: "chord_min", offsetQ: 0, role: "Tônica dórica"),
            CadenceStep(roman: "IV", chordId: "chord_maj", offsetQ: 10, role: "Subdominante maior (6ª)"),
            CadenceStep(roman: "bVII", chordId: "chord_maj", offsetQ: 20, role: "Passagem modal"),
            CadenceStep(roman: "i", chordId: "chord_min", offsetQ: 0, role: "Repouso")
        ]),
        CadenceDefinition(id: "cad_raga_yaman", name: "Cadência Raga Yaman (Lídio)", description: "Elevação devocional destacando Tivra Ma (#4) e Ni (7).", traditionalRootQ: 0, bridgeMaqamId: "raga_yaman", bridgeText: "Raga Yaman", steps: [
            CadenceStep(roman: "I", chordId: "chord_maj", offsetQ: 0, role: "Sa–Ga–Pa"),
            CadenceStep(roman: "II", chordId: "chord_maj", offsetQ: 4, role: "Re–Ma#–Dha"),
            CadenceStep(roman: "V", chordId: "chord_maj", offsetQ: 14, role: "Pa–Ni–Re'"),
            CadenceStep(roman: "I", chordId: "chord_maj", offsetQ: 0, role: "Retorno ao Sa")
        ])
    ]

    // 19 Rhythms (exact from app-sayr-iqa/js/core/rhythmCatalog.js)
    public static let iqaPatterns: [IqaPattern] = [
        IqaPattern(id: "maqsum", name: "Maqsum", meterLabel: "4/4", beats: [.dum, .tak, .rest, .tak, .dum, .rest, .tak, .rest], region: "arabic_levant", subdiv: "2+2+2+2", defaultBpm: 96, notePt: "D T · T D · T · — Base clássica do repertório árabe."),
        IqaPattern(id: "baladi", name: "Baladi", meterLabel: "4/4", beats: [.dum, .dum, .rest, .tak, .dum, .rest, .tak, .rest], region: "arabic_levant", subdiv: "2+2+2+2", defaultBpm: 92, notePt: "D D · T D · T · — Dois Dums graves na abertura."),
        IqaPattern(id: "saidi", name: "Sa'idi", meterLabel: "4/4", beats: [.dum, .tak, .rest, .dum, .dum, .rest, .tak, .rest], region: "arabic_levant", subdiv: "2+2+2+2", defaultBpm: 100, notePt: "D T · D D · T · — Dois Dums centrais pulsantes."),
        IqaPattern(id: "wahda", name: "Wahda", meterLabel: "4/4", beats: [.dum, .rest, .rest, .tak, .rest, .rest, .tak, .rest], region: "arabic_levant", subdiv: "4+4", defaultBpm: 84, notePt: "Espaçoso, ideal para entrada de improvisação e canto."),
        IqaPattern(id: "malfuf", name: "Malfuf", meterLabel: "2/4", beats: [.dum, .rest, .rest, .tak, .rest, .rest, .tak, .rest], region: "arabic_levant", subdiv: "3+3+2", defaultBpm: 118, notePt: "Acento 3+3+2 de alta energia para aberturas."),
        IqaPattern(id: "ayyub", name: "Ayyub (Zar)", meterLabel: "2/4", beats: [.dum, .rest, .rest, .ka, .dum, .rest, .tak, .rest], region: "arabic_levant", subdiv: "3+1+2+2", defaultBpm: 112, notePt: "Ciclo hipnótico para passagens rápidas."),
        IqaPattern(id: "masmudi_kabir", name: "Masmudi Kabir", meterLabel: "8/4", beats: [.dum, .rest, .dum, .rest, .rest, .rest, .tak, .rest, .dum, .rest, .rest, .rest, .tak, .rest, .tak, .rest], region: "arabic_levant", subdiv: "4+4+4+4", defaultBpm: 94, notePt: "Ciclo amplo de 16 subdivisões para peças majestosas."),
        IqaPattern(id: "jurjina", name: "Jurjina", meterLabel: "10/8", beats: [.dum, .rest, .tak, .dum, .rest, .tak, .rest, .tak, .rest, .rest], region: "arabic_levant", subdiv: "3+2+2+3", defaultBpm: 112, notePt: "Ciclo iraquiano com respiro característico no final."),
        IqaPattern(id: "samai", name: "Sama'i Thaqil", meterLabel: "10/8", beats: [.dum, .rest, .rest, .tak, .rest, .dum, .dum, .tak, .ka, .rest], region: "ottoman_balkan", subdiv: "3+2+2+3", defaultBpm: 88, notePt: "Ciclo nobre assimétrico das composições clássicas."),
        IqaPattern(id: "aqsaq", name: "Aqsaq / Aksak", meterLabel: "9/8", beats: [.dum, .rest, .tak, .rest, .dum, .rest, .tak, .rest, .tak], region: "ottoman_balkan", subdiv: "2+2+2+3", defaultBpm: 118, notePt: "Passo assimétrico otomano e balcânico com final alongado."),
        IqaPattern(id: "chaabi_68", name: "Chaabi / Gnawa", meterLabel: "6/8", beats: [.dum, .rest, .tak, .dum, .tak, .rest], region: "afro_maghreb", subdiv: "3+3", defaultBpm: 114, notePt: "Pulso ternário norte-africano compartilhado entre Chaabi e Gnawa."),
        IqaPattern(id: "bembe_12_8", name: "Sino Bembe", meterLabel: "12/8", beats: [.dum, .rest, .tak, .rest, .tak, .dum, .rest, .tak, .rest, .tak, .rest, .ka], region: "afro_maghreb", subdiv: "2+2+1+2+2+2+1", defaultBpm: 116, notePt: "Matriz ternária assimétrica do Oeste Africano (polirritmia 3:2)."),
        IqaPattern(id: "son_clave_32", name: "Clave de Son 3:2", meterLabel: "4/4", beats: [.dum, .rest, .rest, .tak, .rest, .rest, .tak, .rest, .rest, .rest, .dum, .rest, .tak, .rest, .rest, .rest], region: "afro_latin", subdiv: "3+3+4+2+4", defaultBpm: 104, notePt: "Matriz sincopada afro-cubana em 16 subdivisões."),
        IqaPattern(id: "rumba_clave", name: "Clave de Rumba 3:2", meterLabel: "4/4", beats: [.dum, .rest, .rest, .tak, .rest, .rest, .rest, .tak, .rest, .rest, .dum, .rest, .tak, .rest, .rest, .rest], region: "afro_latin", subdiv: "3+4+3+2+4", defaultBpm: 106, notePt: "Desloca o 3º golpe da clave de Son para maior tensão."),
        IqaPattern(id: "baiao", name: "Baião / Zabumba", meterLabel: "2/4", beats: [.dum, .rest, .ka, .dum, .rest, .tak, .dum, .rest], region: "brazilian", subdiv: "3+3+2", defaultBpm: 102, notePt: "Diálogo entre pele grave da zabumba e bacalhau agudo."),
        IqaPattern(id: "bossa_nova", name: "Bossa Nova", meterLabel: "4/4", beats: [.dum, .rest, .rest, .tak, .rest, .rest, .tak, .rest, .rest, .rest, .dum, .rest, .rest, .tak, .rest, .rest], region: "brazilian", subdiv: "3+3+4+3+3", defaultBpm: 116, notePt: "Pulso leve em 4/4 com síncope assimétrica brasileira."),
        IqaPattern(id: "maracatu", name: "Maracatu Nação", meterLabel: "4/4", beats: [.dum, .rest, .ka, .tak, .dum, .dum, .tak, .rest], region: "brazilian", subdiv: "4+4", defaultBpm: 98, notePt: "Marcação grave das alfaias em diálogo com o gonguê."),
        IqaPattern(id: "tintal_16", name: "Tintal (16 Tempos)", meterLabel: "16/4", beats: [.dum, .rest, .tak, .rest, .dum, .rest, .tak, .rest, .ka, .rest, .tak, .rest, .dum, .rest, .tak, .rest], region: "indian_global", subdiv: "4+4+4+4", defaultBpm: 108, notePt: "Ciclo clássico indiano com respiro aberto no 3º quadrante."),
        IqaPattern(id: "rupak_7", name: "Rupak Tala (7)", meterLabel: "7/4", beats: [.tak, .tak, .ka, .dum, .tak, .dum, .tak], region: "indian_global", subdiv: "3+2+2", defaultBpm: 104, notePt: "Ciclo indiano de 7 tempos que abre no tempo leve."),
        // v15.1 Expanded Ottoman, Balkan & Long-Cycle Arabic Iqa'at (19 -> 32)
        IqaPattern(id: "aksak_9_8", name: "Aksak (9/8 Turco)", meterLabel: "9/8", beats: [.dum, .rest, .tak, .ka, .dum, .rest, .tak, .rest, .ka], region: "ottoman_balkan", subdiv: "2+2+2+3", defaultBpm: 132, notePt: "Usul turco assimétrico clássico com passo longo final (3)."),
        IqaPattern(id: "karsilama_9_8", name: "Karsilama (9/8)", meterLabel: "9/8", beats: [.dum, .rest, .tak, .rest, .dum, .rest, .tak, .ka, .tak], region: "ottoman_balkan", subdiv: "2+2+2+3", defaultBpm: 138, notePt: "Dança festiva da Trácia e Egeu com final enérgico em 3."),
        IqaPattern(id: "devri_hindi_7_8", name: "Devr-i Hindi (7/8)", meterLabel: "7/8", beats: [.dum, .rest, .tak, .dum, .rest, .tak, .ka], region: "ottoman_balkan", subdiv: "3+2+2", defaultBpm: 118, notePt: "Usul lírico de 7 tempos muito usado em canções otomanas (Şarkı)."),
        IqaPattern(id: "curcuna_10_16", name: "Curcuna (10/16)", meterLabel: "10/16", beats: [.dum, .rest, .ka, .tak, .rest, .dum, .tak, .rest, .ka, .rest], region: "ottoman_balkan", subdiv: "3+2+2+3", defaultBpm: 126, notePt: "Ritmo dançante otomano aparentado ao Jurjina árabe."),
        IqaPattern(id: "samai_darij_3_4", name: "Sama'i Darij (3/4)", meterLabel: "3/4", beats: [.dum, .rest, .tak, .rest, .tak, .ka], region: "arabic_levant", subdiv: "3+3", defaultBpm: 108, notePt: "Valsa clássica do 4º movimento (Khana IV) dos Samaiyat."),
        IqaPattern(id: "chiftetelli_8_4", name: "Chiftetelli (8/4)", meterLabel: "8/4", beats: [.dum, .rest, .tak, .ka, .rest, .tak, .dum, .dum, .rest, .tak, .rest, .ka, .rest, .rest, .tak, .rest], region: "ottoman_balkan", subdiv: "4+4", defaultBpm: 82, notePt: "Groove lento e sensual para Taqsim sobre ritmo contínuo."),
        IqaPattern(id: "zaffa_4_4", name: "Zaffa (Marcha 4/4)", meterLabel: "4/4", beats: [.dum, .rest, .tak, .ka, .tak, .ka, .dum, .tak], region: "arabic_levant", subdiv: "2+2+2+2", defaultBpm: 104, notePt: "Marcha processional festiva egípcia e levantina."),
        IqaPattern(id: "ayyub_2_4", name: "Ayyub / Zar (2/4)", meterLabel: "2/4", beats: [.dum, .rest, .ka, .dum, .tak, .rest, .ka, .rest], region: "arabic_levant", subdiv: "3+1+2+2", defaultBpm: 112, notePt: "Pulso hipnótico e circular tradicional em rituais sufis e finais acelerados."),
        IqaPattern(id: "nawari_4_4", name: "Nawari / Katakufti", meterLabel: "4/4", beats: [.dum, .rest, .tak, .rest, .dum, .dum, .tak, .ka], region: "arabic_levant", subdiv: "2+2+2+2", defaultBpm: 118, notePt: "Variação vigorosa do Levante muito presente no Dabke."),
        IqaPattern(id: "katakufti_8_8", name: "Katakufti (8/8)", meterLabel: "8/8", beats: [.dum, .rest, .tak, .rest, .dum, .rest, .tak, .ka], region: "arabic_levant", subdiv: "3+3+2", defaultBpm: 122, notePt: "Variação síncopada em 8/8 com deslocamento do segundo Dum."),
        IqaPattern(id: "muhajjar_14_4", name: "Muhajjar (14/4)", meterLabel: "14/4", beats: [.dum, .rest, .dum, .dum, .rest, .tak, .rest, .dum, .rest, .tak, .rest, .tak, .ka, .rest], region: "arabic_levant", subdiv: "4+4+6", defaultBpm: 88, notePt: "Ciclo longo clássico dos Muwashahat de Alepo."),
        IqaPattern(id: "mudawwar_12_4", name: "Mudawwar (12/4)", meterLabel: "12/4", beats: [.dum, .rest, .tak, .dum, .rest, .rest, .dum, .rest, .tak, .rest, .tak, .ka], region: "arabic_levant", subdiv: "3+3+3+3", defaultBpm: 86, notePt: "Ciclo nobre de 12 tempos do repertório clássico egípcio e sírio."),
        IqaPattern(id: "fakhit_20_4", name: "Fakhit (10/2 · 16p)", meterLabel: "10/2", beats: [.dum, .rest, .dum, .rest, .tak, .rest, .dum, .rest, .rest, .tak, .dum, .rest, .tak, .ka, .tak, .rest], region: "arabic_levant", subdiv: "4+4+4+4", defaultBpm: 80, notePt: "Grande ciclo clássico de concerto (Muwashah) com respiros amplos."),
        // Expansão Árabe & Levante
        IqaPattern(id: "fallahi_2_4", name: "Fallahi (2/4)", meterLabel: "2/4", beats: [.dum, .ka, .tak, .ka, .dum, .ka, .tak, .rest], region: "arabic_levant", subdiv: "2+2+2+2", defaultBpm: 128, notePt: "Ritmo camponês egípcio ágil e festivo, dobrado sobre Maqsum."),
        IqaPattern(id: "karachi_2_4", name: "Karachi (2/4)", meterLabel: "2/4", beats: [.tak, .ka, .rest, .ka, .dum, .rest, .tak, .rest], region: "arabic_levant", subdiv: "4+4", defaultBpm: 122, notePt: "Padrão invertido que abre no Tak — assinatura de finais de solo."),
        IqaPattern(id: "fox_2_4", name: "Fox Árabe (2/4)", meterLabel: "2/4", beats: [.dum, .rest, .tak, .rest, .dum, .rest, .tak, .ka], region: "arabic_levant", subdiv: "2+2", defaultBpm: 118, notePt: "Marcha leve muito usada em aberturas orquestrais clássicas do Cairo."),
        IqaPattern(id: "ciftetelli_arabic", name: "Ciftetelli Árabe (8/4)", meterLabel: "8/4", beats: [.dum, .rest, .ka, .tak, .rest, .ka, .tak, .rest, .dum, .rest, .dum, .rest, .tak, .rest, .rest, .rest], region: "arabic_levant", subdiv: "4+4+4+4", defaultBpm: 82, notePt: "Base espaçosa e contemplativa para taqsim de oud e violino."),
        IqaPattern(id: "masmudi_saghir", name: "Masmudi Saghir (4/4)", meterLabel: "4/4", beats: [.dum, .rest, .dum, .rest, .tak, .rest, .dum, .rest, .tak, .rest, .ka, .rest, .tak, .ka, .rest, .rest], region: "arabic_levant", subdiv: "4+4+4+4", defaultBpm: 96, notePt: "Baladi expandido com dois Dums de entrada e contratempos de Riqq."),
        IqaPattern(id: "bam_4_4", name: "Bamb (8/4)", meterLabel: "8/4", beats: [.dum, .rest, .dum, .rest, .rest, .rest, .dum, .rest, .tak, .rest, .rest, .rest, .tak, .rest, .ka, .rest], region: "arabic_levant", subdiv: "4+4+4+4", defaultBpm: 94, notePt: "Ritmo nubio-egípcio de pulso largo e balanço terroso."),
        // Expansão Otomano & Balcãs
        IqaPattern(id: "sofyan_4_4", name: "Sofyan (4/4)", meterLabel: "4/4", beats: [.dum, .rest, .tak, .ka, .tak, .rest, .ka, .rest], region: "ottoman_balkan", subdiv: "2+2", defaultBpm: 100, notePt: "Usul otomano fundamental de 4 tempos, base de ilahis e peşrevs leves."),
        IqaPattern(id: "duyek_8_8", name: "Düyek (8/8)", meterLabel: "8/8", beats: [.dum, .tak, .tak, .dum, .rest, .dum, .tak, .ka], region: "ottoman_balkan", subdiv: "1+2+2+2+1", defaultBpm: 96, notePt: "Usul clássico turco de 8 tempos com dois Dums centrais encadeados."),
        IqaPattern(id: "kopanitsa_11_8", name: "Kopanitsa (11/8)", meterLabel: "11/8", beats: [.dum, .rest, .tak, .rest, .dum, .rest, .ka, .tak, .rest, .dum, .tak], region: "ottoman_balkan", subdiv: "2+2+3+2+2", defaultBpm: 156, notePt: "Dança búlgara assimétrica em 11/8 com eixo central ternário."),
        IqaPattern(id: "rachenitsa_7_8", name: "Rachenitsa (7/8)", meterLabel: "7/8", beats: [.dum, .rest, .tak, .rest, .dum, .ka, .tak], region: "ottoman_balkan", subdiv: "2+2+3", defaultBpm: 148, notePt: "Ciclo balcânico enérgico com agrupamento final de 3 colcheias."),
        IqaPattern(id: "lesnoto_7_8", name: "Lesnoto (7/8)", meterLabel: "7/8", beats: [.dum, .rest, .ka, .tak, .rest, .dum, .tak], region: "ottoman_balkan", subdiv: "3+2+2", defaultBpm: 132, notePt: "Ciclo macedônio lírico com abertura ternária suave."),
        // Expansão Brasil & Nordeste
        IqaPattern(id: "samba_enredo_4_4", name: "Samba Partido (4/4)", meterLabel: "4/4", beats: [.dum, .ka, .tak, .dum, .rest, .tak, .ka, .dum, .rest, .ka, .tak, .rest, .dum, .ka, .tak, .ka], region: "brazilian", subdiv: "4+4+4+4", defaultBpm: 102, notePt: "Telecoteco de partido-alto com surdo de primeira e segunda."),
        IqaPattern(id: "xote_4_4", name: "Xote Nordestino (4/4)", meterLabel: "4/4", beats: [.dum, .rest, .ka, .tak, .dum, .dum, .ka, .tak], region: "brazilian", subdiv: "2+2", defaultBpm: 92, notePt: "Zabumba dobrada no segundo tempo com triângulo constante."),
        IqaPattern(id: "ijexa_4_4", name: "Ijexá da Bahia (4/4)", meterLabel: "4/4", beats: [.dum, .rest, .tak, .ka, .dum, .tak, .rest, .tak, .dum, .rest, .tak, .ka, .dum, .rest, .tak, .rest], region: "brazilian", subdiv: "4+4+4+4", defaultBpm: 98, notePt: "Cadência de afoxé baiano com agogô sincopado e atabaque firme."),
        IqaPattern(id: "choro_2_4", name: "Choro / Pandeiro (2/4)", meterLabel: "2/4", beats: [.dum, .ka, .tak, .ka, .dum, .ka, .tak, .dum], region: "brazilian", subdiv: "4+4", defaultBpm: 96, notePt: "Levada clássica de pandeiro carioca para estudos de oud e violão 7c."),
        // Expansão Afro-Cubano & Latino
        IqaPattern(id: "bossa_clave_23", name: "Clave 2-3 Bossa (4/4)", meterLabel: "4/4", beats: [.rest, .rest, .tak, .rest, .tak, .rest, .rest, .rest, .dum, .rest, .rest, .tak, .rest, .rest, .tak, .rest], region: "afro_latin", subdiv: "8+8", defaultBpm: 116, notePt: "Clave 2-3 suave para harmonias estendidas e improvisação modal."),
        IqaPattern(id: "tumbao_4_4", name: "Tumbao Conga (4/4)", meterLabel: "4/4", beats: [.ka, .rest, .tak, .ka, .rest, .ka, .dum, .dum], region: "afro_latin", subdiv: "4+4", defaultBpm: 112, notePt: "Padrão clássico de conga com dois tons abertos antecipando o compasso."),
        // Expansão Jazz, Funk & Ímpares
        IqaPattern(id: "jazz_swing_4_4", name: "Jazz Ride Swing (4/4)", meterLabel: "4/4", beats: [.dum, .rest, .ka, .tak, .rest, .ka, .dum, .rest, .ka, .tak, .rest, .ka], region: "jazz_fusion", subdiv: "3+3+3+3", defaultBpm: 132, notePt: "Condução de prato swing em tercinas com chimbal no 2 e 4."),
        IqaPattern(id: "funk_16_4_4", name: "Funk Pocket 16 (4/4)", meterLabel: "4/4", beats: [.dum, .ka, .rest, .dum, .tak, .ka, .rest, .ka, .rest, .dum, .dum, .ka, .tak, .ka, .rest, .ka], region: "jazz_fusion", subdiv: "4+4+4+4", defaultBpm: 100, notePt: "Groove de bateria acoplada em semicolcheias com caixa seca no 2 e 4."),
        IqaPattern(id: "take_five_5_4", name: "Jazz Ímpar (5/4)", meterLabel: "5/4", beats: [.dum, .rest, .ka, .tak, .rest, .ka, .dum, .rest, .tak, .ka], region: "jazz_fusion", subdiv: "3+2", defaultBpm: 158, notePt: "Compasso 5/4 clássico em subdivisão 3+2 para fraseado modal."),
        IqaPattern(id: "odd_7_8_fusion", name: "Fusion 7/8 (2+2+3)", meterLabel: "7/8", beats: [.dum, .ka, .tak, .ka, .dum, .ka, .tak], region: "jazz_fusion", subdiv: "2+2+3", defaultBpm: 138, notePt: "Groove contemporâneo em 7/8 para baixo, guitarra e oud elétrico."),
        IqaPattern(id: "waltz_jazz_3_4", name: "Jazz Waltz (3/4)", meterLabel: "3/4", beats: [.dum, .rest, .ka, .tak, .rest, .ka, .tak, .rest, .ka], region: "jazz_fusion", subdiv: "3+3+3", defaultBpm: 144, notePt: "Valsa jazzística em 3/4 com condução fluida para solos."),
        // Metrônomo & Polirritmia
        IqaPattern(id: "metro_4_4", name: "Metrônomo 4/4", meterLabel: "4/4", beats: [.dum, .tak, .tak, .tak], region: "metronome", subdiv: "1+1+1+1", defaultBpm: 100, notePt: "Pulso limpo de metrônomo em 4/4 com acento no tempo 1."),
        IqaPattern(id: "metro_3_4", name: "Metrônomo 3/4", meterLabel: "3/4", beats: [.dum, .tak, .tak], region: "metronome", subdiv: "1+1+1", defaultBpm: 108, notePt: "Pulso ternário limpo de metrônomo para estudo de valsas e sama'i."),
        IqaPattern(id: "metro_6_8", name: "Metrônomo 6/8", meterLabel: "6/8", beats: [.dum, .ka, .ka, .tak, .ka, .ka], region: "metronome", subdiv: "3+3", defaultBpm: 120, notePt: "Pulso composto em 6/8 com marcação clara dos dois tempos ternários."),
        IqaPattern(id: "metro_5_4", name: "Metrônomo 5/4", meterLabel: "5/4", beats: [.dum, .tak, .tak, .dum, .tak], region: "metronome", subdiv: "3+2", defaultBpm: 112, notePt: "Metrônomo ímpar 5/4 (3+2) para precisão em compassos assimétricos."),
        IqaPattern(id: "poly_3_2", name: "Polirritmia 3:2 (6p)", meterLabel: "6/8", beats: [.dum, .rest, .tak, .dum, .tak, .rest], region: "metronome", subdiv: "3 contra 2", defaultBpm: 116, notePt: "Sobreposição rítmica 3 contra 2 para internalização de hemiola."),
        IqaPattern(id: "poly_4_3", name: "Polirritmia 4:3 (12p)", meterLabel: "12/8", beats: [.dum, .rest, .rest, .tak, .dum, .rest, .tak, .rest, .dum, .tak, .rest, .rest], region: "metronome", subdiv: "4 contra 3", defaultBpm: 128, notePt: "Grade polirrítmica de 12 pulsos cruzando acentos de 4 e 3."),
        // Expansão Aprofundada (Golfo, Andaluz, Persa, Balcãs, Índia, Brasil, Afro-Latino, Ímpares & Polirritmia)
        IqaPattern(id: "adani_4_4", name: "Adani Iêmen (4/4)", meterLabel: "4/4", beats: [.dum, .rest, .ka, .dum, .rest, .tak, .ka, .rest], region: "arabic_levant", subdiv: "3+3+2", defaultBpm: 118, notePt: "Ritmo portuário de Áden (Iêmen), swing característico para oud do Golfo."),
        IqaPattern(id: "sawt_shami_6_4", name: "Sawt Shami (6/4)", meterLabel: "6/4", beats: [.dum, .rest, .tak, .rest, .dum, .ka, .tak, .rest, .dum, .rest, .tak, .ka], region: "arabic_levant", subdiv: "4+4+4", defaultBpm: 94, notePt: "Ciclo clássico do Sawt do Kuwait e Bahrein com palmas Mirwas."),
        IqaPattern(id: "khaleeji_fast_4_4", name: "Khaleeji Rápido (2/4)", meterLabel: "2/4", beats: [.dum, .ka, .dum, .rest, .tak, .ka, .rest, .ka], region: "arabic_levant", subdiv: "3+3+2", defaultBpm: 128, notePt: "Variação acelerada do Golfo Pérsico com dois Dums iniciais elásticos."),
        IqaPattern(id: "wahda_kabira_8_4", name: "Wahda Kabira (8/4)", meterLabel: "8/4", beats: [.dum, .rest, .rest, .tak, .rest, .ka, .tak, .rest, .dum, .rest, .tak, .rest, .tak, .ka, .rest, .rest], region: "arabic_levant", subdiv: "4+4+4+4", defaultBpm: 76, notePt: "Grande ciclo lírico egípcio de 8 tempos para canções de Tarab."),
        IqaPattern(id: "andalusi_basit_6_4", name: "Mizan Basit Andaluz (6/4)", meterLabel: "6/4", beats: [.dum, .rest, .tak, .dum, .rest, .tak, .ka, .rest, .dum, .tak, .rest, .ka], region: "afro_maghreb", subdiv: "3+3+3+3", defaultBpm: 88, notePt: "Primeiro movimento da Nuba árabe-andaluza do Magrebe."),
        IqaPattern(id: "berber_5_8", name: "Amazigh / Berbere (5/8)", meterLabel: "5/8", beats: [.dum, .ka, .tak, .dum, .tak], region: "afro_maghreb", subdiv: "3+2", defaultBpm: 136, notePt: "Pulso assimétrico das montanhas do Atlas tocado em bendir."),
        IqaPattern(id: "gnawa_6_8_trance", name: "Gnawa Trance (6/8)", meterLabel: "6/8", beats: [.dum, .rest, .ka, .tak, .dum, .ka, .dum, .rest, .ka, .tak, .ka, .tak], region: "afro_maghreb", subdiv: "3+3+3+3", defaultBpm: 124, notePt: "Levada hipnótica de qraqeb e guembri com acento deslocado."),
        IqaPattern(id: "evfer_9_8", name: "Evfer Otomano (9/8)", meterLabel: "9/8", beats: [.dum, .rest, .tak, .rest, .dum, .rest, .tak, .ka, .rest], region: "ottoman_balkan", subdiv: "2+2+2+3", defaultBpm: 112, notePt: "Usul clássico turco em 9/8 muito presente no repertório Mevlevi."),
        IqaPattern(id: "gankino_11_8", name: "Gankino Horo (11/8)", meterLabel: "11/8", beats: [.dum, .rest, .tak, .rest, .dum, .ka, .tak, .dum, .rest, .tak, .ka], region: "ottoman_balkan", subdiv: "2+2+3+2+2", defaultBpm: 162, notePt: "Dança búlgara rápida de 11 pulsos com eixo central alongado."),
        IqaPattern(id: "reng_6_8_persian", name: "Reng Persa (6/8)", meterLabel: "6/8", beats: [.dum, .ka, .tak, .rest, .dum, .tak], region: "ottoman_balkan", subdiv: "3+3", defaultBpm: 138, notePt: "Dança instrumental clássica iraniana em 6/8 tocada no tombak."),
        IqaPattern(id: "chaharmezrab_6_8", name: "Chaharmezrab (6/8)", meterLabel: "6/8", beats: [.dum, .tak, .ka, .dum, .tak, .ka], region: "ottoman_balkan", subdiv: "3+3", defaultBpm: 150, notePt: "Motor rítmico contínuo de virtuosismo para tar, setar e santur."),
        IqaPattern(id: "jhaptal_10_4", name: "Jhaptal (10/4)", meterLabel: "10/4", beats: [.dum, .tak, .dum, .tak, .ka, .rest, .tak, .dum, .tak, .ka], region: "indian_global", subdiv: "2+3+2+3", defaultBpm: 108, notePt: "Ciclo clássico hindustani de 10 tempos (Dhi Na / Dhi Dhi Na / Ti Na / Dhi Dhi Na)."),
        IqaPattern(id: "ektaal_12_4", name: "Ektaal (12/4)", meterLabel: "12/4", beats: [.dum, .dum, .rest, .tak, .dum, .ka, .tak, .ka, .rest, .tak, .dum, .tak], region: "indian_global", subdiv: "2+2+2+2+2+2", defaultBpm: 92, notePt: "Ciclo nobre de 12 tempos da música clássica do Norte da Índia."),
        IqaPattern(id: "adi_tala_8_4", name: "Adi Tala Carnático (8/4)", meterLabel: "8/4", beats: [.dum, .ka, .tak, .ka, .dum, .tak, .dum, .tak], region: "indian_global", subdiv: "4+2+2", defaultBpm: 104, notePt: "Estrutura fundamental de 8 tempos da música carnática (mridangam)."),
        IqaPattern(id: "frevo_2_4", name: "Frevo Pernambucano (2/4)", meterLabel: "2/4", beats: [.dum, .ka, .tak, .dum, .tak, .ka, .dum, .tak], region: "brazilian", subdiv: "4+4", defaultBpm: 142, notePt: "Cadência elétrica de caixa e surdo com síncopes cortantes."),
        IqaPattern(id: "samba_reggae_4_4", name: "Samba-Reggae (4/4)", meterLabel: "4/4", beats: [.dum, .rest, .tak, .dum, .rest, .tak, .dum, .rest, .tak, .dum, .rest, .tak, .dum, .tak, .tak, .rest], region: "brazilian", subdiv: "4+4+4+4", defaultBpm: 108, notePt: "Pegada dos blocos afro de Salvador com surdos dobrados e repique."),
        IqaPattern(id: "baião_zabumba_2_4", name: "Baião Zabumba (2/4)", meterLabel: "2/4", beats: [.dum, .rest, .ka, .dum, .tak, .ka, .dum, .rest], region: "brazilian", subdiv: "3+3+2", defaultBpm: 112, notePt: "Célula nordestina 3+3+2 de zabumba e bacalhau, irmã do Maqsum."),
        IqaPattern(id: "guaguanco_4_4", name: "Guaguancó Rumba (4/4)", meterLabel: "4/4", beats: [.dum, .rest, .tak, .ka, .rest, .tak, .dum, .rest, .ka, .tak, .rest, .dum, .tak, .rest, .ka, .rest], region: "afro_latin", subdiv: "4+4+4+4", defaultBpm: 110, notePt: "Rumba afro-cubana com diálogo entre tumbadora e cáscara."),
        IqaPattern(id: "songo_4_4", name: "Songo Cubano (4/4)", meterLabel: "4/4", beats: [.rest, .ka, .tak, .dum, .rest, .tak, .dum, .ka, .rest, .tak, .ka, .dum, .tak, .rest, .ka, .dum], region: "afro_latin", subdiv: "4+4+4+4", defaultBpm: 118, notePt: "Groove moderno de bateria e timbal criado em Havana nos anos 70."),
        IqaPattern(id: "afrobeat_4_4", name: "Afrobeat Lagos (4/4)", meterLabel: "4/4", beats: [.dum, .ka, .rest, .tak, .ka, .dum, .tak, .ka, .dum, .ka, .tak, .rest, .dum, .ka, .tak, .ka], region: "jazz_fusion", subdiv: "4+4+4+4", defaultBpm: 116, notePt: "Padrão polirrítmico contínuo inspirado em Tony Allen com caixa deslocada."),
        IqaPattern(id: "odd_9_8_fusion", name: "Fusion 9/8 (2+2+2+3)", meterLabel: "9/8", beats: [.dum, .ka, .tak, .ka, .dum, .ka, .tak, .dum, .ka], region: "jazz_fusion", subdiv: "2+2+2+3", defaultBpm: 140, notePt: "Groove moderno em 9/8 fundindo bateria seca e acento balcânico."),
        IqaPattern(id: "metro_7_8", name: "Metrônomo 7/8 (2+2+3)", meterLabel: "7/8", beats: [.dum, .ka, .tak, .ka, .dum, .ka, .ka], region: "metronome", subdiv: "2+2+3", defaultBpm: 126, notePt: "Metrônomo ímpar 7/8 com marcação nítida dos três grupos."),
        IqaPattern(id: "metro_9_8", name: "Metrônomo 9/8 (2+2+2+3)", meterLabel: "9/8", beats: [.dum, .ka, .tak, .ka, .tak, .ka, .dum, .ka, .ka], region: "metronome", subdiv: "2+2+2+3", defaultBpm: 132, notePt: "Metrônomo ímpar 9/8 para precisão em Karsilama e Aksak."),
        IqaPattern(id: "poly_5_4", name: "Polirritmia 5:4 (20p)", meterLabel: "5/4", beats: [.dum, .rest, .rest, .rest, .tak, .dum, .rest, .rest, .tak, .rest, .dum, .rest, .tak, .rest, .rest, .dum, .tak, .rest, .rest, .rest], region: "metronome", subdiv: "5 contra 4", defaultBpm: 140, notePt: "Sobreposição avançada de 5 contra 4 em grade de 20 pulsos.")
    ]

    // 5 Oud Tunings (exact from database.js)
    public static let oudTunings: [InstrumentTuning] = [
        InstrumentTuning(
            id: "arabic_cc", name: "Síria / Árabe Moderna (C–c)",
            description: "Afinação padrão contemporânea do Levante: quartas justas nas ordens agudas e terça maior F–A entre a 5ª e a 4ª ordens.",
            courses: [
                StringCourse(id: 0, name: "1ª c", openQ: 120),
                StringCourse(id: 1, name: "2ª g", openQ: 110),
                StringCourse(id: 2, name: "3ª d", openQ: 100),
                StringCourse(id: 3, name: "4ª A", openQ: 90),
                StringCourse(id: 4, name: "5ª F", openQ: 82),
                StringCourse(id: 5, name: "6ª C", openQ: 72)
            ]
        ),
        InstrumentTuning(
            id: "arabic_classic_ff", name: "Árabe Clássica (F–f)",
            description: "Afinação clássica com ordem aguda extra em f4, privilegiando o registro brilhante na improvisação.",
            courses: [
                StringCourse(id: 0, name: "1ª f", openQ: 130),
                StringCourse(id: 1, name: "2ª c", openQ: 120),
                StringCourse(id: 2, name: "3ª g", openQ: 110),
                StringCourse(id: 3, name: "4ª d", openQ: 100),
                StringCourse(id: 4, name: "5ª A", openQ: 90),
                StringCourse(id: 5, name: "6ª F", openQ: 82)
            ]
        ),
        InstrumentTuning(
            id: "egyptian_dc", name: "Egípcia Tradicional (D–c)",
            description: "Substitui o F grave por G (segunda maior G–A) e usa bordão em D, ideal para ressonância direta em Bayati e Hijaz.",
            courses: [
                StringCourse(id: 0, name: "1ª c", openQ: 120),
                StringCourse(id: 1, name: "2ª g", openQ: 110),
                StringCourse(id: 2, name: "3ª d", openQ: 100),
                StringCourse(id: 3, name: "4ª A", openQ: 90),
                StringCourse(id: 4, name: "5ª G", openQ: 86),
                StringCourse(id: 5, name: "6ª D", openQ: 76)
            ]
        ),
        InstrumentTuning(
            id: "turkish", name: "Turca / Grega (D–a)",
            description: "Afinação de Istambul (escala mais curta e tensão brilhante), centrada em A e D para repertório otomano e grego.",
            courses: [
                StringCourse(id: 0, name: "1ª a", openQ: 114),
                StringCourse(id: 1, name: "2ª e", openQ: 104),
                StringCourse(id: 2, name: "3ª B", openQ: 94),
                StringCourse(id: 3, name: "4ª A", openQ: 90),
                StringCourse(id: 4, name: "5ª E", openQ: 80),
                StringCourse(id: 5, name: "6ª D", openQ: 76)
            ]
        ),
        InstrumentTuning(
            id: "iraqi_cf", name: "Iraquiana / Mounir Bashir (F–f)",
            description: "Afinação da escola de Bagdá com salto de oitava/quinta nos graves, favorecendo pedais meditativos e contraponto solo.",
            courses: [
                StringCourse(id: 0, name: "1ª f", openQ: 130),
                StringCourse(id: 1, name: "2ª c", openQ: 120),
                StringCourse(id: 2, name: "3ª g", openQ: 110),
                StringCourse(id: 3, name: "4ª d", openQ: 100),
                StringCourse(id: 4, name: "5ª C", openQ: 96),
                StringCourse(id: 5, name: "6ª F", openQ: 82)
            ]
        )
    ]

    private static func makeGuitarTuning(
        id: String,
        shortName: String,
        name: String,
        group: String,
        description: String,
        lowToHighQ: [Int]
    ) -> InstrumentTuning {
        // FretLab native fretboard indexes 0 = 1ª corda (aguda no topo), N-1 = bordão grave embaixo
        let highToLow = Array(lowToHighQ.reversed())
        let courses = highToLow.enumerated().map { idx, q -> StringCourse in
            let pc = pitchClassLabel(forQuarterTone: q)
            let display = idx == 0 ? pc.lowercased() : pc
            return StringCourse(id: idx, name: "\(idx + 1)ª \(display)", openQ: q)
        }
        return InstrumentTuning(id: id, name: name, shortName: shortName, group: group, description: description, courses: courses)
    }

    /// Paridade completa com app-sayr-fretlab (WEB): 40 afinações em 6, 7 e 8 cordas
    public static let guitarTunings: [InstrumentTuning] = [
        // 6 Cordas — Standard & Barítono (E → A)
        makeGuitarTuning(id: "std_e", shortName: "E Standard", name: "E Standard (E A D G B E)", group: "Standard & Barítono", description: "Afinação padrão de guitarra 6 cordas.", lowToHighQ: [80, 90, 100, 110, 118, 128]),
        makeGuitarTuning(id: "eb_standard", shortName: "E♭ Standard", name: "E♭ Standard (E♭ A♭ D♭ G♭ B♭ E♭)", group: "Standard & Barítono", description: "Meio tom abaixo — timbre mais quente e tensão suave.", lowToHighQ: [78, 88, 98, 108, 116, 126]),
        makeGuitarTuning(id: "d_standard", shortName: "D Standard", name: "D Standard (D G C F A D)", group: "Standard & Barítono", description: "Um tom abaixo — ideal para bordões em Ré e repertório modal.", lowToHighQ: [76, 86, 96, 106, 114, 124]),
        makeGuitarTuning(id: "cs_standard", shortName: "C♯ Standard", name: "C♯ Standard (C♯ F♯ B E G♯ C♯)", group: "Standard & Barítono", description: "Um tom e meio abaixo — registro encorpado para fusões graves.", lowToHighQ: [74, 84, 94, 104, 112, 122]),
        makeGuitarTuning(id: "c_standard", shortName: "C Standard", name: "C Standard (C F B♭ E♭ G C)", group: "Standard & Barítono", description: "Dois tons abaixo — registro de barítono médio e Maqam Rast em C.", lowToHighQ: [72, 82, 92, 102, 110, 120]),
        makeGuitarTuning(id: "b_standard", shortName: "B Barítono", name: "B Standard / Barítono (B E A D F♯ B)", group: "Standard & Barítono", description: "Afinação barítono clássica (quarta justa abaixo do padrão).", lowToHighQ: [70, 80, 90, 100, 108, 118]),
        makeGuitarTuning(id: "a_standard", shortName: "A Barítono", name: "A Standard / Barítono Grave (A D G C E A)", group: "Standard & Barítono", description: "Barítono grave com grande projeção sub-harmônica.", lowToHighQ: [66, 76, 86, 96, 104, 114]),

        // 6 Cordas — Drop Tunings (D → G)
        makeGuitarTuning(id: "drop_d", shortName: "Drop D", name: "Drop D (D A D G B E)", group: "Drop Tunings", description: "6ª corda abaixada em um tom para bordões graves e pedal em Ré.", lowToHighQ: [76, 90, 100, 110, 118, 128]),
        makeGuitarTuning(id: "drop_c", shortName: "Drop C", name: "Drop C (C G C F A D)", group: "Drop Tunings", description: "Quinta grave em Dó (C–G–C) para grooves modais densos.", lowToHighQ: [72, 86, 96, 106, 114, 124]),
        makeGuitarTuning(id: "drop_b", shortName: "Drop B", name: "Drop B (B F♯ B E G♯ C♯)", group: "Drop Tunings", description: "Bordão em Si grave com quinta aberta nas duas cordas mais graves.", lowToHighQ: [70, 84, 94, 104, 112, 122]),
        makeGuitarTuning(id: "drop_a", shortName: "Drop A", name: "Drop A (A E A D F♯ B)", group: "Drop Tunings", description: "Drop barítono em Lá grave (A–E–A).", lowToHighQ: [66, 80, 90, 100, 108, 118]),
        makeGuitarTuning(id: "drop_g", shortName: "Drop G", name: "Drop G (G D G C E A)", group: "Drop Tunings", description: "Drop extremo em Sol grave (G–D–G).", lowToHighQ: [62, 76, 86, 96, 104, 114]),

        // 6 Cordas — Simétricas & Contemporâneas
        makeGuitarTuning(id: "all_fourths", shortName: "All Fourths", name: "All Fourths (E A D G C F)", group: "Simétricas & Jazz", description: "Simetria contínua de quartas justas entre todas as cordas.", lowToHighQ: [80, 90, 100, 110, 120, 130]),
        makeGuitarTuning(id: "all_fourths_b", shortName: "4ths Barítono B", name: "All Fourths Barítono B (B E A D G C)", group: "Simétricas & Jazz", description: "Quartas justas contínuas a partir de Si barítono.", lowToHighQ: [70, 80, 90, 100, 110, 120]),
        makeGuitarTuning(id: "all_fourths_a", shortName: "4ths Barítono A", name: "All Fourths Barítono A (A D G C F B♭)", group: "Simétricas & Jazz", description: "Quartas justas contínuas a partir de Lá grave.", lowToHighQ: [66, 76, 86, 96, 106, 116]),
        makeGuitarTuning(id: "fripp_nst", shortName: "New Standard", name: "New Standard / Quintas (C G D A E G)", group: "Simétricas & Jazz", description: "Afinação em quintas (Robert Fripp) com extensão orquestral ampla.", lowToHighQ: [72, 86, 100, 114, 128, 134]),
        makeGuitarTuning(id: "major_thirds", shortName: "Terças Maiores", name: "Terças Maiores (C E G♯ C E G♯)", group: "Simétricas & Jazz", description: "Simetria pura de terças maiores (Ralph Patt) para voicings modernos.", lowToHighQ: [72, 80, 88, 96, 104, 112]),

        // 6 Cordas — Modais, Abertas & Drones
        makeGuitarTuning(id: "dadgad", shortName: "DADGAD", name: "DADGAD (Modal / Celta / Árabe)", group: "Modais & Drones", description: "Afinação modal aberta em quartas e quintas sobre Ré.", lowToHighQ: [76, 90, 100, 110, 114, 124]),
        makeGuitarTuning(id: "open_d", shortName: "Open D", name: "Open D (D A D F♯ A D)", group: "Modais & Drones", description: "Afinação aberta em Ré maior para slide e ressonância modal.", lowToHighQ: [76, 90, 100, 108, 114, 124]),
        makeGuitarTuning(id: "baritone_bfbeb", shortName: "Low DADGAD (B)", name: "Barítono Modal (B F♯ B E F♯ B · Low DADGAD)", group: "Modais & Drones", description: "DADGAD transposto para barítono em Si.", lowToHighQ: [70, 84, 94, 104, 108, 118]),
        makeGuitarTuning(id: "oud_cfadgc", shortName: "Oud-Mapped", name: "Oud-Mapped Guitar (C F A D G C)", group: "Modais & Drones", description: "Mapeamento exato da afinação síria/árabe moderna do Oud na guitarra.", lowToHighQ: [72, 82, 90, 100, 110, 120]),
        makeGuitarTuning(id: "orkney", shortName: "Orkney Drone", name: "Orkney Drone (C G D G C D)", group: "Modais & Drones", description: "Afinação modal celta/minimalista com ressonância suspensa em Dó.", lowToHighQ: [72, 86, 100, 110, 120, 124]),
        makeGuitarTuning(id: "open_c", shortName: "Open C", name: "Open C (C G C G C E)", group: "Modais & Drones", description: "Afinação aberta ampla em Dó maior.", lowToHighQ: [72, 86, 96, 110, 120, 128]),
        makeGuitarTuning(id: "open_c_minor", shortName: "Open Cm", name: "Open C Minor (C G C G C E♭)", group: "Modais & Drones", description: "Afinação aberta em Dó menor — expressiva para Nahawand e Kurd.", lowToHighQ: [72, 86, 96, 110, 120, 126]),
        makeGuitarTuning(id: "open_lydian", shortName: "Open Lydian", name: "Open Lydian / Midwest (F A C G C E)", group: "Modais & Drones", description: "Voicing aberto Fmaj9 lídio para arpejos luminosos.", lowToHighQ: [82, 90, 96, 110, 120, 128]),
        makeGuitarTuning(id: "open_a9_shoegaze", shortName: "Open A9", name: "Open A9 / Post-Rock (D A E A C♯ E)", group: "Modais & Drones", description: "Ressonância aberta em quintas e nonas para texturas atmosféricas.", lowToHighQ: [76, 90, 104, 114, 122, 128]),
        makeGuitarTuning(id: "sonic_unison", shortName: "Drone Uníssono", name: "Drone Uníssono (F♯ F♯ F♯ F♯ E B)", group: "Modais & Drones", description: "Pares de uníssono/oitava inspirados em drones experimentais.", lowToHighQ: [84, 84, 108, 108, 128, 142]),

        // 7 Cordas
        makeGuitarTuning(id: "7_b_standard", shortName: "7c B Standard", name: "7c B Standard (B E A D G B E)", group: "7 Cordas", description: "Afinação padrão de guitarra 7 cordas com 7ª corda em Si grave.", lowToHighQ: [70, 80, 90, 100, 110, 118, 128]),
        makeGuitarTuning(id: "7_a_standard", shortName: "7c A Standard", name: "7c A Standard (A D G C F A D)", group: "7 Cordas", description: "7 cordas um tom abaixo — registro barítono expandido.", lowToHighQ: [66, 76, 86, 96, 106, 114, 124]),
        makeGuitarTuning(id: "7_drop_a", shortName: "7c Drop A", name: "7c Drop A (A E A D G B E)", group: "7 Cordas", description: "7ª corda em Lá grave mantendo as 6 agudas em E Standard.", lowToHighQ: [66, 80, 90, 100, 110, 118, 128]),
        makeGuitarTuning(id: "7_drop_g", shortName: "7c Drop G", name: "7c Drop G (G D G C F A D)", group: "7 Cordas", description: "Drop Sol grave em 7 cordas para pedais profundos.", lowToHighQ: [62, 76, 86, 96, 106, 114, 124]),
        makeGuitarTuning(id: "7_all_fourths", shortName: "7c All Fourths", name: "7c All Fourths (B E A D G C F)", group: "7 Cordas", description: "Simetria absoluta de quartas justas em 7 cordas.", lowToHighQ: [70, 80, 90, 100, 110, 120, 130]),
        makeGuitarTuning(id: "7_dadgad_low_a", shortName: "7c Modal Drone", name: "7c Modal Drone (A D A D G A D)", group: "7 Cordas", description: "DADGAD expandido com 7ª corda em Lá grave.", lowToHighQ: [66, 76, 90, 100, 110, 114, 124]),
        makeGuitarTuning(id: "7_oud_extended", shortName: "7c Oud-Mapped", name: "7c Oud-Mapped (G C F A D G C)", group: "7 Cordas", description: "Mapeamento de Oud 6 ordens + bordão grave extra em Sol.", lowToHighQ: [62, 72, 82, 90, 100, 110, 120]),

        // 8 Cordas
        makeGuitarTuning(id: "8_fs_standard", shortName: "8c F♯ Standard", name: "8c F♯ Standard (F♯ B E A D G B E)", group: "8 Cordas", description: "Afinação padrão de guitarra 8 cordas com 8ª em Fá♯ grave.", lowToHighQ: [60, 70, 80, 90, 100, 110, 118, 128]),
        makeGuitarTuning(id: "8_f_meshuggah", shortName: "8c F Standard", name: "8c F Standard / Meshuggah (F B♭ E♭ A♭ D♭ G♭ B♭ E♭)", group: "8 Cordas", description: "Meio tom abaixo em 8 cordas — registro subgrave articulado.", lowToHighQ: [58, 68, 78, 88, 98, 108, 116, 126]),
        makeGuitarTuning(id: "8_drop_e", shortName: "8c Drop E", name: "8c Drop E (E B E A D G B E)", group: "8 Cordas", description: "8ª corda em Mi1 (oitava abaixo do E padrão) para pedais de baixo.", lowToHighQ: [56, 70, 80, 90, 100, 110, 118, 128]),
        makeGuitarTuning(id: "8_hybrid_ea", shortName: "8c Hybrid E–A", name: "8c Hybrid E-A (E A E A D G B E)", group: "8 Cordas", description: "Quartas graves E–A + padrão de guitarra para contraponto solo.", lowToHighQ: [56, 66, 80, 90, 100, 110, 118, 128]),
        makeGuitarTuning(id: "8_all_fourths", shortName: "8c All Fourths", name: "8c All Fourths (F♯ B E A D G C F)", group: "8 Cordas", description: "Quartas justas contínuas de ponta a ponta em 8 cordas.", lowToHighQ: [60, 70, 80, 90, 100, 110, 120, 130]),
        makeGuitarTuning(id: "8_drop_eb", shortName: "8c Drop E♭", name: "8c Drop E♭ (E♭ B♭ E♭ A♭ D♭ G♭ B♭ E♭)", group: "8 Cordas", description: "Drop Mi♭ subgrave em 8 cordas.", lowToHighQ: [54, 68, 78, 88, 98, 108, 116, 126])
    ]

    public static func guitarTunings(forStringCount count: Int) -> [InstrumentTuning] {
        guitarTunings.filter { $0.stringCount == count }
    }

    public static func guitarTuningGroups(forStringCount count: Int) -> [(group: String, items: [InstrumentTuning])] {
        let list = guitarTunings(forStringCount: count)
        var order: [String] = []
        var dict: [String: [InstrumentTuning]] = [:]
        for t in list {
            if dict[t.group] == nil { order.append(t.group) }
            dict[t.group, default: []].append(t)
        }
        return order.map { ($0, dict[$0] ?? []) }
    }

    public static let repertoirePhrases: [RepertoirePhrase] = [
        RepertoirePhrase(
            id: "dulab_rast", title: "Abertura Rast Clássica", category: "Estudo",
            maqamId: "rast", rootQ: 0, iqaId: "maqsum", bpm: 96,
            description: "Frase tradicional que apresenta o bloco Rast (C–D–E-–F–G) e a descida cadencial via Bb.",
            notes: [(0, 1.0), (4, 0.5), (7, 0.5), (10, 0.5), (14, 1.5), (18, 0.5), (21, 0.5), (24, 1.0), (20, 0.5), (18, 0.5), (14, 1.0), (10, 0.5), (7, 0.5), (4, 0.5), (0, 2.0)]
        ),
        RepertoirePhrase(
            id: "dulab_bayati", title: "Tema Bayati em D", category: "Estudo",
            maqamId: "bayati", rootQ: 4, iqaId: "samai", bpm: 90,
            description: "Frase lírica centrada no 2º grau neutro E- com atração descendente para D.",
            notes: [(10, 1.0), (6, 0.5), (3, 0.5), (0, 1.0), (3, 0.5), (6, 0.5), (10, 1.0), (14, 1.0), (16, 0.5), (14, 0.5), (10, 1.0), (6, 0.5), (3, 0.5), (0, 2.0)]
        ),
        RepertoirePhrase(
            id: "dulab_hijaz", title: "Entrada Hijaz (Levante)", category: "Estudo",
            maqamId: "hijaz", rootQ: 4, iqaId: "maqsum", bpm: 104,
            description: "Descida clássica da dominante (G) através da 2ª aumentada (F# → Eb → D).",
            notes: [(10, 1.0), (8, 0.5), (2, 0.5), (0, 1.0), (2, 0.5), (8, 0.5), (10, 1.0), (14, 1.0), (16, 0.5), (14, 0.5), (10, 0.5), (8, 0.5), (2, 0.5), (0, 2.0)]
        ),
        RepertoirePhrase(
            id: "taqsim_saba", title: "Improviso Maqam Saba", category: "Improviso",
            maqamId: "saba", rootQ: 4, iqaId: "wahda", bpm: 76,
            description: "Abertura contemplativa destacando a 4ª diminuta (Gb → F) e a tensão lírica.",
            notes: [(0, 1.5), (3, 0.75), (6, 1.0), (8, 0.75), (6, 1.5), (12, 0.75), (8, 0.75), (6, 1.0), (3, 0.75), (0, 2.0)]
        ),
        RepertoirePhrase(
            id: "longa_nahawand", title: "Motivo Nahawand em 2/4", category: "Rápido",
            maqamId: "nahawand", rootQ: 0, iqaId: "malfuf", bpm: 122,
            description: "Agilidade rítmica em 2/4 explorando a sensível B natural e o salto Ab–B.",
            notes: [(0, 0.5), (4, 0.5), (6, 0.5), (10, 0.5), (14, 1.0), (16, 0.5), (14, 0.5), (22, 0.5), (24, 1.0), (22, 0.5), (16, 0.5), (14, 0.5), (10, 0.5), (6, 0.5), (4, 0.5), (0, 1.5)]
        ),
        RepertoirePhrase(
            id: "cadencia_andaluza", title: "Cadência Andaluza", category: "Fusão",
            maqamId: "phrygian_dom", rootQ: 4, iqaId: "maqsum", bpm: 112,
            description: "Descida harmônica iv–bIII–bII–I ligando o modal mediterrâneo ao violão flamenco.",
            notes: [(10, 1.0), (14, 0.5), (10, 0.5), (8, 1.0), (10, 0.5), (8, 0.5), (2, 1.0), (8, 0.5), (2, 0.5), (0, 2.0)]
        ),
        RepertoirePhrase(
            id: "blue_maqam_riff", title: "Blue Maqam & Terça Neutra", category: "Fusão",
            maqamId: "rast", rootQ: 4, iqaId: "ayyub", bpm: 100,
            description: "Diálogo entre a blue note real de 350¢ e o pulso hipnótico em 2/4.",
            notes: [(0, 0.75), (7, 0.75), (10, 0.5), (14, 1.0), (21, 0.5), (14, 0.5), (10, 0.5), (7, 0.75), (4, 0.5), (0, 1.5)]
        ),
        RepertoirePhrase(
            id: "baiao_lidio", title: "Frase Lídio b7 (Nordeste)", category: "Fusão",
            maqamId: "lydian_b7", rootQ: 0, iqaId: "baiao", bpm: 104,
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
        let names = pitchClasses24.map { $0.flat }
        let idx = ((qInt % 24) + 24) % 24
        let octave = (qInt / 24) - 1
        return "\(names[idx])\(octave)"
    }

    public static func pitchClassLabel(forQuarterTone qInt: Int) -> String {
        let idx = ((qInt % 24) + 24) % 24
        return pitchClasses24[idx].flat
    }
}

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
