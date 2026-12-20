import Foundation

// MARK: - Sayr BassLab Models (Electric 4/5/6c, Fretless 24-TET, Acoustic Upright 3/4 & 4/4)

public enum BassInstrumentKind: String, CaseIterable, Identifiable, Codable, Sendable {
    case electric4
    case electric5
    case electric6
    case fretless24
    case upright34
    case upright44

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .electric4: return "Elétrico 4c"
        case .electric5: return "Elétrico 5c (B0)"
        case .electric6: return "Elétrico 6c"
        case .fretless24: return "Fretless 24-TET"
        case .upright34: return "Contrabaixo 3/4"
        case .upright44: return "Contrabaixo 4/4"
        }
    }

    public var shortTitle: String {
        switch self {
        case .electric4: return "4c"
        case .electric5: return "5c"
        case .electric6: return "6c"
        case .fretless24: return "Fretless"
        case .upright34: return "3/4"
        case .upright44: return "4/4"
        }
    }

    public var subtitle: String {
        switch self {
        case .electric4: return "E1 · A1 · D2 · G2 · 21 trastes"
        case .electric5: return "B0 · E1 · A1 · D2 · G2 · 30.87 Hz"
        case .electric6: return "B0 · E1 · A1 · D2 · G2 · C3"
        case .fretless24: return "Escala contínua 24-TET / 53-TET · Mwah"
        case .upright34: return "Acústico 3/4 · Pizzicato & Arco · Simandl 1–2–4"
        case .upright44: return "Acústico 4/4 Orquestral · Câmara Profunda · Extensão C1 / B0"
        }
    }

    public var isFretless: Bool {
        self == .fretless24 || self == .upright34 || self == .upright44
    }

    public var isAcousticUpright: Bool {
        self == .upright34 || self == .upright44
    }

    public var isFullConcert44: Bool {
        self == .upright44
    }

    public var defaultTimbre: AcousticTimbre {
        switch self {
        case .electric4, .electric5, .electric6: return .electricBass
        case .fretless24: return .fretlessBass
        case .upright34, .upright44: return .acousticBass
        }
    }

    public var maxQuarterTones: Int {
        switch self {
        case .upright34: return 36 // 18 semitones (incl. Thumb Position at 12th)
        case .upright44: return 40 // 20 semitones (extended concert orchestral fingerboard)
        case .fretless24: return 42 // 21 semitones
        case .electric4, .electric5, .electric6: return 42 // 21 frets
        }
    }

    public var defaultTuningId: String {
        switch self {
        case .electric4, .fretless24: return "bass_4_std"
        case .electric5: return "bass_5_std"
        case .electric6: return "bass_6_std"
        case .upright34: return "upright_orch"
        case .upright44: return "upright44_orch"
        }
    }

    /// Cordas padrão ordenadas da mais aguda (topo visual) para a mais grave (base visual)
    public var stringsTopToBottom: [BassStringSpec] {
        BassTuningPreset.find(defaultTuningId).stringsTopToBottom
    }
}

public struct BassStringSpec: Identifiable, Hashable, Sendable {
    public var id: Int { index }
    public let index: Int
    public let label: String
    public let openQ: Int
    public let gauge: Double
}

public struct BassTuningPreset: Identifiable, Hashable, Sendable {
    public let id: String
    public let name: String
    public let shortName: String
    public let stringCount: Int
    public let signature: String
    public let stringsTopToBottom: [BassStringSpec]

