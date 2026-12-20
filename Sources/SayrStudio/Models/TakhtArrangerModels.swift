import Foundation

// MARK: - Sayr Ensemble: Open Microtonal Chamber Arranger (0–8 Voices, 24-TET/53-TET, Per-Bar Modulation)

public enum EnsembleInstrumentFamily: String, CaseIterable, Identifiable, Codable, Sendable {
    case plucked
    case bass
    case windsAndVoice
    case bowed
    case keysAndZithers
    case percussion

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .plucked: return "Cordas Dedilhadas"
        case .bass: return "Graves & Baixos"
        case .windsAndVoice: return "Sopros & Voz"
        case .bowed: return "Cordas Friccionadas"
        case .keysAndZithers: return "Teclados & Cítaras"
        case .percussion: return "Percussão & Ciclos"
        }
    }

    public var shortTitle: String {
        switch self {
        case .plucked: return "Dedilhadas"
        case .bass: return "Graves"
        case .windsAndVoice: return "Sopros & Voz"
        case .bowed: return "Arcos"
        case .keysAndZithers: return "Teclados"
        case .percussion: return "Percussão"
        }
    }

    public var sfSymbol: String {
        switch self {
        case .plucked: return "guitars"
        case .bass: return "waveform.path.ecg"
        case .windsAndVoice: return "wind"
        case .bowed: return "waveform.path"
        case .keysAndZithers: return "pianokeys"
        case .percussion: return "circle.dashed.inset.filled"
        }
    }

    public var defaultRole: TakhtTrackRole {
        switch self {
        case .plucked, .keysAndZithers: return .oud
        case .bass: return .bass
        case .windsAndVoice: return .ney
        case .bowed: return .bowed
        case .percussion: return .iqa
        }
    }

    /// Typical organic micro-timing spread (in seconds at 100% humanization) for each acoustic family
    public var organicTimingSpreadSec: Double {
        switch self {
        case .plucked: return 0.011
        case .bass: return 0.008
        case .windsAndVoice: return 0.016
        case .bowed: return 0.018
        case .keysAndZithers: return 0.009
        case .percussion: return 0.007
        }
    }

    public static func family(for role: TakhtTrackRole, timbre: AcousticTimbre) -> EnsembleInstrumentFamily {
        if role == .iqa { return .percussion }
        switch timbre {
        case .oud, .guitar, .nylonGuitar, .electricGuitar, .baglama, .tar, .setar, .sarod, .tanbur:
            return .plucked
        case .fretlessBass, .electricBass, .acousticBass, .uprightArco:
            return .bass
        case .ney, .persianNey, .duduk, .modalVoice:
            return .windsAndVoice
        case .kamancheh, .bowed:
            return .bowed
        case .qanun, .santur, .concertPiano, .electricPiano, .harpsichord, .pipeOrgan, .clavichord, .celesta, .harmonium:
            return .keysAndZithers
        }
    }
}

// MARK: - Metric & Rhythmic Engine (Tier 1 #3)

public enum EnsembleTimeSignature: String, CaseIterable, Identifiable, Codable, Sendable {
    case fourFour = "4/4"
    case threeFour = "3/4"
    case sixEight = "6/8"
    case sevenEight = "7/8"
    case tenEightSamai = "10/8"
    case fiveFour = "5/4"

    public var id: String { rawValue }

    public var beatsPerBar: Int {
        switch self {
        case .fourFour: return 4
        case .threeFour: return 3
        case .sixEight: return 6
        case .sevenEight: return 7
        case .tenEightSamai: return 10
        case .fiveFour: return 5
        }
    }

    public var beatUnit: Int {
        switch self {
        case .fourFour, .threeFour, .fiveFour: return 4
        case .sixEight, .sevenEight, .tenEightSamai: return 8
        }
    }

    public var displayName: String {
        switch self {
        case .fourFour: return "4/4 (Quaternário)"
        case .threeFour: return "3/4 (Ternário)"
        case .sixEight: return "6/8 (Composto)"
        case .sevenEight: return "7/8 (Aksak / Dawr)"
        case .tenEightSamai: return "10/8 (Sama'i)"
        case .fiveFour: return "5/4 (Assimétrico)"
        }
    }

    /// Base steps per bar before subdivision multiplier
    public var baseStepsPerBar: Int {
        switch self {
        case .fourFour: return 4
        case .threeFour: return 3
        case .sixEight: return 6
        case .sevenEight: return 7
        case .tenEightSamai: return 10
        case .fiveFour: return 5
        }
    }

    /// Duration of one base step in quarter-note beats
    public var baseStepQuarterBeats: Double {
        beatUnit == 8 ? 0.5 : 1.0
    }
}

public enum EnsembleSubdivision: String, CaseIterable, Identifiable, Codable, Sendable {
    case quarter
    case eighth
    case sixteenth

    public var id: String { rawValue }

    public var shortLabel: String {
        switch self {
        case .quarter: return "1× (Pulso)"
        case .eighth: return "2× (Colcheia)"
        case .sixteenth: return "4× (Semicol.)"
        }
    }

    public var glyph: String {
        switch self {
        case .quarter: return "♩"
        case .eighth: return "♪"
        case .sixteenth: return "♬"
        }
    }

    public var multiplier: Int {
        switch self {
        case .quarter: return 1
        case .eighth: return 2
        case .sixteenth: return 4
        }
    }

    public func stepsPerBar(for meter: EnsembleTimeSignature) -> Int {
        // Keep step counts practical and musical (e.g. 10/8 at 4x would be 40/bar; cap multiplier cleanly)
        if meter.beatUnit == 8 {
            return meter.baseStepsPerBar * (self == .quarter ? 1 : 2)
        }
        return meter.baseStepsPerBar * multiplier
    }

    public func stepQuarterBeats(for meter: EnsembleTimeSignature) -> Double {
        if meter.beatUnit == 8 {
            return meter.baseStepQuarterBeats / (self == .quarter ? 1.0 : 2.0)
        }
        return meter.baseStepQuarterBeats / Double(multiplier)
    }
}

public enum EnsembleSectionLabel: String, CaseIterable, Identifiable, Codable, Sendable {
    case none
    case intro
    case a
    case b
    case c
    case ponte
    case solo
    case cadencia

    public var id: String { rawValue }

