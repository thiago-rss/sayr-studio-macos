import Foundation

// MARK: - MicroLab Web Theoretical & Pedagogical Database (100% Parity with Sayr MicroLab Web)
// Auto-synced from desktop-tauri/dist/studios/microlab/js/theory/{listenSeeLessons,theoryCurriculumAndGlossary,bibliographyRegistry}.js

public struct MicroLabListenSeeLesson: Identifiable, Hashable, Sendable {
    public let id: String
    public let title: String
    public let summary: String
    public let badge: String
    public let temperamentRaw: String
    public let rootPc: Int
    public let edo: Int?
    public let visualModel: String
    public let demoMidis: [Int]
    public let orientalOffsets: [Double]
    public let compareWith12TET: Bool
}

public struct MicroLabCurriculumLesson: Identifiable, Hashable, Sendable {
    public let id: String
    public let title: String
    public let summary: String
    public let temperamentRaw: String
    public let rootPc: Int
    public let scaleId: String?
    public let edo: Int?
    public let demoMidis: [Int]
}

public struct MicroLabCurriculumChapter: Identifiable, Hashable, Sendable {
    public let id: String
    public let romanNumeral: String
    public let title: String
    public let lessons: [MicroLabCurriculumLesson]
}

public struct MicroLabGlossaryTerm: Identifiable, Hashable, Sendable {
    public let id: String
    public let term: String
    public let category: String
    public let definition: String
    public let temperamentRaw: String?
    public let rootPc: Int?
}

public struct MicroLabBibliographyEntry: Identifiable, Hashable, Sendable {
    public let id: String
    public let domain: String
    public let domainLabel: String
    public let authors: String
    public let year: String
    public let title: String
    public let publisher: String
    public let note: String
}

public enum MicroLabWebDatabase {
    public static let listenSeeLessons: [MicroLabListenSeeLesson] = [
        MicroLabListenSeeLesson(
            id: "meantone_third",
            title: "Meantone vs. 12-TET (Terça Pura)",
            summary: "Toca C–E–G em Meantone 1/4-Coma: a terça maior cai para 386.3c (5/4 pura) e o batimento cai quase a 0 Hz. Use o botão A/B para comparar com o 12-TET.",
            badge: "5/4 Pure",
            temperamentRaw: "meantoneQuarter",
            rootPc: 0,
            edo: nil,
            visualModel: "piano12",
            demoMidis: [60, 64, 67],
            orientalOffsets: [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0],
            compareWith12TET: true
        ),
        MicroLabListenSeeLesson(
            id: "wolf_fifth",
            title: "A Quinta do Lobo (G#–Eb)",
            summary: "O preço das terças puras no Meantone: a quinta G#–Eb acumula o excesso de 35.7c e uiva rapidamente na Matriz de Batimentos.",
            badge: "Wolf 737.6c",
            temperamentRaw: "meantoneQuarter",
            rootPc: 0,
            edo: nil,
            visualModel: "piano12",
            demoMidis: [56, 63],
            orientalOffsets: [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0],
            compareWith12TET: true
        ),
        MicroLabListenSeeLesson(
            id: "just_triad",
            title: "Entonação Justa 5-Limit (4:5:6)",
            summary: "Tríade maior com razões inteiras exatas (1/1, 5/4 e 3/2). Observe os 3 pares zerando os batimentos simultaneamente no Astrolábio e na tabela.",
            badge: "4:5:6",
            temperamentRaw: "just5",
            rootPc: 0,
            edo: nil,
            visualModel: "piano12",
            demoMidis: [60, 64, 67],
            orientalOffsets: [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0],
            compareWith12TET: true
        ),
        MicroLabListenSeeLesson(
            id: "maqam_rast",
            title: "Maqam Rast (Terça Neutra -50c)",
            summary: "Ativa o palco de 24 teclas por oitava e o Oriental Tuner em Rast (E½b e B½b em -50c). Compare a terça neutra de 350c com a maior e a menor.",
            badge: "24-TET Rast",
            temperamentRaw: "tet24",
            rootPc: 0,
            edo: nil,
            visualModel: "tet24",
            demoMidis: [60, 64, 67],
            orientalOffsets: [0, 0, 0, 0, -50, 0, 0, 0, 0, 0, 0, -50],
            compareWith12TET: true
        ),
        MicroLabListenSeeLesson(
            id: "edo_19",
            title: "19-EDO (Meantone 1/3-Coma Fechado)",
            summary: "Divide a oitava em 19 passos de 63.16c, oferecendo terças menores quase puras (315.8c) e enarmonia distinta entre D# e Eb.",
            badge: "19-EDO",
            temperamentRaw: "tet24",
            rootPc: 0,
            edo: 19,
            visualModel: "edo_keys",
            demoMidis: [60, 66, 71],
            orientalOffsets: [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0],
            compareWith12TET: false
        ),
        MicroLabListenSeeLesson(
            id: "edo_31",
            title: "31-EDO na Grade Isomórfica (Huygens)",
            summary: "Aproxima o Meantone 1/4-Coma e a 7ª harmônica (7/4) sem nenhuma Quinta do Lobo, exibido na Grade Isomórfica Wicki-Hayden.",
            badge: "31-EDO + Iso",
            temperamentRaw: "tet24",
            rootPc: 0,
            edo: 31,
            visualModel: "isomorphic",
            demoMidis: [60, 70, 78, 85],
            orientalOffsets: [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0],
            compareWith12TET: false
        ),
        MicroLabListenSeeLesson(
            id: "makam_rast_53",
            title: "53-TET Otomano & Komas Holdrianos",
            summary: "Ativa a divisão em 53 komas Holdrianos (1 H = 22.64c) para ouvir terças e quintas quase puras da teoria otomana e comparar o desvio no Comparador A vs. B.",
            badge: "53-TET Rast",
            temperamentRaw: "istanbul53",
            rootPc: 0,
            edo: 53,
            visualModel: "piano24",
            demoMidis: [60, 69, 77, 82, 91],
            orientalOffsets: [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0],
            compareWith12TET: true
        ),
        MicroLabListenSeeLesson(
            id: "edo19_triads",
            title: "19-EDO & Terças Menores Expressivas",
            summary: "Explora o temperamento fechado de 19 divisões (Meantone 1/3-Coma) com terças menores 6/5 riquíssimas, mapeado na Grade Isomórfica.",
            badge: "19-EDO",
            temperamentRaw: "tet24",
            rootPc: 0,
            edo: 19,
            visualModel: "isomorphic",
            demoMidis: [60, 65, 71],
            orientalOffsets: [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0],
            compareWith12TET: false
        ),
        MicroLabListenSeeLesson(
            id: "werckmeister_well",
            title: "Werckmeister III — Cor das Tonalidades",
            summary: "O bom temperamento barroco elimina a Quinta do Lobo e dá personalidade acústica distinta às tonalidades próximas (C) e distantes (F#).",
            badge: "Well-Temp",
            temperamentRaw: "werckmeisterIII",
            rootPc: 0,
            edo: nil,
            visualModel: "piano12",
            demoMidis: [60, 64, 67, 72],
            orientalOffsets: [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0],
            compareWith12TET: true
        ),
        MicroLabListenSeeLesson(
            id: "septimal_7th",
            title: "Acorde Septimal Puro (4:5:6:7)",
            summary: "Abaixa a terça (-14c) e a sétima menor (-31c para 7/4 = 969c), revelando um acorde dominante perfeitamente estável sem batimentos ásperos.",
            badge: "7/4 Pure",
            temperamentRaw: "tet24",
            rootPc: 0,
            edo: nil,
            visualModel: "piano12",
            demoMidis: [60, 64, 67, 70],
            orientalOffsets: [0, 0, 0, 0, -14, 0, 0, 2, 0, 0, -31, 0],
            compareWith12TET: false
        ),
    ]