    public static let all: [BassTuningPreset] = [
        BassTuningPreset(
            id: "bass_4_std",
            name: "Padrão 4c (E1–A1–D2–G2)",
            shortName: "E1 Padrão",
            stringCount: 4,
            signature: "E1 · A1 · D2 · G2",
            stringsTopToBottom: [
                BassStringSpec(index: 0, label: "G2", openQ: 86, gauge: 1.7),
                BassStringSpec(index: 1, label: "D2", openQ: 76, gauge: 2.3),
                BassStringSpec(index: 2, label: "A1", openQ: 66, gauge: 3.0),
                BassStringSpec(index: 3, label: "E1", openQ: 56, gauge: 3.8)
            ]
        ),
        BassTuningPreset(
            id: "bass_4_dropd",
            name: "Drop D 4c (D1–A1–D2–G2)",
            shortName: "Drop D1",
            stringCount: 4,
            signature: "D1 · A1 · D2 · G2",
            stringsTopToBottom: [
                BassStringSpec(index: 0, label: "G2", openQ: 86, gauge: 1.7),
                BassStringSpec(index: 1, label: "D2", openQ: 76, gauge: 2.3),
                BassStringSpec(index: 2, label: "A1", openQ: 66, gauge: 3.0),
                BassStringSpec(index: 3, label: "D1", openQ: 52, gauge: 3.9)
            ]
        ),
        BassTuningPreset(
            id: "bass_4_dstd",
            name: "D Standard 4c (D1–G1–C2–F2)",
            shortName: "D1 Std",
            stringCount: 4,
            signature: "D1 · G1 · C2 · F2",
            stringsTopToBottom: [
                BassStringSpec(index: 0, label: "F2", openQ: 82, gauge: 1.7),
                BassStringSpec(index: 1, label: "C2", openQ: 72, gauge: 2.3),
                BassStringSpec(index: 2, label: "G1", openQ: 62, gauge: 3.0),
                BassStringSpec(index: 3, label: "D1", openQ: 52, gauge: 3.9)
            ]
        ),
        BassTuningPreset(
            id: "bass_5_std",
            name: "Padrão 5c (B0–E1–A1–D2–G2)",
            shortName: "B0 Padrão",
            stringCount: 5,
            signature: "B0 · E1 · A1 · D2 · G2",
            stringsTopToBottom: [
                BassStringSpec(index: 0, label: "G2", openQ: 86, gauge: 1.5),
                BassStringSpec(index: 1, label: "D2", openQ: 76, gauge: 2.1),
                BassStringSpec(index: 2, label: "A1", openQ: 66, gauge: 2.8),
                BassStringSpec(index: 3, label: "E1", openQ: 56, gauge: 3.5),
                BassStringSpec(index: 4, label: "B0", openQ: 46, gauge: 4.3)
            ]
        ),
        BassTuningPreset(
            id: "bass_5_tenor",
            name: "5c Tenor (E1–A1–D2–G2–C3)",
            shortName: "Tenor C3",
            stringCount: 5,
            signature: "E1 · A1 · D2 · G2 · C3",
            stringsTopToBottom: [
                BassStringSpec(index: 0, label: "C3", openQ: 96, gauge: 1.3),
                BassStringSpec(index: 1, label: "G2", openQ: 86, gauge: 1.7),
                BassStringSpec(index: 2, label: "D2", openQ: 76, gauge: 2.3),
                BassStringSpec(index: 3, label: "A1", openQ: 66, gauge: 3.0),
                BassStringSpec(index: 4, label: "E1", openQ: 56, gauge: 3.8)
            ]
        ),
        BassTuningPreset(
            id: "bass_6_std",
            name: "Padrão 6c (B0–E1–A1–D2–G2–C3)",
            shortName: "B0–C3",
            stringCount: 6,
            signature: "B0 · E1 · A1 · D2 · G2 · C3",
            stringsTopToBottom: [
                BassStringSpec(index: 0, label: "C3", openQ: 96, gauge: 1.3),
                BassStringSpec(index: 1, label: "G2", openQ: 86, gauge: 1.6),
                BassStringSpec(index: 2, label: "D2", openQ: 76, gauge: 2.2),
                BassStringSpec(index: 3, label: "A1", openQ: 66, gauge: 2.8),
                BassStringSpec(index: 4, label: "E1", openQ: 56, gauge: 3.5),
                BassStringSpec(index: 5, label: "B0", openQ: 46, gauge: 4.3)
            ]
        ),
        BassTuningPreset(
            id: "upright_orch",
            name: "Orquestral 3/4 (E1–A1–D2–G2)",
            shortName: "Orquestral",
            stringCount: 4,
            signature: "E1 · A1 · D2 · G2",
            stringsTopToBottom: [
                BassStringSpec(index: 0, label: "G2", openQ: 86, gauge: 1.9),
                BassStringSpec(index: 1, label: "D2", openQ: 76, gauge: 2.6),
                BassStringSpec(index: 2, label: "A1", openQ: 66, gauge: 3.3),
                BassStringSpec(index: 3, label: "E1", openQ: 56, gauge: 4.1)
            ]
        ),
        BassTuningPreset(
            id: "upright_solo",
            name: "Solo 3/4 (F#1–B1–E2–A2)",
            shortName: "Solo F#1",
            stringCount: 4,
            signature: "F#1 · B1 · E2 · A2",
            stringsTopToBottom: [
                BassStringSpec(index: 0, label: "A2", openQ: 90, gauge: 1.8),
                BassStringSpec(index: 1, label: "E2", openQ: 80, gauge: 2.5),
                BassStringSpec(index: 2, label: "B1", openQ: 70, gauge: 3.2),
                BassStringSpec(index: 3, label: "F#1", openQ: 60, gauge: 4.0)
            ]
        ),
        BassTuningPreset(
            id: "upright44_orch",
            name: "Orquestral 4/4 (E1–A1–D2–G2)",
            shortName: "Orq. 4/4",
            stringCount: 4,
            signature: "E1 · A1 · D2 · G2",
            stringsTopToBottom: [
                BassStringSpec(index: 0, label: "G2", openQ: 86, gauge: 2.1),
                BassStringSpec(index: 1, label: "D2", openQ: 76, gauge: 2.8),
                BassStringSpec(index: 2, label: "A1", openQ: 66, gauge: 3.6),
                BassStringSpec(index: 3, label: "E1", openQ: 56, gauge: 4.4)
            ]
        ),
        BassTuningPreset(
            id: "upright44_ext_c",
            name: "Extensão C1 4/4 (C1–A1–D2–G2)",
            shortName: "Ext. C1",
            stringCount: 4,
            signature: "C1 · A1 · D2 · G2",
            stringsTopToBottom: [
                BassStringSpec(index: 0, label: "G2", openQ: 86, gauge: 2.1),
                BassStringSpec(index: 1, label: "D2", openQ: 76, gauge: 2.8),
                BassStringSpec(index: 2, label: "A1", openQ: 66, gauge: 3.6),
                BassStringSpec(index: 3, label: "C1", openQ: 48, gauge: 4.6)
            ]
        ),
        BassTuningPreset(
            id: "upright44_5c",
            name: "Sinfônico 5c 4/4 (B0–E1–A1–D2–G2)",
            shortName: "Sinf. 5c B0",
            stringCount: 5,
            signature: "B0 · E1 · A1 · D2 · G2",
            stringsTopToBottom: [
                BassStringSpec(index: 0, label: "G2", openQ: 86, gauge: 1.9),
                BassStringSpec(index: 1, label: "D2", openQ: 76, gauge: 2.5),
                BassStringSpec(index: 2, label: "A1", openQ: 66, gauge: 3.2),
                BassStringSpec(index: 3, label: "E1", openQ: 56, gauge: 4.0),
                BassStringSpec(index: 4, label: "B0", openQ: 46, gauge: 4.7)
            ]
        ),
        BassTuningPreset(
            id: "upright44_solo",
            name: "Solo Concerto 4/4 (F#1–B1–E2–A2)",
            shortName: "Solo 4/4",
            stringCount: 4,
            signature: "F#1 · B1 · E2 · A2",
            stringsTopToBottom: [
                BassStringSpec(index: 0, label: "A2", openQ: 90, gauge: 2.0),
                BassStringSpec(index: 1, label: "E2", openQ: 80, gauge: 2.7),
                BassStringSpec(index: 2, label: "B1", openQ: 70, gauge: 3.4),
                BassStringSpec(index: 3, label: "F#1", openQ: 60, gauge: 4.2)
            ]
        )
    ]