    public var shortLabel: String {
        switch self {
        case .none: return ""
        case .intro: return "Intro"
        case .a: return "A"
        case .b: return "B"
        case .c: return "C"
        case .ponte: return "Ponte"
        case .solo: return "Solo"
        case .cadencia: return "Cad."
        }
    }

    public var title: String {
        switch self {
        case .none: return "Sem Rótulo"
        case .intro: return "Introdução"
        case .a: return "Seção A"
        case .b: return "Seção B"
        case .c: return "Seção C"
        case .ponte: return "Ponte / Modulação"
        case .solo: return "Solo / Taqsim"
        case .cadencia: return "Cadência Final"
        }
    }
}

// MARK: - Articulations, Micro-Expression & Polyphonic Note Event (Tier 2 #6 & #7)

public enum EnsembleArticulation: String, CaseIterable, Identifiable, Codable, Sendable {
    case normal
    case accent
    case ghost
    case glissando
    case trill
    case tremolo
    case tied

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .normal: return "Normal"
        case .accent: return "Acento (>)"
        case .ghost: return "Fantasma (°)"
        case .glissando: return "Glissando (↗)"
        case .trill: return "Trinado (tr)"
        case .tremolo: return "Trêmolo (~)"
        case .tied: return "Ligadura (⌒)"
        }
    }

    public var shortLabel: String {
        switch self {
        case .normal: return "Norm"
        case .accent: return "Acento"
        case .ghost: return "Ghost"
        case .glissando: return "Gliss"
        case .trill: return "Trino"
        case .tremolo: return "Trêm"
        case .tied: return "Lig."
        }
    }

    public var glyph: String {
        switch self {
        case .normal: return ""
        case .accent: return ">"
        case .ghost: return "°"
        case .glissando: return "↗"
        case .trill: return "tr"
        case .tremolo: return "~"
        case .tied: return "⌒"
        }
    }

    public var velocityMultiplier: Double {
        switch self {
        case .normal: return 1.0
        case .accent: return 1.24
        case .ghost: return 0.48
        case .glissando: return 0.94
        case .trill: return 0.92
        case .tremolo: return 0.96
        case .tied: return 0.0
        }
    }
}

public struct EnsembleNoteEvent: Identifiable, Hashable, Codable, Sendable {
    public var id: UUID
    /// Scale degree index (0..6 for melodic, 0=Dum / 1=Tak / 2=Ka for percussion)
    public var degree: Int
    /// Duration in sequencer steps (1 = single step, 2 = held across 2 steps, etc.)
    public var durationSteps: Int
    /// Per-note dynamic velocity (0.15 .. 1.0)
    public var velocity: Double
    /// Micro-expression articulation
    public var articulation: EnsembleArticulation
    /// Fine microtonal deviation in cents (e.g., 53-TET comma shading, -50..+50)
    public var centsOffset: Double

    public init(
        id: UUID = UUID(),
        degree: Int,
        durationSteps: Int = 1,
        velocity: Double = 0.85,
        articulation: EnsembleArticulation = .normal,
        centsOffset: Double = 0.0
    ) {
        self.id = id
        self.degree = degree
        self.durationSteps = max(1, min(16, durationSteps))
        self.velocity = max(0.15, min(1.0, velocity))
        self.articulation = articulation
        self.centsOffset = max(-100.0, min(100.0, centsOffset))
    }

    private enum CodingKeys: String, CodingKey {
        case id, degree, durationSteps, velocity, articulation, centsOffset
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decodeIfPresent(UUID.self, forKey: .id) ?? UUID()
        degree = try c.decode(Int.self, forKey: .degree)
        durationSteps = max(1, min(16, try c.decodeIfPresent(Int.self, forKey: .durationSteps) ?? 1))
        velocity = max(0.15, min(1.0, try c.decodeIfPresent(Double.self, forKey: .velocity) ?? 0.85))
        articulation = try c.decodeIfPresent(EnsembleArticulation.self, forKey: .articulation) ?? .normal
        centsOffset = max(-100.0, min(100.0, try c.decodeIfPresent(Double.self, forKey: .centsOffset) ?? 0.0))
    }
}

// MARK: - Recording & Play-Along Modes (Tier 1 #2 & Tier 4 #14)

public enum EnsembleRecordMode: String, CaseIterable, Identifiable, Codable, Sendable {
    case step
    case live

    public var id: String { rawValue }

    public var label: String {
        switch self {
        case .step: return "Passo"
        case .live: return "Ao Vivo"
        }
    }
}

public enum EnsemblePlayAlongSpeed: Double, CaseIterable, Identifiable, Codable, Sendable {
    case half = 0.50
    case threeQuarters = 0.75
    case full = 1.00

    public var id: Double { rawValue }

    public var label: String {
        switch self {
        case .half: return "50%"
        case .threeQuarters: return "75%"
        case .full: return "100%"
        }
    }
}

// MARK: - Instrument Catalog (26 Templates across 6 Families)

public struct EnsembleVoiceTemplate: Identifiable, Hashable, Sendable {
    public let id: String
    public let name: String
    public let subtitle: String
    public let family: EnsembleInstrumentFamily
    public let role: TakhtTrackRole
    public let timbre: AcousticTimbre

