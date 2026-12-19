import Foundation

// MARK: - Sayr Takht: Microtonal Chamber Arranger (4-6 Tracks, 24-TET/53-TET, Per-Bar Intiqal)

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
    public let role: TakhtTrackRole
    public var timbre: AcousticTimbre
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
        volume: Double = 0.82,
        pan: Double = 0.0,
        muted: Bool = false,
        solo: Bool = false,
        stepDegrees: [Int?]
    ) {
        self.id = id
        self.role = role
        self.timbre = timbre
        self.volume = volume
        self.pan = pan
        self.muted = muted
        self.solo = solo
        self.stepDegrees = stepDegrees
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
                TakhtTrack(id: "t_oud", role: .oud, timbre: .oud, volume: 0.88, pan: -0.18, stepDegrees: [
                    0, 1, 2, 3,  4, 3, 2, 1,  3, 4, 5, 4,  3, 2, 1, 0,
                    0, 2, 3, 4,  3, 2, 1, 0,  4, 3, 2, 1,  2, 1, 0, nil
                ]),
                TakhtTrack(id: "t_ney", role: .ney, timbre: .ney, volume: 0.72, pan: 0.22, stepDegrees: [
                    nil, nil, 3, nil,  4, nil, nil, 2,  nil, 5, nil, 4,  nil, nil, 0, nil,
                    nil, 3, nil, 4,  nil, 2, nil, nil,  nil, 4, nil, 2,  nil, nil, 0, nil
                ]),
                TakhtTrack(id: "t_bass", role: .bass, timbre: .fretlessBass, volume: 0.80, pan: 0.0, stepDegrees: [
                    0, nil, 3, nil,  0, nil, 4, nil,  3, nil, 0, nil,  4, nil, 0, nil,
                    0, nil, 3, nil,  4, nil, 0, nil,  3, nil, 1, nil,  0, nil, 0, nil
                ]),
                TakhtTrack(id: "t_bowed", role: .bowed, timbre: .kamancheh, volume: 0.66, pan: -0.30, stepDegrees: [
                    0, nil, nil, nil,  3, nil, nil, nil,  4, nil, nil, nil,  0, nil, nil, nil,
                    2, nil, nil, nil,  3, nil, nil, nil,  1, nil, nil, nil,  0, nil, nil, nil
                ]),
                TakhtTrack(id: "t_iqa", role: .iqa, timbre: .oud, volume: 0.78, pan: 0.12, stepDegrees: [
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
                TakhtTrack(id: "t_oud", role: .oud, timbre: .oud, volume: 0.90, pan: -0.22, stepDegrees: [
                    0, 2, 4, 6,  4, 2, 1, 0,  0, 2, 3, 4,  2, 1, 0, nil,
                    0, 1, 2, 4,  5, 4, 2, 1,  0, 3, 2, 1,  0, 2, 4, 0
                ]),
                TakhtTrack(id: "t_ney", role: .ney, timbre: .ney, volume: 0.65, pan: 0.28, stepDegrees: [
                    nil, nil, 4, nil,  nil, 2, nil, nil,  nil, nil, 3, nil,  nil, nil, 0, nil,
                    nil, 4, nil, nil,  5, nil, 2, nil,  nil, 3, nil, 1,  nil, nil, 0, nil
                ]),
                TakhtTrack(id: "t_bass", role: .bass, timbre: .electricBass, volume: 0.88, pan: 0.0, stepDegrees: [
                    0, 2, 4, 5,  4, 3, 2, 1,  0, 2, 3, 4,  4, 2, 1, 0,
                    0, 1, 2, 3,  4, 3, 2, 1,  0, 2, 3, 4,  0, nil, 0, nil
                ]),
                TakhtTrack(id: "t_bowed", role: .bowed, timbre: .uprightArco, volume: 0.58, pan: -0.15, stepDegrees: [
                    0, nil, nil, nil,  nil, nil, 4, nil,  0, nil, nil, nil,  0, nil, nil, nil,
                    0, nil, nil, nil,  4, nil, nil, nil,  3, nil, nil, nil,  0, nil, nil, nil
                ]),
                TakhtTrack(id: "t_iqa", role: .iqa, timbre: .oud, volume: 0.76, pan: 0.16, stepDegrees: [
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
                TakhtTrack(id: "t_oud", role: .oud, timbre: .oud, volume: 0.88, pan: -0.20, stepDegrees: [
                    0, 1, 2, 3,  4, 5, 4, 3,  2, 3, 4, 2,  4, nil, 3, 2,
                    0, 1, 2, 3,  2, 1, 0, nil, 4, 3, 2, 1,  2, 1, 0, nil
                ]),
                TakhtTrack(id: "t_ney", role: .ney, timbre: .ney, volume: 0.74, pan: 0.24, stepDegrees: [
                    nil, nil, 4, nil,  5, nil, 4, nil,  nil, 2, nil, 4,  nil, nil, 4, nil,
                    nil, 2, nil, 3,  nil, 1, nil, nil,  nil, 4, nil, 2,  nil, nil, 0, nil
                ]),
                TakhtTrack(id: "t_bass", role: .bass, timbre: .acousticBass, volume: 0.84, pan: 0.0, stepDegrees: [
                    0, nil, nil, 4,  0, nil, 2, nil,  4, nil, 2, nil,  4, nil, 0, nil,
                    0, nil, 3, nil,  2, nil, 0, nil,  4, nil, 1, nil,  0, nil, 0, nil
                ]),
                TakhtTrack(id: "t_bowed", role: .bowed, timbre: .kamancheh, volume: 0.70, pan: -0.26, stepDegrees: [
                    0, nil, nil, nil,  4, nil, nil, nil,  2, nil, nil, nil,  4, nil, nil, nil,
                    0, nil, nil, nil,  3, nil, nil, nil,  2, nil, nil, nil,  0, nil, nil, nil
                ]),
                TakhtTrack(id: "t_iqa", role: .iqa, timbre: .oud, volume: 0.72, pan: 0.15, stepDegrees: [
                    0, nil, 2, 1,  0, nil, 1, 2,  0, nil, 2, 1,  0, 1, 2, 1,
                    0, nil, 2, 1,  0, nil, 1, 2,  0, nil, 2, 1,  0, 1, 0, nil
                ])
            ]
        )
    ]
}
