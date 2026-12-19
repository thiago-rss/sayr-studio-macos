import Foundation
import SwiftUI

// MARK: - Pillar 5 + Frente 2: Multilingual i18n (PT-BR, EN, ES, FR, AR with RTL, TR)

public enum SayrLanguage: String, CaseIterable, Identifiable, Codable, Sendable {
    case ptBR = "pt-BR"
    case en = "en"
    case es = "es"
    case fr = "fr"
    case ar = "ar"
    case tr = "tr"

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .ptBR: return "Português (BR)"
        case .en: return "English"
        case .es: return "Español"
        case .fr: return "Français"
        case .ar: return "العربية"
        case .tr: return "Türkçe"
        }
    }

    public var shortCode: String {
        switch self {
        case .ptBR: return "PT"
        case .en: return "EN"
        case .es: return "ES"
        case .fr: return "FR"
        case .ar: return "AR"
        case .tr: return "TR"
        }
    }

    public var isRTL: Bool {
        self == .ar
    }

    public var layoutDirection: LayoutDirection {
        isRTL ? .rightToLeft : .leftToRight
    }
}

public enum SayrStrings {
    private static let table: [String: [SayrLanguage: String]] = [
        "portal.home": [.ptBR: "Início", .en: "Home", .es: "Inicio", .fr: "Accueil", .ar: "الرئيسية", .tr: "Ana Sayfa"],
        "portal.oud": [.ptBR: "Oud", .en: "Oud", .es: "Laúd", .fr: "Oud", .ar: "العود", .tr: "Ud"],
        "portal.fretlab": [.ptBR: "FretLab", .en: "FretLab", .es: "FretLab", .fr: "FretLab", .ar: "مختبر الجيتار", .tr: "FretLab"],
        "portal.microlab": [.ptBR: "MicroLab", .en: "MicroLab", .es: "MicroLab", .fr: "MicroLab", .ar: "مختبر الميكروتون", .tr: "MikroLab"],
        "portal.iqa": [.ptBR: "Iqa' (Ciclos Rítmicos)", .en: "Iqa' (Rhythmic Cycles)", .es: "Iqa' (Ciclos Rítmicos)", .fr: "Iqa' (Cycles Rythmiques)", .ar: "الإيقاع", .tr: "Usul / Iqa'"],
        "portal.melograph": [.ptBR: "Melograph", .en: "Melograph", .es: "Melógrafo", .fr: "Mélographe", .ar: "الميلوغراف", .tr: "Melograf"],
        "portal.study": [.ptBR: "Estudo & Dossiês", .en: "Study & Dossiers", .es: "Estudio y Dosieres", .fr: "Étude et Dossiers", .ar: "الدراسة والملفات", .tr: "Çalışma Dosyaları"],
        "nav.stage": [.ptBR: "Palco", .en: "Stage", .es: "Escenario", .fr: "Scène", .ar: "المسرح", .tr: "Sahne"],
        "action.command_palette": [.ptBR: "Paleta de Comandos (⌘K)", .en: "Command Palette (⌘K)", .es: "Paleta de Comandos (⌘K)", .fr: "Palette de Commandes (⌘K)", .ar: "لوحة الأوامر (⌘K)", .tr: "Komut Paleti (⌘K)"],
        "action.vamp": [.ptBR: "Vamp Engine", .en: "Vamp Engine", .es: "Motor Vamp", .fr: "Moteur Vamp", .ar: "محرك الفامب", .tr: "Vamp Motoru"],
        "action.setlist": [.ptBR: "Modo Palco / Setlist", .en: "Stage Setlist", .es: "Modo Escenario", .fr: "Mode Scène / Setlist", .ar: "قائمة الحفل", .tr: "Sahne Listesi"],
        "action.handsfree": [.ptBR: "Pedal Hands-Free", .en: "Hands-Free Pedal", .es: "Pedal Manos Libres", .fr: "Pédale Mains Libres", .ar: "دواسة بدون يدين", .tr: "Eller Serbest Pedal"],
        "action.custom_tuning": [.ptBR: "Afinação Customizada", .en: "Custom Tuning", .es: "Afinación Propia", .fr: "Accordage Personnalisé", .ar: "دوزان مخصص", .tr: "Özel Akort"],
        "action.classroom": [.ptBR: "Sala de Aula & Pacotes", .en: "Classroom & Vault", .es: "Aula y Paquetes", .fr: "Classe & Coffre", .ar: "الفصل الدراسي والحزم", .tr: "Sınıf ve Paketler"],
        "action.connectivity": [.ptBR: "BLE-MIDI & OSC", .en: "BLE-MIDI & OSC", .es: "BLE-MIDI y OSC", .fr: "BLE-MIDI & OSC", .ar: "بلوتوث MIDI و OSC", .tr: "BLE-MIDI & OSC"],
        "action.manual": [.ptBR: "Manual & Glossário", .en: "Manual & Glossary", .es: "Manual y Glosario", .fr: "Manuel & Glossaire", .ar: "الدليل والمعجم", .tr: "Kılavuz ve Sözlük"],
        "action.workbook": [.ptBR: "Exportar Caderno PDF", .en: "Export PDF Workbook", .es: "Exportar Cuaderno PDF", .fr: "Exporter Cahier PDF", .ar: "تصدير كراسة PDF", .tr: "PDF Çalışma Kitabı"],
        "action.guided_study": [.ptBR: "Sessão Guiada de Prática", .en: "Guided Practice Session", .es: "Sesión Guiada de Práctica", .fr: "Séance de Pratique Guidée", .ar: "جلسة تدريب موجهة", .tr: "Rehberli Çalışma Oturumu"],
        "action.sayrpack_sync": [.ptBR: "Pacote .sayrpack (Web ↔ Mac)", .en: ".sayrpack Bundle (Web ↔ Mac)", .es: "Paquete .sayrpack (Web ↔ Mac)", .fr: "Archive .sayrpack (Web ↔ Mac)", .ar: "حزمة .sayrpack للمزامنة", .tr: ".sayrpack Paketi (Web ↔ Mac)"],
        "settings.colorblind": [.ptBR: "Modo Daltônico Global", .en: "Global Colorblind Mode", .es: "Modo Daltónico Global", .fr: "Mode Daltonien Global", .ar: "وضع عمى الألوان الشامل", .tr: "Genel Renk Körlüğü Modu"],
        "mode.free": [.ptBR: "Livre (Sem Escala)", .en: "Free (No Scale)", .es: "Libre (Sin Escala)", .fr: "Libre (Sans Gamme)", .ar: "حر (بدون مقام)", .tr: "Serbest (Makamsız)"],
        "term.maqam": [.ptBR: "Maqam (sistema modal)", .en: "Maqam (modal system)", .es: "Maqam (sistema modal)", .fr: "Maqam (système modal)", .ar: "المقام", .tr: "Makam (modal sistem)"],
        "term.jins": [.ptBR: "Jins (célula de 3 a 5 notas)", .en: "Jins (3–5 note modal cell)", .es: "Jins (célula modal de 3–5 notas)", .fr: "Jins (cellule modale de 3–5 notes)", .ar: "الجنس", .tr: "Cins (dörtlü/beşli)"],
        "term.ghammaz": [.ptBR: "Ghammaz (grau pivô de modulação)", .en: "Ghammaz (pivot modulation degree)", .es: "Ghammaz (grado pivote de modulación)", .fr: "Ghammaz (degré pivot de modulation)", .ar: "الغمّاز", .tr: "Güçlü (eksen perde)"],
        "term.iqa": [.ptBR: "Iqa' (ciclo rítmico métrico)", .en: "Iqa' (metric rhythmic cycle)", .es: "Iqa' (ciclo rítmico métrico)", .fr: "Iqa' (cycle rythmique métrique)", .ar: "الإيقاع", .tr: "Usul (ritim döngüsü)"],
        "term.sayr": [.ptBR: "Sayr (trajetória melódica do modo)", .en: "Sayr (melodic pathway of the mode)", .es: "Sayr (trayectoria melódica del modo)", .fr: "Sayr (parcours mélodique du mode)", .ar: "السير اللحني", .tr: "Seyir (melodik akış)"],
        "fretlab.caged": [.ptBR: "Digitação CAGED / 3NPS", .en: "CAGED / 3NPS Fingering", .es: "Digitación CAGED / 3NPS", .fr: "Doigté CAGED / 3NPS", .ar: "وضعيات CAGED / 3NPS", .tr: "CAGED / 3NPS Pozisyon"],
        "fretlab.clarity": [.ptBR: "Clareza de Braço", .en: "Fret Clarity", .es: "Claridad de Diapasón", .fr: "Clarté du Manche", .ar: "وضوح الرقبة", .tr: "Klavye Netliği"],
        "fretlab.voicings": [.ptBR: "Gerador de Voicings", .en: "Voicing Engine", .es: "Motor de Voicings", .fr: "Générateur de Voicings", .ar: "مولد التآلفات", .tr: "Akor Voicing Motoru"],
        "fretlab.modal_diff": [.ptBR: "Comparador Modal (Diff)", .en: "Modal Diff", .es: "Comparador Modal", .fr: "Comparateur Modal (Diff)", .ar: "مقارنة المقامات", .tr: "Makam Karşılaştırma"],
        "fretlab.tension": [.ptBR: "Motor de Tensão", .en: "Tension Engine", .es: "Motor de Tensión", .fr: "Moteur de Tension", .ar: "محرك التوتر اللحني", .tr: "Gerilim Motoru"],
        "melo.polycqt": [.ptBR: "Análise Polifônica (Poly-CQT)", .en: "Polyphonic CQT", .es: "CQT Polifónico", .fr: "Analyse Polyphonique (Poly-CQT)", .ar: "تحليل متعدد الأصوات", .tr: "Çoksesli Poly-CQT"],
        "melo.takelab": [.ptBR: "TakeLab A/B & Relatório", .en: "TakeLab A/B & Report", .es: "TakeLab A/B e Informe", .fr: "TakeLab A/B & Rapport", .ar: "مقارنة التسجيلات", .tr: "TakeLab A/B ve Rapor"],
        "status.ready": [.ptBR: "Pronto", .en: "Ready", .es: "Listo", .fr: "Prêt", .ar: "جاهز", .tr: "Hazır"],
        "status.playing": [.ptBR: "Tocando", .en: "Playing", .es: "Reproduciendo", .fr: "En lecture", .ar: "قيد التشغيل", .tr: "Çalıyor"],
        "label.root": [.ptBR: "Tônica", .en: "Root", .es: "Tónica", .fr: "Tonique", .ar: "القرار", .tr: "Karar"],
        "label.bpm": [.ptBR: "Andamento", .en: "Tempo", .es: "Tempo", .fr: "Tempo", .ar: "السرعة", .tr: "Tempo"],
        "label.tuning": [.ptBR: "Afinação", .en: "Tuning", .es: "Afinación", .fr: "Accordage", .ar: "الدوزان", .tr: "Akort"],
        "sidebar.studios": [.ptBR: "Estúdios", .en: "Studios", .es: "Estudios", .fr: "Studios", .ar: "الاستوديوهات", .tr: "Stüdyolar"],
        "sidebar.study_ref": [.ptBR: "Estudo & Referência", .en: "Study & Reference", .es: "Estudio y Referencia", .fr: "Étude & Référence", .ar: "الدراسة والمرجع", .tr: "Çalışma ve Referans"],
        "sidebar.stage_session": [.ptBR: "Palco & Sessão", .en: "Stage & Session", .es: "Escenario y Sesión", .fr: "Scène & Session", .ar: "المسرح والجلسة", .tr: "Sahne ve Oturum"],
        "sidebar.connectivity": [.ptBR: "Conectividade & Espaço", .en: "Connectivity & Space", .es: "Conectividad y Espacio", .fr: "Connectivité & Espace", .ar: "الاتصال والمساحة", .tr: "Bağlantı ve Alan"],
        "sidebar.settings": [.ptBR: "Ajustes", .en: "Settings", .es: "Ajustes", .fr: "Réglages", .ar: "الإعدادات", .tr: "Ayarlar"],
        "header.play_scale": [.ptBR: "Tocar Escala", .en: "Play Scale", .es: "Tocar Escala", .fr: "Jouer la Gamme", .ar: "عزف المقام", .tr: "Diziyi Çal"],
        "header.zen_exit": [.ptBR: "Sair do Zen", .en: "Exit Zen", .es: "Salir de Zen", .fr: "Quitter Zen", .ar: "خروج من الزن", .tr: "Zen'den Çık"],
        "workbench.about": [.ptBR: "Sobre a Escala", .en: "About Scale", .es: "Sobre la Escala", .fr: "À Propos", .ar: "عن المقام", .tr: "Makam Hakkında"],
        "workbench.neighbors": [.ptBR: "Escalas Vizinhas", .en: "Neighbor Scales", .es: "Escalas Vecinas", .fr: "Gammes Voisines", .ar: "المقامات المجاورة", .tr: "Komşu Makamlar"],
        "workbench.guide": [.ptBR: "Guia de Estudos", .en: "Study Guide", .es: "Guía de Estudio", .fr: "Guide d'Étude", .ar: "دليل الدراسة", .tr: "Çalışma Rehberi"],
        "workbench.repertoire": [.ptBR: "Repertório", .en: "Repertoire", .es: "Repertorio", .fr: "Répertoire", .ar: "المرجع الموسيقي", .tr: "Repertuvar"],
        "workbench.tools": [.ptBR: "Ferramentas", .en: "Tools", .es: "Herramientas", .fr: "Outils", .ar: "الأدوات", .tr: "Araçlar"],
        "tuner.title": [.ptBR: "Afinador de Instrumento", .en: "Instrument Tuner", .es: "Afinador de Instrumento", .fr: "Accordeur d'Instrument", .ar: "مضبط الآلة", .tr: "Enstrüman Akort Cihazı"]
    ]

    public static func t(_ key: String, lang: SayrLanguage) -> String {
        if let dict = table[key] {
            return dict[lang] ?? dict[.ptBR] ?? key
        }
        return key
    }
}