    public static let catalog: [EnsembleVoiceTemplate] = [
        // Cordas Dedilhadas
        .init(id: "v_oud", name: "Oud", subtitle: "Cordas duplas · Câmara", family: .plucked, role: .oud, timbre: .oud),
        .init(id: "v_guitar", name: "Violão Aço", subtitle: "FretLab · Folk / Acústico", family: .plucked, role: .oud, timbre: .guitar),
        .init(id: "v_nylon_guitar", name: "Violão Nylon", subtitle: "FretLab · Clássico / Cedro", family: .plucked, role: .oud, timbre: .nylonGuitar),
        .init(id: "v_electric_guitar", name: "Guitarra Elétrica", subtitle: "FretLab · Clean / Jazz", family: .plucked, role: .oud, timbre: .electricGuitar),
        .init(id: "v_baglama", name: "Bağlama / Saz", subtitle: "Braço longo · Anatólio", family: .plucked, role: .oud, timbre: .baglama),
        .init(id: "v_tar", name: "Tar Persa", subtitle: "Mezrab articulado", family: .plucked, role: .oud, timbre: .tar),
        .init(id: "v_setar", name: "Setar Persa", subtitle: "Sutil e íntimo", family: .plucked, role: .oud, timbre: .setar),
        .init(id: "v_sarod", name: "Sarod", subtitle: "Fretless metálico", family: .plucked, role: .oud, timbre: .sarod),
        .init(id: "v_tanbur", name: "Tanbur", subtitle: "Ressonância longa", family: .plucked, role: .oud, timbre: .tanbur),

        // Graves & Baixos
        .init(id: "v_fretless", name: "Baixo Fretless", subtitle: "BassLab · Microtonal 24-TET", family: .bass, role: .bass, timbre: .fretlessBass),
        .init(id: "v_electric_bass", name: "Baixo Elétrico", subtitle: "BassLab · J/P Definido", family: .bass, role: .bass, timbre: .electricBass),
        .init(id: "v_acoustic_bass", name: "Contrabaixo Pizz.", subtitle: "BassLab · Acústico 4/4", family: .bass, role: .bass, timbre: .acousticBass),
        .init(id: "v_upright_arco", name: "Contrabaixo Arco", subtitle: "Grave sustentado", family: .bass, role: .bass, timbre: .uprightArco),

        // Sopros & Voz
        .init(id: "v_ney", name: "Ney", subtitle: "Flauta de junco · Contracanto", family: .windsAndVoice, role: .ney, timbre: .ney),
        .init(id: "v_persian_ney", name: "Ney Persa", subtitle: "Haft-Band expressivo", family: .windsAndVoice, role: .ney, timbre: .persianNey),
        .init(id: "v_duduk", name: "Duduk", subtitle: "Palheta dupla aveludada", family: .windsAndVoice, role: .ney, timbre: .duduk),
        .init(id: "v_voice", name: "Voz Modal", subtitle: "Formantes vocais", family: .windsAndVoice, role: .ney, timbre: .modalVoice),

        // Cordas Friccionadas
        .init(id: "v_kamancheh", name: "Kamancheh", subtitle: "Arco lírico de câmara", family: .bowed, role: .bowed, timbre: .kamancheh),
        .init(id: "v_rabab", name: "Rabab / Arco", subtitle: "Textura de cordas", family: .bowed, role: .bowed, timbre: .bowed),

        // Teclados & Cítaras
        .init(id: "v_qanun", name: "Qanun", subtitle: "Cítara microtonal", family: .keysAndZithers, role: .oud, timbre: .qanun),
        .init(id: "v_santur", name: "Santur", subtitle: "Cordas percutidas", family: .keysAndZithers, role: .oud, timbre: .santur),
        .init(id: "v_piano", name: "Piano de Concerto", subtitle: "MicroLab · 24-TET", family: .keysAndZithers, role: .oud, timbre: .concertPiano),
        .init(id: "v_electric_piano", name: "Piano Elétrico (Rhodes)", subtitle: "MicroLab · Tine / Warm", family: .keysAndZithers, role: .oud, timbre: .electricPiano),
        .init(id: "v_harpsichord", name: "Cravo Barroco", subtitle: "8' + 4' articulado", family: .keysAndZithers, role: .oud, timbre: .harpsichord),
        .init(id: "v_organ", name: "Órgão de Tubos", subtitle: "Sustentação coral", family: .keysAndZithers, role: .oud, timbre: .pipeOrgan),
        .init(id: "v_clavichord", name: "Clavicórdio", subtitle: "Tangente íntima", family: .keysAndZithers, role: .oud, timbre: .clavichord),
        .init(id: "v_celesta", name: "Celesta", subtitle: "Cristalino agudo", family: .keysAndZithers, role: .ney, timbre: .celesta),
        .init(id: "v_harmonium", name: "Harmônio", subtitle: "Palheta contínua", family: .keysAndZithers, role: .oud, timbre: .harmonium),

        // Percussão & Ciclos
        .init(id: "v_iqa", name: "Percussão (Iqa')", subtitle: "Darbuka · Riqq · DrumLab", family: .percussion, role: .iqa, timbre: .oud)
    ]

    public static func templates(in family: EnsembleInstrumentFamily) -> [EnsembleVoiceTemplate] {
        catalog.filter { $0.family == family }
    }
}

public enum TakhtTrackRole: String, CaseIterable, Identifiable, Codable, Sendable {
    case oud
    case ney
    case bass
    case bowed
    case iqa

    public var id: String { rawValue }

    public var name: String {
        switch self {
        case .oud: return "Oud (Melodia)"
        case .ney: return "Ney (Contracanto)"
        case .bass: return "BassLab (Graves)"
        case .bowed: return "Arco (Kamancheh)"
        case .iqa: return "Iqa' (Percussão)"
        }
    }

    public var shortName: String {
        switch self {
        case .oud: return "Oud"
        case .ney: return "Ney"
        case .bass: return "BassLab"
        case .bowed: return "Arco"
        case .iqa: return "Iqa'"
        }
    }

    public var defaultTimbre: AcousticTimbre {
        switch self {
        case .oud: return .oud
        case .ney: return .ney
        case .bass: return .fretlessBass
        case .bowed: return .kamancheh
        case .iqa: return .oud
        }
    }

    public var defaultOctaveBaseQ: Int {
        switch self {
        case .oud: return 96   // C3
        case .ney: return 120  // C4
        case .bass: return 56  // E1 / grave
        case .bowed: return 108 // F#3 / G3
        case .iqa: return 96
        }
    }
}

public struct TakhtBarIntiqal: Identifiable, Hashable, Codable, Sendable {
    public let id: Int // bar index 0..<barCount
    public var maqamId: String
    public var rootQ: Int
    public var label: String
    public var section: EnsembleSectionLabel

    public init(
        id: Int,
        maqamId: String,
        rootQ: Int,
        label: String,
        section: EnsembleSectionLabel = .none
    ) {
        self.id = id
        self.maqamId = maqamId
        self.rootQ = rootQ
        self.label = label
        self.section = section
    }

    private enum CodingKeys: String, CodingKey {
        case id, maqamId, rootQ, label, section
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(Int.self, forKey: .id)
        maqamId = try c.decode(String.self, forKey: .maqamId)
        rootQ = try c.decode(Int.self, forKey: .rootQ)
        label = try c.decode(String.self, forKey: .label)
        section = try c.decodeIfPresent(EnsembleSectionLabel.self, forKey: .section) ?? .none
    }
}

