import Foundation
import SwiftUI

// MARK: - Pillar 5: Multilingual i18n (PT-BR, EN, ES, AR with RTL, TR)

public enum SayrLanguage: String, CaseIterable, Identifiable, Codable, Sendable {
    case ptBR = "pt-BR"
    case en = "en"
    case es = "es"
    case ar = "ar"
    case tr = "tr"

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .ptBR: return "Português (BR)"
        case .en: return "English"
        case .es: return "Español"
        case .ar: return "العربية"
        case .tr: return "Türkçe"
        }
    }

    public var shortCode: String {
        switch self {
        case .ptBR: return "PT"
        case .en: return "EN"
        case .es: return "ES"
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
        "portal.home": [.ptBR: "Santuário", .en: "Sanctuary", .es: "Santuario", .ar: "الملاذ", .tr: "Sığınak"],
        "portal.oud": [.ptBR: "Oud", .en: "Oud", .es: "Laúd", .ar: "العود", .tr: "Ud"],
        "portal.fretlab": [.ptBR: "FretLab", .en: "FretLab", .es: "FretLab", .ar: "مختبر الجيتار", .tr: "FretLab"],
        "portal.microlab": [.ptBR: "MicroLab", .en: "MicroLab", .es: "MicroLab", .ar: "مختبر الميكروتون", .tr: "MikroLab"],
        "portal.iqa": [.ptBR: "Iqa'", .en: "Iqa'", .es: "Iqa'", .ar: "الإيقاع", .tr: "Usul / Iqa'"],
        "portal.melograph": [.ptBR: "Melograph", .en: "Melograph", .es: "Melógrafo", .ar: "الميلوغراف", .tr: "Melograf"],
        "portal.study": [.ptBR: "Dossiês", .en: "Study Dossiers", .es: "Dosieres", .ar: "ملفات الدراسة", .tr: "Çalışma Dosyaları"],
        "action.command_palette": [.ptBR: "Paleta de Comandos (⌘K)", .en: "Command Palette (⌘K)", .es: "Paleta de Comandos (⌘K)", .ar: "لوحة الأوامر (⌘K)", .tr: "Komut Paleti (⌘K)"],
        "action.vamp": [.ptBR: "Vamp Engine", .en: "Vamp Engine", .es: "Motor Vamp", .ar: "محرك الفامب", .tr: "Vamp Motoru"],
        "action.setlist": [.ptBR: "Modo Palco / Setlist", .en: "Stage Setlist", .es: "Modo Escenario", .ar: "قائمة الحفل", .tr: "Sahne Listesi"],
        "action.handsfree": [.ptBR: "Pedal Hands-Free", .en: "Hands-Free Pedal", .es: "Pedal Manos Libres", .ar: "دواسة بدون يدين", .tr: "Eller Serbest Pedal"],
        "action.custom_tuning": [.ptBR: "Afinação Customizada", .en: "Custom Tuning", .es: "Afinación Propia", .ar: "دوزان مخصص", .tr: "Özel Akort"],
        "action.classroom": [.ptBR: "Sala de Aula & Pacotes", .en: "Classroom & Vault", .es: "Aula y Paquetes", .ar: "الفصل الدراسي والحزم", .tr: "Sınıf ve Paketler"],
        "action.connectivity": [.ptBR: "BLE-MIDI & OSC", .en: "BLE-MIDI & OSC", .es: "BLE-MIDI y OSC", .ar: "بلوتوث MIDI و OSC", .tr: "BLE-MIDI & OSC"],
        "action.manual": [.ptBR: "Manual & Glossário", .en: "Manual & Glossary", .es: "Manual y Glosario", .ar: "الدليل والمعجم", .tr: "Kılavuz ve Sözlük"],
        "action.workbook": [.ptBR: "Exportar Caderno PDF", .en: "Export PDF Workbook", .es: "Exportar Cuaderno PDF", .ar: "تصدير كراسة PDF", .tr: "PDF Çalışma Kitabı"],
        "fretlab.caged": [.ptBR: "Digitação CAGED / 3NPS", .en: "CAGED / 3NPS Fingering", .es: "Digitación CAGED / 3NPS", .ar: "وضعيات CAGED / 3NPS", .tr: "CAGED / 3NPS Pozisyon"],
        "fretlab.clarity": [.ptBR: "Clareza de Braço", .en: "Fret Clarity", .es: "Claridad de Diapasón", .ar: "وضوح الرقبة", .tr: "Klavye Netliği"],
        "fretlab.voicings": [.ptBR: "Gerador de Voicings", .en: "Voicing Engine", .es: "Motor de Voicings", .ar: "مولد التآلفات", .tr: "Akor Voicing Motoru"],
        "fretlab.modal_diff": [.ptBR: "Comparador Modal (Diff)", .en: "Modal Diff", .es: "Comparador Modal", .ar: "مقارنة المقامات", .tr: "Makam Karşılaştırma"],
        "fretlab.tension": [.ptBR: "Motor de Tensão", .en: "Tension Engine", .es: "Motor de Tensión", .ar: "محرك التوتر اللحني", .tr: "Gerilim Motoru"],
        "melo.polycqt": [.ptBR: "Análise Polifônica (Poly-CQT)", .en: "Polyphonic CQT", .es: "CQT Polifónico", .ar: "تحليل متعدد الأصوات", .tr: "Çoksesli Poly-CQT"],
        "melo.takelab": [.ptBR: "TakeLab A/B & Relatório", .en: "TakeLab A/B & Report", .es: "TakeLab A/B e Informe", .ar: "مقارنة التسجيلات", .tr: "TakeLab A/B ve Rapor"],
        "status.ready": [.ptBR: "Pronto", .en: "Ready", .es: "Listo", .ar: "جاهز", .tr: "Hazır"],
        "status.playing": [.ptBR: "Tocando", .en: "Playing", .es: "Reproduciendo", .ar: "قيد التشغيل", .tr: "Çalıyor"],
        "label.root": [.ptBR: "Tônica", .en: "Root", .es: "Tónica", .ar: "القرار", .tr: "Karar"],
        "label.bpm": [.ptBR: "Andamento", .en: "Tempo", .es: "Tempo", .ar: "السرعة", .tr: "Tempo"],
        "label.tuning": [.ptBR: "Afinação", .en: "Tuning", .es: "Afinación", .ar: "الدوزان", .tr: "Akort"]
    ]

    public static func t(_ key: String, lang: SayrLanguage) -> String {
        if let dict = table[key] {
            return dict[lang] ?? dict[.ptBR] ?? key
        }
        return key
    }
}
