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
        "tuner.title": [.ptBR: "Afinador de Instrumento", .en: "Instrument Tuner", .es: "Afinador de Instrumento", .fr: "Accordeur d'Instrument", .ar: "مضبط الآلة", .tr: "Enstrüman Akort Cihazı"],
        "capsule.oud.tuning": [.ptBR: "Afinação & Diapasão", .en: "Tuning & Pitch", .es: "Afinación y Diapasón", .fr: "Accordage & Diapason", .ar: "الدوزان والدرجة", .tr: "Akort & Referans"],
        "capsule.oud.mirror": [.ptBR: "Espelho & Posição", .en: "Fingerboard & Position", .es: "Diapasón y Posición", .fr: "Touche & Position", .ar: "الزند والوضعية", .tr: "Klavye & Pozisyon"],
        "capsule.fretlab.tuning": [.ptBR: "Cordas & Afinação", .en: "Strings & Tuning", .es: "Cuerdas y Afinación", .fr: "Cordes & Accordage", .ar: "الأوتار والدوزان", .tr: "Teller & Akort"],
        "capsule.fretlab.neck": [.ptBR: "Braço & Forma", .en: "Fretboard & Shape", .es: "Mástil y Forma", .fr: "Manche & Forme", .ar: "الرقبة والشكل", .tr: "Sap & Şekil"],
        "capsule.microlab.system": [.ptBR: "Sistema & EDO", .en: "System & EDO", .es: "Sistema y EDO", .fr: "Système & EDO", .ar: "النظام و EDO", .tr: "Sistem & EDO"],
        "capsule.microlab.keyboard": [.ptBR: "Teclado, QWERTY & Scala", .en: "Keyboard, QWERTY & Scala", .es: "Teclado, QWERTY y Scala", .fr: "Clavier, QWERTY & Scala", .ar: "لوحة المفاتيح و Scala", .tr: "Klavye, QWERTY & Scala"],
        "capsule.iqa.rhythm": [.ptBR: "Ritmo & Estilo", .en: "Rhythm & Style", .es: "Ritmo y Estilo", .fr: "Rythme & Style", .ar: "الإيقاع والأسلوب", .tr: "Usul & Stil"],
        "capsule.iqa.tempo": [.ptBR: "Tempo & Groove", .en: "Tempo & Groove", .es: "Tempo y Groove", .fr: "Tempo & Groove", .ar: "السرعة والإحساس", .tr: "Tempo & Groove"],
        "capsule.iqa.kits": [.ptBR: "Timbres & Kits", .en: "Timbres & Kits", .es: "Timbres y Kits", .fr: "Timbres & Kits", .ar: "الأصوات والآلات", .tr: "Tınılar & Kitler"],
        "capsule.iqa.drone": [.ptBR: "Drone & Improviso", .en: "Drone & Improv", .es: "Bordón e Improvisación", .fr: "Bourdon & Impro", .ar: "الدرون والارتجال", .tr: "Dem & Doğaçlama"],
        "capsule.melo.system": [.ptBR: "Sistema & A4", .en: "System & A4", .es: "Sistema y A4", .fr: "Système & A4", .ar: "النظام و A4", .tr: "Sistem & A4"],
        "capsule.melo.capture": [.ptBR: "Captura & Análise", .en: "Capture & Analysis", .es: "Captura y Análisis", .fr: "Capture & Analyse", .ar: "الالتقاط والتحليل", .tr: "Yakalama & Analiz"],
        "capsule.melo.export": [.ptBR: "Drone & Exportar", .en: "Drone & Export", .es: "Bordón y Exportar", .fr: "Bourdon & Export", .ar: "الدرون والتصدير", .tr: "Dem & Dışa Aktar"],
        "capsule.timbre_fx": [.ptBR: "Timbre & Efeitos", .en: "Timbre & FX", .es: "Timbre y Efectos", .fr: "Timbre & Effets", .ar: "الطابع والمؤثرات", .tr: "Tını & Efektler"],
        "melo.status.offline": [.ptBR: "Áudio Offline", .en: "Offline Audio", .es: "Audio Offline", .fr: "Audio Hors-Ligne", .ar: "صوت مسجّل", .tr: "Çevrimdışı Ses"],
        "melo.status.mic_on": [.ptBR: "Microfone Ativo", .en: "Mic Active", .es: "Micrófono Activo", .fr: "Micro Actif", .ar: "الميكروفون نشط", .tr: "Mikrofon Aktif"],
        "melo.status.standby": [.ptBR: "Em Espera", .en: "Standby", .es: "En Espera", .fr: "En Veille", .ar: "في الانتظار", .tr: "Beklemede"],
        "melo.status.drone_on": [.ptBR: "Drone Ativo", .en: "Drone Active", .es: "Bordón Activo", .fr: "Bourdon Actif", .ar: "الدرون نشط", .tr: "Dem Aktif"],
        "legend.root": [.ptBR: "Tônica", .en: "Root", .es: "Tónica", .fr: "Tonique", .ar: "القرار", .tr: "Karar"],
        "legend.dominant": [.ptBR: "Dominante (5ª)", .en: "Dominant (5th)", .es: "Dominante (5ª)", .fr: "Dominante (5e)", .ar: "الغمّاز", .tr: "Güçlü (5'li)"],
        "legend.quartertone": [.ptBR: "Quarto de Tom (-50¢)", .en: "Quarter-Tone (-50¢)", .es: "Cuarto de Tono (-50¢)", .fr: "Quart de Ton (-50¢)", .ar: "ربع تون (-50¢)", .tr: "Çeyrek Ses (-50¢)"],
        "legend.scale": [.ptBR: "Escala", .en: "Scale", .es: "Escala", .fr: "Gamme", .ar: "السلم", .tr: "Dizi"],
        "legend.pivot": [.ptBR: "Nota Pivô", .en: "Pivot Note", .es: "Nota Pivote", .fr: "Note Pivot", .ar: "نغمة محورية", .tr: "Eksen Perde"],
        "legend.chord": [.ptBR: "Acorde", .en: "Chord", .es: "Acorde", .fr: "Accord", .ar: "تآلف", .tr: "Akor"],
        "inspector.title": [.ptBR: "Inspetor", .en: "Inspector", .es: "Inspector", .fr: "Inspecteur", .ar: "المفتش", .tr: "Denetçi"],
        "inspector.theory": [.ptBR: "Teoria", .en: "Theory", .es: "Teoría", .fr: "Théorie", .ar: "النظرية", .tr: "Teori"],
        "inspector.vocal": [.ptBR: "Voz", .en: "Voice", .es: "Voz", .fr: "Voix", .ar: "الصوت", .tr: "Ses"],
        "inspector.studio": [.ptBR: "Estúdio", .en: "Studio", .es: "Estudio", .fr: "Studio", .ar: "الاستوديو", .tr: "Stüdyo"],
        "vocal.title": [.ptBR: "COMPANION VOCAL 24-TET", .en: "24-TET VOCAL COMPANION", .es: "ASISTENTE VOCAL 24-TET", .fr: "COMPAGNON VOCAL 24-TET", .ar: "مرافق الغناء الميكروتوني", .tr: "24-TET VOKAL REHBERİ"],
        "vocal.tab.practice": [.ptBR: "Prática", .en: "Practice", .es: "Práctica", .fr: "Pratique", .ar: "تدريب", .tr: "Pratik"],
        "vocal.tab.theory": [.ptBR: "Teoria Vocal", .en: "Vocal Theory", .es: "Teoría Vocal", .fr: "Théorie Vocale", .ar: "نظرية الغناء", .tr: "Vokal Teori"],
        "vocal.register": [.ptBR: "Registro Vocal", .en: "Vocal Register", .es: "Registro Vocal", .fr: "Registre Vocal", .ar: "الطبقة الصوتية", .tr: "Ses Aralığı"],
        "vocal.exercises": [.ptBR: "Vocalizes Microtonais", .en: "Microtonal Vocalizes", .es: "Vocalizaciones Microtonales", .fr: "Vocalises Microtonales", .ar: "تمارين الغناء", .tr: "Mikrotonal Egzersizler"],
        "vocal.play_ref": [.ptBR: "Tocar na Minha Voz", .en: "Play in My Range", .es: "Tocar en Mi Voz", .fr: "Jouer dans Ma Voix", .ar: "عزف في طبقتي", .tr: "Sesimde Çal"],
        "melo.flow.mirror": [.ptBR: "Espelho de Frase", .en: "Phrase Mirror", .es: "Espejo de Frase", .fr: "Miroir de Phrase", .ar: "مرآة الجملة", .tr: "Cümle Aynası"],
        "melo.flow.vocal": [.ptBR: "Companion Vocal", .en: "Vocal Companion", .es: "Asistente Vocal", .fr: "Compagnon Vocal", .ar: "مرافق الغناء", .tr: "Vokal Rehber"],
        "melo.flow.study": [.ptBR: "Estudo de Gravação", .en: "Recording Study", .es: "Estudio de Grabación", .fr: "Étude d'Enregistrement", .ar: "دراسة التسجيل", .tr: "Kayıt Çalışması"],
        "portal.basslab": [.ptBR: "Sayr BassLab", .en: "Sayr BassLab", .es: "Sayr BassLab", .fr: "Sayr BassLab", .ar: "سير باس لاب", .tr: "Sayr BassLab"],
        "portal.takht": [.ptBR: "Sayr Ensemble", .en: "Sayr Ensemble", .es: "Sayr Ensemble", .fr: "Sayr Ensemble", .ar: "سير إنسمبل", .tr: "Sayr Ensemble"],
        "capsule.ensemble.arrangement": [.ptBR: "Arranjo & Repertório", .en: "Arrangement & Repertoire", .es: "Arreglo y Repertorio", .fr: "Arrangement & Répertoire", .ar: "التوزيع والمرجع", .tr: "Düzenleme & Repertuvar"],
        "capsule.ensemble.modulation": [.ptBR: "Modulação / Compasso", .en: "Per-Bar Modulation", .es: "Modulación / Compás", .fr: "Modulation / Mesure", .ar: "التحويل لكل مازورة", .tr: "Ölçü Başı Geçki"],
        "capsule.ensemble.voices": [.ptBR: "Vozes & Timbres", .en: "Voices & Timbres", .es: "Voces y Timbres", .fr: "Voix & Timbres", .ar: "الأصوات والطوابع", .tr: "Sesler & Tınılar"],
        "capsule.ensemble.tempo": [.ptBR: "Andamento & Exportar", .en: "Tempo & Export", .es: "Tempo y Exportar", .fr: "Tempo & Export", .ar: "السرعة والتصدير", .tr: "Tempo & Dışa Aktar"],
        "bass.walking": [.ptBR: "Walking Bass 4/4", .en: "4/4 Walking Bass", .es: "Walking Bass 4/4", .fr: "Walking Bass 4/4", .ar: "باص مشي 4/4", .tr: "Walking Bass 4/4"],
        "bass.fretless": [.ptBR: "Fretless 24-TET", .en: "24-TET Fretless", .es: "Fretless 24-TET", .fr: "Fretless 24-TET", .ar: "باص بلا دساتين", .tr: "Perdesiz 24-TET"],
        "bass.simandl": [.ptBR: "Simandl 1-2-4", .en: "Simandl 1-2-4", .es: "Simandl 1-2-4", .fr: "Simandl 1-2-4", .ar: "أصابع سيماندل", .tr: "Simandl 1-2-4"],
        "takht.intiqal": [.ptBR: "Modulação por Compasso", .en: "Per-Bar Modulation", .es: "Modulación por Compás", .fr: "Modulation par Mesure", .ar: "التحويل لكل مازورة", .tr: "Ölçü Başı Geçki"],
        "fretlab.line_mode": [.ptBR: "Modo Linha", .en: "Line Mode", .es: "Modo Línea", .fr: "Mode Ligne", .ar: "وضع الخط", .tr: "Çizgi Modu"],
        "fretlab.etude": [.ptBR: "Gerar Estudo", .en: "Generate Etude", .es: "Generar Estudio", .fr: "Générer Étude", .ar: "توليد تمرين", .tr: "Etüt Üret"],
        "sync.lan": [.ptBR: "SayrSync LAN", .en: "SayrSync LAN", .es: "SayrSync LAN", .fr: "SayrSync LAN", .ar: "مزامنة محلية", .tr: "SayrSync LAN"],
        "capsule.bass.tuning": [.ptBR: "BAIXO & AFINAÇÃO", .en: "BASS & TUNING", .es: "BAJO Y AFINACIÓN", .fr: "BASSE & ACCORDAGE", .ar: "الباص والدوزان", .tr: "BAS & AKORT"],
        "capsule.bass.neck": [.ptBR: "BRAÇO, FORMA & POSIÇÃO", .en: "NECK, FORM & POSITION", .es: "MÁSTIL, FORMA Y POSICIÓN", .fr: "MANCHE, FORME & POSITION", .ar: "الرقبة والشكل والموضع", .tr: "SAP, FORM & POZİSYON"],
        "capsule.bass.articulation": [.ptBR: "ARTICULAÇÃO & EFEITOS", .en: "ARTICULATION & FX", .es: "ARTICULACIÓN Y EFECTOS", .fr: "ARTICULATION & EFFETS", .ar: "الأداء والمؤثرات", .tr: "ARTİKÜLASYON & EFEKT"],
        "bass.staff": [.ptBR: "Pauta 𝄢", .en: "Staff 𝄢", .es: "Pentagrama 𝄢", .fr: "Portée 𝄢", .ar: "مدرج 𝄢", .tr: "Porte 𝄢"],
        "bass.quarter_guides": [.ptBR: "Guias ¼", .en: "¼ Guides", .es: "Guías ¼", .fr: "Guides ¼", .ar: "دليل ¼", .tr: "¼ Kılavuz"],
        "bass.play_line": [.ptBR: "Tocar Linha", .en: "Play Line", .es: "Tocar Línea", .fr: "Jouer Ligne", .ar: "عزف الخط", .tr: "Çizgi Çal"],
        "bass.stop_line": [.ptBR: "Parar", .en: "Stop", .es: "Detener", .fr: "Arrêter", .ar: "إيقاف", .tr: "Durdur"],
        "bass.clef_f": [.ptBR: "CLAVE DE FÁ", .en: "BASS CLEF", .es: "CLAVE DE FA", .fr: "CLÉ DE FA", .ar: "مفتاح فا", .tr: "FA ANAHTARI"],
        "ensemble.open_chamber": [.ptBR: "Câmara Livre", .en: "Open Chamber", .es: "Cámara Libre", .fr: "Chambre Libre", .ar: "حجرة حرة", .tr: "Açık Oda"],
        "ensemble.add_voice": [.ptBR: "+ Voz", .en: "+ Voice", .es: "+ Voz", .fr: "+ Voix", .ar: "+ صوت", .tr: "+ Ses"],
        "ensemble.import_xml": [.ptBR: "Importar MusicXML", .en: "Import MusicXML", .es: "Importar MusicXML", .fr: "Importer MusicXML", .ar: "استيراد MusicXML", .tr: "MusicXML İçe Aktar"],
        "ensemble.unified_pdf": [.ptBR: "Caderno Unificado PDF", .en: "Unified Workbook PDF", .es: "Cuaderno Unificado PDF", .fr: "Cahier Unifié PDF", .ar: "دفتر موحد PDF", .tr: "Birleşik Defter PDF"],
        "ensemble.export": [.ptBR: "Exportar", .en: "Export", .es: "Exportar", .fr: "Exporter", .ar: "تصدير", .tr: "Dışa Aktar"],
        "ensemble.play": [.ptBR: "Tocar", .en: "Play", .es: "Tocar", .fr: "Jouer", .ar: "تشغيل", .tr: "Çal"],
        "ensemble.stop": [.ptBR: "Parar", .en: "Stop", .es: "Detener", .fr: "Arrêter", .ar: "إيقاف", .tr: "Durdur"],
        "ensemble.undo": [.ptBR: "Desfazer", .en: "Undo", .es: "Deshacer", .fr: "Annuler", .ar: "تراجع", .tr: "Geri Al"],
        "ensemble.redo": [.ptBR: "Refazer", .en: "Redo", .es: "Rehacer", .fr: "Rétablir", .ar: "إعادة", .tr: "Yinele"],
        "ensemble.save": [.ptBR: "Salvar .sayr", .en: "Save .sayr", .es: "Guardar .sayr", .fr: "Enregistrer .sayr", .ar: "حفظ .sayr", .tr: "Kaydet .sayr"],
        "ensemble.open": [.ptBR: "Abrir .sayr", .en: "Open .sayr", .es: "Abrir .sayr", .fr: "Ouvrir .sayr", .ar: "فتح .sayr", .tr: "Aç .sayr"],
        "drumlab.track": [.ptBR: "Pista", .en: "Track", .es: "Pista", .fr: "Piste", .ar: "مسار", .tr: "Kanal"],
        "drumlab.tracks_upper": [.ptBR: "PISTAS", .en: "TRACKS", .es: "PISTAS", .fr: "PISTES", .ar: "مسارات", .tr: "KANAL"],
        "drumlab.engine": [.ptBR: "MOTOR", .en: "ENGINE", .es: "MOTOR", .fr: "MOTEUR", .ar: "المحرك", .tr: "MOTOR"],
        "drumlab.steps": [.ptBR: "PASSOS", .en: "STEPS", .es: "PASOS", .fr: "PAS", .ar: "الخطوات", .tr: "ADIM"],
        "drumlab.gain": [.ptBR: "GANHO", .en: "GAIN", .es: "GANANCIA", .fr: "GAIN", .ar: "الكسب", .tr: "KAZANÇ"],
        "drumlab.stems24": [.ptBR: "Stems 24-bit", .en: "24-bit Stems", .es: "Stems 24-bit", .fr: "Stems 24-bit", .ar: "مسارات 24-بت", .tr: "24-bit Stemler"],
        "drumlab.clear": [.ptBR: "Limpar", .en: "Clear", .es: "Limpiar", .fr: "Effacer", .ar: "مسح", .tr: "Temizle"],
        "drumlab.custom_kit": [.ptBR: "Kit Customizado", .en: "Custom Kit", .es: "Kit Personalizado", .fr: "Kit Personnalisé", .ar: "طقم مخصص", .tr: "Özel Kit"],
        "drumlab.sequencer_title": [.ptBR: "SEQUENCIADOR DRUMLAB · 28 TIMBRES C++20 · CLIQUE NO PASSO: NORMAL → ACENTO → FANTASMA", .en: "DRUMLAB SEQUENCER · 28 C++20 VOICES · CLICK STEP: HIT → ACCENT → GHOST", .es: "SECUENCIADOR DRUMLAB · 28 TIMBRES C++20 · CLIC EN PASO: NORMAL → ACENTO → FANTASMA", .fr: "SÉQUENCEUR DRUMLAB · 28 TIMBRES C++20 · CLIC PAS : NORMAL → ACCENT → FANTÔME", .ar: "مُنسّق الإيقاع DRUMLAB · 28 صوتًا C++20 · نقرة: عادي ← نبرة ← خفيف", .tr: "DRUMLAB SIRALAYICI · 28 C++20 SES · ADIM TIKLA: NORMAL → VURGU → HAYALET"],
        "drumlab.picker_title": [.ptBR: "ESCOLHER TIMBRE PERCUSSIVO (28 VOZES C++20)", .en: "CHOOSE PERCUSSION VOICE (28 C++20 VOICES)", .es: "ELEGIR TIMBRE PERCUSIVO (28 VOCES C++20)", .fr: "CHOISIR TIMBRE PERCUSSIF (28 VOIX C++20)", .ar: "اختيار صوت إيقاعي (28 صوتًا C++20)", .tr: "PERKÜSYON SESİ SEÇ (28 C++20 SES)"],
        "drumlab.fill_all": [.ptBR: "Preencher todos os passos", .en: "Fill all steps", .es: "Rellenar todos los pasos", .fr: "Remplir tous les pas", .ar: "ملء كل الخطوات", .tr: "Tüm adımları doldur"],
        "drumlab.fill_2": [.ptBR: "Preencher a cada 2 passos", .en: "Fill every 2 steps", .es: "Rellenar cada 2 pasos", .fr: "Remplir tous les 2 pas", .ar: "ملء كل خطوتين", .tr: "Her 2 adımda doldur"],
        "drumlab.fill_4": [.ptBR: "Preencher a cada 4 passos", .en: "Fill every 4 steps", .es: "Rellenar cada 4 passos", .fr: "Remplir tous les 4 pas", .ar: "ملء كل 4 خطوات", .tr: "Her 4 adımda doldur"],
        "drumlab.clear_track": [.ptBR: "Limpar passos da pista", .en: "Clear track steps", .es: "Limpiar pasos de la pista", .fr: "Effacer les pas de la piste", .ar: "مسح خطوات المسار", .tr: "Kanal adımlarını temizle"],
        "drumlab.duplicate_track": [.ptBR: "Duplicar pista", .en: "Duplicate track", .es: "Duplicar pista", .fr: "Dupliquer la piste", .ar: "تكرار المسار", .tr: "Kanalı çoğalt"],
        "drumlab.move_up": [.ptBR: "Mover para cima", .en: "Move up", .es: "Subir pista", .fr: "Monter la piste", .ar: "تحريك لأعلى", .tr: "Yukarı taşı"],
        "drumlab.move_down": [.ptBR: "Mover para baixo", .en: "Move down", .es: "Bajar pista", .fr: "Descendre la piste", .ar: "تحريك لأسفل", .tr: "Aşağı taşı"],
        "drumlab.remove_track": [.ptBR: "Remover pista", .en: "Remove track", .es: "Eliminar pista", .fr: "Supprimer la piste", .ar: "حذف المسار", .tr: "Kanalı kaldır"]
    ]

    public static func t(_ key: String, lang: SayrLanguage) -> String {
        if let dict = table[key] {
            return dict[lang] ?? dict[.ptBR] ?? key
        }
        return key
    }
}