public struct TakhtTrack: Identifiable, Hashable, Codable, Sendable {
    public let id: String
    public var role: TakhtTrackRole
    public var timbre: AcousticTimbre
    public var customName: String?
    public var octaveOffset: Int
    public var volume: Double
    public var pan: Double // -1.0 .. +1.0 (2D X axis on amphitheater)
    public var depth: Double // 0.0 (close/dry) .. 1.0 (deep chamber/reverb, 2D Y axis on amphitheater)
    public var humanizeAmount: Double // 0.0 .. 1.0 organic per-track micro-variation
    public var drumKitRaw: String // PercussionKitProfile.rawValue for percussion tracks
    public var muted: Bool
    public var solo: Bool
    /// Legacy monophonic mirror (kept synchronized with stepNotes for full backward compatibility)
    public var stepDegrees: [Int?]
    /// Polyphonic, articulated, velocity-sensitive note list per step
    public var stepNotes: [[EnsembleNoteEvent]]

    public init(
        id: String,
        role: TakhtTrackRole,
        timbre: AcousticTimbre,
        customName: String? = nil,
        octaveOffset: Int = 0,
        volume: Double = 0.82,
        pan: Double = 0.0,
        depth: Double = 0.28,
        humanizeAmount: Double = 0.15,
        drumKitRaw: String = "egyptianDarbuka",
        muted: Bool = false,
        solo: Bool = false,
        stepDegrees: [Int?],
        stepNotes: [[EnsembleNoteEvent]]? = nil
    ) {
        self.id = id
        self.role = role
        self.timbre = timbre
        self.customName = customName
        self.octaveOffset = octaveOffset
        self.volume = volume
        self.pan = max(-1.0, min(1.0, pan))
        self.depth = max(0.0, min(1.0, depth))
        self.humanizeAmount = max(0.0, min(1.0, humanizeAmount))
        self.drumKitRaw = drumKitRaw
        self.muted = muted
        self.solo = solo
        if let providedNotes = stepNotes {
            self.stepNotes = providedNotes
            self.stepDegrees = providedNotes.map { $0.first?.degree }
        } else {
            self.stepDegrees = stepDegrees
            self.stepNotes = stepDegrees.map { deg in
                if let d = deg {
                    return [EnsembleNoteEvent(degree: d)]
                }
                return []
            }
        }
    }

    private enum CodingKeys: String, CodingKey {
        case id, role, timbre, customName, octaveOffset, volume, pan, depth
        case humanizeAmount, drumKitRaw, muted, solo, stepDegrees, stepNotes
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(String.self, forKey: .id)
        role = try c.decode(TakhtTrackRole.self, forKey: .role)
        timbre = try c.decode(AcousticTimbre.self, forKey: .timbre)
        customName = try c.decodeIfPresent(String.self, forKey: .customName)
        octaveOffset = try c.decodeIfPresent(Int.self, forKey: .octaveOffset) ?? 0
        volume = try c.decodeIfPresent(Double.self, forKey: .volume) ?? 0.82
        pan = max(-1.0, min(1.0, try c.decodeIfPresent(Double.self, forKey: .pan) ?? 0.0))
        depth = max(0.0, min(1.0, try c.decodeIfPresent(Double.self, forKey: .depth) ?? 0.28))
        humanizeAmount = max(0.0, min(1.0, try c.decodeIfPresent(Double.self, forKey: .humanizeAmount) ?? 0.15))
        drumKitRaw = try c.decodeIfPresent(String.self, forKey: .drumKitRaw) ?? "egyptianDarbuka"
        muted = try c.decodeIfPresent(Bool.self, forKey: .muted) ?? false
        solo = try c.decodeIfPresent(Bool.self, forKey: .solo) ?? false
        let decodedDegrees = try c.decodeIfPresent([Int?].self, forKey: .stepDegrees) ?? Array(repeating: nil, count: 32)
        if let decodedNotes = try c.decodeIfPresent([[EnsembleNoteEvent]].self, forKey: .stepNotes), !decodedNotes.isEmpty {
            stepNotes = decodedNotes
            stepDegrees = decodedNotes.map { $0.first?.degree }
        } else {
            stepDegrees = decodedDegrees
            stepNotes = decodedDegrees.map { d in d.map { [EnsembleNoteEvent(degree: $0)] } ?? [] }
        }
    }

    public var isPercussion: Bool {
        role == .iqa
    }

    public var family: EnsembleInstrumentFamily {
        EnsembleInstrumentFamily.family(for: role, timbre: timbre)
    }