    public static let curriculumChapters: [MicroLabCurriculumChapter] = [
        MicroLabCurriculumChapter(
            id: "ch_acoustics",
            romanNumeral: "I",
            title: "Acustica, Serie Harmonica & Batimentos",
            lessons: [
                MicroLabCurriculumLesson(
                    id: "cur_h_series",
                    title: "1.1 A Serie Harmonica (1o ao 16o)",
                    summary: "Ouca como oitava (2/1), quinta (3/2), terca (5/4) e setima harmonica (7/4) nascem da fisica de uma unica corda vibrante.",
                    temperamentRaw: "just5",
                    rootPc: 0,
                    scaleId: "major",
                    edo: nil,
                    demoMidis: [48, 55, 60, 64]
                ),
                MicroLabCurriculumLesson(
                    id: "cur_beating",
                    title: "1.2 Batimentos Acusticos (Hz) na Triade",
                    summary: "Compare uma triade pura 4:5:6 (batimento proximo de 0 Hz) com o 12-TET usando a Matriz de Batimentos e o botao A/B.",
                    temperamentRaw: "just5",
                    rootPc: 0,
                    scaleId: "major",
                    edo: nil,
                    demoMidis: [60, 64, 67]
                ),
                MicroLabCurriculumLesson(
                    id: "cur_plomp",
                    title: "1.3 Curva de Consonancia Plomp–Levelt",
                    summary: "Explore os vales de consonancia sensorial no grafico e perceba como o timbre altera a rugosidade entre parciais.",
                    temperamentRaw: "meantoneQuarter",
                    rootPc: 0,
                    scaleId: "major",
                    edo: nil,
                    demoMidis: [60, 67]
                ),
            ]
        ),
        MicroLabCurriculumChapter(
            id: "ch_temperaments",
            romanNumeral: "II",
            title: "Temperamentos Historicos & Comas",
            lessons: [
                MicroLabCurriculumLesson(
                    id: "cur_pyth",
                    title: "2.1 Pitagorico & a Coma Pitagorica",
                    summary: "Empilhe quintas puras 3/2 e observe as tercas maiores brilhantes (407.8c) e o fechamento imperfeito do circulo.",
                    temperamentRaw: "pythagorean",
                    rootPc: 0,
                    scaleId: "major",
                    edo: nil,
                    demoMidis: [60, 67, 74]
                ),
                MicroLabCurriculumLesson(
                    id: "cur_meantone",
                    title: "2.2 Meantone 1/4-Coma & Quinta do Lobo",
                    summary: "O temperamento da Renascenca sacrifica 1/4 de coma por quinta para obter tercas 5/4 puras, concentrando o desvio na Quinta do Lobo.",
                    temperamentRaw: "meantoneQuarter",
                    rootPc: 0,
                    scaleId: "major",
                    edo: nil,
                    demoMidis: [56, 63]
                ),
                MicroLabCurriculumLesson(
                    id: "cur_werck",
                    title: "2.3 Werckmeister III — Cor das Tonalidades",
                    summary: "Descubra como os temperamentos bem-temperados do Barroco eliminaram o Lobo mantendo cores distintas entre C Maior e F# Maior.",
                    temperamentRaw: "werckmeisterIII",
                    rootPc: 0,
                    scaleId: "major",
                    edo: nil,
                    demoMidis: [60, 64, 67, 72]
                ),
            ]
        ),
        MicroLabCurriculumChapter(
            id: "ch_harmony",
            romanNumeral: "III",
            title: "Harmonia Modal, Voicings & Modulacao",
            lessons: [
                MicroLabCurriculumLesson(
                    id: "cur_field",
                    title: "3.1 Campo Harmonico & Qualidade das Tercas",
                    summary: "Audite os 7 acordes gerados pelo modo ativo e observe na tabela a afinacao real de cada terca e quinta.",
                    temperamentRaw: "meantoneQuarter",
                    rootPc: 0,
                    scaleId: "major",
                    edo: nil,
                    demoMidis: [48, 52, 55]
                ),
                MicroLabCurriculumLesson(
                    id: "cur_voicings",
                    title: "3.2 Inversoes, Drop-2 & Rugosidade Acustica",
                    summary: "Compare Posicao Fundamental, 1a/2a Inversoes e Drop-2 no Construtor de Acordes medindo a queda de batimentos em registros abertos.",
                    temperamentRaw: "just5",
                    rootPc: 0,
                    scaleId: "major",
                    edo: nil,
                    demoMidis: [48, 55, 64, 71]
                ),
                MicroLabCurriculumLesson(
                    id: "cur_radar",
                    title: "3.3 Radar de Modulacao & Notas Pivo",
                    summary: "Visualize destinos de alta afinidade (relativos, quintas e emprestimo modal) e module usando notas pivo comuns.",
                    temperamentRaw: "tet24",
                    rootPc: 2,
                    scaleId: "dorian",
                    edo: nil,
                    demoMidis: [50, 53, 57, 60]
                ),
            ]
        ),
        MicroLabCurriculumChapter(
            id: "ch_maqam",
            romanNumeral: "IV",
            title: "Maqam Arabe 24-TET & Microtonalidade",
            lessons: [
                MicroLabCurriculumLesson(
                    id: "cur_rast",
                    title: "4.1 Maqam Rast & a Terca Neutra (Sikah)",
                    summary: "Ative o teclado 24-TET e a Grande Pauta com semi-bemois para explorar o Jins Rast (pentacorde: 1 - 2 - 3n - 4 - 5).",
                    temperamentRaw: "tet24",
                    rootPc: 0,
                    scaleId: "maqam_rast",
                    edo: nil,
                    demoMidis: [60, 62, 64, 65, 67]
                ),
                MicroLabCurriculumLesson(
                    id: "cur_bayati",
                    title: "4.2 Maqam Bayati & a Segunda Neutra (3/4 Tom)",
                    summary: "Experimente o intervalo de 150 cents entre D e E½b no teclado de quartos de tom e nas alavancas do Oriental Tuner.",
                    temperamentRaw: "tet24",
                    rootPc: 2,
                    scaleId: "maqam_bayati",
                    edo: nil,
                    demoMidis: [62, 64, 65, 67, 69]
                ),
                MicroLabCurriculumLesson(
                    id: "cur_komas",
                    title: "4.3 24-TET vs. 53-TET (Komas Holdrianos)",
                    summary: "Use o Comparador A vs. B para traduzir desvios em cents para Komas Holdrianos da teoria otomana (22.64c/koma).",
                    temperamentRaw: "istanbul53",
                    rootPc: 0,
                    scaleId: "major",
                    edo: nil,
                    demoMidis: [60, 64, 67]
                ),
            ]
        ),
        MicroLabCurriculumChapter(
            id: "ch_xenharmonic",
            romanNumeral: "V",
            title: "Xenharmonia, EDOs & Teclado Isomorfico",
            lessons: [
                MicroLabCurriculumLesson(
                    id: "cur_32tet",
                    title: "5.1 Sistema 32-TET (37.5c por passo)",
                    summary: "Explore o manual duplo de 32 notas/oitava e a adaptacao automatica do mapeamento continuo QWERTY.",
                    temperamentRaw: "edo32",
                    rootPc: 0,
                    scaleId: "major",
                    edo: nil,
                    demoMidis: [48, 55, 60]
                ),
                MicroLabCurriculumLesson(
                    id: "cur_31edo",
                    title: "5.2 31-EDO na Grade Isomorfica (Huygens)",
                    summary: "31-EDO aproxima Meantone 1/4-Coma e a setima septimal 7/4 fechando o circulo sem nenhuma Quinta do Lobo.",
                    temperamentRaw: "tet24",
                    rootPc: 0,
                    scaleId: "major",
                    edo: nil,
                    demoMidis: [48, 52, 55]
                ),
                MicroLabCurriculumLesson(
                    id: "cur_tonnetz",
                    title: "5.3 Rede Justa 5-Limit (Tonnetz) & Scala .scl",
                    summary: "Navegue por triades justas 4:5:6 e 10:12:15 no Tonnetz e exporte sua propria afinacao em .scl/.kbm/.mid.",
                    temperamentRaw: "just5",
                    rootPc: 0,
                    scaleId: "major",
                    edo: nil,
                    demoMidis: [60, 64, 67]
                ),
            ]
        ),
    ]

