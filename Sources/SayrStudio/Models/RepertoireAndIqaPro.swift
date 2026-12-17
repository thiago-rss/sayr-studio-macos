import Foundation

// MARK: - v25.0 Iqa' Pro: Regional Humanization Feel, A→B→C→Break Arranger & Subdivision Ornaments

public enum IqaRegionalFeel: String, CaseIterable, Identifiable, Codable, Sendable {
    case neutral
    case cairo
    case baghdad
    case istanbul
    case andalus

    public var id: String { rawValue }

    public var label: String {
        switch self {
        case .neutral: return "Neutro (Estúdio)"
        case .cairo: return "Cairo (Baladi / Swing)"
        case .baghdad: return "Bagdá (Jurjina / Elástico)"
        case .istanbul: return "Istambul (Aksak / Preciso)"
        case .andalus: return "Andaluz (Nuba / Fluido)"
        }
    }

    public var shortLabel: String {
        switch self {
        case .neutral: return "Neutro"
        case .cairo: return "Cairo"
        case .baghdad: return "Bagdá"
        case .istanbul: return "Istambul"
        case .andalus: return "Andaluz"
        }
    }

    /// Authentic micro-timing offset as a fraction of one step duration (-0.08 ... +0.11)
    public func timingOffsetFraction(step: Int, totalSteps: Int) -> Double {
        guard totalSteps > 1 else { return 0.0 }
        switch self {
        case .neutral:
            return 0.0
        case .cairo:
            // Classic Cairene laid-back upbeat push on odd subdivisions
            return (step % 2 == 1) ? 0.065 : (step == 0 ? -0.01 : 0.0)
        case .baghdad:
            // Iraqi elastic stretch on middle beats (Jurjina/Chobi feel)
            let phase = step % 5
            if phase == 1 { return 0.055 }
            if phase == 3 { return -0.035 }
            if phase == 4 { return 0.040 }
            return 0.0
        case .istanbul:
            // Ottoman Aksak crisp push into asymmetric groupings
            let pos = step % max(2, totalSteps)
            if pos == totalSteps - 1 { return -0.028 }
            return (step % 2 == 1) ? 0.022 : 0.0
        case .andalus:
            // Gentle breathing rubato arc across the cycle
            let frac = Double(step) / Double(totalSteps)
            return sin(frac * Double.pi * 2.0) * 0.038
        }
    }

    /// Regional dynamic accent multiplier for each stroke
    public func velocityMultiplier(step: Int, kind: IqaBeatKind) -> Double {
        switch self {
        case .neutral:
            return step == 0 ? 1.05 : 1.0
        case .cairo:
            if step == 0 && kind == .dum { return 1.12 }
            return kind == .ka ? 0.82 : 1.0
        case .baghdad:
            if kind == .dum { return 1.08 }
            return (step % 2 == 1) ? 0.90 : 1.04
        case .istanbul:
            if kind == .tak { return 1.08 }
            return step == 0 ? 1.10 : 0.96
        case .andalus:
            return step == 0 ? 1.06 : 0.94
        }
    }
}

public enum IqaSectionKind: String, CaseIterable, Identifiable, Codable, Sendable {
    case a = "A"
    case b = "B"
    case c = "C"
    case brk = "Break"

    public var id: String { rawValue }
    public var badge: String { rawValue }
}

public struct IqaChainSlot: Identifiable, Codable, Equatable, Sendable {
    public let id: UUID
    public var section: IqaSectionKind
    public var repeats: Int

    public init(id: UUID = UUID(), section: IqaSectionKind, repeats: Int = 2) {
        self.id = id
        self.section = section
        self.repeats = max(1, min(8, repeats))
    }

    public static let defaultChain: [IqaChainSlot] = [
        IqaChainSlot(section: .a, repeats: 2),
        IqaChainSlot(section: .b, repeats: 2),
        IqaChainSlot(section: .c, repeats: 1),
        IqaChainSlot(section: .brk, repeats: 1)
    ]
}

