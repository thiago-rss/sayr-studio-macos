import Foundation

// MARK: - Curated .sayrpack/v3 Community Packs (1:1 Parity with sayr-audio-labs/packs/)

public struct SayrCommunityPackPreset: Identifiable, Sendable {
    public let id: String
    public let level: String
    public let title: String
    public let description: String
    public let maqamId: String
    public let maqamLabel: String
    public let rootQ: Int
    public let a4Hz: Double
    public let temperamentId: String
    public let temperamentLabel: String
    public let iqaId: String
    public let iqaLabel: String
    public let bpm: Int
    public let studios: [PortalKind]
    public let steps: [SayrPackTrailStep]

    public func toBundle() -> SayrPackBundle {
        let proj = SayrProjectDocument(
            title: title,
            maqamId: maqamId,
            rootQuarterTone: rootQ,
            a4Hz: a4Hz,
            temperament: SayrPackCodec.normalizeTemperamentId(temperamentId),
            timbre: "oud",
            customEDO: 24,
            iqaId: SayrPackCodec.normalizeIqaId(iqaId),
            bpm: bpm,
            swingAmount: 0.0,
            fxRack: SayrFXRackSettings(),
            atmosphere: SoundBodyAtmosphere.obsidianGold.rawValue,
            arranger: IqaSectionArranger(),
            customCentsTable: []
        )
        let trail = SayrPackTrail(
            title: title,
            teacher: "Sayr Audio Labs",
            description: description,
            steps: steps
        )
        return SayrPackBundle(
            title: title,
            project: proj,
            originPlatform: "sayr-audio-labs",
            trail: trail
        )
    }
}