    public static func presets(for instrument: BassInstrumentKind) -> [BassTuningPreset] {
        switch instrument {
        case .electric4, .fretless24:
            return all.filter { $0.id.hasPrefix("bass_4_") }
        case .electric5:
            return all.filter { $0.id.hasPrefix("bass_5_") }
        case .electric6:
            return all.filter { $0.id.hasPrefix("bass_6_") }
        case .upright34:
            return all.filter { $0.id.hasPrefix("upright_") }
        case .upright44:
            return all.filter { $0.id.hasPrefix("upright44_") }
        }
    }

    public static func find(_ id: String) -> BassTuningPreset {
        all.first { $0.id == id } ?? all[0]
    }
}

public enum BassClarityMode: String, CaseIterable, Identifiable, Codable, Sendable {
    case free
    case position
    case firstOctave
    case fullNeck

    public var id: String { rawValue }

    public var label: String {
        switch self {
        case .free: return "Livre"
        case .position: return "Posição"
        case .firstOctave: return "1ª Oitava"
        case .fullNeck: return "Braço Todo"
        }
    }
}

public struct BassStringVibration: Identifiable, Hashable, Sendable {
    public let id: UUID
    public let stringIndex: Int
    public let quarterToneOffset: Double
    public let pitchClassQ: Int
    public let startedAt: TimeInterval
    public let amplitude: Double
    public let isSympathetic: Bool

