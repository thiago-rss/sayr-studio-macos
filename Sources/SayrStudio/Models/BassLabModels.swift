import Foundation

// MARK: - Sayr BassLab Models (Electric 4/5/6c, Fretless 24-TET, Acoustic Upright 3/4)

public enum BassInstrumentKind: String, CaseIterable, Identifiable, Codable, Sendable {
    case electric4
    case electric5
    case electric6
    case fretless24
    case upright34

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .electric4: return "Elétrico 4c"
        case .electric5: return "Elétrico 5c (B0)"
        case .electric6: return "Elétrico 6c"
        case .fretless24: return "Fretless 24-TET"
        case .upright34: return "Contrabaixo 3/4"
        }
    }

    public var subtitle: String {
        switch self {
        case .electric4: return "E1 · A1 · D2 · G2 · 21 trastes"
        case .electric5: return "B0 · E1 · A1 · D2 · G2 · 30.87 Hz"
        case .electric6: return "B0 · E1 · A1 · D2 · G2 · C3"
        case .fretless24: return "Escala contínua 24-TET / 53-TET · Mwah"
        case .upright34: return "Acústico 3/4 · Pizzicato & Arco · Simandl 1–2–4"
        }
    }

    public var isFretless: Bool {
        self == .fretless24 || self == .upright34
    }

    public var defaultTimbre: AcousticTimbre {
        switch self {
        case .electric4, .electric5, .electric6: return .electricBass
        case .fretless24: return .fretlessBass
        case .upright34: return .acousticBass
        }
    }

    public var maxQuarterTones: Int {
        switch self {
        case .upright34: return 36 // 18 semitones (incl. Thumb Position)
        case .fretless24: return 42 // 21 semitones
        case .electric4, .electric5, .electric6: return 42 // 21 frets
        }
    }

    /// Cordas ordenadas da mais aguda (topo visual) para a mais grave (base visual)
    public var stringsTopToBottom: [BassStringSpec] {
        switch self {
        case .electric4, .fretless24, .upright34:
            return [
                BassStringSpec(index: 0, label: "G2", openQ: 86, gauge: 1.5),
                BassStringSpec(index: 1, label: "D2", openQ: 76, gauge: 2.1),
                BassStringSpec(index: 2, label: "A1", openQ: 66, gauge: 2.8),
                BassStringSpec(index: 3, label: "E1", openQ: 56, gauge: 3.5)
            ]
        case .electric5:
            return [
                BassStringSpec(index: 0, label: "G2", openQ: 86, gauge: 1.4),
                BassStringSpec(index: 1, label: "D2", openQ: 76, gauge: 2.0),
                BassStringSpec(index: 2, label: "A1", openQ: 66, gauge: 2.6),
                BassStringSpec(index: 3, label: "E1", openQ: 56, gauge: 3.2),
                BassStringSpec(index: 4, label: "B0", openQ: 46, gauge: 4.0)
            ]
        case .electric6:
            return [
                BassStringSpec(index: 0, label: "C3", openQ: 96, gauge: 1.2),
                BassStringSpec(index: 1, label: "G2", openQ: 86, gauge: 1.5),
                BassStringSpec(index: 2, label: "D2", openQ: 76, gauge: 2.1),
                BassStringSpec(index: 3, label: "A1", openQ: 66, gauge: 2.7),
                BassStringSpec(index: 4, label: "E1", openQ: 56, gauge: 3.3),
                BassStringSpec(index: 5, label: "B0", openQ: 46, gauge: 4.0)
            ]
        }
    }
}

public struct BassStringSpec: Identifiable, Hashable, Sendable {
    public var id: Int { index }
    public let index: Int
    public let label: String
    public let openQ: Int
    public let gauge: Double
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
            // Contrabaixo 3/4: posições I–VI usam dedos 1-2-4; acima da 12ª casa entra Thumb Position (T-1-2-3)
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
        case .modalMaqam: return "Baixo Modal 24-TET"
        case .bossaGroove: return "Bossa / Baião"
        case .uprightOstinato: return "Ostinato Acústico"
        }
    }

    /// Gera 8 passos de linha de baixo (em quarter-tones absolutos na região grave E1–G2)
    public func generateLine(entity: ActiveEntitySnapshot, rootQ: Int) -> [(q: Double, beats: Double, accent: Bool)] {
        let baseRoot = 56 + ((rootQ % 24) + 24) % 24 // Região grave (E1..D#2)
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
                (Double(baseRoot + 2), 1.0, false) // abordagem diatônica/cromática para a tônica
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
