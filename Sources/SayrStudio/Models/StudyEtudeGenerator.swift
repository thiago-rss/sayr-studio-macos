import Foundation

public enum StudyEtudeKind: String, CaseIterable, Identifiable, Sendable {
    case jinsArpeggio = "jins_arpeggio"
    case zahfaOrnament = "zahfa_ornament"
    case characteristicLeap = "characteristic_leap"
    case rishaAlternate = "risha_alternate"
    case sayrCadence = "sayr_cadence"

    public var id: String { rawValue }

    public var titlePt: String {
        switch self {
        case .jinsArpeggio: return "Arpejo de Jins"
        case .zahfaOrnament: return "Bordadura & Zahfa"
        case .characteristicLeap: return "Saltos & Pivô"
        case .rishaAlternate: return "Palheta Risha ↓↑"
        case .sayrCadence: return "Arco de Sayr & Qafla"
        }
    }

    public var focusPt: String {
        switch self {
        case .jinsArpeggio: return "Articulação por terças e quintas dentro do bloco inferior e superior."
        case .zahfaOrnament: return "Aproximação microtonal (bordadura superior e inferior) ao redor dos graus neutros."
        case .characteristicLeap: return "Salto limpo entre tônica (Qarar), grau característico e dominante (Ghammaz)."
        case .rishaAlternate: return "Regularidade de ataque alternado (↓ baixa / ↑ alta) em colcheias constantes."
        case .sayrCadence: return "Condução melódica completa: exposição, ascensão ao Ghammaz e resolução (Qafla)."
        }
    }

    public var sfSymbol: String {
        switch self {
        case .jinsArpeggio: return "music.note.list"
        case .zahfaOrnament: return "waveform.path"
        case .characteristicLeap: return "arrow.up.right"
        case .rishaAlternate: return "arrow.up.arrow.down"
        case .sayrCadence: return "point.topleft.down.curvedto.point.bottomright.up"
        }
    }
}

public struct StudyEtudeNote: Identifiable, Hashable, Sendable {
    public let id: Int
    public let offsetQ: Int
    public let beats: Double
    public let degreeLabel: String
    public let noteLabel: String
    public let stroke: String // "↓" or "↑"
    public let isAccent: Bool
    public let isMicrotonal: Bool
}

public struct StudyEtude: Identifiable, Hashable, Sendable {
    public let id: String
    public let kind: StudyEtudeKind
    public let title: String
    public let subtitle: String
    public let maqamName: String
    public let rootQ: Int
    public let bpm: Int
    public let notes: [StudyEtudeNote]
}