    public var displayName: String {
        if let custom = customName, !custom.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            return custom
        }
        return isPercussion ? "Percussão (Iqa')" : timbre.shortName
    }

    public var subtitleLabel: String {
        if isPercussion {
            return PercussionKitProfile(rawValue: drumKitRaw)?.shortLabel ?? "Darbuka / Riqq"
        }
        return family.shortTitle
    }

    public var effectiveOctaveBaseQ: Int {
        let base: Int
        if isPercussion {
            base = 96
        } else {
            switch timbre {
            case .fretlessBass, .electricBass, .acousticBass, .uprightArco:
                base = 56
            case .oud, .guitar, .nylonGuitar, .electricGuitar, .baglama, .tar, .setar, .sarod, .tanbur, .qanun, .santur, .concertPiano, .electricPiano, .harpsichord, .pipeOrgan, .clavichord, .harmonium:
                base = 96
            case .kamancheh, .bowed, .modalVoice, .duduk:
                base = 108
            case .ney, .persianNey, .celesta:
                base = 120
            }
        }
        return max(32, min(144, base + octaveOffset * 24))
    }

    public func notes(at stepIndex: Int) -> [EnsembleNoteEvent] {
        guard stepIndex >= 0 && stepIndex < stepNotes.count else { return [] }
        return stepNotes[stepIndex]
    }

    public func primaryDegree(at stepIndex: Int) -> Int? {
        notes(at: stepIndex).first?.degree
    }

    public mutating func syncStepDegreesMirror() {
        stepDegrees = stepNotes.map { $0.first?.degree }
    }

    public mutating func setNotes(_ events: [EnsembleNoteEvent], at stepIndex: Int) {
        guard stepIndex >= 0 else { return }
        if stepIndex >= stepNotes.count {
            resizeSteps(to: stepIndex + 1)
        }
        stepNotes[stepIndex] = events.sorted { $0.degree < $1.degree }
        stepDegrees[stepIndex] = stepNotes[stepIndex].first?.degree
    }

    public mutating func setSingleNote(
        at stepIndex: Int,
        degree: Int?,
        durationSteps: Int = 1,
        velocity: Double = 0.85,
        articulation: EnsembleArticulation = .normal,
        centsOffset: Double = 0.0
    ) {
        guard stepIndex >= 0 else { return }
        if stepIndex >= stepNotes.count {
            resizeSteps(to: stepIndex + 1)
        }
        if let deg = degree {
            let ev = EnsembleNoteEvent(
                degree: deg,
                durationSteps: durationSteps,
                velocity: velocity,
                articulation: articulation,
                centsOffset: centsOffset
            )
            stepNotes[stepIndex] = [ev]
            stepDegrees[stepIndex] = deg
        } else {
            stepNotes[stepIndex] = []
            stepDegrees[stepIndex] = nil
        }
    }

    public mutating func togglePolyNote(
        at stepIndex: Int,
        degree: Int,
        durationSteps: Int = 1,
        velocity: Double = 0.85,
        articulation: EnsembleArticulation = .normal,
        centsOffset: Double = 0.0
    ) {
        guard stepIndex >= 0 else { return }
        if stepIndex >= stepNotes.count {
            resizeSteps(to: stepIndex + 1)
        }
        if let existingIdx = stepNotes[stepIndex].firstIndex(where: { $0.degree == degree }) {
            stepNotes[stepIndex].remove(at: existingIdx)
        } else {
            let ev = EnsembleNoteEvent(
                degree: degree,
                durationSteps: durationSteps,
                velocity: velocity,
                articulation: articulation,
                centsOffset: centsOffset
            )
            stepNotes[stepIndex].append(ev)
            stepNotes[stepIndex].sort { $0.degree < $1.degree }
            if stepNotes[stepIndex].count > 4 {
                stepNotes[stepIndex].removeFirst()
            }
        }
        stepDegrees[stepIndex] = stepNotes[stepIndex].first?.degree
    }

    public mutating func resizeSteps(to newCount: Int) {
        let clamped = max(4, newCount)
        if stepNotes.count < clamped {
            stepNotes.append(contentsOf: Array(repeating: [], count: clamped - stepNotes.count))
        } else if stepNotes.count > clamped {
            stepNotes = Array(stepNotes.prefix(clamped))
        }
        syncStepDegreesMirror()
    }

    public mutating func clearSteps() {
        stepNotes = Array(repeating: [], count: stepNotes.count)
        syncStepDegreesMirror()
    }

    public mutating func transpose(byDegrees delta: Int) {
        guard !isPercussion, delta != 0 else { return }
        for s in stepNotes.indices {
            for n in stepNotes[s].indices {
                stepNotes[s][n].degree = max(0, min(6, stepNotes[s][n].degree + delta))
            }
        }
        syncStepDegreesMirror()
    }

    public static func makeTrack(from template: EnsembleVoiceTemplate, pan: Double, totalSteps: Int = 32) -> TakhtTrack {
        let depthDefault: Double
        switch template.family {
        case .plucked: depthDefault = 0.24
        case .bass: depthDefault = 0.16
        case .windsAndVoice: depthDefault = 0.42
        case .bowed: depthDefault = 0.48
        case .keysAndZithers: depthDefault = 0.30
        case .percussion: depthDefault = 0.22
        }
        return TakhtTrack(
            id: "ens_\(template.id)_\(UUID().uuidString.prefix(6))",
            role: template.role,
            timbre: template.timbre,
            customName: template.name,
            octaveOffset: 0,
            volume: 0.84,
            pan: pan,
            depth: depthDefault,
            humanizeAmount: 0.16,
            drumKitRaw: "egyptianDarbuka",
            muted: false,
            solo: false,
            stepDegrees: Array(repeating: nil, count: max(4, totalSteps))
        )
    }
}

// MARK: - Phrase Vault (Tier 4 #13 — Cofre de Motivos e Frases)

public struct EnsemblePhraseItem: Identifiable, Hashable, Codable, Sendable {
    public let id: UUID
    public var name: String
    public var isPercussion: Bool
    public var stepsCount: Int
    public var notes: [[EnsembleNoteEvent]]
    public var createdAt: Date

    public init(
        id: UUID = UUID(),
        name: String,
        isPercussion: Bool,
        notes: [[EnsembleNoteEvent]],
        createdAt: Date = Date()
    ) {
        self.id = id
        self.name = name
        self.isPercussion = isPercussion
        self.stepsCount = notes.count
        self.notes = notes
        self.createdAt = createdAt
    }

    public static let curatedDefaults: [EnsemblePhraseItem] = [
        EnsemblePhraseItem(
            name: "Subida de Jins (1–2–3–4)",
            isPercussion: false,
            notes: [
                [EnsembleNoteEvent(degree: 0, velocity: 0.90, articulation: .accent)],
                [EnsembleNoteEvent(degree: 1, velocity: 0.78)],
                [EnsembleNoteEvent(degree: 2, velocity: 0.84)],
                [EnsembleNoteEvent(degree: 3, velocity: 0.92, articulation: .trill)]
            ]
        ),
        EnsemblePhraseItem(
            name: "Cadência Modal (4–3–2–1)",
            isPercussion: false,
            notes: [
                [EnsembleNoteEvent(degree: 3, velocity: 0.88)],
                [EnsembleNoteEvent(degree: 2, velocity: 0.82, articulation: .glissando)],
                [EnsembleNoteEvent(degree: 1, velocity: 0.76)],
                [EnsembleNoteEvent(degree: 0, durationSteps: 2, velocity: 0.95, articulation: .accent)]
            ]
        ),
        EnsemblePhraseItem(
            name: "Bordão & Quinta (1–5)",
            isPercussion: false,
            notes: [
                [EnsembleNoteEvent(degree: 0, durationSteps: 2, velocity: 0.88), EnsembleNoteEvent(degree: 4, durationSteps: 2, velocity: 0.70)],
                [],
                [EnsembleNoteEvent(degree: 4, velocity: 0.78)],
                [EnsembleNoteEvent(degree: 0, velocity: 0.84)]
            ]
        ),
        EnsemblePhraseItem(
            name: "Célula Maqsum (D–T–K–T)",
            isPercussion: true,
            notes: [
                [EnsembleNoteEvent(degree: 0, velocity: 0.95, articulation: .accent)],
                [EnsembleNoteEvent(degree: 1, velocity: 0.82)],
                [EnsembleNoteEvent(degree: 2, velocity: 0.65, articulation: .ghost)],
                [EnsembleNoteEvent(degree: 1, velocity: 0.86)]
            ]
        )
    ]
}

