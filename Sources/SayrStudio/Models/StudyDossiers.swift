import Foundation

public struct RepertoireRef: Identifiable, Hashable {
    public let id: String
    public let piece: String
    public let artist: String
    public let listenFor: String
}

public struct StudyDossier: Identifiable, Hashable {
    public let id: String
    public let chapter: String
    public let title: String
    public let subtitle: String
    public let tags: [String]
    public let structure: String
    public let temperament: String
    public let pitfall: String
    public let repertoire: [RepertoireRef]

    // Interactive Studio Preset
    public let maqamId: String
    public let rootQ: Int
    public let iqaId: String
    public let bpm: Int
    public let oudTuningId: String
    public let portal: PortalKind
}

public enum StudyDossierLibrary {
    public static let chapters: [String] = [
        "Todos",
        "Ajnas & Microtonalidade",
        "Maqamat & Sayr",
        "Ritmos Iqa'at",
        "Escolas & Taqsim",
        "Fusão & Mundo"
    ]

    public static let all: [StudyDossier] = [
        StudyDossier(
            id: "dos_jins_rast",
            chapter: "Ajnas & Microtonalidade",
            title: "Jins Rast & a Terça Neutra (350¢)",
            subtitle: "A pedra fundamental da escuta modal árabe",
            tags: ["3ª Neutra (E- / Sikah)", "350¢ (24-TET)", "Qarar C", "Ghammaz G"],
            structure: "Jins Rast (C–D–E-–F–G) é um pentacorde onde os intervalos são [Tom (4q) · 3/4 de tom (3q) · 3/4 de tom (3q) · Tom (4q)]. A simetria dos dois passos de 3/4 de tom (D→E- e E-→F) cria uma sensação nobre, serena e solar.",
            temperament: "Em 24-TET teórico, E- fica exatamente a 350 cents acima de C (50¢ abaixo de E natural). Na escola egípcia (Cairo) o E- de Rast tende a soar ligeiramente mais brilhante (~355–360¢), enquanto na escola síria/levantina repousa próximo aos 350¢.",
            pitfall: "Aproximar E- demais de Eb (virando Nahawand) ou de E natural (virando Ajam). Com o Drone em C e o Melograph ativos, toque D → F e localize o ponto acústico exato no meio geométrico entre os dois.",
            repertoire: [
                RepertoireRef(id: "r1", piece: "Sama'i Rast", artist: "Tatyos Efendi / Simon Shaheen", listenFor: "Escute a estabilidade solar da terça neutra E- sempre que a melodia sobe de C para G e pousa no E- antes de resolver.")
            ],
            maqamId: "rast", rootQ: 0, iqaId: "maqsum", bpm: 100, oudTuningId: "arabic_cc", portal: .oud
        ),
        StudyDossier(
            id: "dos_jins_bayati",
            chapter: "Ajnas & Microtonalidade",
            title: "Jins Bayati & Gravidade do 2º Grau Neutro",
            subtitle: "Por que o E- do Bayati é mais grave que o E- do Rast",
            tags: ["2ª Neutra (E- / 150¢)", "Qarar D (Dukah)", "Lirismo", "Zahfa"],
            structure: "Jins Bayati (D–E-–F–G) é um tetracorde [3/4 tom (3q) · 3/4 tom (3q) · Tom (4q)]. Embora escreva-se com a mesma nota E- (Sikah) do Rast, aqui E- atua como 2º grau neutro de passagem e atração descendente para o Qarar D.",
            temperament: "Um segredo fundamental da entonação árabe: o E- no Bayati costuma ser tocado 10 a 20 cents MAIS BAIXO do que no Rast (~130–140¢ acima de D). Esse peso gravitacional em direção ao D gera a doçura melancólica do modo.",
            pitfall: "Tocar o E- alto demais (soando duro ou dórico) ou baixo demais até virar Eb (Kurd). Ancore D–F e deslize suavemente do F para o D passando por um E- relaxado.",
            repertoire: [
                RepertoireRef(id: "r2", piece: "Sama'i Bayati al-Aryan", artist: "Ibrahim al-Aryan", listenFor: "Na 1ª Khana, repare como o motivo gira em torno de D–E-–F–G com o E- sutilmente atraído para baixo na resolução.")
            ],
            maqamId: "bayati", rootQ: 4, iqaId: "samai", bpm: 92, oudTuningId: "arabic_cc", portal: .oud
        ),
        StudyDossier(
            id: "dos_maqam_rast_sayr",
            chapter: "Maqamat & Sayr",
            title: "Maqam Rast: Por que Maqam ≠ Escala",
            subtitle: "Assimetria melódica entre subida (B-) e descida (Bb)",
            tags: ["Sayr (Caminho Melódico)", "B- ↑ (Awj) vs Bb ↓", "Istihlal → Qafla"],
            structure: "Na subida do Ghammaz (G) ao Jawab (c), o Rast usa Jins Rast superior (G–A–B-–c, 7º grau neutro Awj); na descida cadencial rumo ao Qarar, substitui B- por Bb (Jins Nahawand em G: c–Bb–A–G), suavizando o fechamento.",
            temperament: "E- (3-) no 1º Jins e B- (7-) no 2º Jins formam uma quinta justa exata entre si (E- → B-). Afinar o B- ouvindo a 5ª justa a partir de E- garante coerência perfeita nos dois registros.",
            pitfall: "Misturar B- e Bb aleatoriamente na subida e descida. Associe B- à energia ascendente rumo ao c agudo, e Bb ao gesto relaxado de descida para a Qafla.",
            repertoire: [
                RepertoireRef(id: "r3", piece: "Dulab & Taqsim Maqam Rast", artist: "Riyad al-Sunbati / Naseer Shamma", listenFor: "Acompanhe o instante em que a melodia atinge c agudo via B- e imediatamente troca para Bb na volta ao G.")
            ],
            maqamId: "rast", rootQ: 0, iqaId: "chiftetelli", bpm: 84, oudTuningId: "arabic_cc", portal: .oud
        ),
        StudyDossier(
            id: "dos_maqam_hijaz",
            chapter: "Maqamat & Sayr",
            title: "Maqam Hijaz & a Compressão da 2ª Aumentada",
            subtitle: "A elegância vocal do salto b2–3 no Levante e no Egito",
            tags: ["Salto b2–3 (Eb–F#)", "Jins Hijaz (2q–6q–2q)", "Ghammaz G", "Intonação Viva"],
            structure: "Maqam Hijaz em D une Jins Hijaz na base (D–Eb–F#–G) com Jins Nahawand (G–A–Bb–c) ou Jins Rast (G–A–B-–c) sobre o Ghammaz G. O Sayr clássico frequentemente entra descendo do Ghammaz (G → F# → Eb → D).",
            temperament: "Na tradição árabe, o salto de 2ª aumentada (300¢ em 12-TET) é sutilmente COMPRIMIDO: o Eb sobe ~10–15¢ e o F# desce ~10–15¢ (~270–280¢ no total), soando orgânico e cantado em vez de mecânico.",
            pitfall: "Exagerar a abertura entre Eb e F#, deixando o modo caricaturado. Relaxe o dedo 1 no Eb e aproxime levemente o dedo 3 do F#.",
            repertoire: [
                RepertoireRef(id: "r4", piece: "Qadduka al-Mayyas / Fog el-Nakhal", artist: "Sabah Fakhri / Nazem al-Ghazali", listenFor: "Ouça como o intervalo Eb–F# flui suavemente sem rigidez mecânica.")
            ],
            maqamId: "hijaz", rootQ: 4, iqaId: "maqsum", bpm: 108, oudTuningId: "arabic_cc", portal: .oud
        ),
        StudyDossier(
            id: "dos_maqam_saba",
            chapter: "Maqamat & Sayr",
            title: "Maqam Saba: A 4ª Diminuta & o Huzn",
            subtitle: "Tetracordes sobrepostos e a pungência do Gb → F",
            tags: ["4ª Diminuta (Gb / b4)", "Jins Saba + Hijaz em F", "Huzn (Pungência)"],
            structure: "O Maqam Saba rompe o padrão de oitava 4ª+5ª: sua base é Jins Saba (D–E-–F–Gb), sobreposto imediatamente por Jins Hijaz no 3º grau (F–Gb–A–Bb). A 4ª justa (G) desaparece.",
            temperament: "O E- inclina-se ainda mais baixo que no Bayati, e o Gb aproxima-se fortemente do F (3º grau), criando um semitom estreito e doloroso (Gb → F) que define a saudade do Saba.",
            pitfall: "Tocar acidentalmente a 2ª ordem solta (G natural), quebrando imediatamente o feitiço do Saba. Descanse expressivamente no 3º grau F.",
            repertoire: [
                RepertoireRef(id: "r5", piece: "Taqsim Maqam Saba", artist: "Riyad al-Sunbati / Simon Shaheen", listenFor: "Observe a tensão construída descendo A → Gb → F antes de finalmente resolver em D.")
            ],
            maqamId: "saba", rootQ: 4, iqaId: "wahda", bpm: 78, oudTuningId: "arabic_cc", portal: .oud
        ),
        StudyDossier(
            id: "dos_maqam_huzam",
            chapter: "Maqamat & Sayr",
            title: "Maqam Huzam & Sikah (Tônica Microtonal)",
            subtitle: "Apoiando o Qarar diretamente em E- sobre 10/8",
            tags: ["Qarar E- (Sikah)", "Tricorde E-–F–G", "Jins Hijaz em G", "Sama'i 10/8"],
            structure: "Maqam Huzam mantém o tricorde luminoso Jins Sikah na base (E-–F–G) e instala Jins Hijaz no 3º grau G (G–Ab–B–c). Por não haver corda solta igual a E-, o ouvido sustenta o centro tonal.",
            temperament: "Aborde o E- com uma Zahfa sutil de baixo (D# → E-) e confira no Melograph se o centro da nota permanece estável dentro do corredor de ±15¢.",
            pitfall: "Deixar a tônica E- escorregar para Eb ou E natural ao retornar do Jins Hijaz superior.",
            repertoire: [
                RepertoireRef(id: "r6", piece: "Sama'i Huzam", artist: "George Michel / Yurdal Tokcan", listenFor: "Sinta como o salto Ab–B cavalga sobre os DUMs duplos do 10/8 antes de pousar em E-.")
            ],
            maqamId: "huzam", rootQ: 8, iqaId: "samai", bpm: 88, oudTuningId: "arabic_cc", portal: .melograph
        ),
        StudyDossier(
            id: "dos_suznak_intiqal",
            chapter: "Escolas & Taqsim",
            title: "Intiqal (Modulação) pelo Ghammaz: Rast → Suznak",
            subtitle: "Trocando o 2º Jins sem perder o centro gravitacional",
            tags: ["Intiqal", "Ghammaz G", "Rast + Hijaz = Suznak", "Retorno ao Qarar"],
            structure: "No Maqam Rast em C, o 5º grau G é o Ghammaz. Trocar o Jins superior Rast (G–A–B-–c) por Jins Hijaz (G–Ab–B–c) sobre o mesmo G transforma o modo instantaneamente em Maqam Suznak.",
            temperament: "Após explorar a dramaticidade de Ab e B natural no Suznak, restaurar A natural e E- na descida devolve ao ouvinte a sensação física de voltar para casa.",
            pitfall: "Modular e esquecer de retornar ao modo original. Trate cada Intiqal como uma visita de 2–3 frases antes da volta ao Qarar.",
            repertoire: [
                RepertoireRef(id: "r7", piece: "Longa & Taqsim Suznak", artist: "Mohamed Abdel Wahab / Riyad al-Sunbati", listenFor: "Identifique o instante exato em que Ab e B natural acendem o registro agudo sobre G.")
            ],
            maqamId: "suznak", rootQ: 0, iqaId: "maqsum", bpm: 104, oudTuningId: "arabic_cc", portal: .oud
        ),
        StudyDossier(
            id: "dos_taqsim_4_acts",
            chapter: "Escolas & Taqsim",
            title: "Arquitetura do Taqsim em 4 Atos",
            subtitle: "Istihlal → Ghammaz → Jawab → Qafla",
            tags: ["Istihlal (Ato 1)", "Ghammaz (Ato 2)", "Jawab (Ato 3)", "Qafla (Ato 4)"],
            structure: "Um grande Taqsim é uma narrativa: (1) Istihlal apresenta o 1º Jins sem pressa; (2) Ghammaz desenvolve o 2º Jins e modulações; (3) Jawab atinge o ápice na oitava aguda; (4) Qafla desce em arco controlado até o Qarar.",
            temperament: "No Istihlal, crave a afinação exata das notas características para 'afinar o ouvido do público' antes de qualquer virtuosismo.",
            pitfall: "Subir nos primeiros 10 segundos para as notas mais agudas. Guarde a 1ª corda aguda e o registro sobre o tampo para o Ato 3.",
            repertoire: [
                RepertoireRef(id: "r8", piece: "Meditations / Taqsim Rast Completo", artist: "Munir Bashir / Simon Shaheen", listenFor: "Mapeie cada ato: abertura calma, diálogo no Ghammaz, clímax no Jawab e silêncio final.")
            ],
            maqamId: "nahawand", rootQ: 0, iqaId: "wahda", bpm: 76, oudTuningId: "iraqi_cf", portal: .oud
        ),
        StudyDossier(
            id: "dos_schools_cairo_istanbul_baghdad",
            chapter: "Escolas & Taqsim",
            title: "Escolas Regionais: Cairo, Istambul & Bagdá",
            subtitle: "Afinações, ataque da Risha e 24-TET vs. 53-TET",
            tags: ["Cairo (D–G)", "Istambul (53-TET)", "Bagdá (F–C)", "Ponto da Risha"],
            structure: "Cairo (D–G–A–d–g–c) favorece legato e Tarab perto da roseta; Istambul (D–E–A–B–e–a) usa escala curta e sistema otomano de 53 komas (22,6¢) com Risha ágil; Bagdá (F–C–d–g–c–f) celebra clareza camerística e silêncio.",
            temperament: "Alternar o ponto de palhetada muda o espectro: perto do cavalete realça harmônicos secos e articulados (Síria/Istambul); sobre a roseta aprofunda a fundamental e o corpo quente (Cairo).",
            pitfall: "Tocar com a mesma rigidez de mão direita em todas as escolas. Experimente ouvir o decaimento natural da madeira entre cada frase.",
            repertoire: [
                RepertoireRef(id: "r9", piece: "Hicaz Taksim & Meditations", artist: "Yorgo Bacanos / Munir Bashir / Farid al-Atrash", listenFor: "Compare a velocidade cristalina de Istambul com o espaço meditativo de Bagdá.")
            ],
            maqamId: "hijaz_kar", rootQ: 0, iqaId: "jurjina", bpm: 96, oudTuningId: "turkish", portal: .oud
        ),
        StudyDossier(
            id: "dos_iqa_samai_10_8",
            chapter: "Ritmos Iqa'at",
            title: "Sama'i Thaqil (10/8) & Jurjina (10/8)",
            subtitle: "Respirando em ciclos assimétricos (3+2+2+3)",
            tags: ["Sama'i Thaqil 10/8", "Jurjina 10/8", "3+2+2+3", "Roda 360°"],
            structure: "O 10/8 clássico divide-se em 3 + 2 + 2 + 3 colcheias: DUM (1–2–3) · ess–TAK (4–5) · DUM–DUM (6–7) · TAK–ess–ess (8–9–10). É a moldura da forma clássica Sama'i (4 Khanas + Taslim).",
            temperament: "A leve expansão expressiva sobre o último bloco de 3 colcheias dá nobreza aristocrática ao fraseado. Na Roda 360°, clique diretamente nas contas para experimentar ornamentações de Ka.",
            pitfall: "Comer as pausas dos tempos 9 e 10 até o 10/8 virar um 4/4 apressado. Conte apenas os 4 macro-pulsos assimétricos.",
            repertoire: [
                RepertoireRef(id: "r10", piece: "Sama'i Bayati & Sama'i Nahawand", artist: "Mesut Cemil / Simon Shaheen", listenFor: "Sinta a suspensão nas duas colcheias finais antes do retorno solene ao tempo 1.")
            ],
            maqamId: "bayati", rootQ: 4, iqaId: "samai", bpm: 92, oudTuningId: "arabic_cc", portal: .iqa
        ),
        StudyDossier(
            id: "dos_iqa_maqsum_malfuf",
            chapter: "Ritmos Iqa'at",
            title: "Maqsum (4/4), Baladi & Malfuf (2/4)",
            subtitle: "A síncope do segundo DUM e a Risha no pulso",
            tags: ["Maqsum 4/4", "Baladi", "Malfuf 2/4", "Risha ↓ no DUM"],
            structure: "O Maqsum (D–T · T D · T ·) estrutura o 4/4 árabe através do segundo DUM no tempo 3 após um TAK antecipado. O Malfuf (3+3+2 em 2/4) impulsiona Longas virtuosísticas e danças.",
            temperament: "Alinhe golpes descendentes da Risha (↓ Sadda) com os DUMs estruturais e reserve golpes ascendentes (↑ Radda) para contratempos e notas de passagem.",
            pitfall: "Finalizar a Qafla fora do tempo 1. Pratique tocar apenas o Qarar sobre cada DUM por 4 ciclos antes de improvisar.",
            repertoire: [
                RepertoireRef(id: "r11", piece: "Longa Nawa Athar & Bint el-Shalabiyya", artist: "Farid al-Atrash / Fairuz", listenFor: "Ouça como as frases respiram sobre o espaço após o segundo DUM.")
            ],
            maqamId: "nawa_athar", rootQ: 0, iqaId: "malfuf", bpm: 124, oudTuningId: "arabic_cc", portal: .iqa
        ),
        StudyDossier(
            id: "dos_microtonal_blue_notes",
            chapter: "Fusão & Mundo",
            title: "Blue Notes Reais (3- & 7-) & Desert Blues",
            subtitle: "A ponte acústica entre Delta Blues, Sahel e Maqam Rast",
            tags: ["Blue Note 350¢", "Zahfa vs. Bend", "Rast ↔ Blues", "MicroLab 24-TET"],
            structure: "A blue note vocal original do Delta do Mississipi e do Sahel não é terça menor nem maior fixa, mas uma TERÇA NEUTRA (~350¢) — idêntica ao grau Sikah (E-) do Maqam Rast.",
            temperament: "No Oud, em vez de bend lateral (que desafina as cordas duplas), deslize longitudinalmente (Zahfa) de Eb para E-. Na Guitarra (FretLab), compare a blue note temperada com o teclado 24-TET do MicroLab.",
            pitfall: "Oscilar o dedo sem alvo definido. Mire o centro da terça neutra com firmeza para soar como cor estilística intencional.",
            repertoire: [
                RepertoireRef(id: "r12", piece: "Blue Maqams / Desert Blues", artist: "Anouar Brahem / Ali Farka Touré / Rabih Abou-Khalil", listenFor: "Repare na fusão orgânica entre o balanço do blues e a terça neutra.")
            ],
            maqamId: "rast", rootQ: 4, iqaId: "ayyub", bpm: 102, oudTuningId: "arabic_cc", portal: .microlab
        ),
        StudyDossier(
            id: "dos_ziryab_flamenco_fretlab",
            chapter: "Fusão & Mundo",
            title: "De Ziryab ao Flamenco: Hijaz & Cadência Andaluza",
            subtitle: "Diálogo entre Oud de Córdoba e Guitarra (FretLab)",
            tags: ["Ziryab (Córdoba)", "iv–bIII–bII–I", "Frígio Dominante", "FretLab + Oud"],
            structure: "A Cadência Andaluza (Gm – F – Eb – D) conecta diretamente o Oud medieval de Al-Andalus ao violão flamenco. O baixo caminha por grau conjunto até a queda magnética bII → I.",
            temperament: "Enquanto o Hijaz árabe comprime levemente Eb–F#, o Frígio Dominante flamenco opera em 12-TET brilhante com ataque percussivo (picado) próximo ao cavalete.",
            pitfall: "Perder o pulso ao trocar os acordes. Ative o Espelho FretLab + Oud para visualizar o mesmo centro modal nos dois braços simultaneamente.",
            repertoire: [
                RepertoireRef(id: "r13", piece: "Zyriab (Flamenco & Oud)", artist: "Paco de Lucía / Eduardo Paniagua", listenFor: "Escute o diálogo entre o compás andaluz e a cor modal do Hijaz.")
            ],
            maqamId: "hijaz", rootQ: 4, iqaId: "maqsum", bpm: 116, oudTuningId: "arabic_cc", portal: .fretlab
        ),
        StudyDossier(
            id: "dos_nordestino_baiao_jazz",
            chapter: "Fusão & Mundo",
            title: "Lídio b7, Jazz Modal & Diálogos Brasileiros",
            subtitle: "Acordes abertos, quartas justas e escala acústica",
            tags: ["Harmonia Quartal", "Jazz Modal", "Série Harmônica", "Scala .scl"],
            structure: "A afinação do Oud em quartas justas (A–d–g–c) e a afinação DADGAD na Guitarra tornam voicings quartais e modos como Ajam, Kurd e Nahawand extremamente idiomáticos em música de câmara, jazz modal e música nordestina.",
            temperament: "No MicroLab, importe ou exporte arquivos Scala (.scl) para comparar 12-TET, 24-TET e Entonação Justa (3:2 = 702¢) sobre o mesmo Drone mestre.",
            pitfall: "Preencher demais a textura com acordes densos de 5–6 cordas. Prefira voicings transparentes de 3–4 vozes com espaço e silêncio.",
            repertoire: [
                RepertoireRef(id: "r14", piece: "Thimar / Astrakan Café", artist: "Anouar Brahem / Dave Holland / Rabih Abou-Khalil", listenFor: "Observe como o silêncio e os intervalos abertos valorizam a madeira do instrumento.")
            ],
            maqamId: "ajam", rootQ: 0, iqaId: "wahda", bpm: 96, oudTuningId: "arabic_cc", portal: .fretlab
        )
    ]
}