    public static let glossaryTerms: [MicroLabGlossaryTerm] = [
        MicroLabGlossaryTerm(
            id: "syntonic_comma",
            term: "Coma Sintonica (81/80)",
            category: "Acustica",
            definition: "Diferenca de 21.51 cents entre a terca maior pitagorica (81/64) e a terca maior justa (5/4). Base do temperamento Meantone.",
            temperamentRaw: "meantoneQuarter",
            rootPc: nil
        ),
        MicroLabGlossaryTerm(
            id: "pyth_comma",
            term: "Coma Pitagorica",
            category: "Acustica",
            definition: "Excesso de 23.46 cents ao empilhar 12 quintas puras (3/2)^12 em comparacao a 7 oitavas puras (2^7).",
            temperamentRaw: "pythagorean",
            rootPc: nil
        ),
        MicroLabGlossaryTerm(
            id: "wolf_fifth",
            term: "Quinta do Lobo (Wolf Fifth)",
            category: "Temperamento",
            definition: "Quinta severamente desafinada (ex.: G#-Eb = 737.6c no Meantone 1/4) que absorve o erro acumulado para fechar a oitava.",
            temperamentRaw: "meantoneQuarter",
            rootPc: nil
        ),
        MicroLabGlossaryTerm(
            id: "acoustic_beating",
            term: "Batimento Acustico (Hz)",
            category: "Acustica",
            definition: "Oscilacao periodica de amplitude causada pela interferencia de duas frequencias proximas ou parciais ligeiramente desafinados.",
            temperamentRaw: "tet24",
            rootPc: nil
        ),
        MicroLabGlossaryTerm(
            id: "plomp_levelt",
            term: "Curva Plomp–Levelt",
            category: "Acustica",
            definition: "Modelo psicoacustico de rugosidade sensorial entre parciais dentro da banda critica do ouvido humano (Sethares).",
            temperamentRaw: "just5",
            rootPc: nil
        ),
        MicroLabGlossaryTerm(
            id: "just_intonation",
            term: "Entonacao Justa (JI)",
            category: "Temperamento",
            definition: "Afinacao baseada em razoes de numeros inteiros pequenos (3/2, 5/4, 7/4) produzindo harmonicos alinhados e batimento nulo.",
            temperamentRaw: "just5",
            rootPc: nil
        ),
        MicroLabGlossaryTerm(
            id: "meantone",
            term: "Meantone 1/4-Coma",
            category: "Temperamento",
            definition: "Temperamento renascentista com tercas maiores puras (5/4 = 386.3c) obtidas estreitando cada quinta em 5.38 cents.",
            temperamentRaw: "meantoneQuarter",
            rootPc: nil
        ),
        MicroLabGlossaryTerm(
            id: "well_temp",
            term: "Bem-Temperado (Werckmeister)",
            category: "Temperamento",
            definition: "Sistema irregular barroco que permite tocar nas 24 tonalidades sem Quinta do Lobo, preservando nuances proprias de cada tom.",
            temperamentRaw: "werckmeisterIII",
            rootPc: nil
        ),
        MicroLabGlossaryTerm(
            id: "holdrian_comma",
            term: "Koma Holdriano (53-TET)",
            category: "Maqam",
            definition: "Unidade da teoria otomana-turca igual a 1/53 da oitava (~22.64c): um tom maior equivale a 9 komas.",
            temperamentRaw: "just5",
            rootPc: nil
        ),
        MicroLabGlossaryTerm(
            id: "jins",
            term: "Jins (Ajnas)",
            category: "Maqam",
            definition: "Celula melodica de 3, 4 ou 5 notas (ex.: Jins Rast, Bayati, Hijaz) que forma os blocos construtivos dos Maqamat.",
            temperamentRaw: "tet24",
            rootPc: nil
        ),
        MicroLabGlossaryTerm(
            id: "maqam",
            term: "Maqam",
            category: "Maqam",
            definition: "Sistema modal melodico do Oriente Medio combinando escalas microtonais, ajnas, notas de enfase e percurso (Sayr).",
            temperamentRaw: "tet24",
            rootPc: 2
        ),
        MicroLabGlossaryTerm(
            id: "sayr",
            term: "Sayr (Percurso Melodico)",
            category: "Maqam",
            definition: "Narrativa tradicional de desenvolvimento de um Maqam: abertura, modulacoes no Ghammaz e resolucao (Qafla) no Qarar.",
            temperamentRaw: "tet24",
            rootPc: nil
        ),
        MicroLabGlossaryTerm(
            id: "qarar_ghammaz",
            term: "Qarar & Ghammaz",
            category: "Maqam",
            definition: "Qarar e a tonica de repouso do Maqam; Ghammaz e o grau pivo (geralmente 4a ou 5a) onde se conectam novos Ajnas.",
            temperamentRaw: "tet24",
            rootPc: nil
        ),
        MicroLabGlossaryTerm(
            id: "edo_tet",
            term: "N-EDO / N-TET",
            category: "Xenharmonia",
            definition: "Divisao igual da oitava em N passos logaritmicos (ex.: 19-EDO, 24-TET, 31-EDO, 32-TET).",
            temperamentRaw: "edo32",
            rootPc: nil
        ),
        MicroLabGlossaryTerm(
            id: "isomorphic",
            term: "Teclado Isomorfico",
            category: "Xenharmonia",
            definition: "Grade bidimensional (Wicki-Hayden / Harmonic Table) onde qualquer acorde ou escala mantem sempre o mesmo formato geometrico.",
            temperamentRaw: nil,
            rootPc: nil
        ),
        MicroLabGlossaryTerm(
            id: "tonnetz",
            term: "Tonnetz (Rede Harmonica)",
            category: "Harmonia",
            definition: "Mapa geometrico de quintas puras (3/2) e tercas maiores (5/4) cujos triangulos representam triades maiores e menores justas.",
            temperamentRaw: "just5",
            rootPc: nil
        ),
    ]

