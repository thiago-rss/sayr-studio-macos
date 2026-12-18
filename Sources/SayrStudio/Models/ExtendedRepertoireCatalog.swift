import Foundation

// MARK: - Extended Web Parity Repertoire Catalog (Dulabs, Classical Pieces & Jazz Standards)

public struct ExtendedRepertoireStep: Identifiable, Hashable, Codable, Sendable {
    public let id: Int
    public let intervalQ: Int
    public let beats: Double
    public let risha: String
    public let accent: Bool
    public init(id: Int, intervalQ: Int, beats: Double, risha: String = "↓", accent: Bool = false) {
        self.id = id; self.intervalQ = intervalQ; self.beats = beats; self.risha = risha; self.accent = accent
    }
}

public struct ExtendedRepertoireEntry: Identifiable, Hashable, Codable, Sendable {
    public let id: String
    public let category: String
    public let formKey: String
    public let difficulty: Int
    public let titlePt: String
    public let titleEn: String
    public let maqamId: String
    public let rootQ: Int
    public let iqaId: String
    public let bpm: Int
    public let chordsOverview: String
    public let summaryPt: String
    public let summaryEn: String
    public let steps: [ExtendedRepertoireStep]
}

public enum ExtendedRepertoireCatalog {
    public static let allEntries: [ExtendedRepertoireEntry] = [
        ExtendedRepertoireEntry(
            id: "dulab_rast",
            category: "Dulab",
            formKey: "dulab",
            difficulty: 2,
            titlePt: "Dulab Rast (Clássico em C)",
            titleEn: "Dulab Rast (Classic on C)",
            maqamId: "rast",
            rootQ: 0,
            iqaId: "maqsum",
            bpm: 92,
            chordsOverview: "",
            summaryPt: "Abertura tradicional afirmando o Qarar C, a terça neutra E- (3-) e o repouso no Ghammaz G antes da descida cadencial.",
            summaryEn: "Traditional opening establishing Qarar C, neutral 3rd E- (3-), and Ghammaz G before the cadential descent.",
            steps: [ExtendedRepertoireStep(id: 0, intervalQ: 0, beats: 1.0, risha: "↓", accent: true), ExtendedRepertoireStep(id: 1, intervalQ: 14, beats: 1.0, risha: "↓", accent: true), ExtendedRepertoireStep(id: 2, intervalQ: 10, beats: 0.5, risha: "↓", accent: false), ExtendedRepertoireStep(id: 3, intervalQ: 14, beats: 0.5, risha: "↑", accent: false), ExtendedRepertoireStep(id: 4, intervalQ: 18, beats: 1.0, risha: "↓", accent: false), ExtendedRepertoireStep(id: 5, intervalQ: 14, beats: 1.0, risha: "↓", accent: true), ExtendedRepertoireStep(id: 6, intervalQ: 10, beats: 0.5, risha: "↓", accent: false), ExtendedRepertoireStep(id: 7, intervalQ: 7, beats: 0.5, risha: "↑", accent: false), ExtendedRepertoireStep(id: 8, intervalQ: 4, beats: 1.0, risha: "↓", accent: false), ExtendedRepertoireStep(id: 9, intervalQ: 7, beats: 0.5, risha: "↓", accent: false), ExtendedRepertoireStep(id: 10, intervalQ: 4, beats: 0.5, risha: "↑", accent: false), ExtendedRepertoireStep(id: 11, intervalQ: 0, beats: 2.0, risha: "↓", accent: true)]
        ),
        ExtendedRepertoireEntry(
            id: "dulab_bayati",
            category: "Dulab",
            formKey: "dulab",
            difficulty: 2,
            titlePt: "Dulab Bayati (Clássico em D)",
            titleEn: "Dulab Bayati (Classic on D)",
            maqamId: "bayati",
            rootQ: 4,
            iqaId: "maqsum",
            bpm: 88,
            chordsOverview: "",
            summaryPt: "Frase lírica sobre o Jins Bayati (D–E-–F–G), destacando a suavidade da 2ª neutra (2-) na queda ao Qarar.",
            summaryEn: "Lyrical phrase over Jins Bayati (D–E-–F–G), highlighting the gentle neutral 2nd (2-) resolving to Qarar.",
            steps: [ExtendedRepertoireStep(id: 0, intervalQ: 0, beats: 1.0, risha: "↓", accent: true), ExtendedRepertoireStep(id: 1, intervalQ: 6, beats: 1.0, risha: "↓", accent: false), ExtendedRepertoireStep(id: 2, intervalQ: 10, beats: 1.0, risha: "↓", accent: true), ExtendedRepertoireStep(id: 3, intervalQ: 14, beats: 0.5, risha: "↓", accent: false), ExtendedRepertoireStep(id: 4, intervalQ: 10, beats: 0.5, risha: "↑", accent: false), ExtendedRepertoireStep(id: 5, intervalQ: 6, beats: 1.0, risha: "↓", accent: false), ExtendedRepertoireStep(id: 6, intervalQ: 3, beats: 0.5, risha: "↓", accent: false), ExtendedRepertoireStep(id: 7, intervalQ: 6, beats: 0.5, risha: "↑", accent: false), ExtendedRepertoireStep(id: 8, intervalQ: 3, beats: 1.0, risha: "↓", accent: false), ExtendedRepertoireStep(id: 9, intervalQ: 0, beats: 2.0, risha: "↓", accent: true)]
        ),
        ExtendedRepertoireEntry(
            id: "dulab_hijaz",
            category: "Dulab",
            formKey: "dulab",
            difficulty: 2,
            titlePt: "Dulab Hijaz (Clássico em D)",
            titleEn: "Dulab Hijaz (Classic on D)",
            maqamId: "hijaz",
            rootQ: 4,
            iqaId: "maqsum",
            bpm: 86,
            chordsOverview: "",
            summaryPt: "Apresentação vocal do salto b2–3 (Eb–F#) apoiado no Ghammaz G com palhetada alternada nas passagens rápidas.",
            summaryEn: "Vocal presentation of the b2–3 leap (Eb–F#) anchored on Ghammaz G with alternating Risha on swift links.",
            steps: [ExtendedRepertoireStep(id: 0, intervalQ: 10, beats: 1.0, risha: "↓", accent: true), ExtendedRepertoireStep(id: 1, intervalQ: 8, beats: 0.5, risha: "↓", accent: false), ExtendedRepertoireStep(id: 2, intervalQ: 10, beats: 0.5, risha: "↑", accent: false), ExtendedRepertoireStep(id: 3, intervalQ: 14, beats: 1.0, risha: "↓", accent: false), ExtendedRepertoireStep(id: 4, intervalQ: 10, beats: 1.0, risha: "↓", accent: true), ExtendedRepertoireStep(id: 5, intervalQ: 8, beats: 1.0, risha: "↓", accent: false), ExtendedRepertoireStep(id: 6, intervalQ: 2, beats: 0.5, risha: "↓", accent: false), ExtendedRepertoireStep(id: 7, intervalQ: 8, beats: 0.5, risha: "↑", accent: false), ExtendedRepertoireStep(id: 8, intervalQ: 2, beats: 1.0, risha: "↓", accent: false), ExtendedRepertoireStep(id: 9, intervalQ: 0, beats: 2.0, risha: "↓", accent: true)]
        ),
        ExtendedRepertoireEntry(
            id: "dulab_nahawand",
            category: "Dulab",
            formKey: "dulab",
            difficulty: 1,
            titlePt: "Dulab Nahawand (Clássico em C)",
            titleEn: "Dulab Nahawand (Classic on C)",
            maqamId: "nahawand",
            rootQ: 0,
            iqaId: "maqsum",
            bpm: 90,
            chordsOverview: "",
            summaryPt: "Desenho cantável em modo menor clássico (12-TET), subindo à dominante G e resolvendo pela terça menor Eb.",
            summaryEn: "Cantabile phrase in classic minor (12-TET), rising to dominant G and resolving via minor 3rd Eb.",
            steps: [ExtendedRepertoireStep(id: 0, intervalQ: 0, beats: 1.0, risha: "↓", accent: true), ExtendedRepertoireStep(id: 1, intervalQ: 4, beats: 0.5, risha: "↓", accent: false), ExtendedRepertoireStep(id: 2, intervalQ: 6, beats: 0.5, risha: "↑", accent: false), ExtendedRepertoireStep(id: 3, intervalQ: 10, beats: 1.0, risha: "↓", accent: false), ExtendedRepertoireStep(id: 4, intervalQ: 14, beats: 1.0, risha: "↓", accent: true), ExtendedRepertoireStep(id: 5, intervalQ: 16, beats: 0.5, risha: "↓", accent: false), ExtendedRepertoireStep(id: 6, intervalQ: 14, beats: 0.5, risha: "↑", accent: false), ExtendedRepertoireStep(id: 7, intervalQ: 10, beats: 1.0, risha: "↓", accent: false), ExtendedRepertoireStep(id: 8, intervalQ: 6, beats: 0.5, risha: "↓", accent: false), ExtendedRepertoireStep(id: 9, intervalQ: 4, beats: 0.5, risha: "↑", accent: false), ExtendedRepertoireStep(id: 10, intervalQ: 0, beats: 2.0, risha: "↓", accent: true)]
        ),
        ExtendedRepertoireEntry(
            id: "dulab_kurd",
            category: "Dulab",
            formKey: "dulab",
            difficulty: 1,
            titlePt: "Dulab Kurd (Moderno / Levantino em D)",
            titleEn: "Dulab Kurd (Levantine on D)",
            maqamId: "kurd",
            rootQ: 4,
            iqaId: "maqsum",
            bpm: 94,
            chordsOverview: "",
            summaryPt: "Célula direta de Jins Kurd (D–Eb–F–G) com acento rítmico moderno e resolução limpa pelo b2.",
            summaryEn: "Direct Jins Kurd motif (D–Eb–F–G) with contemporary pulse and clean b2 resolution.",
            steps: [ExtendedRepertoireStep(id: 0, intervalQ: 10, beats: 1.0, risha: "↓", accent: true), ExtendedRepertoireStep(id: 1, intervalQ: 6, beats: 0.5, risha: "↓", accent: false), ExtendedRepertoireStep(id: 2, intervalQ: 10, beats: 0.5, risha: "↑", accent: false), ExtendedRepertoireStep(id: 3, intervalQ: 14, beats: 1.0, risha: "↓", accent: false), ExtendedRepertoireStep(id: 4, intervalQ: 10, beats: 0.5, risha: "↓", accent: false), ExtendedRepertoireStep(id: 5, intervalQ: 6, beats: 0.5, risha: "↑", accent: false), ExtendedRepertoireStep(id: 6, intervalQ: 2, beats: 1.0, risha: "↓", accent: false), ExtendedRepertoireStep(id: 7, intervalQ: 6, beats: 0.5, risha: "↓", accent: false), ExtendedRepertoireStep(id: 8, intervalQ: 2, beats: 0.5, risha: "↑", accent: false), ExtendedRepertoireStep(id: 9, intervalQ: 0, beats: 2.0, risha: "↓", accent: true)]
        ),
        ExtendedRepertoireEntry(
            id: "dulab_huzam",
            category: "Dulab",
            formKey: "dulab",
            difficulty: 3,
            titlePt: "Dulab Huzam / Sikah (em E-)",
            titleEn: "Dulab Huzam / Sikah (on E-)",
            maqamId: "huzam",
            rootQ: 7,
            iqaId: "samai_thaqil",
            bpm: 86,
            chordsOverview: "",
            summaryPt: "Ancora o tricorde microtonal Sikah (E-–F–G) e ilumina o 2º Jins Hijaz sobre G antes de repousar em E-.",
            summaryEn: "Anchors the microtonal Sikah trichord (E-–F–G) and illuminates upper Jins Hijaz on G before resting on E-.",
            steps: [ExtendedRepertoireStep(id: 0, intervalQ: 0, beats: 1.0, risha: "↓", accent: true), ExtendedRepertoireStep(id: 1, intervalQ: 3, beats: 0.5, risha: "↓", accent: false), ExtendedRepertoireStep(id: 2, intervalQ: 7, beats: 1.5, risha: "↓", accent: true), ExtendedRepertoireStep(id: 3, intervalQ: 9, beats: 0.5, risha: "↓", accent: false), ExtendedRepertoireStep(id: 4, intervalQ: 15, beats: 0.5, risha: "↑", accent: false), ExtendedRepertoireStep(id: 5, intervalQ: 17, beats: 1.0, risha: "↓", accent: false), ExtendedRepertoireStep(id: 6, intervalQ: 15, beats: 0.5, risha: "↓", accent: false), ExtendedRepertoireStep(id: 7, intervalQ: 9, beats: 0.5, risha: "↑", accent: false), ExtendedRepertoireStep(id: 8, intervalQ: 7, beats: 1.0, risha: "↓", accent: false), ExtendedRepertoireStep(id: 9, intervalQ: 3, beats: 1.0, risha: "↓", accent: false), ExtendedRepertoireStep(id: 10, intervalQ: 0, beats: 2.0, risha: "↓", accent: true)]
        ),
        ExtendedRepertoireEntry(
            id: "dulab_nikriz",
            category: "Dulab",
            formKey: "dulab",
            difficulty: 3,
            titlePt: "Dulab Nikriz (Clássico em C)",
            titleEn: "Dulab Nikriz (Classic on C)",
            maqamId: "nikriz",
            rootQ: 0,
            iqaId: "baladi",
            bpm: 90,
            chordsOverview: "",
            summaryPt: "Apresentação clássica do pentacorde Nikriz (C–D–Eb–F#–G), equilibrando o salto de 2ª aumentada b3–#4 com o repouso firme no Ghammaz G.",
            summaryEn: "Classic presentation of the Nikriz pentachord (C–D–Eb–F#–G), balancing the b3–#4 augmented 2nd with a solid anchor on Ghammaz G.",
            steps: [ExtendedRepertoireStep(id: 0, intervalQ: 0, beats: 1.0, risha: "↓", accent: true), ExtendedRepertoireStep(id: 1, intervalQ: 4, beats: 0.5, risha: "↓", accent: false), ExtendedRepertoireStep(id: 2, intervalQ: 6, beats: 0.5, risha: "↑", accent: false), ExtendedRepertoireStep(id: 3, intervalQ: 12, beats: 1.0, risha: "↓", accent: true), ExtendedRepertoireStep(id: 4, intervalQ: 14, beats: 1.0, risha: "↓", accent: true), ExtendedRepertoireStep(id: 5, intervalQ: 18, beats: 0.5, risha: "↓", accent: false), ExtendedRepertoireStep(id: 6, intervalQ: 20, beats: 0.5, risha: "↑", accent: false), ExtendedRepertoireStep(id: 7, intervalQ: 14, beats: 1.0, risha: "↓", accent: true), ExtendedRepertoireStep(id: 8, intervalQ: 12, beats: 0.5, risha: "↓", accent: false), ExtendedRepertoireStep(id: 9, intervalQ: 6, beats: 0.5, risha: "↑", accent: false), ExtendedRepertoireStep(id: 10, intervalQ: 4, beats: 1.0, risha: "↓", accent: false), ExtendedRepertoireStep(id: 11, intervalQ: 0, beats: 2.0, risha: "↓", accent: true)]
        ),
        ExtendedRepertoireEntry(
            id: "dulab_hijaz_kar",
            category: "Dulab",
            formKey: "dulab",
            difficulty: 3,
            titlePt: "Dulab Hijaz Kar (Otomano-Árabe em C)",
            titleEn: "Dulab Hijaz Kar (Ottoman-Arab on C)",
            maqamId: "hijaz_kar",
            rootQ: 0,
            iqaId: "wahda",
            bpm: 88,
            chordsOverview: "",
            summaryPt: "Abertura simétrica expondo os dois tetracordes Hijaz em C e G, ideal para calibrar a Risha alternada nos saltos b2–3.",
            summaryEn: "Symmetric opening showcasing both Hijaz tetrachords on C and G, ideal for calibrating alternating Risha across b2–3 leaps.",
            steps: [ExtendedRepertoireStep(id: 0, intervalQ: 24, beats: 1.0, risha: "↓", accent: true), ExtendedRepertoireStep(id: 1, intervalQ: 22, beats: 0.5, risha: "↓", accent: false), ExtendedRepertoireStep(id: 2, intervalQ: 16, beats: 0.5, risha: "↑", accent: false), ExtendedRepertoireStep(id: 3, intervalQ: 14, beats: 1.5, risha: "↓", accent: true), ExtendedRepertoireStep(id: 4, intervalQ: 10, beats: 0.5, risha: "↑", accent: false), ExtendedRepertoireStep(id: 5, intervalQ: 8, beats: 1.0, risha: "↓", accent: false), ExtendedRepertoireStep(id: 6, intervalQ: 2, beats: 0.5, risha: "↓", accent: false), ExtendedRepertoireStep(id: 7, intervalQ: 8, beats: 0.5, risha: "↑", accent: false), ExtendedRepertoireStep(id: 8, intervalQ: 10, beats: 1.0, risha: "↓", accent: false), ExtendedRepertoireStep(id: 9, intervalQ: 8, beats: 0.5, risha: "↓", accent: false), ExtendedRepertoireStep(id: 10, intervalQ: 2, beats: 0.5, risha: "↑", accent: false), ExtendedRepertoireStep(id: 11, intervalQ: 0, beats: 2.0, risha: "↓", accent: true)]
        ),
        ExtendedRepertoireEntry(
            id: "dulab_sikah",
            category: "Dulab",
            formKey: "dulab",
            difficulty: 3,
            titlePt: "Dulab Sikah (Microtonal em E-)",
            titleEn: "Dulab Sikah (Microtonal on E-)",
            maqamId: "sikah",
            rootQ: 7,
            iqaId: "wahda",
            bpm: 84,
            chordsOverview: "",
            summaryPt: "Frase tradicional sobre o tricorde microtonal Sikah (E-–F–G), subindo ao 4º grau A- e repousando com serenidade na tônica E-.",
            summaryEn: "Traditional phrase over the microtonal Sikah trichord (E-–F–G), rising to A- and resting serenely on tonic E-.",
            steps: [ExtendedRepertoireStep(id: 0, intervalQ: 0, beats: 1.0, risha: "↓", accent: true), ExtendedRepertoireStep(id: 1, intervalQ: 3, beats: 0.5, risha: "↓", accent: false), ExtendedRepertoireStep(id: 2, intervalQ: 7, beats: 1.5, risha: "↓", accent: true), ExtendedRepertoireStep(id: 3, intervalQ: 11, beats: 0.5, risha: "↓", accent: false), ExtendedRepertoireStep(id: 4, intervalQ: 14, beats: 0.5, risha: "↑", accent: false), ExtendedRepertoireStep(id: 5, intervalQ: 17, beats: 1.0, risha: "↓", accent: true), ExtendedRepertoireStep(id: 6, intervalQ: 14, beats: 0.5, risha: "↓", accent: false), ExtendedRepertoireStep(id: 7, intervalQ: 11, beats: 0.5, risha: "↑", accent: false), ExtendedRepertoireStep(id: 8, intervalQ: 7, beats: 1.0, risha: "↓", accent: true), ExtendedRepertoireStep(id: 9, intervalQ: 3, beats: 1.0, risha: "↓", accent: false), ExtendedRepertoireStep(id: 10, intervalQ: 0, beats: 2.0, risha: "↓", accent: true)]
        ),
        ExtendedRepertoireEntry(
            id: "dulab_saba",
            category: "Dulab",
            formKey: "dulab",
            difficulty: 4,
            titlePt: "Dulab Saba (Expressivo em D)",
            titleEn: "Dulab Saba (Expressive on D)",
            maqamId: "saba",
            rootQ: 4,
            iqaId: "wahda",
            bpm: 80,
            chordsOverview: "",
            summaryPt: "Abertura profundamente expressiva em Maqam Saba (D–E-–F–Gb), destacando a 4ª diminuta Gb e o pivô para o Jins Hijaz sobre F.",
            summaryEn: "Deeply expressive opening in Maqam Saba (D–E-–F–Gb), highlighting the diminished 4th Gb and the pivot into Jins Hijaz on F.",
            steps: [ExtendedRepertoireStep(id: 0, intervalQ: 0, beats: 1.0, risha: "↓", accent: true), ExtendedRepertoireStep(id: 1, intervalQ: 3, beats: 0.5, risha: "↓", accent: false), ExtendedRepertoireStep(id: 2, intervalQ: 6, beats: 1.5, risha: "↓", accent: true), ExtendedRepertoireStep(id: 3, intervalQ: 8, beats: 1.0, risha: "↓", accent: true), ExtendedRepertoireStep(id: 4, intervalQ: 14, beats: 0.5, risha: "↓", accent: false), ExtendedRepertoireStep(id: 5, intervalQ: 16, beats: 0.5, risha: "↑", accent: false), ExtendedRepertoireStep(id: 6, intervalQ: 14, beats: 1.0, risha: "↓", accent: false), ExtendedRepertoireStep(id: 7, intervalQ: 8, beats: 1.0, risha: "↓", accent: true), ExtendedRepertoireStep(id: 8, intervalQ: 6, beats: 0.5, risha: "↓", accent: false), ExtendedRepertoireStep(id: 9, intervalQ: 3, beats: 0.5, risha: "↑", accent: false), ExtendedRepertoireStep(id: 10, intervalQ: 6, beats: 0.5, risha: "↓", accent: false), ExtendedRepertoireStep(id: 11, intervalQ: 3, beats: 0.5, risha: "↑", accent: false), ExtendedRepertoireStep(id: 12, intervalQ: 0, beats: 2.0, risha: "↓", accent: true)]
        ),
        ExtendedRepertoireEntry(
            id: "piece_longa_nahawand",
            category: "Clássico",
            formKey: "longa",
            difficulty: 1,
            titlePt: "Longa Nahawand (Forma Completa)",
            titleEn: "Longa Nahawand (Full Form)",
            maqamId: "nahawand",
            rootQ: 0,
            iqaId: "ayyub",
            bpm: 112,
            chordsOverview: "",
            summaryPt: "Peça clássica vibrante em 2/4 (Khana 1–4 + Taslim). Percorre o tema principal em Nahawand, modula ao Ghammaz com cor de Hijaz, explora saltos de Risha na Khana 3 e fecha em coda virtuosa.",
            summaryEn: "Vibrant classic 2/4 instrumental piece (Khana 1–4 + Taslim). Moves from the main Nahawand theme to Hijaz color on the Ghammaz, agile Risha leaps in Khana 3, and a spirited finale.",
            steps: []
        ),
        ExtendedRepertoireEntry(
            id: "piece_samai_bayati",
            category: "Clássico",
            formKey: "samai",
            difficulty: 3,
            titlePt: "Sama'i Bayati (Forma Completa)",
            titleEn: "Sama'i Bayati (Full Form)",
            maqamId: "bayati",
            rootQ: 4,
            iqaId: "samai_thaqil",
            bpm: 104,
            chordsOverview: "",
            summaryPt: "Sama'i clássico em 10/8 (Sama'i Thaqil) com todas as 4 Khanas e Taslim: exposição em Bayati (D), visita ao Rast em G (Khana 2), clímax no Jawab (Khana 3) e mudança de compasso para 6/8 na Khana 4.",
            summaryEn: "Classic 10/8 Sama'i Thaqil with all 4 Khanas and Taslim: Bayati exposition on D, Rast color on G (Khana 2), Jawab climax (Khana 3), and 6/8 Sama'i Darij meter shift in Khana 4.",
            steps: []
        ),
        ExtendedRepertoireEntry(
            id: "piece_samai_kurd",
            category: "Clássico",
            formKey: "samai",
            difficulty: 2,
            titlePt: "Sama'i Kurd (Forma Completa)",
            titleEn: "Sama'i Kurd (Full Form)",
            maqamId: "kurd",
            rootQ: 4,
            iqaId: "samai_thaqil",
            bpm: 106,
            chordsOverview: "",
            summaryPt: "Sama'i lírico completo em Maqam Kurd (D): tensão expressiva do b2 (Eb) na Khana 1, Nahawand no Ghammaz G na Khana 2, voo agudo com sabor de Hijaz na Khana 3 e dança 6/8 na Khana 4.",
            summaryEn: "Full lyrical Sama'i in Maqam Kurd (D): expressive b2 (Eb) pull in Khana 1, Nahawand on Ghammaz G in Khana 2, high Hijaz flight in Khana 3, and 6/8 dance in Khana 4.",
            steps: []
        ),
        ExtendedRepertoireEntry(
            id: "piece_samai_rast",
            category: "Clássico",
            formKey: "samai",
            difficulty: 3,
            titlePt: "Sama'i Rast (Forma Completa)",
            titleEn: "Sama'i Rast (Full Form)",
            maqamId: "rast",
            rootQ: 0,
            iqaId: "samai_thaqil",
            bpm: 102,
            chordsOverview: "",
            summaryPt: "Pilar do repertório clássico em Maqam Rast (C): afirma a terça neutra E- (3-) na Khana 1, modula para Suznak (Hijaz em G) na Khana 2, contrasta B- ascendente e Bb descendente na Khana 3 e conclui em 6/8.",
            summaryEn: "Cornerstone classical repertoire in Maqam Rast (C): establishes neutral 3rd E- (3-) in Khana 1, modulates to Suznak (Hijaz on G) in Khana 2, contrasts ascending B- vs descending Bb in Khana 3, and closes in 6/8.",
            steps: []
        ),
        ExtendedRepertoireEntry(
            id: "piece_longa_hijaz",
            category: "Clássico",
            formKey: "longa",
            difficulty: 2,
            titlePt: "Longa Hijaz (Forma Completa)",
            titleEn: "Longa Hijaz (Full Form)",
            maqamId: "hijaz",
            rootQ: 4,
            iqaId: "malfuf",
            bpm: 116,
            chordsOverview: "",
            summaryPt: "Longa ágil em 2/4 (Malfuf/Ayyub) sobre Maqam Hijaz em Ré: combina o salto b2–3 com excursões em Rast e Nahawand sobre o Ghammaz G.",
            summaryEn: "Agile 2/4 Longa (Malfuf/Ayyub) in Maqam Hijaz on D: pairs the b2–3 leap with Rast and Nahawand excursions on Ghammaz G.",
            steps: []
        ),
        ExtendedRepertoireEntry(
            id: "piece_longa_farahfaza",
            category: "Clássico",
            formKey: "longa",
            difficulty: 3,
            titlePt: "Longa Farahfaza (Nahawand em G)",
            titleEn: "Longa Farahfaza (Nahawand on G)",
            maqamId: "nahawand",
            rootQ: 14,
            iqaId: "ayyub",
            bpm: 118,
            chordsOverview: "",
            summaryPt: "Longa brilhante em Maqam Nahawand sobre Sol (Farahfaza), com saltos de Risha alternada ↓/↑, luz no relativo Ajam e coda em 2/4.",
            summaryEn: "Bright Longa in Maqam Nahawand on G (Farahfaza), featuring alternating ↓/↑ Risha leaps, relative Ajam illumination, and a 2/4 coda.",
            steps: []
        ),
        ExtendedRepertoireEntry(
            id: "piece_samai_hijaz",
            category: "Clássico",
            formKey: "samai",
            difficulty: 3,
            titlePt: "Sama'i Hijaz (Forma Completa)",
            titleEn: "Sama'i Hijaz (Full Form)",
            maqamId: "hijaz",
            rootQ: 4,
            iqaId: "samai_thaqil",
            bpm: 102,
            chordsOverview: "",
            summaryPt: "Sama'i completo em 10/8 sobre Maqam Hijaz (Ré), equilibrando a nobreza do Sama'i Thaqil com o encerramento dançante em 6/8 (Darig).",
            summaryEn: "Full 10/8 Sama'i in Maqam Hijaz (D), balancing the nobility of Sama'i Thaqil with a dancing 6/8 Darig finale.",
            steps: []
        ),
        ExtendedRepertoireEntry(
            id: "piece_bashraf_rast",
            category: "Clássico",
            formKey: "bashraf",
            difficulty: 4,
            titlePt: "Bashraf Rast (Masmudi Kabir 8/4)",
            titleEn: "Bashraf Rast (Masmudi Kabir 8/4)",
            maqamId: "rast",
            rootQ: 0,
            iqaId: "masmudi_kabir",
            bpm: 94,
            chordsOverview: "",
            summaryPt: "Bashraf (Peşrev) majestoso em Masmudi Kabir (8/4) sobre Maqam Rast em Dó: arquitetura em 4 Khanas com modulação Suznak e registro agudo.",
            summaryEn: "Majestic Bashraf (Peşrev) in Masmudi Kabir (8/4) on Maqam Rast (C): 4-Khana architecture featuring Suznak color and upper-register flight.",
            steps: []
        ),
        ExtendedRepertoireEntry(
            id: "piece_bashraf_hijaz_kar",
            category: "Clássico",
            formKey: "bashraf",
            difficulty: 4,
            titlePt: "Bashraf Hijaz Kar (Masmudi Kabir 8/4)",
            titleEn: "Bashraf Hijaz Kar (Masmudi Kabir 8/4)",
            maqamId: "hijaz_kar",
            rootQ: 0,
            iqaId: "masmudi_kabir",
            bpm: 92,
            chordsOverview: "",
            summaryPt: "Bashraf clássico em 8/4 sobre Maqam Hijaz Kar (C), explorando o duplo Jins Hijaz, contraste em Nikriz e cascata descendente com Risha precisa.",
            summaryEn: "Classic 8/4 Bashraf in Maqam Hijaz Kar (C), exploring the double Hijaz Jins, Nikriz contrast, and a precise Risha descending cascade.",
            steps: []
        ),
        ExtendedRepertoireEntry(
            id: "jazz_st_james_infirmary",
            category: "Jazz & Fusão",
            formKey: "blues",
            difficulty: 1,
            titlePt: "St. James Infirmary (Minor Blues)",
            titleEn: "St. James Infirmary (Minor Blues)",
            maqamId: "nahawand",
            rootQ: 4,
            iqaId: "jazz_swing",
            bpm: 96,
            chordsOverview: "Dm7 | A7 | Dm7 | Gm7 | Dm7 – Bb7 – A7 | Dm7",
            summaryPt: "Standard tradicional em domínio público (Minor Blues em Ré menor). Ideal para iniciar o fraseado de swing no Oud com Risha relaxada e notas-guia (b3 e b7).",
            summaryEn: "Public-domain Minor Blues standard in D minor. Ideal entry point for Jazz swing phrasing on Oud with relaxed Risha and clear guide tones (b3 and b7).",
            steps: []
        ),
        ExtendedRepertoireEntry(
            id: "jazz_dorian_so_what_study",
            category: "Jazz & Fusão",
            formKey: "modal",
            difficulty: 1,
            titlePt: "Estudo Modal Dórico (Forma So What)",
            titleEn: "Dorian Modal Study (So What Form)",
            maqamId: "nahawand",
            rootQ: 4,
            iqaId: "jazz_swing",
            bpm: 116,
            chordsOverview: "A: Dm7 (D Dórico) | B: Ebm7 (Eb Dórico) | A: Dm7",
            summaryPt: "Estudo idiomático sobre a forma modal AABA (Dm7 → Ebm7 → Dm7), destacando a 6ª maior natural (B) e o deslocamento paralelo de meio-tom na ponte B.",
            summaryEn: "Idiomatic study over the classic AABA modal form (Dm7 → Ebm7 → Dm7), highlighting the natural 6th (B) and half-step parallel shift on the B bridge.",
            steps: []
        ),
        ExtendedRepertoireEntry(
            id: "jazz_greensleeves_waltz",
            category: "Jazz & Fusão",
            formKey: "waltz",
            difficulty: 2,
            titlePt: "Greensleeves (Jazz Waltz 3/4)",
            titleEn: "Greensleeves (3/4 Jazz Waltz)",
            maqamId: "nahawand",
            rootQ: 4,
            iqaId: "waltz_34",
            bpm: 108,
            chordsOverview: "Dm7 | Cmaj7 | Dm7 – Am7 | Cmaj7 – A7 | Dm7",
            summaryPt: "Melodia renascentista em domínio público relida como Jazz Waltz 3/4 modal (D Dórico), explorando a condução lírica em compasso ternário e Risha leve.",
            summaryEn: "Public-domain Renaissance melody reimagined as a 3/4 modal Jazz Waltz (D Dorian), emphasizing lyrical ternary phrasing and light Risha articulation.",
            steps: []
        ),
        ExtendedRepertoireEntry(
            id: "jazz_autumn_cadence",
            category: "Jazz & Fusão",
            formKey: "swing",
            difficulty: 2,
            titlePt: "Cadência de Outono (ii–V–I Menor)",
            titleEn: "Autumn Cadence (Minor ii–V–I)",
            maqamId: "nahawand",
            rootQ: 4,
            iqaId: "jazz_swing",
            bpm: 122,
            chordsOverview: "Gm7 – C7 – Fmaj7 – Bbmaj7 | Em7b5 – A7(b9) – Dm7",
            summaryPt: "Estudo idiomático sobre o ciclo diatônico de quintas (ii–V–I Maior seguido de ii–V–i Menor), treinando notas-guia (3ª → 7ª) com Risha alternada em swing.",
            summaryEn: "Idiomatic study over the classic cycle of fifths (Major ii–V–I into Minor ii–V–i), training 3rd-to-7th guide-tone voice leading with alternating swing Risha.",
            steps: []
        ),
        ExtendedRepertoireEntry(
            id: "jazz_blue_bossa_study",
            category: "Jazz & Fusão",
            formKey: "bossa",
            difficulty: 2,
            titlePt: "Estudo Blue Bossa (Cm ↔ Db Maior)",
            titleEn: "Blue Bossa Study (Cm ↔ Db Major)",
            maqamId: "nahawand",
            rootQ: 0,
            iqaId: "bossa_nova",
            bpm: 118,
            chordsOverview: "Cm7 | Fm7 | Dm7b5 – G7(b9) | Ebm7 – Ab7 – Dbmaj7 | Dm7b5 – G7 – Cm7",
            summaryPt: "Estudo de 16 compassos em Bossa Nova (Cm7 → Fm7 → modulação para Db Maior → retorno G7b9), perfeito para fraseado sincopado e toque quente perto da roseta.",
            summaryEn: "16-bar Bossa Nova study (Cm7 → Fm7 → Db Major modulation → G7b9 return), ideal for syncopated phrasing and warm plucking near the Oud rosette.",
            steps: []
        ),
        ExtendedRepertoireEntry(
            id: "jazz_dark_eyes_gypsy",
            category: "Jazz & Fusão",
            formKey: "swing",
            difficulty: 3,
            titlePt: "Dark Eyes / Ochi Chernye (Gypsy Jazz)",
            titleEn: "Dark Eyes / Ochi Chernye (Gypsy Jazz)",
            maqamId: "nahawand",
            rootQ: 4,
            iqaId: "jazz_swing",
            bpm: 132,
            chordsOverview: "A7 | Dm6 | A7 | Dm6 | Gm6 | Dm6 | A7(b9) | Dm6",
            summaryPt: "Standard em domínio público célebre no Gypsy Jazz (Menor Harmônica em Ré). Ponte direta entre a sensível A7(b9), arpejos diminutos e a palhetada virtuosística da Risha.",
            summaryEn: "Public-domain Gypsy Jazz staple (D Harmonic Minor). Directly bridges A7(b9) leading-tone tension, diminished arpeggios, and agile Risha picking.",
            steps: []
        ),
        ExtendedRepertoireEntry(
            id: "jazz_footprints_68_study",
            category: "Jazz & Fusão",
            formKey: "modal",
            difficulty: 3,
            titlePt: "Passos em 6/8 (Minor Blues Modal)",
            titleEn: "Footsteps in 6/8 (Modal Minor Blues)",
            maqamId: "nahawand",
            rootQ: 0,
            iqaId: "chaabi_68",
            bpm: 126,
            chordsOverview: "Cm7 | Fm7 | F#m7b5 – F7(#11) – E7(alt) – A7(alt) | Cm7",
            summaryPt: "Estudo em 6/8 afro-jazz/magrebino sobre blues menor modal em Dó: funde o ostinato ternário 6/8, a escala Blues (b5) e o turnaround alterado antes da tônica.",
            summaryEn: "6/8 Afro-Jazz / Maghrebi modal minor blues study in C: blends a ternary 6/8 ostinato, Blues scale (b5), and an altered turnaround back to tonic.",
            steps: []
        ),
        ExtendedRepertoireEntry(
            id: "jazz_oud_bebop_changes",
            category: "Jazz & Fusão",
            formKey: "swing",
            difficulty: 4,
            titlePt: "Oud Trio Bebop Changes (Menor Melódica)",
            titleEn: "Oud Trio Bebop Changes (Melodic Minor)",
            maqamId: "nahawand",
            rootQ: 0,
            iqaId: "jazz_swing",
            bpm: 138,
            chordsOverview: "CmMaj7 – Am7b5 – Dm7 – G7(alt) | E7 – A7 – D7 – G7 | CmMaj7",
            summaryPt: "Estudo de nível mestre na estética de Oud Trio contemporâneo: linhas bebop em colcheias com Risha alternada ↓/↑, Menor Melódica e ponte em ciclo de dominantes.",
            summaryEn: "Mastery-level contemporary Oud Trio study: crisp eighth-note bebop lines with alternating ↓/↑ Risha, Melodic Minor color, and a dominant-cycle bridge.",
            steps: []
        ),
    ]

    public static var dulabs: [ExtendedRepertoireEntry] { allEntries.filter { $0.category == "Dulab" } }
    public static var classicalPieces: [ExtendedRepertoireEntry] { allEntries.filter { $0.category == "Clássico" } }
    public static var jazzStandards: [ExtendedRepertoireEntry] { allEntries.filter { $0.category == "Jazz & Fusão" } }
}