public enum StudyEtudeGenerator {
    public static func generate(
        kind: StudyEtudeKind,
        maqam: MaqamDefinition,
        rootQ: Int,
        bpm: Int = 92
    ) -> StudyEtude {
        let steps = maqam.steps24.isEmpty ? [0, 4, 7, 10, 14, 18, 21] : maqam.steps24
        let degs = maqam.degreesAsc
        let baseQ = 120 + rootQ
        let ghammaz = maqam.ghammazQ

        func degreeAt(_ relQ: Int) -> String {
            let norm = ((relQ % 24) + 24) % 24
            if relQ >= 24 && norm == 0 { return "8" }
            if let idx = steps.firstIndex(of: norm), idx < degs.count {
                return degs[idx]
            }
            return norm % 2 != 0 ? "μ" : "·"
        }

        func buildNotes(_ raw: [(Int, Double, Bool)]) -> [StudyEtudeNote] {
            raw.enumerated().map { idx, item in
                let off = item.0
                let beats = item.1
                let accent = item.2
                let absQ = baseQ + off
                return StudyEtudeNote(
                    id: idx,
                    offsetQ: off,
                    beats: beats,
                    degreeLabel: degreeAt(off),
                    noteLabel: MicrotonalTheory.noteLabel(forQuarterTone: absQ),
                    stroke: idx % 2 == 0 ? "↓" : "↑",
                    isAccent: accent,
                    isMicrotonal: (((off % 24) + 24) % 24) % 2 != 0
                )
            }
        }

        let s0 = steps[0]
        let s1 = steps.count > 1 ? steps[1] : 4
        let s2 = steps.count > 2 ? steps[2] : 7
        let s3 = steps.count > 3 ? steps[3] : 10
        let s4 = steps.count > 4 ? steps[4] : ghammaz
        let s5 = steps.count > 5 ? steps[5] : 18
        let s6 = steps.count > 6 ? steps[6] : 21

        let raw: [(Int, Double, Bool)]
        switch kind {
        case .jinsArpeggio:
            raw = [
                (s0, 0.5, true), (s2, 0.5, false), (s4, 0.5, true), (s2, 0.5, false),
                (s1, 0.5, true), (s3, 0.5, false), (s5, 0.5, true), (s4, 0.5, false),
                (s2, 0.5, true), (s4, 0.5, false), (24, 1.0, true),
                (s5, 0.5, false), (s4, 0.5, true), (s2, 0.5, false), (s1, 0.5, false), (s0, 1.5, true)
            ]
        case .zahfaOrnament:
            let microTarget = steps.first(where: { $0 % 2 != 0 }) ?? s2
            let below = steps.last(where: { $0 < microTarget }) ?? s0
            let above = steps.first(where: { $0 > microTarget }) ?? s4
            raw = [
                (s0, 1.0, true), (below, 0.5, false), (microTarget, 0.75, true), (above, 0.25, false),
                (microTarget, 1.0, true), (below, 0.5, false), (microTarget, 0.5, false),
                (above, 0.5, true), (ghammaz, 1.0, true), (above, 0.5, false),
                (microTarget, 0.75, true), (below, 0.25, false), (s0, 1.5, true)
            ]
        case .characteristicLeap:
            raw = [
                (s0, 0.5, true), (s2, 0.5, false), (s0, 0.5, false), (s3, 0.5, true),
                (s0, 0.5, false), (ghammaz, 1.0, true), (s3, 0.5, false),
                (s2, 0.5, true), (s5, 0.5, false), (s4, 0.5, true), (s6, 0.5, false),
                (24, 1.0, true), (ghammaz, 0.5, false), (s2, 0.5, true), (s1, 0.5, false), (s0, 1.5, true)
            ]
        case .rishaAlternate:
            raw = [
                (s0, 0.5, true), (s1, 0.5, false), (s2, 0.5, false), (s1, 0.5, false),
                (s2, 0.5, true), (s3, 0.5, false), (s4, 0.5, false), (s3, 0.5, false),
                (s4, 0.5, true), (s5, 0.5, false), (s6, 0.5, false), (24, 0.5, true),
                (s6, 0.5, false), (s5, 0.5, false), (s4, 0.5, true), (s3, 0.5, false),
                (s2, 0.5, true), (s1, 0.5, false), (s0, 1.0, true)
            ]
        case .sayrCadence:
            raw = [
                (s0, 1.0, true), (s1, 0.5, false), (s2, 1.0, true), (s3, 0.5, false),
                (ghammaz, 1.5, true), (s5, 0.5, false), (s6, 0.5, false), (24, 1.0, true),
                (s6, 0.5, false), (s5, 0.5, false), (ghammaz, 1.0, true),
                (s3, 0.5, false), (s2, 0.75, true), (s1, 0.75, false), (s0, 2.0, true)
            ]
        }

        return StudyEtude(
            id: "\(kind.rawValue)_\(maqam.id)_\(rootQ)",
            kind: kind,
            title: "\(kind.titlePt) — \(maqam.name)",
            subtitle: kind.focusPt,
            maqamName: maqam.name,
            rootQ: rootQ,
            bpm: bpm,
            notes: buildNotes(raw)
        )
    }
}