public enum SayrCommunityPacksCatalog {
    public static let all: [SayrCommunityPackPreset] = [
        SayrCommunityPackPreset(
            id: "rast-cairo-six-courses",
            level: "Intermediário",
            title: "Rast no Cairo · 6 Ordens Fechadas & Afinação YIN",
            description: "Sequência progressiva de 3 etapas: mapeamento das 6 ordens no Oud Visualizer, verificação do Mi meio-bemol (+10c Cairo) no Melograph e prática sobre Maqsum 4/4.",
            maqamId: "rast",
            maqamLabel: "Rast (C)",
            rootQ: 0,
            a4Hz: 440.0,
            temperamentId: "cairo",
            temperamentLabel: "Cairo",
            iqaId: "maqsum",
            iqaLabel: "Maqsum 4/4",
            bpm: 96,
            studios: [.oud, .melograph, .iqa],
            steps: [
                SayrPackTrailStep(
                    studio: "oud",
                    title: "Posições Fechadas de Rast nas 6 Ordens",
                    lessonId: "ch27_l1",
                    entityId: "rast",
                    rootQ: 0,
                    bpm: 84,
                    temperamentId: "cairo",
                    rhythmId: "maqsum",
                    toleranceCents: nil,
                    goal: "Tocar o Jins Rast (C-D-Ehb-F-G) sem depender de cordas soltas, mantendo estabilidade na 3ª neutra."
                ),
                SayrPackTrailStep(
                    studio: "melograph",
                    title: "Calibração Óptica do Mi Meio-Bemol (Cairo +10c)",
                    lessonId: nil,
                    entityId: "rast",
                    rootQ: 0,
                    bpm: 84,
                    temperamentId: "cairo",
                    rhythmId: nil,
                    toleranceCents: 15,
                    goal: "Sustentar Ehb4 e Bhb4 com desvio médio inferior a 15 cents no traçador YIN."
                ),
                SayrPackTrailStep(
                    studio: "iqa",
                    title: "Fraseado sobre Maqsum 4/4",
                    lessonId: nil,
                    entityId: "rast",
                    rootQ: 0,
                    bpm: 96,
                    temperamentId: "cairo",
                    rhythmId: "maqsum",
                    toleranceCents: nil,
                    goal: "Articular cadências de Jins Rast apoiadas nos acentos Dum-Tak do Maqsum."
                )
            ]
        ),
        SayrCommunityPackPreset(
            id: "bayati-dulab-risha",
            level: "Fundamentos",
            title: "Bayati Dulab & Dinâmica de Risha",
            description: "Estudo de Dulab tradicional em Maqam Bayati (Ré) trabalhando a 2ª neutra (Mi meio-bemol), articulação de Risha alternada e groove Baladi 4/4.",
            maqamId: "bayati",
            maqamLabel: "Bayati (D)",
            rootQ: 4,
            a4Hz: 440.0,
            temperamentId: "tet24",
            temperamentLabel: "24-TET",
            iqaId: "baladi",
            iqaLabel: "Baladi 4/4",
            bpm: 92,
            studios: [.oud, .melograph, .iqa],
            steps: [
                SayrPackTrailStep(
                    studio: "oud",
                    title: "Estrutura de Dulab em Bayati (Ré)",
                    lessonId: "ch27_l2",
                    entityId: "bayati",
                    rootQ: 4,
                    bpm: 88,
                    temperamentId: "tet24",
                    rhythmId: "baladi",
                    toleranceCents: nil,
                    goal: "Executar o motivo de abertura em Jins Bayati (D-Ehb-F-G) e resolver com clareza na tônica."
                ),
                SayrPackTrailStep(
                    studio: "melograph",
                    title: "Verificação da 2ª Neutra (Ehb) e Ghammaz (G)",
                    lessonId: nil,
                    entityId: "bayati",
                    rootQ: 4,
                    bpm: 88,
                    temperamentId: "tet24",
                    rhythmId: nil,
                    toleranceCents: 18,
                    goal: "Evitar a tendência de baixar Ehb para Eb temperado nas frases descendentes."
                ),
                SayrPackTrailStep(
                    studio: "iqa",
                    title: "Sustentação Rítmica em Baladi 4/4",
                    lessonId: nil,
                    entityId: "bayati",
                    rootQ: 4,
                    bpm: 92,
                    temperamentId: "tet24",
                    rhythmId: "baladi",
                    toleranceCents: nil,
                    goal: "Acompanhar o pulso duplo de Dum do Baladi mantendo o Risha relaxado."
                )
            ]
        ),
        SayrCommunityPackPreset(
            id: "nawa-athar-taqsim-4acts",
            level: "Avançado",
            title: "Nawa Athar · Taqsim em 4 Atos & Sayr Modulador",
            description: "Arquitetura de improvisação modal (Taqsim) em Nawa Athar (Dó) cobrindo Istihlal, ascensão ao Ghammaz, modulação (Intiqal) e retorno ao Qarar.",
            maqamId: "nawa_athar",
            maqamLabel: "Nawa Athar (C)",
            rootQ: 0,
            a4Hz: 440.0,
            temperamentId: "tet24",
            temperamentLabel: "24-TET",
            iqaId: "wahda",
            iqaLabel: "Wahda 4/4",
            bpm: 72,
            studios: [.oud, .microlab, .melograph],
            steps: [
                SayrPackTrailStep(
                    studio: "oud",
                    title: "Taqsim em 4 Atos: Istihlal, Ghammaz, Intiqal e Qafla",
                    lessonId: "ch27_l3",
                    entityId: "nawa_athar",
                    rootQ: 0,
                    bpm: 72,
                    temperamentId: "tet24",
                    rhythmId: "wahda",
                    toleranceCents: nil,
                    goal: "Construir frases respiradas com pausas (Waqfa) destacando as segundas aumentadas Eb-F# e Ab-B."
                ),
                SayrPackTrailStep(
                    studio: "microlab",
                    title: "Análise Intervalar e Consonância de Nawa Athar",
                    lessonId: nil,
                    entityId: "nawa_athar",
                    rootQ: 0,
                    bpm: 72,
                    temperamentId: "tet24",
                    rhythmId: nil,
                    toleranceCents: nil,
                    goal: "Comparar a tensão melódica das duas segundas aumentadas no espectro e no teclado 24-TET."
                ),
                SayrPackTrailStep(
                    studio: "melograph",
                    title: "Registro e Revisão de Contorno (Zahfa & Vibrato)",
                    lessonId: nil,
                    entityId: "nawa_athar",
                    rootQ: 0,
                    bpm: 72,
                    temperamentId: "tet24",
                    rhythmId: nil,
                    toleranceCents: 16,
                    goal: "Gravar um Taqsim de 60 segundos e revisar a precisão dos pontos de repouso."
                )
            ]
        ),
        SayrCommunityPackPreset(
            id: "hijaz-samai-10-8",
            level: "Intermediário / DAW",
            title: "Hijaz & Sama'i Thaqil 10/8 · Ponte Web ↔ DAW",
            description: "Pack híbrido Pedagogia + Estúdio DAW em Maqam Hijaz (Ré) sobre Sama'i Thaqil (10/8 = 3+2+2+3), com temperamento 53-TET pronto para MTS-ESP e Sayr Tape AUv3.",
            maqamId: "hijaz",
            maqamLabel: "Hijaz (D)",
            rootQ: 4,
            a4Hz: 440.0,
            temperamentId: "istanbul53",
            temperamentLabel: "53-TET Turco",
            iqaId: "samai",
            iqaLabel: "Sama'i 10/8",
            bpm: 104,
            studios: [.oud, .iqa, .fretlab],
            steps: [
                SayrPackTrailStep(
                    studio: "oud",
                    title: "Transições em Compassos Ímpares (Hijaz 10/8)",
                    lessonId: "ch27_l4",
                    entityId: "hijaz",
                    rootQ: 4,
                    bpm: 104,
                    temperamentId: "istanbul53",
                    rhythmId: "samai",
                    toleranceCents: nil,
                    goal: "Acentuar a subdivisão 3+2+2+3 do Sama'i Thaqil conduzindo a frase para o Ghammaz (G)."
                ),
                SayrPackTrailStep(
                    studio: "iqa",
                    title: "Roda 360° de Sama'i Thaqil (10/8)",
                    lessonId: nil,
                    entityId: "hijaz",
                    rootQ: 4,
                    bpm: 104,
                    temperamentId: "istanbul53",
                    rhythmId: "samai",
                    toleranceCents: nil,
                    goal: "Internalizar o espaço vazio do tempo 4 e a virada final dos tempos 8-9-10."
                ),
                SayrPackTrailStep(
                    studio: "fretlab",
                    title: "Tradução do Maqam Hijaz no Braço Fretless / Microtonal",
                    lessonId: nil,
                    entityId: "hijaz",
                    rootQ: 4,
                    bpm: 104,
                    temperamentId: "istanbul53",
                    rhythmId: "samai",
                    toleranceCents: nil,
                    goal: "Exportar a escala Scala (.scl) e sincronizar MTS-ESP com os 8 plugins AUv3 na DAW."
                )
            ]
        ),
        SayrCommunityPackPreset(
            id: "kurd-basslab-fretless-groove",
            level: "Intermediário",
            title: "Kurd Fretless Groove · BassLab & Baladi 4/4",
            description: "Sequência de 3 etapas para baixistas fretless: desenho do Jins Kurd no braço sem trastes, groove sobre Baladi 4/4 e checagem de afinação nos registros graves.",
            maqamId: "kurd",
            maqamLabel: "Kurd (D)",
            rootQ: 4,
            a4Hz: 440.0,
            temperamentId: "tet24",
            temperamentLabel: "24-TET",
            iqaId: "baladi",
            iqaLabel: "Baladi 4/4",
            bpm: 92,
            studios: [.basslab, .iqa, .melograph],
            steps: [
                SayrPackTrailStep(
                    studio: "basslab",
                    title: "Mapeamento de Jins Kurd no Braço Fretless (Ré)",
                    lessonId: nil,
                    entityId: "kurd",
                    rootQ: 4,
                    bpm: 84,
                    temperamentId: "tet24",
                    rhythmId: "baladi",
                    toleranceCents: nil,
                    goal: "Articular D-Eb-F-G-A na 2ª e 3ª cordas com glissando controlado entre Eb e D."
                ),
                SayrPackTrailStep(
                    studio: "iqa",
                    title: "Groove de Baixo sobre Baladi (Masmudi Saghir 4/4)",
                    lessonId: nil,
                    entityId: "kurd",
                    rootQ: 4,
                    bpm: 92,
                    temperamentId: "tet24",
                    rhythmId: "baladi",
                    toleranceCents: nil,
                    goal: "Ancorar os ataques nos dois Dums iniciais (1 e 2) e responder com preenchimento modal no tempo 4."
                ),
                SayrPackTrailStep(
                    studio: "melograph",
                    title: "Precisão de Afinação nos Graves (YIN)",
                    lessonId: nil,
                    entityId: "kurd",
                    rootQ: 4,
                    bpm: 92,
                    temperamentId: "tet24",
                    rhythmId: nil,
                    toleranceCents: 12,
                    goal: "Sustentar D2, Eb2 e G2 com desvio inferior a 12 cents na leitura óptica."
                )
            ]
        ),
        SayrCommunityPackPreset(
            id: "saba-fretlab-microtonal-guitar",
            level: "Intermediário / Avançado",
            title: "Saba em Cordas Trasteadas · FretLab & Tonnetz",
            description: "Sequência de 3 etapas: geometria de casas e micro-bends do Saba no FretLab, inspeção de intervalos no MicroLab e validação acústica no Melograph.",
            maqamId: "saba",
            maqamLabel: "Saba (D)",
            rootQ: 4,
            a4Hz: 440.0,
            temperamentId: "tet24",
            temperamentLabel: "24-TET",
            iqaId: "wahda",
            iqaLabel: "Wahda 4/4",
            bpm: 76,
            studios: [.fretlab, .microlab, .melograph],
            steps: [
                SayrPackTrailStep(
                    studio: "fretlab",
                    title: "Posições de Maqam Saba (D-Ehb-F-Gb) no FretLab",
                    lessonId: nil,
                    entityId: "saba",
                    rootQ: 4,
                    bpm: 72,
                    temperamentId: "tet24",
                    rhythmId: "wahda",
                    toleranceCents: nil,
                    goal: "Localizar o grau Ehb (quarto de tom) e a tensão característica entre F e Gb em duas oitavas."
                ),
                SayrPackTrailStep(
                    studio: "microlab",
                    title: "Análise do Jins Saba & Jins Hijaz Superior",
                    lessonId: nil,
                    entityId: "saba",
                    rootQ: 4,
                    bpm: 76,
                    temperamentId: "tet24",
                    rhythmId: nil,
                    toleranceCents: nil,
                    goal: "Comparar a 4ª diminuta (Gb) do Saba com o grau equivalente em Bayati e exportar tabela Scala (.scl)."
                ),
                SayrPackTrailStep(
                    studio: "melograph",
                    title: "Controle de Micro-Bend no Ehb",
                    lessonId: nil,
                    entityId: "saba",
                    rootQ: 4,
                    bpm: 76,
                    temperamentId: "tet24",
                    rhythmId: nil,
                    toleranceCents: 15,
                    goal: "Executar micro-bend de 50 cents a partir de Eb alcançando Ehb estável dentro de +-15 cents."
                )
            ]
        ),
        SayrCommunityPackPreset(
            id: "sikah-microlab-53tet-ear",
            level: "Avançado",
            title: "Sikah 53-TET vs 24-TET · Treino Auditivo MicroLab",
            description: "Sequência de 3 etapas para refinar a percepção da 3ª neutra de Sikah entre escolas árabe e turca.",
            maqamId: "sikah",
            maqamLabel: "Sikah (Ehb)",
            rootQ: 7,
            a4Hz: 440.0,
            temperamentId: "istanbul53",
            temperamentLabel: "53-TET Turco",
            iqaId: "masmudi_kabir",
            iqaLabel: "Masmudi 8/4",
            bpm: 82,
            studios: [.microlab, .melograph, .oud],
            steps: [
                SayrPackTrailStep(
                    studio: "microlab",
                    title: "Comparativo 24-TET vs 53-TET (Istambul) em Sikah",
                    lessonId: nil,
                    entityId: "sikah",
                    rootQ: 7,
                    bpm: 82,
                    temperamentId: "istanbul53",
                    rhythmId: "masmudi_kabir",
                    toleranceCents: nil,
                    goal: "Alternar entre 24-TET e 53-TET no Tonnetz ouvindo o deslocamento de 1–2 kommas na tônica Sikah."
                ),
                SayrPackTrailStep(
                    studio: "melograph",
                    title: "Afinação Óptica da Tônica Mi Meio-Bemol",
                    lessonId: nil,
                    entityId: "sikah",
                    rootQ: 7,
                    bpm: 82,
                    temperamentId: "istanbul53",
                    rhythmId: nil,
                    toleranceCents: 12,
                    goal: "Entoar ou tocar Ehb-F-G-Ab-Bhb mantendo a gravidade modal na tônica neutra."
                ),
                SayrPackTrailStep(
                    studio: "oud",
                    title: "Cadência de Jins Sikah no Oud",
                    lessonId: nil,
                    entityId: "sikah",
                    rootQ: 7,
                    bpm: 82,
                    temperamentId: "istanbul53",
                    rhythmId: "masmudi_kabir",
                    toleranceCents: nil,
                    goal: "Aplicar o Jins Sikah sobre o pulso lento mantendo o caráter lírico da resolução na tônica."
                )
            ]
        ),
        SayrCommunityPackPreset(
            id: "nahawand-dream-polyrhythm-lab",
            level: "Avançado / DAW",
            title: "Nahawand & Aksak 9/8 · Laboratório Dream Suite & DAW",
            description: "Sequência de 3 etapas conectando rítmica assimétrica 9/8, síntese modal e produção microtonal com os 8 AUv3s no Sayr Studio macOS.",
            maqamId: "nahawand",
            maqamLabel: "Nahawand (C)",
            rootQ: 0,
            a4Hz: 440.0,
            temperamentId: "tet24",
            temperamentLabel: "24-TET",
            iqaId: "aksak",
            iqaLabel: "Aksak 9/8",
            bpm: 108,
            studios: [.iqa, .oud, .microlab],
            steps: [
                SayrPackTrailStep(
                    studio: "iqa",
                    title: "Ciclo Assimétrico Aksak 9/8 (2+2+2+3)",
                    lessonId: nil,
                    entityId: "nahawand",
                    rootQ: 0,
                    bpm: 108,
                    temperamentId: "tet24",
                    rhythmId: "aksak",
                    toleranceCents: nil,
                    goal: "Internalizar a subdivisão longa final (3 colcheias) antes de gravar loops polimétricos no Sayr Tape AUv3."
                ),
                SayrPackTrailStep(
                    studio: "oud",
                    title: "Motivo em Maqam Nahawand com Jins Hijaz Superior",
                    lessonId: nil,
                    entityId: "nahawand",
                    rootQ: 0,
                    bpm: 108,
                    temperamentId: "tet24",
                    rhythmId: "aksak",
                    toleranceCents: nil,
                    goal: "Construir fraseado C-D-Eb-F-G alternando resolução menor com cor de Hijaz sobre o 5º grau."
                ),
                SayrPackTrailStep(
                    studio: "microlab",
                    title: "Ponte MTS-ESP & Sayr Body / Optic na DAW",
                    lessonId: nil,
                    entityId: "nahawand",
                    rootQ: 0,
                    bpm: 108,
                    temperamentId: "tet24",
                    rhythmId: nil,
                    toleranceCents: nil,
                    goal: "Sincronizar a tabela 128 notas via MTS-ESP Master para alimentar Sayr Tape (9/8 Aksak), Sayr Body e Sayr Optic."
                )
            ]
        )
    ]
}