    public init(
        stringIndex: Int,
        quarterToneOffset: Double,
        pitchClassQ: Int,
        startedAt: TimeInterval,
        amplitude: Double = 1.0,
        isSympathetic: Bool = false
    ) {
        self.id = UUID()
        self.stringIndex = stringIndex
        self.quarterToneOffset = quarterToneOffset
        self.pitchClassQ = pitchClassQ
        self.startedAt = startedAt
        self.amplitude = amplitude
        self.isSympathetic = isSympathetic
    }
}

public enum BassTechnique: String, CaseIterable, Identifiable, Codable, Sendable {
    case fingerstyle
    case pick
    case slap
    case fretlessMwah
    case pizzicato
    case arco

    public var id: String { rawValue }

    public var label: String {
        switch self {
        case .fingerstyle: return "Fingerstyle"
        case .pick: return "Palheta"
        case .slap: return "Slap"
        case .fretlessMwah: return "Mwah"
        case .pizzicato: return "Pizzicato"
        case .arco: return "Arco"
        }
    }

    public var shortLabel: String {
        switch self {
        case .fingerstyle: return "Finger"
        case .pick: return "Palheta"
        case .slap: return "Slap"
        case .fretlessMwah: return "Mwah"
        case .pizzicato: return "Pizz"
        case .arco: return "Arco"
        }
    }

    public var timbre: AcousticTimbre {
        switch self {
        case .fingerstyle, .pick, .slap: return .electricBass
        case .fretlessMwah: return .fretlessBass
        case .pizzicato: return .acousticBass
        case .arco: return .uprightArco
        }
    }

    public var brightness: Double {
        switch self {
        case .fingerstyle: return 0.42
        case .pick: return 0.78
        case .slap: return 0.94
        case .fretlessMwah: return 0.56
        case .pizzicato: return 0.36
        case .arco: return 0.48
        }
    }

    public var velocity: Double {
        switch self {
        case .slap: return 0.96
        case .pick: return 0.88
        case .fingerstyle, .fretlessMwah, .pizzicato: return 0.82
        case .arco: return 0.78
        }
    }
}

public enum BassFingeringSystem: String, CaseIterable, Identifiable, Codable, Sendable {
    case none
    case simandl
    case onePerFret

    public var id: String { rawValue }

    public var label: String {
        switch self {
        case .none: return "Notas"
        case .simandl: return "Simandl 1-2-4"
        case .onePerFret: return "1-2-3-4"
        }
    }

