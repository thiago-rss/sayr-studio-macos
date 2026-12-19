import Foundation

// MARK: - Sayr Studio v36.0 — Vocal Companion 24-TET & Microtonal Vocal Pedagogy Engine

public enum VocalRegister: String, CaseIterable, Identifiable, Codable, Sendable {
    case bass
    case baritone
    case tenor
    case contralto
    case mezzo
    case soprano

    public var id: String { rawValue }

    public var label: String {
        switch self {
        case .bass: return "Baixo"
        case .baritone: return "Barítono"
        case .tenor: return "Tenor"
        case .contralto: return "Contralto"
        case .mezzo: return "Mezzo-Soprano"
        case .soprano: return "Soprano"
        }
    }

    public var shortLabel: String {
        switch self {
        case .bass: return "Baixo"
        case .baritone: return "Barítono"
        case .tenor: return "Tenor"
        case .contralto: return "Contralto"
        case .mezzo: return "Mezzo"
        case .soprano: return "Soprano"
        }
    }

    public var rangeLabel: String {
        switch self {
        case .bass: return "E2–E4"
        case .baritone: return "A2–A4"
        case .tenor: return "C3–C5"
        case .contralto: return "F3–F5"
        case .mezzo: return "A3–A5"
        case .soprano: return "C4–C6"
        }
    }

    public var passaggioLabel: String {
        switch self {
        case .bass: return "A3–D4"
        case .baritone: return "C4–F4"
        case .tenor: return "D4–G4"
        case .contralto: return "G4–C5"
        case .mezzo: return "A4–E5"
        case .soprano: return "C5–F#5"
        }
    }

    /// 24-TET quarter-tone coordinates where C0 = 24, C1 = 48, C2 = 72, C3 = 96, C4 = 120, C5 = 144, C6 = 168.
    public var minQ: Int {
        switch self {
        case .bass: return 80       // E2
        case .baritone: return 90   // A2
        case .tenor: return 96      // C3
        case .contralto: return 106 // F3
        case .mezzo: return 114     // A3
        case .soprano: return 120   // C4
        }
    }

    public var maxQ: Int {
        switch self {
        case .bass: return 128      // E4
        case .baritone: return 138  // A4
        case .tenor: return 144     // C5
        case .contralto: return 154 // F5
        case .mezzo: return 162     // A5
        case .soprano: return 168   // C6
        }
    }

    public var passaggioLowQ: Int {
        switch self {
        case .bass: return 114      // A3
        case .baritone: return 120  // C4
        case .tenor: return 124     // D4
        case .contralto: return 134 // G4
        case .mezzo: return 138     // A4
        case .soprano: return 144   // C5
        }
    }

    public var passaggioHighQ: Int {
        switch self {
        case .bass: return 124      // D4
        case .baritone: return 130  // F4
        case .tenor: return 134     // G4
        case .contralto: return 144 // C5
        case .mezzo: return 152     // E5
        case .soprano: return 156   // F#5
        }
    }

    public var comfortableCenterQ: Int {
        (minQ + maxQ) / 2
    }

    /// Returns the absolute 24-TET quarter-tone for `rootQ` (0..23) transposed into the comfortable lower-middle octave of this vocal register.
    public func octaveAlignedRootQ(rootQ: Int) -> Int {
        let pc = ((rootQ % 24) + 24) % 24
        let targetLow = minQ + 6 // leave a bit of breathing room above bottom note
        var q = 72 + pc          // start at C2 + pc
        while q < targetLow { q += 24 }
        while q + 16 > maxQ && q - 24 >= minQ { q -= 24 }
        return q
    }

    public var voiceDescription: String {
        switch self {
        case .bass: return "Fundações graves e ressonância de peito; ideal para drones profundos e Qarar firme."
        case .baritone: return "Centro quente e versátil; excelente controle em graus neutros no registro médio."
        case .tenor: return "Brilho médio-agudo; atenção à transição do passaggio ao subir para o Ghammaz."
        case .contralto: return "Cor aveludada e estável no centro-grave; grande clareza para células de Jins."
        case .mezzo: return "Equilíbrio entre calor central e agilidade superior; passagem suave em A4–E5."
        case .soprano: return "Projeção aguda e clareza harmônica; reduza o vibrato ao cravar quartos de tom."
        }
    }
}