public enum IqaSubdivisionOrnament: String, CaseIterable, Identifiable, Codable, Sendable {
    case none
    case ghostKa
    case riqqRoll
    case doubleTak

    public var id: String { rawValue }
    public var label: String {
        switch self {
        case .none: return "Limpo"
        case .ghostKa: return "Ghost Ka"
        case .riqqRoll: return "Roll Riqq"
        case .doubleTak: return "Duplo Tak"
        }
    }
}

// MARK: - v24.0 Melograph Intonation Stability & CSV/JSON Pitch Curve Exporter

public struct DegreeIntonationStat: Identifiable, Sendable {
    public let id: Int // relative quarter-tone 0..<24
    public let relativeQ: Int
    public let noteLabel: String
    public let hits: Int
    public let avgAbsCents: Double
    public let signedMeanCents: Double

    /// 0...100 stability score (100 = dead-center 0¢ error, 0 = >= 45¢ error)
    public var accuracyPercent: Int {
        max(0, min(100, Int(round((1.0 - avgAbsCents / 45.0) * 100.0))))
    }
}

public enum MelographPitchExporter {
    public static func exportCSV(
        samples: [(timeSec: Double, hz: Double, quarterTone: Double, cents: Double, note: String)],
        maqamName: String,
        temperamentName: String
    ) -> String {
        var lines: [String] = [
            "# Sayr Studio Melograph Pitch Export | Maqam: \(maqamName) | Temperament: \(temperamentName)",
            "time_sec,frequency_hz,quarter_tone,cents_deviation,nearest_note"
        ]
        for s in samples {
            let line = String(format: "%.4f,%.3f,%.3f,%.2f,%@", s.timeSec, s.hz, s.quarterTone, s.cents, s.note)
            lines.append(line)
        }
        return lines.joined(separator: "\n") + "\n"
    }

    public static func exportJSON(
        samples: [(timeSec: Double, hz: Double, quarterTone: Double, cents: Double, note: String)],
        maqamName: String,
        temperamentName: String,
        overallScore: Int
    ) -> String {
        let items = samples.map { s in
            String(
                format: "    {\"t\": %.4f, \"hz\": %.3f, \"q\": %.3f, \"cents\": %.2f, \"note\": \"%@\"}",
                s.timeSec, s.hz, s.quarterTone, s.cents, s.note
            )
        }.joined(separator: ",\n")
        return """
        {
          "app": "Sayr Studio",
          "maqam": "\(maqamName)",
          "temperament": "\(temperamentName)",
          "overallStabilityPercent": \(overallScore),
          "sampleCount": \(samples.count),
          "samples": [
        \(items)
          ]
        }
        """
    }
}

// MARK: - v26.0 Traditional Repertoire Catalog (Samai, Longa, Tahmila, Bashraf · Measure-by-Measure + Loop A–B)

public struct RepertoireNote: Identifiable, Sendable {
    public let id = UUID()
    /// Quarter-tone offset relative to the piece's rootQ (base octave = 120 + rootQ)
    public let offsetQ: Int
    public let durationBeats: Double
    public let velocity: Double

    public init(_ offsetQ: Int, _ durationBeats: Double = 0.5, _ velocity: Double = 0.82) {
        self.offsetQ = offsetQ
        self.durationBeats = durationBeats
        self.velocity = velocity
    }
}

public struct RepertoireMeasure: Identifiable, Sendable {
    public let id: Int // 1-based measure number
    public let sectionLabel: String
    public let hint: String
    public let notes: [RepertoireNote]
}

public struct RepertoirePiece: Identifiable, Sendable {
    public let id: String
    public let title: String
    public let composer: String
    public let form: String
    public let maqamId: String
    public let rootQ: Int
    public let iqaId: String
    public let bpm: Int
    public let summary: String
    public let measures: [RepertoireMeasure]
}