// MARK: - Modal Counterpoint & Bassline Assistant (Tier 3 #12)

public enum EnsembleCounterpointStyle: String, CaseIterable, Identifiable, Sendable {
    case modalBassline
    case countermelody
    case droneOstinato
    case cadentialVoice

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .modalBassline: return "Linha de Baixo Modal (Tônica & Dominante)"
        case .countermelody: return "Contracanto em Terças/Sextas Modais"
        case .droneOstinato: return "Ostinato / Pedal de Câmara"
        case .cadentialVoice: return "Voz Cadencial com Resoluções"
        }
    }

    public var shortTitle: String {
        switch self {
        case .modalBassline: return "Baixo Modal"
        case .countermelody: return "Contracanto"
        case .droneOstinato: return "Pedal/Ostinato"
        case .cadentialVoice: return "Cadencial"
        }
    }
}

public enum EnsembleCounterpointAssistant {
    /// Generates modal notes aligned to per-bar maqam, ghammaz, modulation boundaries, and optional reference melody.
    public static func generate(
        style: EnsembleCounterpointStyle,
        bars: [TakhtBarIntiqal],
        stepsPerBar: Int,
        referenceTrack: TakhtTrack?,
        allMaqamat: [MaqamDefinition]
    ) -> [[EnsembleNoteEvent]] {
        let spb = max(1, stepsPerBar)
        let total = bars.count * spb
        var out: [[EnsembleNoteEvent]] = Array(repeating: [], count: total)

        for (barIdx, bar) in bars.enumerated() {
            let maqam = allMaqamat.first(where: { $0.id == bar.maqamId }) ?? allMaqamat[0]
            let steps = maqam.steps24.isEmpty ? [0, 4, 7, 10, 14, 18, 21] : maqam.steps24
            let ghammazDeg = steps.firstIndex(of: maqam.ghammazQ) ?? min(4, max(0, steps.count - 1))
            let isLastBar = (barIdx == bars.count - 1)
            let nextModulates = (barIdx + 1 < bars.count) && (
                bars[barIdx + 1].maqamId != bar.maqamId || bars[barIdx + 1].rootQ != bar.rootQ
            )
            let base = barIdx * spb

            switch style {
            case .modalBassline:
                out[base] = [EnsembleNoteEvent(degree: 0, durationSteps: max(1, spb / 2), velocity: 0.92, articulation: .accent)]
                if spb >= 3 {
                    let mid = base + (spb / 2)
                    let midDeg = isLastBar ? 0 : ghammazDeg
                    out[mid] = [EnsembleNoteEvent(degree: midDeg, durationSteps: 1, velocity: 0.80)]
                }
                if spb >= 4 && !isLastBar {
                    let lead = base + spb - 1
                    let approachDeg = nextModulates ? min(6, max(1, ghammazDeg - 1)) : 1
                    out[lead] = [EnsembleNoteEvent(degree: approachDeg, durationSteps: 1, velocity: 0.72, articulation: .glissando)]
                }

            case .countermelody:
                for local in 0..<spb {
                    let sIdx = base + local
                    if let ref = referenceTrack, let refDeg = ref.primaryDegree(at: sIdx) {
                        // Contrary/oblique modal counterpoint avoiding parallel unisons
                        let counterDeg: Int
                        if local == 0 {
                            counterDeg = (refDeg == 0) ? ghammazDeg : 0
                        } else if local == spb - 1 && isLastBar {
                            counterDeg = 0
                        } else {
                            let shift = (refDeg >= 4) ? -2 : 2
                            counterDeg = max(0, min(6, refDeg + shift))
                        }
                        if local % 2 == 0 || local == spb - 1 {
                            let art: EnsembleArticulation = (local == spb - 1 && nextModulates) ? .trill : .normal
                            out[sIdx] = [EnsembleNoteEvent(degree: counterDeg, durationSteps: 1, velocity: 0.78, articulation: art)]
                        }
                    } else if local == 0 || local == spb / 2 {
                        let deg = (local == 0) ? ghammazDeg : max(0, ghammazDeg - 2)
                        out[sIdx] = [EnsembleNoteEvent(degree: deg, durationSteps: max(1, spb / 2), velocity: 0.76)]
                    }
                }

            case .droneOstinato:
                out[base] = [
                    EnsembleNoteEvent(degree: 0, durationSteps: spb, velocity: 0.82),
                    EnsembleNoteEvent(degree: ghammazDeg, durationSteps: spb, velocity: 0.62)
                ]

            case .cadentialVoice:
                if isLastBar {
                    out[base] = [EnsembleNoteEvent(degree: 2, durationSteps: 1, velocity: 0.82)]
                    if spb >= 2 {
                        out[base + 1] = [EnsembleNoteEvent(degree: 1, durationSteps: 1, velocity: 0.78, articulation: .glissando)]
                    }
                    if spb >= 3 {
                        out[base + spb - 1] = [EnsembleNoteEvent(degree: 0, durationSteps: 2, velocity: 0.94, articulation: .accent)]
                    }
                } else {
                    out[base] = [EnsembleNoteEvent(degree: (barIdx % 2 == 0) ? 0 : ghammazDeg, durationSteps: max(1, spb / 2), velocity: 0.84)]
                    if spb >= 4 {
                        out[base + spb - 2] = [EnsembleNoteEvent(degree: nextModulates ? ghammazDeg : 2, durationSteps: 1, velocity: 0.74, articulation: .trill)]
                    }
                }
            }
        }
        return out
    }
}