public enum VocalExerciseKind: String, CaseIterable, Identifiable, Codable, Sendable {
    case unisonHold
    case jinsCell
    case neutralInterval
    case ghammazLeap
    case controlledPortamento
    case callAndResponse

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .unisonHold: return "Sustentação (Straight Tone)"
        case .jinsCell: return "Célula de Jins (3–4 graus)"
        case .neutralInterval: return "Quartos de Tom (3/4 & 5/4)"
        case .ghammazLeap: return "Salto e Repouso no Ghammaz"
        case .controlledPortamento: return "Portamento Controlado"
        case .callAndResponse: return "Chamada & Resposta"
        }
    }

    public var shortLabel: String {
        switch self {
        case .unisonHold: return "Uníssono"
        case .jinsCell: return "Jins"
        case .neutralInterval: return "Neutros"
        case .ghammazLeap: return "Ghammaz"
        case .controlledPortamento: return "Portamento"
        case .callAndResponse: return "Chamada"
        }
    }

    public var subtitle: String {
        switch self {
        case .unisonHold: return "Crave a tônica e o grau característico sem vibrato excessivo."
        case .jinsCell: return "Suba e desça os 4 primeiros graus do modo na sua tessitura."
        case .neutralInterval: return "Alterne tônica, 2º grau e grau microtonal (-50¢) longe do 12-TET."
        case .ghammazLeap: return "Salte da tônica ao Ghammaz (dominante) e resolva descendo."
        case .controlledPortamento: return "Deslize em passos de 50¢ sentindo a transição entre graus."
        case .callAndResponse: return "Ouça a frase na sua oitava e repita no microfone para receber o veredito."
        }
    }

    public var stepDurationSec: Double {
        switch self {
        case .unisonHold: return 1.15
        case .jinsCell: return 0.56
        case .neutralInterval: return 0.68
        case .ghammazLeap: return 0.64
        case .controlledPortamento: return 0.34
        case .callAndResponse: return 0.52
        }
    }

    /// Generates an octave-aligned 24-TET sequence for the selected vocal register and active scale/maqam.
    public func buildSequence(rootQ: Int, steps24: [Int], ghammazQ: Int = 14, register: VocalRegister) -> [Int] {
        let base = register.octaveAlignedRootQ(rootQ: rootQ)
        let steps = (steps24.isEmpty ? [0, 4, 7, 10, 14, 18, 21] : steps24)
            .filter { $0 >= 0 && $0 <= 24 }
        let ghammaz = ghammazQ > 0 ? ghammazQ : (steps.contains(14) ? 14 : (steps.contains(10) ? 10 : 14))
        let microDegree = steps.first(where: { $0 % 2 != 0 }) ?? (steps.count > 2 ? steps[2] : 7)

        let rel: [Int]
        switch self {
        case .unisonHold:
            rel = [0, 0, microDegree, microDegree, 0]
        case .jinsCell:
            let lower = Array(steps.prefix(4))
            rel = lower + lower.dropLast().reversed()
        case .neutralInterval:
            let deg2 = steps.count > 1 ? steps[1] : 4
            rel = [0, deg2, microDegree, deg2, microDegree, 0]
        case .ghammazLeap:
            let deg3 = steps.count > 2 ? steps[2] : 7
            let deg2 = steps.count > 1 ? steps[1] : 4
            rel = [0, ghammaz, deg3, deg2, 0]
        case .controlledPortamento:
            let target = min(14, max(4, microDegree))
            let up = Array(0...target)
            rel = up + [target, 0]
        case .callAndResponse:
            let lower = Array(steps.prefix(4))
            let peak = lower.last ?? ghammaz
            rel = [0, lower.count > 1 ? lower[1] : 4, peak, lower.count > 2 ? lower[2] : 7, 0]
        }

        return rel.map { base + $0 }
    }
}

public struct VocalMicrotonalChapter: Identifiable, Hashable, Sendable {
    public let id: String
    public let number: Int
    public let title: String
    public let subtitle: String
    public let summary: String
    public let keyTakeaways: [String]
    public let practiceDrill: VocalExerciseKind
    public let recommendedMaqamId: String
    public let recommendedTip: String
}