public enum TraditionalRepertoireCatalog {
    public static let pieces: [RepertoirePiece] = [
        RepertoirePiece(
            id: "samai_bayati_aryan",
            title: "Sama'i Bayati al-'Aryan",
            composer: "Ibrahim al-'Aryan",
            form: "Sama'i (10/8)",
            maqamId: "bayati",
            rootQ: 4, // D
            iqaId: "samai_thaqil",
            bpm: 92,
            summary: "Clássico egípcio em Maqam Bayati sobre Ré, alternando Khanas expansivas e o Taslim em 10/8.",
            measures: [
                RepertoireMeasure(id: 1, sectionLabel: "Khana 1 · Abertura", hint: "Estabeleça o Jins Bayati inferior (D – E♭½ – F – G).", notes: [
                    RepertoireNote(0, 1.0, 0.90), RepertoireNote(3, 0.5, 0.78), RepertoireNote(6, 0.5, 0.84),
                    RepertoireNote(10, 1.0, 0.92), RepertoireNote(6, 0.5, 0.80), RepertoireNote(3, 0.5, 0.76), RepertoireNote(0, 1.0, 0.88)
                ]),
                RepertoireMeasure(id: 2, sectionLabel: "Khana 1 · Resposta", hint: "Subida ao Ghammaz (G) e retorno cadencial sobre E♭½.", notes: [
                    RepertoireNote(6, 0.5, 0.82), RepertoireNote(10, 0.5, 0.86), RepertoireNote(14, 1.0, 0.92),
                    RepertoireNote(10, 0.5, 0.84), RepertoireNote(6, 0.5, 0.80), RepertoireNote(3, 1.0, 0.82), RepertoireNote(0, 1.0, 0.88)
                ]),
                RepertoireMeasure(id: 3, sectionLabel: "Taslim · Motivo", hint: "Frase-refrão em arcos descendentes característicos do Sama'i.", notes: [
                    RepertoireNote(14, 0.5, 0.90), RepertoireNote(17, 0.5, 0.86), RepertoireNote(14, 0.5, 0.84), RepertoireNote(10, 0.5, 0.82),
                    RepertoireNote(14, 0.5, 0.88), RepertoireNote(10, 0.5, 0.80), RepertoireNote(6, 1.0, 0.84), RepertoireNote(3, 1.0, 0.82)
                ]),
                RepertoireMeasure(id: 4, sectionLabel: "Taslim · Cadência", hint: "Resolução firme na tônica Ré (Qarar) com apojatura no 2º grau neutro.", notes: [
                    RepertoireNote(10, 0.5, 0.86), RepertoireNote(6, 0.5, 0.82), RepertoireNote(3, 0.5, 0.80), RepertoireNote(6, 0.5, 0.84),
                    RepertoireNote(3, 1.0, 0.82), RepertoireNote(0, 2.0, 0.94)
                ])
            ]
        ),
        RepertoirePiece(
            id: "longa_farahfaza",
            title: "Longa Farahfaza",
            composer: "Riyad al-Sunbati",
            form: "Longa (2/4)",
            maqamId: "nahawand",
            rootQ: 14, // G
            iqaId: "ayyub",
            bpm: 136,
            summary: "Dança instrumental vibrante em Nahawand sobre Sol, famosa pelas linhas rápidas de risha alternada.",
            measures: [
                RepertoireMeasure(id: 1, sectionLabel: "Khana 1 · Impulso", hint: "Ataque ágil em colcheias sobre a tríade menor de Sol.", notes: [
                    RepertoireNote(0, 0.5, 0.92), RepertoireNote(4, 0.5, 0.82), RepertoireNote(6, 0.5, 0.84), RepertoireNote(10, 0.5, 0.86),
                    RepertoireNote(14, 1.0, 0.94), RepertoireNote(10, 0.5, 0.82), RepertoireNote(6, 0.5, 0.80)
                ]),
                RepertoireMeasure(id: 2, sectionLabel: "Khana 1 · Giro", hint: "Tensão na 6ª menor (E♭) e 7ª sensível (F♯) antes do retorno.", notes: [
                    RepertoireNote(14, 0.5, 0.88), RepertoireNote(16, 0.5, 0.86), RepertoireNote(14, 0.5, 0.82), RepertoireNote(10, 0.5, 0.80),
                    RepertoireNote(14, 0.5, 0.86), RepertoireNote(22, 0.5, 0.88), RepertoireNote(24, 1.0, 0.95)
                ]),
                RepertoireMeasure(id: 3, sectionLabel: "Taslim · Cascata", hint: "Descida veloz do oitavado ao centro modal.", notes: [
                    RepertoireNote(24, 0.5, 0.94), RepertoireNote(22, 0.5, 0.84), RepertoireNote(16, 0.5, 0.82), RepertoireNote(14, 0.5, 0.86),
                    RepertoireNote(10, 0.5, 0.82), RepertoireNote(6, 0.5, 0.80), RepertoireNote(4, 0.5, 0.78), RepertoireNote(0, 0.5, 0.90)
                ]),
                RepertoireMeasure(id: 4, sectionLabel: "Taslim · Fecho", hint: "Finalização incisiva de Longa com duplo apoio na tônica.", notes: [
                    RepertoireNote(6, 0.5, 0.84), RepertoireNote(4, 0.5, 0.80), RepertoireNote(0, 0.5, 0.88), RepertoireNote(-2, 0.5, 0.82),
                    RepertoireNote(0, 1.0, 0.95), RepertoireNote(0, 1.0, 0.90)
                ])
            ]
        ),
        RepertoirePiece(
            id: "tahmila_suznak",
            title: "Tahmila Suznak",
            composer: "Tradicional Egípcia",
            form: "Tahmila (4/4)",
            maqamId: "rast",
            rootQ: 0, // C
            iqaId: "maqsum",
            bpm: 104,
            summary: "Estrutura de pergunta e resposta entre ensemble e solista, combinando Jins Rast na base e Hijaz na 5ª.",
            measures: [
                RepertoireMeasure(id: 1, sectionLabel: "Refrão · Rast", hint: "Enfatize o E♭½ (Sika) estável no Jins Rast inferior.", notes: [
                    RepertoireNote(0, 1.0, 0.92), RepertoireNote(4, 0.5, 0.82), RepertoireNote(7, 0.5, 0.86),
                    RepertoireNote(10, 1.0, 0.90), RepertoireNote(14, 1.0, 0.94)
                ]),
                RepertoireMeasure(id: 2, sectionLabel: "Solo · Hijaz em Sol", hint: "Colorido Suznak no ramo superior (G – A♭ – B – C).", notes: [
                    RepertoireNote(14, 0.5, 0.90), RepertoireNote(16, 0.5, 0.84), RepertoireNote(22, 1.0, 0.92),
                    RepertoireNote(24, 0.5, 0.94), RepertoireNote(22, 0.5, 0.86), RepertoireNote(16, 0.5, 0.82), RepertoireNote(14, 0.5, 0.88)
                ]),
                RepertoireMeasure(id: 3, sectionLabel: "Resposta · Ponte", hint: "Retorno do Ghammaz (G) ao Fá e Mi meio-bemol.", notes: [
                    RepertoireNote(14, 0.5, 0.88), RepertoireNote(10, 0.5, 0.84), RepertoireNote(7, 0.5, 0.82), RepertoireNote(10, 0.5, 0.86),
                    RepertoireNote(7, 1.0, 0.84), RepertoireNote(4, 1.0, 0.80)
                ]),
                RepertoireMeasure(id: 4, sectionLabel: "Cadência · Qarar", hint: "Repouso nobre em Dó com ornamentação sobre Ré.", notes: [
                    RepertoireNote(7, 0.5, 0.84), RepertoireNote(4, 0.5, 0.80), RepertoireNote(0, 0.5, 0.88), RepertoireNote(4, 0.5, 0.80),
                    RepertoireNote(0, 2.0, 0.95)
                ])
            ]
        ),
        RepertoirePiece(
            id: "bashraf_hijaz",
            title: "Bashraf Hijaz Kar Kurd",
            composer: "Repertório Otomano / Levantino",
            form: "Bashraf (8/4)",
            maqamId: "hijaz",
            rootQ: 4, // D
            iqaId: "masmudi_kabir",
            bpm: 88,
            summary: "Abertura cerimonial majestosa explorando a 2ª aumentada do Jins Hijaz com fraseado amplo.",
            measures: [
                RepertoireMeasure(id: 1, sectionLabel: "Khana 1 · Hijaz", hint: "Salto expressivo de 2ª aumentada entre E♭ (2q) e F♯ (8q).", notes: [
                    RepertoireNote(0, 1.0, 0.92), RepertoireNote(2, 0.5, 0.84), RepertoireNote(8, 1.5, 0.94),
                    RepertoireNote(10, 1.0, 0.88)
                ]),
                RepertoireMeasure(id: 2, sectionLabel: "Khana 1 · Eco Superior", hint: "Suspensão no 5º grau (A) e 6º grau menor (B♭).", notes: [
                    RepertoireNote(10, 0.5, 0.86), RepertoireNote(14, 1.0, 0.92), RepertoireNote(16, 0.5, 0.86),
                    RepertoireNote(14, 1.0, 0.88), RepertoireNote(10, 1.0, 0.84)
                ]),
                RepertoireMeasure(id: 3, sectionLabel: "Taslim · Descida", hint: "Caminho descendente destacando F♯ → E♭ com legato.", notes: [
                    RepertoireNote(14, 0.5, 0.88), RepertoireNote(10, 0.5, 0.84), RepertoireNote(8, 1.0, 0.90),
                    RepertoireNote(2, 1.0, 0.84), RepertoireNote(8, 0.5, 0.86), RepertoireNote(2, 0.5, 0.80)
                ]),
                RepertoireMeasure(id: 4, sectionLabel: "Taslim · Resolução", hint: "Conclusão grave sobre Ré com ressonância simpática.", notes: [
                    RepertoireNote(8, 0.5, 0.86), RepertoireNote(2, 0.5, 0.82), RepertoireNote(0, 1.0, 0.90),
                    RepertoireNote(-2, 0.5, 0.78), RepertoireNote(0, 1.5, 0.95)
                ])
            ]
        ),
        RepertoirePiece(
            id: "longa_shahnaz",
            title: "Longa Shahnaz",
            composer: "Santuri Edhem Efendi",
            form: "Longa (2/4)",
            maqamId: "hijaz",
            rootQ: 4, // D
            iqaId: "ayyub",
            bpm: 144,
            summary: "Peça virtuosística otomana em registro brilhante, ideal para treino de velocidade e clareza em Hijaz.",
            measures: [
                RepertoireMeasure(id: 1, sectionLabel: "Khana 1 · Ataque", hint: "Articule o motivo ascendente rápido sobre Hijaz.", notes: [
                    RepertoireNote(14, 0.5, 0.94), RepertoireNote(16, 0.5, 0.84), RepertoireNote(22, 0.5, 0.90), RepertoireNote(24, 0.5, 0.96),
                    RepertoireNote(22, 0.5, 0.86), RepertoireNote(16, 0.5, 0.82), RepertoireNote(14, 1.0, 0.90)
                ]),
                RepertoireMeasure(id: 2, sectionLabel: "Khana 1 · Resposta", hint: "Alternância rápida entre o Ghammaz e o 4º grau.", notes: [
                    RepertoireNote(14, 0.5, 0.88), RepertoireNote(10, 0.5, 0.84), RepertoireNote(14, 0.5, 0.88), RepertoireNote(16, 0.5, 0.86),
                    RepertoireNote(14, 0.5, 0.84), RepertoireNote(10, 0.5, 0.82), RepertoireNote(8, 1.0, 0.88)
                ]),
                RepertoireMeasure(id: 3, sectionLabel: "Taslim · Virtuoso", hint: "Escala descendente contínua mantendo o pulso de Ayyub.", notes: [
                    RepertoireNote(14, 0.5, 0.90), RepertoireNote(10, 0.5, 0.84), RepertoireNote(8, 0.5, 0.86), RepertoireNote(2, 0.5, 0.82),
                    RepertoireNote(8, 0.5, 0.86), RepertoireNote(2, 0.5, 0.82), RepertoireNote(0, 1.0, 0.92)
                ]),
                RepertoireMeasure(id: 4, sectionLabel: "Taslim · Final", hint: "Fechamento brilhante na oitava e na tônica.", notes: [
                    RepertoireNote(2, 0.5, 0.82), RepertoireNote(8, 0.5, 0.86), RepertoireNote(10, 0.5, 0.88), RepertoireNote(8, 0.5, 0.84),
                    RepertoireNote(2, 0.5, 0.82), RepertoireNote(0, 1.5, 0.96)
                ])
            ]
        ),
        RepertoirePiece(
            id: "samai_nahawand_cemil",
            title: "Sama'i Nahawand",
            composer: "Mesut Cemil",
            form: "Sama'i (10/8)",
            maqamId: "nahawand",
            rootQ: 0, // C
            iqaId: "samai_thaqil",
            bpm: 86,
            summary: "Obra lírica do repertório de Istambul em Nahawand, com arcos cantáveis e sensibilidade camarística.",
            measures: [
                RepertoireMeasure(id: 1, sectionLabel: "Khana 1 · Cantabile", hint: "Salto de 5ª expressivo (C → G) com sustentação.", notes: [
                    RepertoireNote(0, 1.0, 0.90), RepertoireNote(14, 1.5, 0.94), RepertoireNote(16, 0.5, 0.86),
                    RepertoireNote(14, 1.0, 0.88), RepertoireNote(10, 1.0, 0.82)
                ]),
                RepertoireMeasure(id: 2, sectionLabel: "Khana 1 · Arco", hint: "Descida lírica passando pela 3ª menor (E♭) e 2ª maior (D).", notes: [
                    RepertoireNote(10, 0.5, 0.84), RepertoireNote(6, 1.0, 0.86), RepertoireNote(4, 0.5, 0.80),
                    RepertoireNote(6, 0.5, 0.84), RepertoireNote(4, 0.5, 0.80), RepertoireNote(0, 2.0, 0.92)
                ]),
                RepertoireMeasure(id: 3, sectionLabel: "Taslim · Expansão", hint: "Diálogo entre sensível (B) e oitava (C) no topo da frase.", notes: [
                    RepertoireNote(14, 0.5, 0.88), RepertoireNote(16, 0.5, 0.84), RepertoireNote(22, 1.0, 0.90),
                    RepertoireNote(24, 1.0, 0.94), RepertoireNote(16, 1.0, 0.84), RepertoireNote(14, 1.0, 0.86)
                ]),
                RepertoireMeasure(id: 4, sectionLabel: "Taslim · Cadência", hint: "Repouso calmo em Dó preparando a repetição.", notes: [
                    RepertoireNote(10, 0.5, 0.84), RepertoireNote(6, 0.5, 0.82), RepertoireNote(4, 1.0, 0.80),
                    RepertoireNote(-2, 1.0, 0.82), RepertoireNote(0, 2.0, 0.94)
                ])
            ]
        ),
        RepertoirePiece(
            id: "muwashshah_lamma_bada",
            title: "Lamma Bada Yatathanna",
            composer: "Tradição Andaluz / Levantina",
            form: "Muwashshah (10/8)",
            maqamId: "nahawand",
            rootQ: 4, // D
            iqaId: "samai_thaqil",
            bpm: 96,
            summary: "Um dos muwashshahat mais célebres do repertório clássico, combinando ciclo 10/8 e fraseado fluido.",
            measures: [
                RepertoireMeasure(id: 1, sectionLabel: "Abertura · Dawr", hint: "Salto inicial de 5ª e respiração leve no 6º grau menor.", notes: [
                    RepertoireNote(0, 1.0, 0.90), RepertoireNote(14, 1.0, 0.92), RepertoireNote(16, 0.5, 0.86),
                    RepertoireNote(14, 0.5, 0.84), RepertoireNote(10, 1.0, 0.86), RepertoireNote(6, 1.0, 0.84)
                ]),
                RepertoireMeasure(id: 2, sectionLabel: "Resposta · Arco", hint: "Descida gradual destacando a sensível.", notes: [
                    RepertoireNote(10, 0.5, 0.86), RepertoireNote(6, 0.5, 0.82), RepertoireNote(4, 1.0, 0.82),
                    RepertoireNote(0, 1.0, 0.90), RepertoireNote(-2, 1.0, 0.84), RepertoireNote(0, 1.0, 0.92)
                ]),
                RepertoireMeasure(id: 3, sectionLabel: "Clímax · Jawab", hint: "Ascensão ao registro agudo em diálogo com o Sama'i.", notes: [
                    RepertoireNote(14, 0.5, 0.88), RepertoireNote(16, 0.5, 0.86), RepertoireNote(22, 1.0, 0.92),
                    RepertoireNote(24, 1.0, 0.94), RepertoireNote(16, 1.0, 0.86), RepertoireNote(14, 1.0, 0.88)
                ]),
                RepertoireMeasure(id: 4, sectionLabel: "Fecho · Qafla", hint: "Cadência simétrica regressando à tônica.", notes: [
                    RepertoireNote(10, 0.5, 0.86), RepertoireNote(6, 0.5, 0.84), RepertoireNote(4, 0.5, 0.82),
                    RepertoireNote(0, 0.5, 0.88), RepertoireNote(-2, 1.0, 0.84), RepertoireNote(0, 2.0, 0.94)
                ])
            ]
        ),
        RepertoirePiece(
            id: "dulab_saba",
            title: "Dulab Saba",
            composer: "Repertório Clássico Árabe",
            form: "Dulab (4/4)",
            maqamId: "saba",
            rootQ: 4, // D
            iqaId: "wahda",
            bpm: 84,
            summary: "Introdução modal íntima em Maqam Saba, evidenciando a 4ª diminuta (G♭) e o 2º grau neutro.",
            measures: [
                RepertoireMeasure(id: 1, sectionLabel: "Exposição · Jins Saba", hint: "Afine com delicadeza E♭½ (3q) e G♭ (8q).", notes: [
                    RepertoireNote(0, 1.0, 0.88), RepertoireNote(3, 0.5, 0.82), RepertoireNote(6, 0.5, 0.86),
                    RepertoireNote(8, 1.5, 0.92), RepertoireNote(6, 0.5, 0.82)
                ]),
                RepertoireMeasure(id: 2, sectionLabel: "Tensão · Hijaz em Fá", hint: "Subida ao B♭ e retorno sobre a 4ª diminuta.", notes: [
                    RepertoireNote(6, 0.5, 0.84), RepertoireNote(8, 0.5, 0.88), RepertoireNote(14, 1.0, 0.90),
                    RepertoireNote(16, 0.5, 0.86), RepertoireNote(14, 0.5, 0.84), RepertoireNote(8, 1.0, 0.88)
                ]),
                RepertoireMeasure(id: 3, sectionLabel: "Lamento · Centro", hint: "Oscilação expressiva entre Fá e Sol bemol.", notes: [
                    RepertoireNote(8, 1.0, 0.90), RepertoireNote(6, 0.5, 0.82), RepertoireNote(8, 0.5, 0.86),
                    RepertoireNote(6, 1.0, 0.84), RepertoireNote(3, 1.0, 0.82)
                ]),
                RepertoireMeasure(id: 4, sectionLabel: "Cadência · Qarar", hint: "Pouso suave em Ré com ressonância aberta.", notes: [
                    RepertoireNote(6, 0.5, 0.84), RepertoireNote(3, 1.0, 0.82), RepertoireNote(0, 2.5, 0.92)
                ])
            ]
        ),
        RepertoirePiece(
            id: "samai_kurd",
            title: "Sama'i Kurd",
            composer: "Tatyos Efendi (Estilo)",
            form: "Sama'i (10/8)",
            maqamId: "kurd",
            rootQ: 4, // D
            iqaId: "samai_thaqil",
            bpm: 94,
            summary: "Fraseado lírico em Maqam Kurd, perfeito para transitar entre o braço fretless e o FretLab.",
            measures: [
                RepertoireMeasure(id: 1, sectionLabel: "Khana 1 · Kurd", hint: "Destaque o semitom inicial D → E♭ (2q).", notes: [
                    RepertoireNote(0, 1.0, 0.90), RepertoireNote(2, 0.5, 0.82), RepertoireNote(6, 0.5, 0.86),
                    RepertoireNote(10, 1.0, 0.90), RepertoireNote(6, 1.0, 0.84), RepertoireNote(2, 1.0, 0.80)
                ]),
                RepertoireMeasure(id: 2, sectionLabel: "Khana 1 · Expansão", hint: "Abertura no 5º grau (A) e 7º menor (C).", notes: [
                    RepertoireNote(10, 0.5, 0.84), RepertoireNote(14, 1.0, 0.92), RepertoireNote(16, 0.5, 0.86),
                    RepertoireNote(20, 1.0, 0.90), RepertoireNote(14, 1.0, 0.86), RepertoireNote(10, 1.0, 0.82)
                ]),
                RepertoireMeasure(id: 3, sectionLabel: "Taslim · Frase", hint: "Movimento contínuo descendente em terças.", notes: [
                    RepertoireNote(14, 0.5, 0.88), RepertoireNote(10, 0.5, 0.84), RepertoireNote(14, 0.5, 0.86),
                    RepertoireNote(10, 0.5, 0.82), RepertoireNote(6, 1.0, 0.84), RepertoireNote(2, 1.0, 0.80), RepertoireNote(0, 1.0, 0.88)
                ]),
                RepertoireMeasure(id: 4, sectionLabel: "Taslim · Final", hint: "Resolução direta E♭ → D.", notes: [
                    RepertoireNote(6, 0.5, 0.84), RepertoireNote(2, 1.0, 0.82), RepertoireNote(0, 2.5, 0.94)
                ])
            ]
        ),
        RepertoirePiece(
            id: "pesrev_segah",
            title: "Peşrev Segah",
            composer: "Repertório Clássico Otomano",
            form: "Peşrev (8/4)",
            maqamId: "sikah",
            rootQ: 7, // E half-flat
            iqaId: "masmudi_kabir",
            bpm: 82,
            summary: "Peça meditativa centrada na tônica neutra Sikah (E♭½), ideal para afinação no Melograph.",
            measures: [
                RepertoireMeasure(id: 1, sectionLabel: "Khana 1 · Sikah", hint: "Estabilize a tônica neutra E♭½ antes de subir ao Sol.", notes: [
                    RepertoireNote(0, 1.5, 0.92), RepertoireNote(3, 0.5, 0.84), RepertoireNote(7, 1.0, 0.90),
                    RepertoireNote(10, 1.0, 0.86)
                ]),
                RepertoireMeasure(id: 2, sectionLabel: "Khana 1 · Ramo", hint: "Giro expressivo sobre o 4º e 5º graus do Sikah.", notes: [
                    RepertoireNote(7, 0.5, 0.86), RepertoireNote(10, 0.5, 0.88), RepertoireNote(14, 1.0, 0.92),
                    RepertoireNote(10, 1.0, 0.86), RepertoireNote(7, 1.0, 0.84)
                ]),
                RepertoireMeasure(id: 3, sectionLabel: "Teslim · Arco", hint: "Descida cadencial suave para a tônica neutra.", notes: [
                    RepertoireNote(10, 0.5, 0.86), RepertoireNote(7, 0.5, 0.84), RepertoireNote(3, 1.0, 0.82),
                    RepertoireNote(7, 0.5, 0.86), RepertoireNote(3, 0.5, 0.80), RepertoireNote(0, 1.0, 0.92)
                ]),
                RepertoireMeasure(id: 4, sectionLabel: "Teslim · Qarar", hint: "Sustentação final em E♭½ com mínima oscilação.", notes: [
                    RepertoireNote(3, 1.0, 0.82), RepertoireNote(0, 3.0, 0.95)
                ])
            ]
        )
    ]

    public static func piece(id: String) -> RepertoirePiece {
        pieces.first { $0.id == id } ?? pieces[0]
    }
}