// MARK: - Persistent .sayr Project Document (Tier 1 #1)

public struct EnsembleProjectDocument: Codable, Sendable {
    public var schemaVersion: String = "sayr-ensemble/1.0"
    public var title: String
    public var selectedPresetId: String
    public var bpm: Int
    public var timeSignature: EnsembleTimeSignature
    public var subdivision: EnsembleSubdivision
    public var barCount: Int
    public var loopEnabled: Bool
    public var loopStartBar: Int
    public var loopEndBar: Int
    public var globalHumanize: Double
    public var bars: [TakhtBarIntiqal]
    public var tracks: [TakhtTrack]
    public var phraseVault: [EnsemblePhraseItem]

    public init(
        title: String,
        selectedPresetId: String,
        bpm: Int,
        timeSignature: EnsembleTimeSignature = .fourFour,
        subdivision: EnsembleSubdivision = .quarter,
        barCount: Int = 8,
        loopEnabled: Bool = false,
        loopStartBar: Int = 0,
        loopEndBar: Int = 7,
        globalHumanize: Double = 0.15,
        bars: [TakhtBarIntiqal],
        tracks: [TakhtTrack],
        phraseVault: [EnsemblePhraseItem] = EnsemblePhraseItem.curatedDefaults
    ) {
        self.title = title
        self.selectedPresetId = selectedPresetId
        self.bpm = bpm
        self.timeSignature = timeSignature
        self.subdivision = subdivision
        self.barCount = barCount
        self.loopEnabled = loopEnabled
        self.loopStartBar = loopStartBar
        self.loopEndBar = loopEndBar
        self.globalHumanize = globalHumanize
        self.bars = bars
        self.tracks = tracks
        self.phraseVault = phraseVault
    }
}

// MARK: - Curated Reference Presets (Optional — Never Mandatory)

public struct TakhtArrangementPreset: Identifiable, Sendable {
    public let id: String
    public let title: String
    public let subtitle: String
    public let bpm: Int
    public let iqaId: String
    public let timeSignature: EnsembleTimeSignature
    public let bars: [TakhtBarIntiqal]
    public let tracks: [TakhtTrack]

    public init(
        id: String,
        title: String,
        subtitle: String,
        bpm: Int,
        iqaId: String,
        timeSignature: EnsembleTimeSignature = .fourFour,
        bars: [TakhtBarIntiqal],
        tracks: [TakhtTrack]
    ) {
        self.id = id
        self.title = title
        self.subtitle = subtitle
        self.bpm = bpm
        self.iqaId = iqaId
        self.timeSignature = timeSignature
        self.bars = bars
        self.tracks = tracks
    }

    public static func openChamberPreset(
        maqamId: String = "bayati",
        maqamName: String = "Bayati",
        rootQ: Int = 4,
        rootLabel: String = "D",
        bpm: Int = 96,
        barCount: Int = 8
    ) -> TakhtArrangementPreset {
        let label = "\(maqamName) \(rootLabel)"
        return TakhtArrangementPreset(
            id: "open_chamber",
            title: "Câmara Livre",
            subtitle: "Palco aberto — escolha os instrumentos e componha livremente",
            bpm: bpm,
            iqaId: "maqsum",
            timeSignature: .fourFour,
            bars: (0..<max(4, min(16, barCount))).map {
                TakhtBarIntiqal(id: $0, maqamId: maqamId, rootQ: rootQ, label: label, section: $0 == 0 ? .a : .none)
            },
            tracks: []
        )
    }