public enum VocalMicrotonalLibrary {
    public static let chapters: [VocalMicrotonalChapter] = [
        VocalMicrotonalChapter(
            id: "vocal_01_decondition",
            number: 1,
            title: "Descondicionando o Ouvido 12-TET",
            subtitle: "Por que o piano não basta para o canto microtonal",
            summary: "O piano temperado divide a oitava em 12 degraus rígidos de 100 cents. Quando o cantor estuda maqam ao piano, a memória muscular puxa automaticamente terças neutras (350¢) para terças menores (300¢) ou maiores (400¢). Usar Drone contínuo 3:2 + referência vocal 24-TET substitui o teclado por um ambiente acústico livre de grade fixa.",
            keyTakeaways: [
                "Ligue sempre o Drone 3:2 na sua tessitura antes de cantar qualquer grau microtonal.",
                "Ouça o batimento acústico diminuir quando sua voz encaixa na razão natural do intervalo.",
                "Evite pensar em 'nota desafinada': cada quarto de tom é um centro gravitacional próprio."
            ],
            practiceDrill: .unisonHold,
            recommendedMaqamId: "rast",
            recommendedTip: "Cante a tônica em vogal 'u' fechada e depois abra para 'a' ao subir ao 3º grau neutro (Sikah)."
        ),
        VocalMicrotonalChapter(
            id: "vocal_02_straight_tone",
            number: 2,
            title: "Voz Reta vs. Vibrato nos Quartos de Tom",
            subtitle: "Estabilidade de pitch antes da ornamentação",
            summary: "Um vibrato operático largo (±45¢ a ±70¢) atravessa literalmente a fronteira de um quarto de tom (50¢), mascarando a identidade do modo. No estudo microtonal, o primeiro passo é sustentar cada grau em voz reta (straight tone) dentro da faixa de ±15¢ no Rolo Óptico, liberando um vibrato estreito apenas no fim das notas longas.",
            keyTakeaways: [
                "Mantenha o traço óptico contínuo e verde (±15¢) por pelo menos 2 segundos em cada nota.",
                "Observe no Melograph se o centro da oscilação está acima ou abaixo da linha alvo.",
                "Adicione vibrato suave somente após estabilizar o ataque e o corpo da nota."
            ],
            practiceDrill: .unisonHold,
            recommendedMaqamId: "bayati",
            recommendedTip: "No Maqam Bayati, o 2º grau (D♭½ em C ou E♭½ em D) exige apoio abdominal leve sem empurrar a laringe."
        ),
        VocalMicrotonalChapter(
            id: "vocal_03_neutral_degrees",
            number: 3,
            title: "Fisiologia dos Graus Neutros",
            subtitle: "Mapeando Rast, Bayati, Sikah e Saba na voz",
            summary: "Os intervalos de 3/4 de tom (150¢) e 5/4 de tom (250¢) criam cores expressivas únicas. Na voz, o segredo não é 'calcular cents', mas ancorar cada grau neutro em relação aos dois pilares estáveis vizinhos: a Tônica (Qarar) abaixo e a Quarta/Quinta (Ghammaz) acima.",
            keyTakeaways: [
                "Em Bayati, sinta o 2º grau neutro gravitando suavemente em direção à Tônica na descida.",
                "Em Rast, a terça neutra (350¢) soa luminosa e aberta na subida, e levemente mais contida na descida.",
                "Em Saba, o 4º grau rebaixado cria uma tensão íntima que pede resolução imediata no 3º grau."
            ],
            practiceDrill: .neutralInterval,
            recommendedMaqamId: "sikah",
            recommendedTip: "Alterne o exercício de Quartos de Tom entre Rast e Bayati para sentir a diferença entre 3º e 2º graus neutros."
        ),
        VocalMicrotonalChapter(
            id: "vocal_04_passaggio",
            number: 4,
            title: "Passaggio e Estabilidade Microtonal",
            subtitle: "Mantendo a afinação na transição de registro",
            summary: "Ao cruzar a zona de passaggio (marcada como faixa translúcida no Rolo Óptico), mudanças de cobertura vocálica e pressão subglótica costumam desviar a entonação em +15¢ a +30¢. Antecipar o arredondamento da vogal dois semitons antes do passaggio preserva a precisão microtonal.",
            keyTakeaways: [
                "Identifique no Rolo Óptico onde a faixa de passaggio cruza o Ghammaz do seu Maqam.",
                "Se o grau neutro cair dentro do passaggio, reduza o volume em 20% e arredonde a vogal.",
                "Transponha a Tônica 1 ou 2 tons abaixo se o objetivo for automatizar o ouvido antes da técnica aguda."
            ],
            practiceDrill: .ghammazLeap,
            recommendedMaqamId: "hijaz",
            recommendedTip: "Use o seletor de registro vocal para ver sua faixa exata de passaggio projetada na grade."
        ),
        VocalMicrotonalChapter(
            id: "vocal_05_attack_breath",
            number: 5,
            title: "Respiração, Apoio e Ataque Sem Scoop",
            subtitle: "Eliminando escorregões involuntários no início da frase",
            summary: "Muitos cantores iniciam notas 30¢–60¢ abaixo do alvo ('scoop') e corrigem depois. No canto modal, o portamento é um recurso expressivo deliberado — nunca um acidente. O Rolo Óptico expõe imediatamente se o início do traço nasce reto na linha ou curvado por baixo.",
            keyTakeaways: [
                "Ouça mentalmente o grau alvo durante a inspiração (audição interna) antes de emitir som.",
                "Pratique ataques limpos com consoantes suaves ('n', 'm', 'l') em células curtas de Jins.",
                "Use o modo Chamada & Resposta para comparar seu ataque com a linha pura do DSP."
            ],
            practiceDrill: .jinsCell,
            recommendedMaqamId: "nahawand",
            recommendedTip: "Observe o primeiro 0,2s de cada traço no Rolo Óptico: busque uma entrada limpa e horizontal."
        ),
        VocalMicrotonalChapter(
            id: "vocal_06_ornamentation",
            number: 6,
            title: "Ornamentação Vocal Modal (Tahrir, Urab & Qafla)",
            subtitle: "Expressividade que nasce da entonação sólida",
            summary: "Ornamentos vocais tradicionais — como o glissando cadencial (portamento), os pequenos giros melismáticos (urab) e o encerramento resoluto na tônica (qafla) — só ganham força emocional quando o ouvinte reconhece claramente os graus estruturais de saída e chegada.",
            keyTakeaways: [
                "Domine primeiro a frase nua em voz reta; só então adicione o portamento entre graus.",
                "Na Qafla (cadência final), desacelere suavemente e pouse firme no centro da Tônica.",
                "Use o fluxo Estudo de Gravação (A–B em 70%) para imitar um mestre em camada dupla."
            ],
            practiceDrill: .controlledPortamento,
            recommendedMaqamId: "saba",
            recommendedTip: "Pratique o Portamento Controlado em 70–85 BPM e depois grave uma frase livre no Espelho de Frase."
        )
    ]