    public static let bibliographyEntries: [MicroLabBibliographyEntry] = [
        MicroLabBibliographyEntry(
            id: "abu_shumays_farraj_2019",
            domain: "maqam_arabic",
            domainLabel: "Maqam Árabe, Ajnas, Sayr & Repertório",
            authors: "Farraj, J. & Abu Shumays, S.",
            year: "2019",
            title: "Inside Arabic Music: Arabic Maqam Performance and Theory in the 20th Century",
            publisher: "Oxford University Press",
            note: "Referência central sobre Ajnas, Sayr, modulações no Ghammaz, Iqa'at e formas clássicas (Dulab, Sama'i, Bashraf, Taqsim)."
        ),
        MicroLabBibliographyEntry(
            id: "touma_1996",
            domain: "maqam_arabic",
            domainLabel: "Maqam Árabe, Ajnas, Sayr & Repertório",
            authors: "Touma, H. H.",
            year: "1996",
            title: "The Music of the Arabs",
            publisher: "Amadeus Press",
            note: "Panorama histórico e estrutural do Maqam, ciclos rítmicos árabes, Oud e formas vocais/instrumentais."
        ),
        MicroLabBibliographyEntry(
            id: "marcus_2007",
            domain: "maqam_arabic",
            domainLabel: "Maqam Árabe, Ajnas, Sayr & Repertório",
            authors: "Marcus, S. L.",
            year: "2007",
            title: "Music in Egypt: Experiencing Music, Expressing Culture",
            publisher: "Oxford University Press",
            note: "Estudo aprofundado da prática egípcia de Maqam, entonação regional do Cairo, Iqa'at e estética do Tarab."
        ),
        MicroLabBibliographyEntry(
            id: "racy_2003",
            domain: "maqam_arabic",
            domainLabel: "Maqam Árabe, Ajnas, Sayr & Repertório",
            authors: "Racy, A. J.",
            year: "2003",
            title: "Making Music in the Arab World: The Culture and Artistry of Tarab",
            publisher: "Cambridge University Press",
            note: "Análise etnomusicológica da improvisação Taqsim, da cadência Qafla e da escuta afetiva (Tarab)."
        ),
        MicroLabBibliographyEntry(
            id: "al_farabi_kitab",
            domain: "maqam_arabic",
            domainLabel: "Maqam Árabe, Ajnas, Sayr & Repertório",
            authors: "Al-Farabi, A. N.",
            year: "c. 950 (ed. R. d'Erlanger, 1930–1935)",
            title: "Kitab al-Musiqa al-Kabir (La Musique Arabe, Vols. I–II)",
            publisher: "Paul Geuthner",
            note: "Tratado fundacional sobre acústica do Oud, tetracordes e razões neutras de Zalzal (27/22 e 11/9)."
        ),
        MicroLabBibliographyEntry(
            id: "al_urmawi_adwar",
            domain: "maqam_arabic",
            domainLabel: "Maqam Árabe, Ajnas, Sayr & Repertório",
            authors: "Al-Urmawi, S. al-D.",
            year: "c. 1252 (ed. R. d'Erlanger, 1938)",
            title: "Kitab al-Adwar (La Musique Arabe, Vol. III)",
            publisher: "Paul Geuthner",
            note: "Sistematização clássica dos ciclos modais (Adwar) e divisões pitagóricas de 17 passos no braço do Oud."
        ),
        MicroLabBibliographyEntry(
            id: "shumays_2013",
            domain: "maqam_arabic",
            domainLabel: "Maqam Árabe, Ajnas, Sayr & Repertório",
            authors: "Abu Shumays, S.",
            year: "2013",
            title: "Maqam Analysis: A Primer",
            publisher: "Music Theory Spectrum, 35(2), pp. 235–255",
            note: "Metodologia analítica contemporânea de Ajnas, caminhos de modulação e entonação viva do Maqam."
        ),
        MicroLabBibliographyEntry(
            id: "signell_1977",
            domain: "makam_ottoman",
            domainLabel: "Sistema Otomano-Turco (53-TET) & Prática",
            authors: "Signell, K. L.",
            year: "1977 (rev. 2008)",
            title: "Makam: Modal Practice in Turkish Art Music",
            publisher: "Usul Editions / Asian Music Publications",
            note: "Estudo clássico sobre Seyir, modulação e a diferença entre a teoria AEU (53-TET) e a prática real em Istambul."
        ),
        MicroLabBibliographyEntry(
            id: "arel_1968",
            domain: "makam_ottoman",
            domainLabel: "Sistema Otomano-Turco (53-TET) & Prática",
            authors: "Arel, H. S.",
            year: "1968",
            title: "Türk Mûsıkîsi Nazariyatı Dersleri",
            publisher: "İleri Türk Mûsikîsi Konservatuvarı",
            note: "Codificação do sistema Arel–Ezgi–Uzdilek de 53 komas Holdrianos (Segâh 17 komas, Hicaz 5+12+5 komas)."
        ),
        MicroLabBibliographyEntry(
            id: "aydemir_2010",
            domain: "makam_ottoman",
            domainLabel: "Sistema Otomano-Turco (53-TET) & Prática",
            authors: "Aydemir, M.",
            year: "2010",
            title: "Turkish Music Makam Guide",
            publisher: "Pan Yayıncılık",
            note: "Guia prático de Makamlar otomanos, percursos (Seyir), formas Peşrev/Saz Semaisi e repertório de tanbur/oud."
        ),
        MicroLabBibliographyEntry(
            id: "bozkurt_2009",
            domain: "makam_ottoman",
            domainLabel: "Sistema Otomano-Turco (53-TET) & Prática",
            authors: "Bozkurt, B., Yarman, O., Karaosmanoğlu, M. K. & Akkoç, C.",
            year: "2009",
            title: "Weighing Diverse Theoretical Models on Turkish Maqam Music Against Pitch Measurements",
            publisher: "Journal of New Music Research, 38(1), pp. 45–70",
            note: "Medições acústicas empíricas de Uşşak e Segâh comparando a notação 53-TET com gravações históricas."
        ),
        MicroLabBibliographyEntry(
            id: "duffin_2007",
            domain: "temperaments_tuning",
            domainLabel: "Temperamentos Históricos, Entonação Justa, EDOs & Scala",
            authors: "Duffin, R. W.",
            year: "2007",
            title: "How Equal Temperament Ruined Harmony (and Why You Should Care)",
            publisher: "W. W. Norton",
            note: "Análise acessível das terças maiores puras (5/4), Meantone 1/4-coma, bem-temperados e o impacto do 12-TET."
        ),
        MicroLabBibliographyEntry(
            id: "barbour_1951",
            domain: "temperaments_tuning",
            domainLabel: "Temperamentos Históricos, Entonação Justa, EDOs & Scala",
            authors: "Barbour, J. M.",
            year: "1951 (repr. 2004)",
            title: "Tuning and Temperament: A Historical Survey",
            publisher: "Dover Publications",
            note: "Referência histórica padrão sobre Pitagórico, Meantone, Werckmeister III, Kirnberger, Vallotti e divisões múltiplas."
        ),
        MicroLabBibliographyEntry(
            id: "jorgensen_1991",
            domain: "temperaments_tuning",
            domainLabel: "Temperamentos Históricos, Entonação Justa, EDOs & Scala",
            authors: "Jorgensen, O. H.",
            year: "1991",
            title: "Tuning: Containing the Perfection of Eighteenth-Century Temperament",
            publisher: "Michigan State University Press",
            note: "Tabelas de batimentos em Hz, Quinta do Lobo e procedimentos práticos de temperamentos barrocos (Vallotti, Young)."
        ),
        MicroLabBibliographyEntry(
            id: "partch_1974",
            domain: "temperaments_tuning",
            domainLabel: "Temperamentos Históricos, Entonação Justa, EDOs & Scala",
            authors: "Partch, H.",
            year: "1974",
            title: "Genesis of a Music (2nd ed.)",
            publisher: "Da Capo Press",
            note: "Obra seminal sobre Entonação Justa estendida (limites 5, 7 e 11), Tonality Diamond e razões harmônicas."
        ),
        MicroLabBibliographyEntry(
            id: "gann_2019",
            domain: "temperaments_tuning",
            domainLabel: "Temperamentos Históricos, Entonação Justa, EDOs & Scala",
            authors: "Gann, K.",
            year: "2019",
            title: "The Arithmetic of Listening: Tuning Theory and History for the Impractical Musician",
            publisher: "University of Illinois Press",
            note: "Introdução clara a razões justas, 19-EDO, 31-EDO, 32-TET, Bohlen–Pierce e redes harmônicas (Tonnetz)."
        ),
        MicroLabBibliographyEntry(
            id: "huygens_1691",
            domain: "temperaments_tuning",
            domainLabel: "Temperamentos Históricos, Entonação Justa, EDOs & Scala",
            authors: "Huygens, C.",
            year: "1691",
            title: "Lettre touchant le cycle harmonique",
            publisher: "Histoire des Ouvrages des Savants",
            note: "Demonstração matemática do ciclo de 31-EDO aproximando Meantone 1/4-coma e a sétima harmônica 7/4."
        ),
        MicroLabBibliographyEntry(
            id: "op_de_coul_scala",
            domain: "temperaments_tuning",
            domainLabel: "Temperamentos Históricos, Entonação Justa, EDOs & Scala",
            authors: "Op de Coul, M.",
            year: "1992–present",
            title: "Scala Scale File Format Specification (.scl / .kbm)",
            publisher: "Huygens–Fokker Foundation",
            note: "Especificação aberta canônica dos formatos .scl e .kbm e base de intercâmbio microtonal com sintetizadores e DAWs."
        ),
        MicroLabBibliographyEntry(
            id: "helmholtz_1863",
            domain: "acoustics_psychoacoustics",
            domainLabel: "Acústica, Psicoacústica, Física de Cordas & DSP",
            authors: "Helmholtz, H. von",
            year: "1863 (trans. A. J. Ellis, 1954)",
            title: "On the Sensations of Tone as a Physiological Basis for the Theory of Music",
            publisher: "Dover Publications",
            note: "Base física da série harmônica, batimentos acústicos entre parciais, consonância e percepção de altura."
        ),
        MicroLabBibliographyEntry(
            id: "plomp_levelt_1965",
            domain: "acoustics_psychoacoustics",
            domainLabel: "Acústica, Psicoacústica, Física de Cordas & DSP",
            authors: "Plomp, R. & Levelt, W. J. M.",
            year: "1965",
            title: "Tonal Consonance and Critical Bandwidth",
            publisher: "Journal of the Acoustical Society of America, 38(4), pp. 548–560",
            note: "Artigo original da curva de rugosidade sensorial baseada na banda crítica da cóclea humana."
        ),
        MicroLabBibliographyEntry(
            id: "sethares_2005",
            domain: "acoustics_psychoacoustics",
            domainLabel: "Acústica, Psicoacústica, Física de Cordas & DSP",
            authors: "Sethares, W. A.",
            year: "2005",
            title: "Tuning, Timbre, Spectrum, Scale (2nd ed.)",
            publisher: "Springer",
            note: "Modelagem computacional de curvas de dissonância Plomp–Levelt dependentes do espectro e escalas não-oitavadas (Gamelan, Bohlen–Pierce)."
        ),
        MicroLabBibliographyEntry(
            id: "fletcher_rossing_1998",
            domain: "acoustics_psychoacoustics",
            domainLabel: "Acústica, Psicoacústica, Física de Cordas & DSP",
            authors: "Fletcher, N. H. & Rossing, T. D.",
            year: "1998",
            title: "The Physics of Musical Instruments (2nd ed.)",
            publisher: "Springer",
            note: "Física de cordas dedilhadas, tensão longitudinal, inarmonicidade (curva Railsback), ressonância simpática e tampo acústico."
        ),
        MicroLabBibliographyEntry(
            id: "cheveigne_yin_2002",
            domain: "acoustics_psychoacoustics",
            domainLabel: "Acústica, Psicoacústica, Física de Cordas & DSP",
            authors: "de Cheveigné, A. & Kawahara, H.",
            year: "2002",
            title: "YIN, a fundamental frequency estimator for speech and music",
            publisher: "Journal of the Acoustical Society of America, 111(4), pp. 1917–1930",
            note: "Algoritmo YIN de função de diferença cumulativa média usado no rastreamento microtonal em tempo real da suíte."
        ),
        MicroLabBibliographyEntry(
            id: "brailoiu_1951",
            domain: "rhythm_iqaat",
            domainLabel: "Iqa'at, Aksak, Polirritmia, Claves & Brasil",
            authors: "Brăiloiu, C.",
            year: "1951",
            title: "Le rythme aksak",
            publisher: "Revue de Musicologie, 33(99–100), pp. 71–108",
            note: "Estudo fundacional das métricas assimétricas Aksak (7/8, 9/8 2+2+2+3, 10/8 3+2+2+3) nos Bálcãs e na Turquia."
        ),
        MicroLabBibliographyEntry(
            id: "toussaint_2019",
            domain: "rhythm_iqaat",
            domainLabel: "Iqa'at, Aksak, Polirritmia, Claves & Brasil",
            authors: "Toussaint, G. T.",
            year: "2019",
            title: "The Geometry of Musical Rhythm: What Makes a \"Good\" Rhythm Good? (2nd ed.)",
            publisher: "CRC Press",
            note: "Geometria circular (rodas rítmicas 360°), claves de Son/Rumba, linha de sino Bembé 12/8, Malfuf/Tresillo e polirritmia."
        ),
        MicroLabBibliographyEntry(
            id: "arom_1991",
            domain: "rhythm_iqaat",
            domainLabel: "Iqa'at, Aksak, Polirritmia, Claves & Brasil",
            authors: "Arom, S.",
            year: "1991",
            title: "African Polyphony and Polyrhythm: Musical Structure and Methodology",
            publisher: "Cambridge University Press",
            note: "Teoria estrutural de ciclos cíclicos, pulsação isócrona, polimetria e linhas de sino afro-diaspóricas."
        ),
        MicroLabBibliographyEntry(
            id: "sandroni_2001",
            domain: "rhythm_iqaat",
            domainLabel: "Iqa'at, Aksak, Polirritmia, Claves & Brasil",
            authors: "Sandroni, C.",
            year: "2001",
            title: "Feitiço Decente: Transformações do Samba no Rio de Janeiro (1917–1933)",
            publisher: "Zahar / Editora UFRJ",
            note: "Análise rítmica do paradigma do Estácio, contrametricidade, claves brasileiras, Bossa Nova e matrizes afro-brasileiras."
        ),
        MicroLabBibliographyEntry(
            id: "andrade_1928",
            domain: "rhythm_iqaat",
            domainLabel: "Iqa'at, Aksak, Polirritmia, Claves & Brasil",
            authors: "Andrade, M. de",
            year: "1928",
            title: "Ensaio sobre a Música Brasileira",
            publisher: "Chiarato / Itatiaia",
            note: "Mapeamento do modalismo nordestino (Lídio ♭7 / escala acústica da rabeca), Baião, Maracatu e raízes ibérico-mouriscas."
        ),
        MicroLabBibliographyEntry(
            id: "farhat_1990",
            domain: "world_traditions",
            domainLabel: "Rota da Seda (Pérsia, Índia, Gamelan) & Andaluzia",
            authors: "Farhat, H.",
            year: "1990",
            title: "The Dastgāh Concept in Persian Music",
            publisher: "Cambridge University Press",
            note: "Análise de Dastgah Shur, intervalos Koron e Sori, Radif persa e articulação ornamental Tahrir."
        ),
        MicroLabBibliographyEntry(
            id: "bor_1999",
            domain: "world_traditions",
            domainLabel: "Rota da Seda (Pérsia, Índia, Gamelan) & Andaluzia",
            authors: "Bor, J. (ed.)",
            year: "1999",
            title: "The Raga Guide: A Survey of 74 Hindustani Ragas",
            publisher: "Nimbus Records / Rotterdam Conservatory",
            note: "Referência padrão sobre Thaats, Raga Bhairav, Komal Re/Dha, Meend (glissando) e Andolan (oscilação microtonal)."
        ),
        MicroLabBibliographyEntry(
            id: "clayton_2000",
            domain: "world_traditions",
            domainLabel: "Rota da Seda (Pérsia, Índia, Gamelan) & Andaluzia",
            authors: "Clayton, M.",
            year: "2000",
            title: "Time in Indian Music: Rhythm, Metre, and Form in North Indian Rāg Performance",
            publisher: "Oxford University Press",
            note: "Estrutura de Talas indianos (Tintal 16 tempos, Rupak Tala 7 tempos com início em Khali) e Theka."
        ),
        MicroLabBibliographyEntry(
            id: "tenzer_2000",
            domain: "world_traditions",
            domainLabel: "Rota da Seda (Pérsia, Índia, Gamelan) & Andaluzia",
            authors: "Tenzer, M.",
            year: "2000",
            title: "Gamelan Gong Kebyar: The Art of Twentieth-Century Balinese Music",
            publisher: "University of Chicago Press",
            note: "Afinações Pelog e Slendro, oitavas esticadas e batimentos acústicos intencionais (Ombak) no Gamelan indonésio."
        ),
        MicroLabBibliographyEntry(
            id: "manuel_1986",
            domain: "world_traditions",
            domainLabel: "Rota da Seda (Pérsia, Índia, Gamelan) & Andaluzia",
            authors: "Manuel, P.",
            year: "1986",
            title: "Evolution and Structure in Flamenco Harmony",
            publisher: "Current Musicology, 42, pp. 46–57",
            note: "Modo Frígio Andaluz / Flamenco, Cadência Andaluza (Am–G–F–E) e conexões históricas com Al-Andalus e Jins Hijaz."
        ),
        MicroLabBibliographyEntry(
            id: "russell_1953",
            domain: "modal_jazz_posttonal",
            domainLabel: "Modalismo Contemporâneo, Jazz, Blues & Pós-Tonal",
            authors: "Russell, G.",
            year: "1953 (4th ed. 2001)",
            title: "Lydian Chromatic Concept of Tonal Organization",
            publisher: "Concept Publishing",
            note: "Fundamento do pensamento modal moderno, gravidade Lídia e base conceitual do Jazz Modal."
        ),
        MicroLabBibliographyEntry(
            id: "levine_1995",
            domain: "modal_jazz_posttonal",
            domainLabel: "Modalismo Contemporâneo, Jazz, Blues & Pós-Tonal",
            authors: "Levine, M.",
            year: "1995",
            title: "The Jazz Theory Book",
            publisher: "Sher Music",
            note: "Harmonia quartal (voicing So What), cadências ii–V–I, Jazz Standards, Bossa Nova e voicings abertos."
        ),
        MicroLabBibliographyEntry(
            id: "messiaen_1944",
            domain: "modal_jazz_posttonal",
            domainLabel: "Modalismo Contemporâneo, Jazz, Blues & Pós-Tonal",
            authors: "Messiaen, O.",
            year: "1944",
            title: "Technique de mon langage musical",
            publisher: "Alphonse Leduc",
            note: "Os sete Modos de Transposição Limitada, simetrias oitavadas e ritmos não-retrogradáveis."
        ),
        MicroLabBibliographyEntry(
            id: "slonimsky_1947",
            domain: "modal_jazz_posttonal",
            domainLabel: "Modalismo Contemporâneo, Jazz, Blues & Pós-Tonal",
            authors: "Slonimsky, N.",
            year: "1947",
            title: "Thesaurus of Scales and Melodic Patterns",
            publisher: "Coleman-Ross / Schirmer",
            note: "Divisões simétricas da oitava, interpolações intervalares e padrões melódicos pós-tonais."
        ),
        MicroLabBibliographyEntry(
            id: "forte_1973",
            domain: "modal_jazz_posttonal",
            domainLabel: "Modalismo Contemporâneo, Jazz, Blues & Pós-Tonal",
            authors: "Forte, A.",
            year: "1973",
            title: "The Structure of Atonal Music",
            publisher: "Yale University Press",
            note: "Teoria dos conjuntos de classes de altura (Pitch-Class Sets), Vetor Intervalar (ICV) e conjuntos all-interval."
        ),
        MicroLabBibliographyEntry(
            id: "tymoczko_2011",
            domain: "modal_jazz_posttonal",
            domainLabel: "Modalismo Contemporâneo, Jazz, Blues & Pós-Tonal",
            authors: "Tymoczko, D.",
            year: "2011",
            title: "A Geometry of Music: Harmony and Counterpoint in the Extended Common Practice",
            publisher: "Oxford University Press",
            note: "Geometria da condução de vozes, Tonnetz, mediantes cromáticas, acordes não-terciais e espaços escalares."
        ),
    ]
}
