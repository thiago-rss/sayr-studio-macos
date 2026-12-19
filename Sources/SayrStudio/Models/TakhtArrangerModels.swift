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

    public static func family(for role: TakhtTrackRole, timbre: AcousticTimbre) -> EnsembleInstrumentFamily {
        if role == .iqa { return .percussion }
        switch timbre {
        case .oud, .guitar, .baglama, .tar, .setar, .sarod, .tanbur:
            return .plucked
        case .fretlessBass, .electricBass, .acousticBass, .uprightArco:
            return .bass
        case .ney, .persianNey, .duduk, .modalVoice:
            return .windsAndVoice
        case .kamancheh, .bowed:
            return .bowed
        case .qanun, .santur, .concertPiano, .harpsichord, .pipeOrgan, .clavichord, .celesta, .harmonium:
            return .keysAndZithers
        }
    }
}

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
        .init(id: "v_guitar", name: "Violão / Guitarra", subtitle: "FretLab · Trastejado", family: .plucked, role: .oud, timbre: .guitar),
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
        .init(id: "v_harpsichord", name: "Cravo Barroco", subtitle: "8' + 4' articulado", family: .keysAndZithers, role: .oud, timbre: .harpsichord),
        .init(id: "v_organ", name: "Órgão de Tubos", subtitle: "Sustentação coral", family: .keysAndZithers, role: .oud, timbre: .pipeOrgan),
        .init(id: "v_clavichord", name: "Clavicórdio", subtitle: "Tangente íntima", family: .keysAndZithers, role: .oud, timbre: .clavichord),
        .init(id: "v_celesta", name: "Celesta", subtitle: "Cristalino agudo", family: .keysAndZithers, role: .ney, timbre: .celesta),
        .init(id: "v_harmonium", name: "Harmônio", subtitle: "Palheta contínua", family: .keysAndZithers, role: .oud, timbre: .harmonium),

        // Percussão & Ciclos
        .init(id: "v_iqa", name: "Percussão (Iqa')", subtitle: "Darbuka · Riqq · Dum/Tak/Ka", family: .percussion, role: .iqa, timbre: .oud)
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
    public let id: Int // bar index 0..<8
    public var maqamId: String
    public var rootQ: Int
    public var label: String

    public init(id: Int, maqamId: String, rootQ: Int, label: String) {
        self.id = id
        self.maqamId = maqamId
        self.rootQ = rootQ
        self.label = label
    }
}

public struct TakhtTrack: Identifiable, Hashable, Codable, Sendable {
    public let id: String
    public var role: TakhtTrackRole
    public var timbre: AcousticTimbre
    public var customName: String?
    public var octaveOffset: Int
    public var volume: Double
    public var pan: Double // -1.0 .. +1.0
    public var muted: Bool
    public var solo: Bool
    /// 8 compassos x 4 passos = 32 células (nil = pausa, Int = índice de grau na escala do compasso)
    public var stepDegrees: [Int?]

    public init(
        id: String,
        role: TakhtTrackRole,
        timbre: AcousticTimbre,
        customName: String? = nil,
        octaveOffset: Int = 0,
        volume: Double = 0.82,
        pan: Double = 0.0,
        muted: Bool = false,
        solo: Bool = false,
        stepDegrees: [Int?]
    ) {
        self.id = id
        self.role = role
        self.timbre = timbre
        self.customName = customName
        self.octaveOffset = octaveOffset
        self.volume = volume
        self.pan = pan
        self.muted = muted
        self.solo = solo
        self.stepDegrees = stepDegrees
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
        isPercussion ? "Darbuka / Riqq" : family.shortTitle
    }

    public var effectiveOctaveBaseQ: Int {
        let base: Int
        if isPercussion {
            base = 96
        } else {
            switch timbre {
            case .fretlessBass, .electricBass, .acousticBass, .uprightArco:
                base = 56
            case .oud, .guitar, .baglama, .tar, .setar, .sarod, .tanbur, .qanun, .santur, .concertPiano, .harpsichord, .pipeOrgan, .clavichord, .harmonium:
                base = 96
            case .kamancheh, .bowed, .modalVoice, .duduk:
                base = 108
            case .ney, .persianNey, .celesta:
                base = 120
            }
        }
        return max(32, min(144, base + octaveOffset * 24))
    }

