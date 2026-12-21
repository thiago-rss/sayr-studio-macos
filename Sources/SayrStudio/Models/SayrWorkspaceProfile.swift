import Foundation

/// ADR-002: Perfis modulares de superfície do Sayr Studio.
/// Separa a experiência pedagógica/sala de aula da bancada completa de produção DAW,
/// mantendo um único motor compartilhado sem poluir a interface do usuário.
public enum SayrWorkspaceProfile: String, CaseIterable, Identifiable, Codable, Sendable {
    case pedagogy = "pedagogy"
    case classroomBoard = "classroom_board"
    case production = "production"

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .pedagogy: return "Pedagogia & Aula"
        case .classroomBoard: return "Modo Lousa"
        case .production: return "Estúdio & Produção"
        }
    }

    public var shortLabel: String {
        switch self {
        case .pedagogy: return "Pedagogia"
        case .classroomBoard: return "Lousa"
        case .production: return "Produção"
        }
    }

    public var subtitle: String {
        switch self {
        case .pedagogy:
            return "Foco em ensino, prática microtonal, Melograph, Iqa', Drone 3:2 e Guia de Estudos — sem ruído de DAW."
        case .classroomBoard:
            return "Tela limpa para projetor ou aula online: barra recolhida, alto contraste e controles essenciais."
        case .production:
            return "Bancada completa: Studio Rack, FX v2/v3, Host AUv3 externo, Looper, Arranjador, Ensemble e DAW Drag."
        }
    }

    public var sfSymbol: String {
        switch self {
        case .pedagogy: return "graduationcap.fill"
        case .classroomBoard: return "rectangle.on.rectangle"
        case .production: return "slider.horizontal.3"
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