    public static func chapter(id: String) -> VocalMicrotonalChapter {
        chapters.first(where: { $0.id == id }) ?? chapters[0]
    }
}

public struct PhraseDegreeDiagnostic: Identifiable, Hashable, Sendable {
    public let id: Int
    public let noteLabel: String
    public let relativeQ: Int
    public let avgCents: Double
    public let sampleCount: Int
    public let inTunePct: Int
}

public struct PhraseIntonationVerdict: Sendable {
    public let totalSamples: Int
    public let accuracyPct: Int
    public let avgAbsCents: Double
    public let headline: String
    public let actionableTip: String
    public let worstDegree: PhraseDegreeDiagnostic?
    public let degreeBreakdown: [PhraseDegreeDiagnostic]
}

public enum SayrVocalCompanionEngine {
    /// Analyzes a captured melodic/vocal phrase and returns a concise, musician-friendly verdict
    /// pinpointing the exact degree that drifted most from the active Maqam/Scale.
    public static func analyzePhrase(
        samples: [PitchSample],
        steps24: [Int],
        entityShortName: String,
        rootQ: Int
    ) -> PhraseIntonationVerdict {
        guard !samples.isEmpty else {
            return PhraseIntonationVerdict(
                totalSamples: 0,
                accuracyPct: 0,
                avgAbsCents: 0,
                headline: "Aguardando frase",
                actionableTip: "Ative o microfone e cante ou toque uma frase de 4 a 12 segundos.",
                worstDegree: nil,
                degreeBreakdown: []
            )
        }

        let inTuneCount = samples.filter { abs($0.centsDeviation) <= 15.0 }.count
        let accuracyPct = Int(round(Double(inTuneCount) / Double(samples.count) * 100.0))
        let avgAbs = samples.reduce(0.0) { $0 + abs($1.centsDeviation) } / Double(samples.count)

        let scaleSteps = Set(steps24.isEmpty ? [0, 4, 7, 10, 14, 18, 21] : steps24)
        var buckets: [Int: (sumCents: Double, count: Int, inTune: Int)] = [:]

        for s in samples {
            let nearestQ = Int(round(s.quarterTone))
            let relQ = ((nearestQ - rootQ) % 24 + 24) % 24
            // Snap to nearest scale step within 1 quarter-tone if possible
            let targetRel = scaleSteps.contains(relQ) ? relQ : (scaleSteps.min(by: { abs($0 - relQ) < abs($1 - relQ) }) ?? relQ)
            var b = buckets[targetRel] ?? (0.0, 0, 0)
            b.sumCents += s.centsDeviation
            b.count += 1
            if abs(s.centsDeviation) <= 15.0 { b.inTune += 1 }
            buckets[targetRel] = b
        }

        let breakdown: [PhraseDegreeDiagnostic] = buckets
            .filter { $0.value.count >= 2 }
            .map { relQ, info in
                let absPC = ((rootQ + relQ) % 24 + 24) % 24
                let lbl = MicrotonalTheory.pitchClassLabel(forQuarterTone: absPC)
                let avg = info.sumCents / Double(info.count)
                let pct = Int(round(Double(info.inTune) / Double(info.count) * 100.0))
                return PhraseDegreeDiagnostic(
                    id: relQ,
                    noteLabel: lbl,
                    relativeQ: relQ,
                    avgCents: avg,
                    sampleCount: info.count,
                    inTunePct: pct
                )
            }
            .sorted { abs($0.avgCents) > abs($1.avgCents) }

        let worst = breakdown.first
        let headline: String
        let tip: String

        if let w = worst, abs(w.avgCents) >= 12.0 {
            let dir = w.avgCents > 0 ? "alto" : "baixo"
            let sign = w.avgCents > 0 ? "+" : ""
            headline = "\(w.noteLabel) ficou \(sign)\(Int(round(w.avgCents)))¢ \(dir) (\(w.sampleCount) amostras)"
            if w.relativeQ % 2 != 0 {
                tip = w.avgCents > 0
                    ? "Grau microtonal tendeu para cima — ouça o Drone 3:2 e relaxe levemente a emissão."
                    : "Grau microtonal caiu abaixo do centro — sustente o apoio antes de atacar \(w.noteLabel)."
            } else {
                tip = w.avgCents > 0
                    ? "Mire um pouco abaixo ao abordar \(w.noteLabel) e evite tensão no ataque."
                    : "Sustente o apoio respiratório para manter \(w.noteLabel) centrado no alvo."
            }
        } else if accuracyPct >= 80 {
            headline = "Frase cravada · \(accuracyPct)% dentro de ±15¢"
            tip = "Excelente estabilidade em \(entityShortName). Experimente gravar sobre o Iqa' ou enviar para o Motif."
        } else {
            headline = "Estabilidade moderada · \(accuracyPct)% em ±15¢"
            tip = "Reduza a velocidade da frase e sustente cada grau por 2 segundos com o Drone ativo."
        }

        return PhraseIntonationVerdict(
            totalSamples: samples.count,
            accuracyPct: accuracyPct,
            avgAbsCents: avgAbs,
            headline: headline,
            actionableTip: tip,
            worstDegree: worst,
            degreeBreakdown: Array(breakdown.prefix(5))
        )
    }
}