    public static let builtInPresets: [TakhtArrangementPreset] = [
        TakhtArrangementPreset(
            id: "samai_bayati_d",
            title: "Sama'i Bayati em D",
            subtitle: "Conjunto modal · Modulação para Hijaz no comp. 5 e retorno a Bayati",
            bpm: 94,
            iqaId: "samai",
            bars: [
                .init(id: 0, maqamId: "bayati", rootQ: 4, label: "Bayati D", section: .a),
                .init(id: 1, maqamId: "bayati", rootQ: 4, label: "Bayati D"),
                .init(id: 2, maqamId: "bayati", rootQ: 4, label: "Dominante G"),
                .init(id: 3, maqamId: "bayati", rootQ: 4, label: "Bayati D"),
                .init(id: 4, maqamId: "hijaz", rootQ: 4, label: "Mod. Hijaz", section: .ponte),
                .init(id: 5, maqamId: "hijaz", rootQ: 4, label: "Mod. Hijaz"),
                .init(id: 6, maqamId: "bayati", rootQ: 4, label: "Retorno", section: .b),
                .init(id: 7, maqamId: "bayati", rootQ: 4, label: "Cadência D", section: .cadencia)
            ],
            tracks: [
                TakhtTrack(id: "t_oud", role: .oud, timbre: .oud, customName: "Oud", volume: 0.88, pan: -0.35, depth: 0.22, stepDegrees: [
                    0, 1, 2, 3,  4, 3, 2, 1,  3, 4, 5, 4,  3, 2, 1, 0,
                    0, 2, 3, 4,  3, 2, 1, 0,  4, 3, 2, 1,  2, 1, 0, nil
                ]),
                TakhtTrack(id: "t_ney", role: .ney, timbre: .ney, customName: "Ney", volume: 0.72, pan: 0.42, depth: 0.44, stepDegrees: [
                    nil, nil, 3, nil,  4, nil, nil, 2,  nil, 5, nil, 4,  nil, nil, 0, nil,
                    nil, 3, nil, 4,  nil, 2, nil, nil,  nil, 4, nil, 2,  nil, nil, 0, nil
                ]),
                TakhtTrack(id: "t_bass", role: .bass, timbre: .fretlessBass, customName: "Baixo Fretless", volume: 0.80, pan: 0.0, depth: 0.16, stepDegrees: [
                    0, nil, 3, nil,  0, nil, 4, nil,  3, nil, 0, nil,  4, nil, 0, nil,
                    0, nil, 3, nil,  4, nil, 0, nil,  3, nil, 1, nil,  0, nil, 0, nil
                ]),
                TakhtTrack(id: "t_bowed", role: .bowed, timbre: .kamancheh, customName: "Kamancheh", volume: 0.66, pan: -0.68, depth: 0.50, stepDegrees: [
                    0, nil, nil, nil,  3, nil, nil, nil,  4, nil, nil, nil,  0, nil, nil, nil,
                    2, nil, nil, nil,  3, nil, nil, nil,  1, nil, nil, nil,  0, nil, nil, nil
                ]),
                TakhtTrack(id: "t_iqa", role: .iqa, timbre: .oud, customName: "Percussão (Iqa')", volume: 0.78, pan: 0.68, depth: 0.24, stepDegrees: [
                    0, 1, 2, 1,  0, 1, 2, 1,  0, 1, 2, 1,  0, 1, 2, 1,
                    0, 1, 2, 1,  0, 1, 2, 1,  0, 1, 2, 1,  0, 1, 2, 0
                ])
            ]
        ),
        TakhtArrangementPreset(
            id: "oud_bass_jazz_maqam",
            title: "Oud & BassLab Jazz-Modal",
            subtitle: "Nahawand em C ↔ Kurd em C com Walking Bass & Darbuka Swing",
            bpm: 112,
            iqaId: "maqsum",
            bars: [
                .init(id: 0, maqamId: "nahawand", rootQ: 0, label: "Nahawand C", section: .a),
                .init(id: 1, maqamId: "nahawand", rootQ: 0, label: "Nahawand C"),
                .init(id: 2, maqamId: "hijaz", rootQ: 14, label: "Hijaz G"),
                .init(id: 3, maqamId: "nahawand", rootQ: 0, label: "Nahawand C"),
                .init(id: 4, maqamId: "kurd", rootQ: 0, label: "Kurd C", section: .b),
                .init(id: 5, maqamId: "kurd", rootQ: 0, label: "Kurd C"),
                .init(id: 6, maqamId: "hijaz", rootQ: 14, label: "V7 Hijaz G", section: .ponte),
                .init(id: 7, maqamId: "nahawand", rootQ: 0, label: "Resolução C", section: .cadencia)
            ],
            tracks: [
                TakhtTrack(id: "t_oud", role: .oud, timbre: .oud, customName: "Oud", volume: 0.90, pan: -0.40, depth: 0.22, stepDegrees: [
                    0, 2, 4, 6,  4, 2, 1, 0,  0, 2, 3, 4,  2, 1, 0, nil,
                    0, 1, 2, 4,  5, 4, 2, 1,  0, 3, 2, 1,  0, 2, 4, 0
                ]),
                TakhtTrack(id: "t_bass", role: .bass, timbre: .electricBass, customName: "Baixo Elétrico", volume: 0.88, pan: 0.0, depth: 0.14, stepDegrees: [
                    0, 2, 4, 5,  4, 3, 2, 1,  0, 2, 3, 4,  4, 2, 1, 0,
                    0, 1, 2, 3,  4, 3, 2, 1,  0, 2, 3, 4,  0, nil, 0, nil
                ]),
                TakhtTrack(id: "t_iqa", role: .iqa, timbre: .oud, customName: "Percussão (Iqa')", volume: 0.76, pan: 0.48, depth: 0.22, stepDegrees: [
                    0, 1, 1, 0,  1, 2, 1, 0,  0, 1, 1, 0,  1, 2, 1, 0,
                    0, 1, 1, 0,  1, 2, 1, 0,  0, 1, 1, 0,  1, 2, 0, 0
                ])
            ]
        ),
        TakhtArrangementPreset(
            id: "rast_mediterranean_chamber",
            title: "Rast Mediterrâneo · Câmara",
            subtitle: "Rast em C → Suznak (Hijaz em G) com contraponto de Arco e Contrabaixo",
            bpm: 98,
            iqaId: "wahda",
            bars: [
                .init(id: 0, maqamId: "rast", rootQ: 0, label: "Rast C", section: .a),
                .init(id: 1, maqamId: "rast", rootQ: 0, label: "Rast C"),
                .init(id: 2, maqamId: "rast", rootQ: 0, label: "Rast C"),
                .init(id: 3, maqamId: "rast", rootQ: 0, label: "Dominante G"),
                .init(id: 4, maqamId: "hijaz", rootQ: 14, label: "Suznak G", section: .ponte),
                .init(id: 5, maqamId: "hijaz", rootQ: 14, label: "Suznak G"),
                .init(id: 6, maqamId: "rast", rootQ: 0, label: "Retorno C", section: .b),
                .init(id: 7, maqamId: "rast", rootQ: 0, label: "Cadência C", section: .cadencia)
            ],
            tracks: [
                TakhtTrack(id: "t_oud", role: .oud, timbre: .oud, customName: "Oud", volume: 0.88, pan: -0.45, depth: 0.24, stepDegrees: [
                    0, 1, 2, 3,  4, 5, 4, 3,  2, 3, 4, 2,  4, nil, 3, 2,
                    0, 1, 2, 3,  2, 1, 0, nil, 4, 3, 2, 1,  2, 1, 0, nil
                ]),
                TakhtTrack(id: "t_bass", role: .bass, timbre: .acousticBass, customName: "Contrabaixo Pizz.", volume: 0.84, pan: 0.0, depth: 0.18, stepDegrees: [
                    0, nil, nil, 4,  0, nil, 2, nil,  4, nil, 2, nil,  4, nil, 0, nil,
                    0, nil, 3, nil,  2, nil, 0, nil,  4, nil, 1, nil,  0, nil, 0, nil
                ]),
                TakhtTrack(id: "t_bowed", role: .bowed, timbre: .kamancheh, customName: "Kamancheh", volume: 0.70, pan: -0.70, depth: 0.52, stepDegrees: [
                    0, nil, nil, nil,  4, nil, nil, nil,  2, nil, nil, nil,  4, nil, nil, nil,
                    0, nil, nil, nil,  3, nil, nil, nil,  2, nil, nil, nil,  0, nil, nil, nil
                ]),
                TakhtTrack(id: "t_ney", role: .ney, timbre: .ney, customName: "Ney", volume: 0.74, pan: 0.55, depth: 0.44, stepDegrees: [
                    nil, nil, 4, nil,  5, nil, 4, nil,  nil, 2, nil, 4,  nil, nil, 4, nil,
                    nil, 2, nil, 3,  nil, 1, nil, nil,  nil, 4, nil, 2,  nil, nil, 0, nil
                ])
            ]
        )
    ]
}