    public static func makeTrack(from template: EnsembleVoiceTemplate, pan: Double) -> TakhtTrack {
        TakhtTrack(
            id: "ens_\(template.id)_\(UUID().uuidString.prefix(6))",
            role: template.role,
            timbre: template.timbre,
            customName: template.name,
            octaveOffset: 0,
            volume: 0.84,
            pan: pan,
            muted: false,
            solo: false,
            stepDegrees: Array(repeating: nil, count: 32)
        )
    }
}

public struct TakhtArrangementPreset: Identifiable, Sendable {
    public let id: String
    public let title: String
    public let subtitle: String
    public let bpm: Int
    public let iqaId: String
    public let bars: [TakhtBarIntiqal]
    public let tracks: [TakhtTrack]

    public static func openChamberPreset(maqamId: String = "bayati", maqamName: String = "Bayati", rootQ: Int = 4, rootLabel: String = "D", bpm: Int = 96) -> TakhtArrangementPreset {
        let label = "\(maqamName) \(rootLabel)"
        return TakhtArrangementPreset(
            id: "open_chamber",
            title: "Câmara Livre",
            subtitle: "Palco aberto — escolha os instrumentos e componha livremente",
            bpm: bpm,
            iqaId: "maqsum",
            bars: (0..<8).map { TakhtBarIntiqal(id: $0, maqamId: maqamId, rootQ: rootQ, label: label) },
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
                .init(id: 0, maqamId: "bayati", rootQ: 4, label: "Bayati D"),
                .init(id: 1, maqamId: "bayati", rootQ: 4, label: "Bayati D"),
                .init(id: 2, maqamId: "bayati", rootQ: 4, label: "Dominante G"),
                .init(id: 3, maqamId: "bayati", rootQ: 4, label: "Bayati D"),
                .init(id: 4, maqamId: "hijaz", rootQ: 4, label: "Mod. Hijaz"),
                .init(id: 5, maqamId: "hijaz", rootQ: 4, label: "Mod. Hijaz"),
                .init(id: 6, maqamId: "bayati", rootQ: 4, label: "Retorno"),
                .init(id: 7, maqamId: "bayati", rootQ: 4, label: "Cadência D")
            ],
            tracks: [
                TakhtTrack(id: "t_oud", role: .oud, timbre: .oud, customName: "Oud", volume: 0.88, pan: -0.35, stepDegrees: [
                    0, 1, 2, 3,  4, 3, 2, 1,  3, 4, 5, 4,  3, 2, 1, 0,
                    0, 2, 3, 4,  3, 2, 1, 0,  4, 3, 2, 1,  2, 1, 0, nil
                ]),
                TakhtTrack(id: "t_ney", role: .ney, timbre: .ney, customName: "Ney", volume: 0.72, pan: 0.42, stepDegrees: [
                    nil, nil, 3, nil,  4, nil, nil, 2,  nil, 5, nil, 4,  nil, nil, 0, nil,
                    nil, 3, nil, 4,  nil, 2, nil, nil,  nil, 4, nil, 2,  nil, nil, 0, nil
                ]),
                TakhtTrack(id: "t_bass", role: .bass, timbre: .fretlessBass, customName: "Baixo Fretless", volume: 0.80, pan: 0.0, stepDegrees: [
                    0, nil, 3, nil,  0, nil, 4, nil,  3, nil, 0, nil,  4, nil, 0, nil,
                    0, nil, 3, nil,  4, nil, 0, nil,  3, nil, 1, nil,  0, nil, 0, nil
                ]),
                TakhtTrack(id: "t_bowed", role: .bowed, timbre: .kamancheh, customName: "Kamancheh", volume: 0.66, pan: -0.68, stepDegrees: [
                    0, nil, nil, nil,  3, nil, nil, nil,  4, nil, nil, nil,  0, nil, nil, nil,
                    2, nil, nil, nil,  3, nil, nil, nil,  1, nil, nil, nil,  0, nil, nil, nil
                ]),
                TakhtTrack(id: "t_iqa", role: .iqa, timbre: .oud, customName: "Percussão (Iqa')", volume: 0.78, pan: 0.68, stepDegrees: [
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
                .init(id: 0, maqamId: "nahawand", rootQ: 0, label: "Nahawand C"),
                .init(id: 1, maqamId: "nahawand", rootQ: 0, label: "Nahawand C"),
                .init(id: 2, maqamId: "hijaz", rootQ: 14, label: "Hijaz G"),
                .init(id: 3, maqamId: "nahawand", rootQ: 0, label: "Nahawand C"),
                .init(id: 4, maqamId: "kurd", rootQ: 0, label: "Kurd C"),
                .init(id: 5, maqamId: "kurd", rootQ: 0, label: "Kurd C"),
                .init(id: 6, maqamId: "hijaz", rootQ: 14, label: "V7 Hijaz G"),
                .init(id: 7, maqamId: "nahawand", rootQ: 0, label: "Resolução C")
            ],
            tracks: [
                TakhtTrack(id: "t_oud", role: .oud, timbre: .oud, customName: "Oud", volume: 0.90, pan: -0.40, stepDegrees: [
                    0, 2, 4, 6,  4, 2, 1, 0,  0, 2, 3, 4,  2, 1, 0, nil,
                    0, 1, 2, 4,  5, 4, 2, 1,  0, 3, 2, 1,  0, 2, 4, 0
                ]),
                TakhtTrack(id: "t_bass", role: .bass, timbre: .electricBass, customName: "Baixo Elétrico", volume: 0.88, pan: 0.0, stepDegrees: [
                    0, 2, 4, 5,  4, 3, 2, 1,  0, 2, 3, 4,  4, 2, 1, 0,
                    0, 1, 2, 3,  4, 3, 2, 1,  0, 2, 3, 4,  0, nil, 0, nil
                ]),
                TakhtTrack(id: "t_iqa", role: .iqa, timbre: .oud, customName: "Percussão (Iqa')", volume: 0.76, pan: 0.48, stepDegrees: [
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
                .init(id: 0, maqamId: "rast", rootQ: 0, label: "Rast C"),
                .init(id: 1, maqamId: "rast", rootQ: 0, label: "Rast C"),
                .init(id: 2, maqamId: "rast", rootQ: 0, label: "Rast C"),
                .init(id: 3, maqamId: "rast", rootQ: 0, label: "Dominante G"),
                .init(id: 4, maqamId: "hijaz", rootQ: 14, label: "Suznak G"),
                .init(id: 5, maqamId: "hijaz", rootQ: 14, label: "Suznak G"),
                .init(id: 6, maqamId: "rast", rootQ: 0, label: "Retorno C"),
                .init(id: 7, maqamId: "rast", rootQ: 0, label: "Cadência C")
            ],
            tracks: [
                TakhtTrack(id: "t_oud", role: .oud, timbre: .oud, customName: "Oud", volume: 0.88, pan: -0.45, stepDegrees: [
                    0, 1, 2, 3,  4, 5, 4, 3,  2, 3, 4, 2,  4, nil, 3, 2,
                    0, 1, 2, 3,  2, 1, 0, nil, 4, 3, 2, 1,  2, 1, 0, nil
                ]),
                TakhtTrack(id: "t_bass", role: .bass, timbre: .acousticBass, customName: "Contrabaixo Pizz.", volume: 0.84, pan: 0.0, stepDegrees: [
                    0, nil, nil, 4,  0, nil, 2, nil,  4, nil, 2, nil,  4, nil, 0, nil,
                    0, nil, 3, nil,  2, nil, 0, nil,  4, nil, 1, nil,  0, nil, 0, nil
                ]),
                TakhtTrack(id: "t_bowed", role: .bowed, timbre: .kamancheh, customName: "Kamancheh", volume: 0.70, pan: -0.70, stepDegrees: [
                    0, nil, nil, nil,  4, nil, nil, nil,  2, nil, nil, nil,  4, nil, nil, nil,
                    0, nil, nil, nil,  3, nil, nil, nil,  2, nil, nil, nil,  0, nil, nil, nil
                ]),
                TakhtTrack(id: "t_ney", role: .ney, timbre: .ney, customName: "Ney", volume: 0.74, pan: 0.55, stepDegrees: [
                    nil, nil, 4, nil,  5, nil, 4, nil,  nil, 2, nil, 4,  nil, nil, 4, nil,
                    nil, 2, nil, 3,  nil, 1, nil, nil,  nil, 4, nil, 2,  nil, nil, 0, nil
                ])
            ]
        )
    ]
}
