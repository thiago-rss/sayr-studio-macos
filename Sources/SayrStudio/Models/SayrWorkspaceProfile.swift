import Foundation

/// ADR-002 / ADR-003: Perfis modulares de superfície do Sayr Studio (macOS).
/// No Desktop, o perfil padrão é `.production` (Hub de Produção Microtonal & Ponte DAW com 8 AUv3s),
/// enquanto `.pedagogy` e `.classroomBoard` atuam como modos enxutos para aulas presenciais/projetor
/// (a casa oficial democrática da Pedagogia é o Portal Web `sayr-audio-labs` + 6 PWAs).
public enum SayrWorkspaceProfile: String, CaseIterable, Identifiable, Codable, Sendable {
    case production = "production"
    case pedagogy = "pedagogy"
    case classroomBoard = "classroom_board"

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .production: return "Estúdio & Produção DAW"
        case .pedagogy: return "Pedagogia & Aula"
        case .classroomBoard: return "Modo Lousa"
        }
    }

    public var shortLabel: String {
        switch self {
        case .production: return "Produção"
        case .pedagogy: return "Pedagogia"
        case .classroomBoard: return "Lousa"
        }
    }

    public var subtitle: String {
        switch self {
        case .production:
            return "Hub nativo de produção microtonal e ponte Instrumento Real ↔ DAW: 8 AUv3s, Oud Rig (cordas duplas), Audio-to-MPE, Rack FX, Looper e Arranjador."
        case .pedagogy:
            return "Modo enxuto no Mac para prática e aulas presenciais (sincronizado com o Portal Web pedagógico via .scl, .sayrpack e MusicXML)."
        case .classroomBoard:
            return "Tela limpa para projetor ou aula online: barra recolhida, alto contraste e controles essenciais."
        }
    }

    public var sfSymbol: String {
        switch self {
        case .production: return "slider.horizontal.3"
        case .pedagogy: return "graduationcap.fill"
        case .classroomBoard: return "rectangle.on.rectangle"
        }
    }

    /// IDs dos portais exibidos na barra lateral para manter cada modo focado no seu propósito.
    public var visiblePortalRawValues: [String] {
        switch self {
        case .pedagogy:
            return ["oud", "melograph", "iqa", "fretlab", "basslab", "microlab"]
        case .classroomBoard:
            return ["oud", "melograph", "iqa", "fretlab", "microlab"]
        case .production:
            return ["oud", "fretlab", "basslab", "microlab", "melograph", "iqa", "takht"]
        }
    }

    /// Exibe cadeia avançada de FX v2/v3, Studio Rack e captura retroativa no popover de Timbre & Efeitos.
    public var showsProductionFXRack: Bool {
        self == .production
    }

    /// Exibe slots de Host AUv3/AU externos no popover de Timbre & Efeitos.
    public var showsExternalAUv3Host: Bool {
        self == .production
    }

    /// Exibe seção de Conectividade DAW (OSC, BLE-MIDI, Painel AUv3) e Palco/Vamps na barra lateral.
    public var showsConnectivityAndDAW: Bool {
        self == .production
    }

    /// Recolhe automaticamente a barra lateral para maximizar o palco visual (ideal para projetor/lousa).
    public var autoCollapseRail: Bool {
        self == .classroomBoard
    }

    /// Ativa alto contraste visual automaticamente no Modo Lousa para leitura à distância.
    public var recommendsHighContrast: Bool {
        self == .classroomBoard
    }
}