    /// Retorna rótulo de dedilhado idiomático para uma casa (em semitons)
    public func fingerLabel(forSemitone semi: Int) -> String {
        if semi <= 0 { return "0" }
        switch self {
        case .none:
            return ""
        case .simandl:
            // Contrabaixo 3/4 e 4/4: posições I–VI usam dedos 1-2-4; acima da 12ª casa entra Thumb Position (T-1-2-3)
            if semi >= 12 {
                let offset = (semi - 12) % 4
                return offset == 0 ? "T" : "\(offset)"
            }
            let posOffset = (semi - 1) % 3
            return posOffset == 0 ? "1" : (posOffset == 1 ? "2" : "4")
        case .onePerFret:
            let offset = (semi - 1) % 4
            return "\(offset + 1)"
        }
    }
}

public enum BassGrooveStyle: String, CaseIterable, Identifiable, Codable, Sendable {
    case walkingJazz
    case modalMaqam
    case bossaGroove
    case uprightOstinato

    public var id: String { rawValue }

    public var label: String {
        switch self {
        case .walkingJazz: return "Walking Bass 4/4"
        case .modalMaqam: return "Modal 24-TET"
        case .bossaGroove: return "Bossa / Baião"
        case .uprightOstinato: return "Ostinato 3/4"
        }
    }

    /// Gera 8 passos de linha de baixo (em quarter-tones absolutos na região grave E1–G2)
    public func generateLine(entity: ActiveEntitySnapshot, rootQ: Int) -> [(q: Double, beats: Double, accent: Bool)] {
        let normRoot = ((rootQ % 24) + 24) % 24
        let baseRoot = (normRoot >= 8 ? 48 : 72) + normRoot // Região grave real: E1..B1 (56..70) e C2..Eb2 (72..78)
        let intervals = entity.orderedIntervalsQ.isEmpty ? [0, 4, 7, 10, 14, 18, 21] : entity.orderedIntervalsQ
        let third = intervals.count > 2 ? intervals[2] : 6
        let fourth = intervals.count > 3 ? intervals[3] : 10
        let fifth = intervals.first(where: { $0 >= 12 && $0 <= 16 }) ?? 14
        let seventh = intervals.last ?? 20

        switch self {
        case .walkingJazz:
            return [
                (Double(baseRoot), 1.0, true),
                (Double(baseRoot + third), 1.0, false),
                (Double(baseRoot + fifth), 1.0, true),
                (Double(baseRoot + seventh), 1.0, false),
                (Double(baseRoot + 24), 1.0, true),
                (Double(baseRoot + fifth), 1.0, false),
                (Double(baseRoot + fourth), 1.0, false),
                (Double(baseRoot + 2), 1.0, false)
            ]
        case .modalMaqam:
            return [
                (Double(baseRoot), 1.5, true),
                (Double(baseRoot + fifth), 0.5, false),
                (Double(baseRoot + third), 1.0, true),
                (Double(baseRoot + fourth), 1.0, false),
                (Double(baseRoot + fifth), 1.5, true),
                (Double(baseRoot + third), 0.5, false),
                (Double(baseRoot + (intervals.count > 1 ? intervals[1] : 4)), 1.0, false),
                (Double(baseRoot), 1.0, true)
            ]
        case .bossaGroove:
            return [
                (Double(baseRoot), 1.5, true),
                (Double(baseRoot + fifth), 0.5, false),
                (Double(baseRoot + fifth), 1.5, true),
                (Double(baseRoot), 0.5, false),
                (Double(baseRoot + fourth), 1.5, true),
                (Double(baseRoot + fifth), 0.5, false),
                (Double(baseRoot + third), 1.0, false),
                (Double(baseRoot), 1.0, true)
            ]
        case .uprightOstinato:
            return [
                (Double(baseRoot), 1.0, true),
                (Double(baseRoot + fifth), 1.0, false),
                (Double(baseRoot + 24), 1.0, true),
                (Double(baseRoot + fifth), 1.0, false),
                (Double(baseRoot), 1.0, true),
                (Double(baseRoot + fourth), 1.0, false),
                (Double(baseRoot + third), 1.0, false),
                (Double(baseRoot), 1.0, true)
            ]
        }
    }
}
