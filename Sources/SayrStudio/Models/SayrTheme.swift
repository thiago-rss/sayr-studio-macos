import SwiftUI

// MARK: - 4 Canonical Structural Architectures (sayrInstrumentarium.css)

public enum SayrArchitecture: String, CaseIterable, Identifiable, Codable {
    case fluid
    case faceted
    case editorial
    case monolith

    public var id: String { rawValue }

    public var label: String {
        switch self {
        case .fluid: return "Fluido"
        case .faceted: return "Facetado"
        case .editorial: return "Editorial"
        case .monolith: return "Monolito"
        }
    }

    public var subtitle: String {
        switch self {
        case .fluid: return "Roseta Acústica · Curvas orgânicas"
        case .faceted: return "Girih & Astrolábio · Chanfros octogonais"
        case .editorial: return "Tezhip · Moldura dupla e serifa"
        case .monolith: return "Kufic · Placa técnica e barra lateral"
        }
    }

    public var stageRadius: CGFloat {
        switch self {
        case .fluid: return 24
        case .faceted: return 8
        case .editorial: return 14
        case .monolith: return 5
        }
    }

    public var panelRadius: CGFloat {
        switch self {
        case .fluid: return 20
        case .faceted: return 8
        case .editorial: return 13
        case .monolith: return 5
        }
    }

    public var cardRadius: CGFloat {
        switch self {
        case .fluid: return 18
        case .faceted: return 4
        case .editorial: return 12
        case .monolith: return 5
        }
    }

    public var controlRadius: CGFloat {
        switch self {
        case .fluid: return 999
        case .faceted: return 6
        case .editorial: return 999
        case .monolith: return 5
        }
    }

    public var chamferSize: CGFloat {
        self == .faceted ? 12 : 0
    }

    public var titleTracking: CGFloat {
        switch self {
        case .monolith: return 1.8
        case .faceted: return 1.0
        case .editorial: return 0.4
        case .fluid: return 0.25
        }
    }

    public var headingDesign: Font.Design {
        switch self {
        case .editorial: return .serif
        case .monolith: return .monospaced
        case .faceted: return .default
        case .fluid: return .serif
        }
    }

    public var popoverRadius: CGFloat {
        switch self {
        case .fluid: return 24
        case .faceted: return 8
        case .editorial: return 14
        case .monolith: return 5
        }
    }

    public var badgeRadius: CGFloat {
        switch self {
        case .fluid: return 999
        case .faceted: return 4
        case .editorial: return 8
        case .monolith: return 3
        }
    }

    public var borderWidth: CGFloat {
        switch self {
        case .monolith: return 1.25
        case .faceted: return 1.15
        case .editorial: return 1.0
        case .fluid: return 0.9
        }
    }

    public var accentBarWidth: CGFloat {
        switch self {
        case .monolith: return 3.0
        case .editorial: return 2.0
        case .faceted: return 2.0
        case .fluid: return 0.0
        }
    }
}

// MARK: - Celestial Smoke & Mirrors Elevated Glass Card Modifier (Frente 2)

public struct SayrElevatedGlassCardModifier: ViewModifier {
    let palette: SayrPalette
    let arch: SayrArchitecture
    let accent: Color
    let isHighlighted: Bool
    let cornerOverride: CGFloat?

    public func body(content: Content) -> some View {
        let radius = cornerOverride ?? arch.cardRadius
        let baseShape = RoundedRectangle(cornerRadius: radius, style: .continuous)
        content
            .background(
                ZStack {
                    baseShape
                        .fill(
                            LinearGradient(
                                colors: [
                                    isHighlighted ? accent.opacity(palette.isLight ? 0.14 : 0.19) : palette.elevated.opacity(palette.isLight ? 0.92 : 0.78),
                                    isHighlighted ? accent.opacity(palette.isLight ? 0.06 : 0.09) : palette.panel.opacity(palette.isLight ? 0.88 : 0.66)
                                ],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                    baseShape
                        .strokeBorder(
                            LinearGradient(
                                colors: [
                                    isHighlighted ? accent.opacity(0.72) : palette.specularStrong.opacity(palette.isLight ? 0.75 : 0.42),
                                    isHighlighted ? accent.opacity(0.28) : palette.line
                                ],
                                startPoint: .top,
                                endPoint: .bottom
                            ),
                            lineWidth: isHighlighted ? max(1.2, arch.borderWidth) : arch.borderWidth
                        )
                    if arch.accentBarWidth > 0 && isHighlighted {
                        HStack(spacing: 0) {
                            Rectangle()
                                .fill(accent)
                                .frame(width: arch.accentBarWidth)
                            Spacer(minLength: 0)
                        }
                        .clipShape(baseShape)
                    }
                }
            )
            .clipShape(baseShape)
            .shadow(
                color: isHighlighted ? accent.opacity(palette.isLight ? 0.16 : 0.22) : palette.stageShadow.opacity(palette.isLight ? 0.22 : 0.35),
                radius: isHighlighted ? 10 : 5,
                y: isHighlighted ? 4 : 2
            )
    }
}

public extension View {
    func sayrElevatedGlassCard(
        palette: SayrPalette,
        arch: SayrArchitecture,
        accent: Color? = nil,
        isHighlighted: Bool = false,
        cornerOverride: CGFloat? = nil
    ) -> some View {
        modifier(
            SayrElevatedGlassCardModifier(
                palette: palette,
                arch: arch,
                accent: accent ?? palette.brass,
                isHighlighted: isHighlighted,
                cornerOverride: cornerOverride
            )
        )
    }
}

// MARK: - 16 Cultural Geometric Motifs (4 Canonical Families from sayrInstrumentarium.css)

public enum SayrMotifFamily: String, Hashable {
    case astrolabe       // baghdad_astrolabe, bosphorus_compass, chiaroscuro_aperture
    case diamondLattice  // sadaf_octagram, isfahan_girih, fez_zellige, samarqand_mosaic, aleppo_hexagram
    case sunburstShamsa  // cairo_shamsa, tezhip_shamsa, istanbul_tulip, nile_lotus
    case orthogonalGrid  // kufic_maze, levant_ablaq, cordoba_ribs, andalus_arch
}

// MARK: - 7 Luthier & Architectural Materials (sayrInstrumentarium.css)

public enum SayrMaterial: String, Hashable {
    case wood
    case lacquer
    case ceramic
    case stone
    case obsidian
    case vellum
    case linen

    public var labelPt: String {
        switch self {
        case .wood: return "Madeira"
        case .lacquer: return "Laca"
        case .ceramic: return "Cerâmica"
        case .stone: return "Pedra"
        case .obsidian: return "Obsidiana"
        case .vellum: return "Pergaminho"
        case .linen: return "Linho"
        }
    }
}

// MARK: - Fretboard Node Geometry (themes.js)

public enum FretNodeShape: String, Hashable {
    case jewel
    case brassRing
    case bloom
    case hex
    case bauhaus
    case ceramic
    case hanko
}

// MARK: - Hex Color Helper

public extension Color {
    init(hex: UInt32, alpha: Double = 1.0) {
        let r = Double((hex >> 16) & 0xFF) / 255.0
        let g = Double((hex >> 8) & 0xFF) / 255.0
        let b = Double(hex & 0xFF) / 255.0
        self.init(.sRGB, red: r, green: g, blue: b, opacity: alpha)
    }
}

// MARK: - Luthier Instrument Palette (Synced 1:1 with web themes.js)

public struct LuthierColors: Hashable {
    public let soundboard: Color
    public let soundboardEdge: Color
    public let ebony: Color
    public let ebonyLight: Color
    public let ebonyDark: Color
    public let rosetteRing: Color
    public let inlayStripe: Color
    public let sadaf: Color
    public let raqma: Color
    public let bassString: Color
    public let trebleString: Color
    public let pegWoodLight: Color
    public let pegWoodDark: Color
    public let pegCollar: Color
    public let rootGem: Color
    public let rootGemDark: Color
    public let ghammazGem: Color
    public let ghammazGemDark: Color
    public let fixedGem: Color
    public let microGem: Color
    public let microGemDark: Color
}

// MARK: - 16 Canonical WCAG AA/AAA Themes (8 Dark + 8 Light)

public struct SayrPalette: Identifiable, Hashable {
    public let id: String
    public let name: String
    public let fullTitle: String
    public let ornamentTag: String
    public let subtitle: String
    public let isLight: Bool
    public let defaultArch: SayrArchitecture
    public let motifId: String
    public let motifFamily: SayrMotifFamily
    public let material: SayrMaterial
    public let oudArtisticForm: String
    public let guitarArtisticForm: String
    public let fretNodeShape: FretNodeShape

    public let ground: Color
    public let panel: Color
    public let elevated: Color
    public let control: Color
    public let ink: Color
    public let muted: Color
    public let brass: Color
    public let micro: Color
    public let accentBlue: Color
    public let ambientA: Color
    public let ambientB: Color
    public let statusOk: Color
    public let statusWarn: Color
    public let statusDanger: Color
    public let line: Color
    public let lineStrong: Color
    public let swatches: [Color]
    public let luthier: LuthierColors

    public var specular: Color {
        isLight ? Color.white.opacity(0.76) : Color.white.opacity(0.13)
    }

    public var specularStrong: Color {
        isLight ? Color.white.opacity(0.92) : Color.white.opacity(0.24)
    }

    public var glassVeilTop: Color {
        isLight ? Color(hex: 0xFFFDF9, alpha: 0.72) : Color(hex: 0x16141C, alpha: 0.56)
    }

    public var glassVeilBottom: Color {
        isLight ? Color(hex: 0xEFE7DA, alpha: 0.80) : Color(hex: 0x0A080D, alpha: 0.72)
    }

    public var stageSpot: Color {
        brass.opacity(isLight ? 0.14 : 0.19)
    }

    public var stageShadow: Color {
        isLight ? Color(hex: 0x241A10, alpha: 0.16) : Color.black.opacity(0.54)
    }

    public static let darkThemes: [SayrPalette] = all.filter { !$0.isLight }
    public static let lightThemes: [SayrPalette] = all.filter { $0.isLight }

    public static let all: [SayrPalette] = [
        // ==================== 8 ESCUROS ====================
        SayrPalette(
            id: "damascus_oud",
            name: "Damasco",
            fullTitle: "Damasco · Sadaf & Nogueira",
            ornamentTag: "Sadaf · Fluido",
            subtitle: "Abeto âmbar, ébano profundo, latão e ameixa",
            isLight: false,
            defaultArch: .fluid,
            motifId: "sadaf_octagram",
            motifFamily: .diamondLattice,
            material: .wood,
            oudArtisticForm: "arabesque",
            guitarArtisticForm: "orbital",
            fretNodeShape: .jewel,
            ground: Color(hex: 0x110E0B),
            panel: Color(hex: 0x191511),
            elevated: Color(hex: 0x211C17),
            control: Color(hex: 0x2B241E),
            ink: Color(hex: 0xF2EADF),
            muted: Color(hex: 0xBFB3A3),
            brass: Color(hex: 0xDFB86C),
            micro: Color(hex: 0xC8A3DE),
            accentBlue: Color(hex: 0x7BB8DE),
            ambientA: Color(hex: 0x2A2016),
            ambientB: Color(hex: 0x1C171C),
            statusOk: Color(hex: 0x5BC994),
            statusWarn: Color(hex: 0xE3A452),
            statusDanger: Color(hex: 0xE07575),
            line: Color(hex: 0xF2EADF, alpha: 0.12),
            lineStrong: Color(hex: 0xDFB86C, alpha: 0.36),
            swatches: [Color(hex: 0x110E0B), Color(hex: 0x211C17), Color(hex: 0xDFB86C), Color(hex: 0x7BB8DE), Color(hex: 0xC8A3DE)],
            luthier: LuthierColors(
                soundboard: Color(hex: 0xBD8D57), soundboardEdge: Color(hex: 0x744C26),
                ebony: Color(hex: 0x17120F), ebonyLight: Color(hex: 0x29201B), ebonyDark: Color(hex: 0x0B0807),
                rosetteRing: Color(hex: 0xD4A64E), inlayStripe: Color(hex: 0xECE2CF), sadaf: Color(hex: 0xEFE5D4),
                raqma: Color(hex: 0x2B1C14), bassString: Color(hex: 0xCF9342), trebleString: Color(hex: 0xDDE5EF),
                pegWoodLight: Color(hex: 0x573924), pegWoodDark: Color(hex: 0x140B06), pegCollar: Color(hex: 0xE1B760),
                rootGem: Color(hex: 0xB92B2B), rootGemDark: Color(hex: 0x6E1616),
                ghammazGem: Color(hex: 0xC6831C), ghammazGemDark: Color(hex: 0x6D4309),
                fixedGem: Color(hex: 0x3B5984), microGem: Color(hex: 0x8B4DB8), microGemDark: Color(hex: 0x481E6B)
            )
        ),
        SayrPalette(
            id: "cairo_night",
            name: "Cairo",
            fullTitle: "Cairo · Shamsa & Índigo",
            ornamentTag: "Shamsa · Fluido",
            subtitle: "Abeto claro anatólio, espelho ardósia & prata-azul",
            isLight: false,
            defaultArch: .fluid,
            motifId: "cairo_shamsa",
            motifFamily: .sunburstShamsa,
            material: .lacquer,
            oudArtisticForm: "iznik",
            guitarArtisticForm: "lyre_wing",
            fretNodeShape: .brassRing,
            ground: Color(hex: 0x0B1017),
            panel: Color(hex: 0x121923),
            elevated: Color(hex: 0x182230),
            control: Color(hex: 0x202D3F),
            ink: Color(hex: 0xEDF2F7),
            muted: Color(hex: 0xA8B7C9),
            brass: Color(hex: 0xE3BC6B),
            micro: Color(hex: 0xC9A3DE),
            accentBlue: Color(hex: 0x73BFE3),
            ambientA: Color(hex: 0x162436),
            ambientB: Color(hex: 0x1E1A14),
            statusOk: Color(hex: 0x57CF98),
            statusWarn: Color(hex: 0xE6AA57),
            statusDanger: Color(hex: 0xE37878),
            line: Color(hex: 0xDCEAF8, alpha: 0.12),
            lineStrong: Color(hex: 0xE3BC6B, alpha: 0.36),
            swatches: [Color(hex: 0x0B1017), Color(hex: 0x182230), Color(hex: 0xE3BC6B), Color(hex: 0x73BFE3), Color(hex: 0xC9A3DE)],
            luthier: LuthierColors(
                soundboard: Color(hex: 0xD9C6A3), soundboardEdge: Color(hex: 0x85704E),
                ebony: Color(hex: 0x101826), ebonyLight: Color(hex: 0x1F2D45), ebonyDark: Color(hex: 0x070C14),
                rosetteRing: Color(hex: 0xE2BD6D), inlayStripe: Color(hex: 0xDFEEF9), sadaf: Color(hex: 0xA9D4EA),
                raqma: Color(hex: 0x182334), bassString: Color(hex: 0xD8B26A), trebleString: Color(hex: 0xE4F0FB),
                pegWoodLight: Color(hex: 0x2B3E5A), pegWoodDark: Color(hex: 0x0A101A), pegCollar: Color(hex: 0xA9D4EA),
                rootGem: Color(hex: 0xB92B2B), rootGemDark: Color(hex: 0x6E1616),
                ghammazGem: Color(hex: 0xC6831C), ghammazGemDark: Color(hex: 0x6D4309),
                fixedGem: Color(hex: 0x3B5984), microGem: Color(hex: 0x8B4DB8), microGemDark: Color(hex: 0x481E6B)
            )
        ),
        SayrPalette(
            id: "istanbul_ebony",
            name: "Istambul",
            fullTitle: "Istambul · Tulipa & Laca",
            ornamentTag: "Tulipa · Editorial",
            subtitle: "Superfície carmesim profunda, ouro suave e tipografia editorial",
            isLight: false,
            defaultArch: .editorial,
            motifId: "istanbul_tulip",
            motifFamily: .sunburstShamsa,
            material: .lacquer,
            oudArtisticForm: "african",
            guitarArtisticForm: "botanical_crown",
            fretNodeShape: .bloom,
            ground: Color(hex: 0x140D10),
            panel: Color(hex: 0x1D1317),
            elevated: Color(hex: 0x26191E),
            control: Color(hex: 0x312027),
            ink: Color(hex: 0xF5ECEE),
            muted: Color(hex: 0xC9B2B9),
            brass: Color(hex: 0xE3B96D),
            micro: Color(hex: 0xDDA1BC),
            accentBlue: Color(hex: 0x80BDDC),
            ambientA: Color(hex: 0x2B161D),
            ambientB: Color(hex: 0x211B14),
            statusOk: Color(hex: 0x5DCE98),
            statusWarn: Color(hex: 0xE6A855),
            statusDanger: Color(hex: 0xE87B88),
            line: Color(hex: 0xF5E4EA, alpha: 0.13),
            lineStrong: Color(hex: 0xE3B96D, alpha: 0.36),
            swatches: [Color(hex: 0x140D10), Color(hex: 0x26191E), Color(hex: 0xE3B96D), Color(hex: 0x80BDDC), Color(hex: 0xDDA1BC)],
            luthier: LuthierColors(
                soundboard: Color(hex: 0xC78C6C), soundboardEdge: Color(hex: 0x6E322E),
                ebony: Color(hex: 0x1E0E14), ebonyLight: Color(hex: 0x331823), ebonyDark: Color(hex: 0x0E0609),
                rosetteRing: Color(hex: 0xEBB65E), inlayStripe: Color(hex: 0xF5E2E8), sadaf: Color(hex: 0xF5DCE4),
                raqma: Color(hex: 0x3A1624), bassString: Color(hex: 0xDB9C58), trebleString: Color(hex: 0xF2E8EC),
                pegWoodLight: Color(hex: 0x6B293B), pegWoodDark: Color(hex: 0x1B080E), pegCollar: Color(hex: 0xF2C374),
                rootGem: Color(hex: 0xB92B2B), rootGemDark: Color(hex: 0x6E1616),
                ghammazGem: Color(hex: 0xC6831C), ghammazGemDark: Color(hex: 0x6D4309),
                fixedGem: Color(hex: 0x3B5984), microGem: Color(hex: 0x9B4B86), microGemDark: Color(hex: 0x4E1B42)
            )
        ),
        SayrPalette(
            id: "baghdad_cedar",
            name: "Bagdá",
            fullTitle: "Bagdá · Astrolábio & Cedro",
            ornamentTag: "Astrolábio · Facetado",
            subtitle: "Tampo de cedro vermelho, jacarandá, cobre & esmeralda",
            isLight: false,
            defaultArch: .faceted,
            motifId: "baghdad_astrolabe",
            motifFamily: .astrolabe,
            material: .wood,
            oudArtisticForm: "mesopotamia",
            guitarArtisticForm: "terraces",
            fretNodeShape: .hex,
            ground: Color(hex: 0x130F0B),
            panel: Color(hex: 0x1C1610),
            elevated: Color(hex: 0x251D16),
            control: Color(hex: 0x30261D),
            ink: Color(hex: 0xF4ECE2),
            muted: Color(hex: 0xC7B5A3),
            brass: Color(hex: 0xE6AE5C),
            micro: Color(hex: 0xD1A0B6),
            accentBlue: Color(hex: 0x7ABED4),
            ambientA: Color(hex: 0x2B1D12),
            ambientB: Color(hex: 0x152124),
            statusOk: Color(hex: 0x5FCE96),
            statusWarn: Color(hex: 0xE6A450),
            statusDanger: Color(hex: 0xE37770),
            line: Color(hex: 0xF4E8DA, alpha: 0.13),
            lineStrong: Color(hex: 0xE6AE5C, alpha: 0.36),
            swatches: [Color(hex: 0x130F0B), Color(hex: 0x251D16), Color(hex: 0xE6AE5C), Color(hex: 0x7ABED4), Color(hex: 0xD1A0B6)],
            luthier: LuthierColors(
                soundboard: Color(hex: 0xBA6C42), soundboardEdge: Color(hex: 0x683219),
                ebony: Color(hex: 0x1E1410), ebonyLight: Color(hex: 0x302019), ebonyDark: Color(hex: 0x0E0806),
                rosetteRing: Color(hex: 0xE49D5D), inlayStripe: Color(hex: 0xE8DCC8), sadaf: Color(hex: 0x7CDCB2),
                raqma: Color(hex: 0x182820), bassString: Color(hex: 0xE09452), trebleString: Color(hex: 0xE8E3D8),
                pegWoodLight: Color(hex: 0x65331D), pegWoodDark: Color(hex: 0x1C0C06), pegCollar: Color(hex: 0xE8A86A),
                rootGem: Color(hex: 0xB92B2B), rootGemDark: Color(hex: 0x6E1616),
                ghammazGem: Color(hex: 0xC6831C), ghammazGemDark: Color(hex: 0x6D4309),
                fixedGem: Color(hex: 0x3B5984), microGem: Color(hex: 0x8B4DB8), microGemDark: Color(hex: 0x481E6B)
            )
        ),
        SayrPalette(
            id: "isfahan_lapis",
            name: "Isfahan",
            fullTitle: "Isfahan · Girih & Lápis",
            ornamentTag: "Girih · Facetado",
            subtitle: "Lápis-lazúli safávida, ouro 24k & turquesa Firuze",
            isLight: false,
            defaultArch: .faceted,
            motifId: "isfahan_girih",
            motifFamily: .diamondLattice,
            material: .ceramic,
            oudArtisticForm: "safavid",
            guitarArtisticForm: "ogival",
            fretNodeShape: .hex,
            ground: Color(hex: 0x0C121E),
            panel: Color(hex: 0x131C2E),
            elevated: Color(hex: 0x1A263D),
            control: Color(hex: 0x22314F),
            ink: Color(hex: 0xEDF2FA),
            muted: Color(hex: 0xAABBD4),
            brass: Color(hex: 0xE3BF6E),
            micro: Color(hex: 0xBEA6E6),
            accentBlue: Color(hex: 0x6BC9C4),
            ambientA: Color(hex: 0x162745),
            ambientB: Color(hex: 0x10292C),
            statusOk: Color(hex: 0x5BD19D),
            statusWarn: Color(hex: 0xE6AD5A),
            statusDanger: Color(hex: 0xE67C84),
            line: Color(hex: 0xDAE6FA, alpha: 0.14),
            lineStrong: Color(hex: 0x6BC9C4, alpha: 0.36),
            swatches: [Color(hex: 0x0C121E), Color(hex: 0x1A263D), Color(hex: 0xE3BF6E), Color(hex: 0x6BC9C4), Color(hex: 0xBEA6E6)],
            luthier: LuthierColors(
                soundboard: Color(hex: 0xB89054), soundboardEdge: Color(hex: 0x5C4223),
                ebony: Color(hex: 0x0E182C), ebonyLight: Color(hex: 0x1C2D4F), ebonyDark: Color(hex: 0x060C18),
                rosetteRing: Color(hex: 0xE5B95A), inlayStripe: Color(hex: 0x6FD1D4), sadaf: Color(hex: 0xF2E5C6),
                raqma: Color(hex: 0x1B2C4C), bassString: Color(hex: 0xD9A44A), trebleString: Color(hex: 0xDFEEF7),
                pegWoodLight: Color(hex: 0x264275), pegWoodDark: Color(hex: 0x091224), pegCollar: Color(hex: 0x6FD1D4),
                rootGem: Color(hex: 0xB92B2B), rootGemDark: Color(hex: 0x6E1616),
                ghammazGem: Color(hex: 0xC6831C), ghammazGemDark: Color(hex: 0x6D4309),
                fixedGem: Color(hex: 0x3B5984), microGem: Color(hex: 0x8B4DB8), microGemDark: Color(hex: 0x481E6B)
            )
        ),
        SayrPalette(
            id: "aleppo_obsidian",
            name: "Alepo",
            fullTitle: "Alepo · Hexagrama & Basalto",
            ornamentTag: "Hexagrama · Monolito",
            subtitle: "Basalto grafite, madrepérola fria & bronze técnico",
            isLight: false,
            defaultArch: .monolith,
            motifId: "aleppo_hexagram",
            motifFamily: .diamondLattice,
            material: .stone,
            oudArtisticForm: "khatam",
            guitarArtisticForm: "faceted_prism",
            fretNodeShape: .hex,
            ground: Color(hex: 0x0F1215),
            panel: Color(hex: 0x171B20),
            elevated: Color(hex: 0x1F252C),
            control: Color(hex: 0x293038),
            ink: Color(hex: 0xEFF3F6),
            muted: Color(hex: 0xAEB9C4),
            brass: Color(hex: 0xDCC07B),
            micro: Color(hex: 0xB8A8E0),
            accentBlue: Color(hex: 0x7DC0E3),
            ambientA: Color(hex: 0x1C242C),
            ambientB: Color(hex: 0x1D1B16),
            statusOk: Color(hex: 0x58CF98),
            statusWarn: Color(hex: 0xE3AA56),
            statusDanger: Color(hex: 0xE37878),
            line: Color(hex: 0xE2ECF5, alpha: 0.12),
            lineStrong: Color(hex: 0xDCC07B, alpha: 0.34),
            swatches: [Color(hex: 0x0F1215), Color(hex: 0x1F252C), Color(hex: 0xDCC07B), Color(hex: 0x7DC0E3), Color(hex: 0xB8A8E0)],
            luthier: LuthierColors(
                soundboard: Color(hex: 0x8A929E), soundboardEdge: Color(hex: 0x414954),
                ebony: Color(hex: 0x14191F), ebonyLight: Color(hex: 0x242D36), ebonyDark: Color(hex: 0x090C0F),
                rosetteRing: Color(hex: 0xE0BC6C), inlayStripe: Color(hex: 0xE4ECF2), sadaf: Color(hex: 0xE4EDF5),
                raqma: Color(hex: 0x252C36), bassString: Color(hex: 0xCFA862), trebleString: Color(hex: 0xE4EDF6),
                pegWoodLight: Color(hex: 0x36414C), pegWoodDark: Color(hex: 0x0E1217), pegCollar: Color(hex: 0xD6E2EC),
                rootGem: Color(hex: 0xB92B2B), rootGemDark: Color(hex: 0x6E1616),
                ghammazGem: Color(hex: 0xC6831C), ghammazGemDark: Color(hex: 0x6D4309),
                fixedGem: Color(hex: 0x3B5984), microGem: Color(hex: 0x8B4DB8), microGemDark: Color(hex: 0x481E6B)
            )
        ),
        SayrPalette(
            id: "chiaroscuro",
            name: "Chiaroscuro",
            fullTitle: "Chiaroscuro · Abertura & Ébano",
            ornamentTag: "Abertura · Monolito",
            subtitle: "Preto absoluto de concerto, ouro luminoso e alto contraste",
            isLight: false,
            defaultArch: .monolith,
            motifId: "chiaroscuro_aperture",
            motifFamily: .astrolabe,
            material: .obsidian,
            oudArtisticForm: "baroque",
            guitarArtisticForm: "artdeco",
            fretNodeShape: .bauhaus,
            ground: Color(hex: 0x080808),
            panel: Color(hex: 0x111111),
            elevated: Color(hex: 0x1A1A1A),
            control: Color(hex: 0x242424),
            ink: Color(hex: 0xF5F5F5),
            muted: Color(hex: 0xB5B5B5),
            brass: Color(hex: 0xE5C87A),
            micro: Color(hex: 0xCCAEE6),
            accentBlue: Color(hex: 0x82BFE8),
            ambientA: Color(hex: 0x1A1A1A),
            ambientB: Color(hex: 0x121212),
            statusOk: Color(hex: 0x5CD69A),
            statusWarn: Color(hex: 0xE8B058),
            statusDanger: Color(hex: 0xE87A7A),
            line: Color.white.opacity(0.13),
            lineStrong: Color(hex: 0xE5C87A, alpha: 0.38),
            swatches: [Color(hex: 0x080808), Color(hex: 0x1A1A1A), Color(hex: 0xE5C87A), Color(hex: 0x82BFE8), Color(hex: 0xCCAEE6)],
            luthier: LuthierColors(
                soundboard: Color(hex: 0x302C2A), soundboardEdge: Color(hex: 0x121114),
                ebony: Color(hex: 0x070709), ebonyLight: Color(hex: 0x18181F), ebonyDark: Color(hex: 0x010102),
                rosetteRing: Color(hex: 0xF4C86A), inlayStripe: Color(hex: 0xF5EBD4), sadaf: Color(hex: 0xF4C86A),
                raqma: Color(hex: 0x131116), bassString: Color(hex: 0xF0B956), trebleString: Color(hex: 0xF2F5FA),
                pegWoodLight: Color(hex: 0x292830), pegWoodDark: Color(hex: 0x060608), pegCollar: Color(hex: 0xF7D078),
                rootGem: Color(hex: 0xB92B2B), rootGemDark: Color(hex: 0x6E1616),
                ghammazGem: Color(hex: 0xC6831C), ghammazGemDark: Color(hex: 0x6D4309),
                fixedGem: Color(hex: 0x3B5984), microGem: Color(hex: 0x8B4DB8), microGemDark: Color(hex: 0x481E6B)
            )
        ),
        SayrPalette(
            id: "samarqand_teal",
            name: "Samarqand",
            fullTitle: "Samarqand · Mosaico & Turquesa",
            ornamentTag: "Mosaico · Facetado",
            subtitle: "Turquesa mineral profunda, ouro quente & ciano harmônico",
            isLight: false,
            defaultArch: .faceted,
            motifId: "samarqand_mosaic",
            motifFamily: .diamondLattice,
            material: .ceramic,
            oudArtisticForm: "artdeco",
            guitarArtisticForm: "totem",
            fretNodeShape: .ceramic,
            ground: Color(hex: 0x0A1517),
            panel: Color(hex: 0x112023),
            elevated: Color(hex: 0x172B2F),
            control: Color(hex: 0x1F383D),
            ink: Color(hex: 0xEAF4F4),
            muted: Color(hex: 0xA3BEBE),
            brass: Color(hex: 0xE3BC6D),
            micro: Color(hex: 0xC9A6E0),
            accentBlue: Color(hex: 0x70CFE0),
            ambientA: Color(hex: 0x122E33),
            ambientB: Color(hex: 0x211C12),
            statusOk: Color(hex: 0x5BD49E),
            statusWarn: Color(hex: 0xE6AE5A),
            statusDanger: Color(hex: 0xE67C7C),
            line: Color(hex: 0xD6F0F0, alpha: 0.14),
            lineStrong: Color(hex: 0x70CFE0, alpha: 0.36),
            swatches: [Color(hex: 0x0A1517), Color(hex: 0x172B2F), Color(hex: 0xE3BC6D), Color(hex: 0x70CFE0), Color(hex: 0xC9A6E0)],
            luthier: LuthierColors(
                soundboard: Color(hex: 0x2D8084), soundboardEdge: Color(hex: 0x124246),
                ebony: Color(hex: 0x0B2024), ebonyLight: Color(hex: 0x15363C), ebonyDark: Color(hex: 0x051113),
                rosetteRing: Color(hex: 0xF2C45E), inlayStripe: Color(hex: 0xD4F5F2), sadaf: Color(hex: 0x94ECE6),
                raqma: Color(hex: 0x122E33), bassString: Color(hex: 0xE4B054), trebleString: Color(hex: 0xE0F7F6),
                pegWoodLight: Color(hex: 0x1B4F54), pegWoodDark: Color(hex: 0x071A1C), pegCollar: Color(hex: 0x7AE3DC),
                rootGem: Color(hex: 0xB92B2B), rootGemDark: Color(hex: 0x6E1616),
                ghammazGem: Color(hex: 0xC6831C), ghammazGemDark: Color(hex: 0x6D4309),
                fixedGem: Color(hex: 0x3B5984), microGem: Color(hex: 0x8B4DB8), microGemDark: Color(hex: 0x481E6B)
            )
        ),

        // ==================== 8 CLAROS ====================
        SayrPalette(
            id: "fez_ivory",
            name: "Fez",
            fullTitle: "Fez · Zellige & Marfim",
            ornamentTag: "Zellige · Facetado",
            subtitle: "Estuque marfim Tadelakt, ocre e azul-Fez de alta leitura",
            isLight: true,
            defaultArch: .faceted,
            motifId: "fez_zellige",
            motifFamily: .diamondLattice,
            material: .ceramic,
            oudArtisticForm: "zellij",
            guitarArtisticForm: "solar_horizon",
            fretNodeShape: .ceramic,
            ground: Color(hex: 0xF2EDE4),
            panel: Color(hex: 0xE8E1D5),
            elevated: Color(hex: 0xF9F6F0),
            control: Color(hex: 0xDCD3C3),
            ink: Color(hex: 0x1C1712),
            muted: Color(hex: 0x52493F),
            brass: Color(hex: 0x7C4D0E),
            micro: Color(hex: 0x652E8A),
            accentBlue: Color(hex: 0x165285),
            ambientA: Color(hex: 0xE6DCCB),
            ambientB: Color(hex: 0xDCE3EB),
            statusOk: Color(hex: 0x136641),
            statusWarn: Color(hex: 0x854A0A),
            statusDanger: Color(hex: 0x9E2424),
            line: Color(hex: 0x1C1712, alpha: 0.14),
            lineStrong: Color(hex: 0x7C4D0E, alpha: 0.38),
            swatches: [Color(hex: 0xF2EDE4), Color(hex: 0xF9F6F0), Color(hex: 0x7C4D0E), Color(hex: 0x165285), Color(hex: 0x652E8A)],
            luthier: LuthierColors(
                soundboard: Color(hex: 0xD6A464), soundboardEdge: Color(hex: 0x95612C),
                ebony: Color(hex: 0x241711), ebonyLight: Color(hex: 0x39251B), ebonyDark: Color(hex: 0x130B07),
                rosetteRing: Color(hex: 0xB87D2A), inlayStripe: Color(hex: 0xF6ECD8), sadaf: Color(hex: 0xF2E4C8),
                raqma: Color(hex: 0x452718), bassString: Color(hex: 0xC98634), trebleString: Color(hex: 0xF4EFE6),
                pegWoodLight: Color(hex: 0x784523), pegWoodDark: Color(hex: 0x241207), pegCollar: Color(hex: 0xE3B254),
                rootGem: Color(hex: 0xB82828), rootGemDark: Color(hex: 0x6E1414),
                ghammazGem: Color(hex: 0xBD7915), ghammazGemDark: Color(hex: 0x693E06),
                fixedGem: Color(hex: 0x345480), microGem: Color(hex: 0x7B3FA8), microGemDark: Color(hex: 0x431B63)
            )
        ),
        SayrPalette(
            id: "tezhip_parchment",
            name: "Tezhip",
            fullTitle: "Tezhip · Iluminura & Pergaminho",
            ornamentTag: "Iluminura · Editorial",
            subtitle: "Papel Ahar creme, sépia caligráfica & ouro fosco",
            isLight: true,
            defaultArch: .editorial,
            motifId: "tezhip_shamsa",
            motifFamily: .sunburstShamsa,
            material: .vellum,
            oudArtisticForm: "tezhip",
            guitarArtisticForm: "sumie_wave",
            fretNodeShape: .hanko,
            ground: Color(hex: 0xF2EADC),
            panel: Color(hex: 0xE7DDC9),
            elevated: Color(hex: 0xFAF5EB),
            control: Color(hex: 0xDBD0B8),
            ink: Color(hex: 0x21180E),
            muted: Color(hex: 0x574835),
            brass: Color(hex: 0x7E490A),
            micro: Color(hex: 0x702A73),
            accentBlue: Color(hex: 0x175080),
            ambientA: Color(hex: 0xE6D8BE),
            ambientB: Color(hex: 0xE8D6D2),
            statusOk: Color(hex: 0x14663F),
            statusWarn: Color(hex: 0x82480A),
            statusDanger: Color(hex: 0x9E2328),
            line: Color(hex: 0x21180E, alpha: 0.15),
            lineStrong: Color(hex: 0x7E490A, alpha: 0.40),
            swatches: [Color(hex: 0xF2EADC), Color(hex: 0xFAF5EB), Color(hex: 0x7E490A), Color(hex: 0x175080), Color(hex: 0x702A73)],
            luthier: LuthierColors(
                soundboard: Color(hex: 0xE4D3B3), soundboardEdge: Color(hex: 0xB09164),
                ebony: Color(hex: 0x1D2530), ebonyLight: Color(hex: 0x2F3C4E), ebonyDark: Color(hex: 0x10151C),
                rosetteRing: Color(hex: 0xC48D2D), inlayStripe: Color(hex: 0xFAF3E4), sadaf: Color(hex: 0xFCF7EC),
                raqma: Color(hex: 0x4A241D), bassString: Color(hex: 0xC88D32), trebleString: Color(hex: 0xE8EFF7),
                pegWoodLight: Color(hex: 0x384F6E), pegWoodDark: Color(hex: 0x111A27), pegCollar: Color(hex: 0xE0AC44),
                rootGem: Color(hex: 0xB82828), rootGemDark: Color(hex: 0x6E1414),
                ghammazGem: Color(hex: 0xBD7915), ghammazGemDark: Color(hex: 0x693E06),
                fixedGem: Color(hex: 0x345480), microGem: Color(hex: 0x7B3FA8), microGemDark: Color(hex: 0x431B63)
            )
        ),
        SayrPalette(
            id: "kufic_linen",
            name: "Kufic",
            fullTitle: "Kufic · Labirinto & Linho",
            ornamentTag: "Labirinto · Monolito",
            subtitle: "Linho frio ortogonal, nanquim carvão & bronze escovado",
            isLight: true,
            defaultArch: .monolith,
            motifId: "kufic_maze",
            motifFamily: .orthogonalGrid,
            material: .linen,
            oudArtisticForm: "kufic",
            guitarArtisticForm: "bauhaus",
            fretNodeShape: .bauhaus,
            ground: Color(hex: 0xF1F2F4),
            panel: Color(hex: 0xE6E8EC),
            elevated: Color(hex: 0xFAFAFA),
            control: Color(hex: 0xD8DCE3),
            ink: Color(hex: 0x14171C),
            muted: Color(hex: 0x4A515C),
            brass: Color(hex: 0x6E4B10),
            micro: Color(hex: 0x58308C),
            accentBlue: Color(hex: 0x145082),
            ambientA: Color(hex: 0xE2E5EA),
            ambientB: Color(hex: 0xEAE7E1),
            statusOk: Color(hex: 0x136643),
            statusWarn: Color(hex: 0x82490A),
            statusDanger: Color(hex: 0x9E2328),
            line: Color(hex: 0x14171C, alpha: 0.15),
            lineStrong: Color(hex: 0x14171C, alpha: 0.34),
            swatches: [Color(hex: 0xF1F2F4), Color(hex: 0xFAFAFA), Color(hex: 0x6E4B10), Color(hex: 0x145082), Color(hex: 0x58308C)],
            luthier: LuthierColors(
                soundboard: Color(hex: 0xE6DFD0), soundboardEdge: Color(hex: 0xBEB095),
                ebony: Color(hex: 0x232730), ebonyLight: Color(hex: 0x363C4A), ebonyDark: Color(hex: 0x12151A),
                rosetteRing: Color(hex: 0x8C5A20), inlayStripe: Color(hex: 0xF5F5F2), sadaf: Color(hex: 0xD2DCE8),
                raqma: Color(hex: 0x353942), bassString: Color(hex: 0xA6753D), trebleString: Color(hex: 0xEEF2F6),
                pegWoodLight: Color(hex: 0x404654), pegWoodDark: Color(hex: 0x12141A), pegCollar: Color(hex: 0xC49558),
                rootGem: Color(hex: 0xB82828), rootGemDark: Color(hex: 0x6E1414),
                ghammazGem: Color(hex: 0xBD7915), ghammazGemDark: Color(hex: 0x693E06),
                fixedGem: Color(hex: 0x345480), microGem: Color(hex: 0x7B3FA8), microGemDark: Color(hex: 0x431B63)
            )
        ),
        SayrPalette(
            id: "andalus_sand",
            name: "Andalus",
            fullTitle: "Andalus · Arco & Terracota",
            ornamentTag: "Arco · Editorial",
            subtitle: "Cipreste solar, golpeador terracota & azul azulejo",
            isLight: true,
            defaultArch: .editorial,
            motifId: "andalus_arch",
            motifFamily: .orthogonalGrid,
            material: .stone,
            oudArtisticForm: "artnouveau",
            guitarArtisticForm: "stained_glass",
            fretNodeShape: .bloom,
            ground: Color(hex: 0xF3EAE2),
            panel: Color(hex: 0xE8DCD1),
            elevated: Color(hex: 0xFBF6F1),
            control: Color(hex: 0xDBCCBE),
            ink: Color(hex: 0x221610),
            muted: Color(hex: 0x59463B),
            brass: Color(hex: 0x854312),
            micro: Color(hex: 0x732C70),
            accentBlue: Color(hex: 0x16537D),
            ambientA: Color(hex: 0xE8D5C6),
            ambientB: Color(hex: 0xE8DEC8),
            statusOk: Color(hex: 0x15633E),
            statusWarn: Color(hex: 0x85450A),
            statusDanger: Color(hex: 0x9C2424),
            line: Color(hex: 0x221610, alpha: 0.15),
            lineStrong: Color(hex: 0x854312, alpha: 0.38),
            swatches: [Color(hex: 0xF3EAE2), Color(hex: 0xFBF6F1), Color(hex: 0x854312), Color(hex: 0x16537D), Color(hex: 0x732C70)],
            luthier: LuthierColors(
                soundboard: Color(hex: 0xE5C696), soundboardEdge: Color(hex: 0xAA7745),
                ebony: Color(hex: 0x2D1C15), ebonyLight: Color(hex: 0x452C21), ebonyDark: Color(hex: 0x180E0A),
                rosetteRing: Color(hex: 0xB8502E), inlayStripe: Color(hex: 0xF8F0E2), sadaf: Color(hex: 0x6CA0CF),
                raqma: Color(hex: 0x6B2F1C), bassString: Color(hex: 0xCC7A3D), trebleString: Color(hex: 0xF7F3EB),
                pegWoodLight: Color(hex: 0x8A4227), pegWoodDark: Color(hex: 0x2B1209), pegCollar: Color(hex: 0xE09A5C),
                rootGem: Color(hex: 0xB82828), rootGemDark: Color(hex: 0x6E1414),
                ghammazGem: Color(hex: 0xBD7915), ghammazGemDark: Color(hex: 0x693E06),
                fixedGem: Color(hex: 0x345480), microGem: Color(hex: 0x7B3FA8), microGemDark: Color(hex: 0x431B63)
            )
        ),
        SayrPalette(
            id: "cordoba_stone",
            name: "Córdoba",
            fullTitle: "Córdoba · Nervuras & Calcário",
            ornamentTag: "Nervuras · Editorial",
            subtitle: "Calcário claro, linhas arquitetônicas & bronze suave",
            isLight: true,
            defaultArch: .editorial,
            motifId: "cordoba_ribs",
            motifFamily: .orthogonalGrid,
            material: .stone,
            oudArtisticForm: "ukiyoe",
            guitarArtisticForm: "baroque",
            fretNodeShape: .hex,
            ground: Color(hex: 0xEEECE7),
            panel: Color(hex: 0xE3E0D8),
            elevated: Color(hex: 0xF7F6F2),
            control: Color(hex: 0xD6D2C7),
            ink: Color(hex: 0x1C1A17),
            muted: Color(hex: 0x504C45),
            brass: Color(hex: 0x754A12),
            micro: Color(hex: 0x663182),
            accentBlue: Color(hex: 0x174E7C),
            ambientA: Color(hex: 0xE3DDD3),
            ambientB: Color(hex: 0xE3D9D6),
            statusOk: Color(hex: 0x156341),
            statusWarn: Color(hex: 0x82480A),
            statusDanger: Color(hex: 0x9E2424),
            line: Color(hex: 0x1C1A17, alpha: 0.15),
            lineStrong: Color(hex: 0x754A12, alpha: 0.36),
            swatches: [Color(hex: 0xEEECE7), Color(hex: 0xF7F6F2), Color(hex: 0x754A12), Color(hex: 0x174E7C), Color(hex: 0x663182)],
            luthier: LuthierColors(
                soundboard: Color(hex: 0xC9975A), soundboardEdge: Color(hex: 0x7A4D22),
                ebony: Color(hex: 0x231812), ebonyLight: Color(hex: 0x38271D), ebonyDark: Color(hex: 0x120C08),
                rosetteRing: Color(hex: 0xB36E28), inlayStripe: Color(hex: 0xF2E6D0), sadaf: Color(hex: 0xF4EAD8),
                raqma: Color(hex: 0x3F2214), bassString: Color(hex: 0xC78538), trebleString: Color(hex: 0xF2EBE0),
                pegWoodLight: Color(hex: 0x694022), pegWoodDark: Color(hex: 0x1D1007), pegCollar: Color(hex: 0xDFA450),
                rootGem: Color(hex: 0xB82828), rootGemDark: Color(hex: 0x6E1414),
                ghammazGem: Color(hex: 0xBD7915), ghammazGemDark: Color(hex: 0x693E06),
                fixedGem: Color(hex: 0x345480), microGem: Color(hex: 0x7B3FA8), microGemDark: Color(hex: 0x431B63)
            )
        ),
        SayrPalette(
            id: "nile_papyrus",
            name: "Nilo",
            fullTitle: "Nilo · Lótus & Papiro",
            ornamentTag: "Lótus · Fluido",
            subtitle: "Papiro mineral sereno, cedro mel & leitura descansada",
            isLight: true,
            defaultArch: .fluid,
            motifId: "nile_lotus",
            motifFamily: .sunburstShamsa,
            material: .vellum,
            oudArtisticForm: "egyptian",
            guitarArtisticForm: "mosaic_star",
            fretNodeShape: .ceramic,
            ground: Color(hex: 0xEDF2EC),
            panel: Color(hex: 0xE0E8DF),
            elevated: Color(hex: 0xF7FAF6),
            control: Color(hex: 0xD2DDD0),
            ink: Color(hex: 0x141E16),
            muted: Color(hex: 0x425446),
            brass: Color(hex: 0x6B4D0E),
            micro: Color(hex: 0x613085),
            accentBlue: Color(hex: 0x14547A),
            ambientA: Color(hex: 0xD8E5D8),
            ambientB: Color(hex: 0xE6E2D3),
            statusOk: Color(hex: 0x12633C),
            statusWarn: Color(hex: 0x80480A),
            statusDanger: Color(hex: 0x9C2424),
            line: Color(hex: 0x141E16, alpha: 0.14),
            lineStrong: Color(hex: 0x12633C, alpha: 0.36),
            swatches: [Color(hex: 0xEDF2EC), Color(hex: 0xF7FAF6), Color(hex: 0x6B4D0E), Color(hex: 0x14547A), Color(hex: 0x613085)],
            luthier: LuthierColors(
                soundboard: Color(hex: 0xCFA266), soundboardEdge: Color(hex: 0x855A2C),
                ebony: Color(hex: 0x162720), ebonyLight: Color(hex: 0x254035), ebonyDark: Color(hex: 0x0B1611),
                rosetteRing: Color(hex: 0x187C64), inlayStripe: Color(hex: 0xF3ECDC), sadaf: Color(hex: 0xF5F0E2),
                raqma: Color(hex: 0x1D453B), bassString: Color(hex: 0xC2863A), trebleString: Color(hex: 0xF4F2EA),
                pegWoodLight: Color(hex: 0x245749), pegWoodDark: Color(hex: 0x0A1C17), pegCollar: Color(hex: 0xD9A857),
                rootGem: Color(hex: 0xB82828), rootGemDark: Color(hex: 0x6E1414),
                ghammazGem: Color(hex: 0xBD7915), ghammazGemDark: Color(hex: 0x693E06),
                fixedGem: Color(hex: 0x345480), microGem: Color(hex: 0x7B3FA8), microGemDark: Color(hex: 0x431B63)
            )
        ),
        SayrPalette(
            id: "levant_marble",
            name: "Levante",
            fullTitle: "Levante · Ablaq & Mármore",
            ornamentTag: "Ablaq · Monolito",
            subtitle: "Mármore suave, contraste violeta & ocre arquitetônico",
            isLight: true,
            defaultArch: .monolith,
            motifId: "levant_ablaq",
            motifFamily: .orthogonalGrid,
            material: .stone,
            oudArtisticForm: "bauhaus",
            guitarArtisticForm: "monolith_portal",
            fretNodeShape: .hanko,
            ground: Color(hex: 0xF2EEF2),
            panel: Color(hex: 0xE7E1E7),
            elevated: Color(hex: 0xFAF8FA),
            control: Color(hex: 0xDAD2DA),
            ink: Color(hex: 0x1E161E),
            muted: Color(hex: 0x534653),
            brass: Color(hex: 0x754910),
            micro: Color(hex: 0x69298A),
            accentBlue: Color(hex: 0x174E82),
            ambientA: Color(hex: 0xE5DCE5),
            ambientB: Color(hex: 0xE6E0D8),
            statusOk: Color(hex: 0x146340),
            statusWarn: Color(hex: 0x82480A),
            statusDanger: Color(hex: 0x9C232B),
            line: Color(hex: 0x1E161E, alpha: 0.14),
            lineStrong: Color(hex: 0x69298A, alpha: 0.36),
            swatches: [Color(hex: 0xF2EEF2), Color(hex: 0xFAF8FA), Color(hex: 0x754910), Color(hex: 0x174E82), Color(hex: 0x69298A)],
            luthier: LuthierColors(
                soundboard: Color(hex: 0xD5C6D4), soundboardEdge: Color(hex: 0x8F798E),
                ebony: Color(hex: 0x241826), ebonyLight: Color(hex: 0x3A273D), ebonyDark: Color(hex: 0x120B14),
                rosetteRing: Color(hex: 0x8C4E96), inlayStripe: Color(hex: 0xF5EEF5), sadaf: Color(hex: 0xEFE4F2),
                raqma: Color(hex: 0x382132), bassString: Color(hex: 0xB8844C), trebleString: Color(hex: 0xF4EEF7),
                pegWoodLight: Color(hex: 0x57365C), pegWoodDark: Color(hex: 0x180D1A), pegCollar: Color(hex: 0xD6A468),
                rootGem: Color(hex: 0xB82828), rootGemDark: Color(hex: 0x6E1414),
                ghammazGem: Color(hex: 0xBD7915), ghammazGemDark: Color(hex: 0x693E06),
                fixedGem: Color(hex: 0x345480), microGem: Color(hex: 0x7B3FA8), microGemDark: Color(hex: 0x431B63)
            )
        ),
        SayrPalette(
            id: "bosphorus_day",
            name: "Bósforo",
            fullTitle: "Bósforo · Rosa Náutica & Safira",
            ornamentTag: "Rosa Náutica · Fluido",
            subtitle: "Porcelana clara diurna, azul safira & latão solar",
            isLight: true,
            defaultArch: .fluid,
            motifId: "bosphorus_compass",
            motifFamily: .astrolabe,
            material: .ceramic,
            oudArtisticForm: "vanguarda",
            guitarArtisticForm: "neoconcrete",
            fretNodeShape: .brassRing,
            ground: Color(hex: 0xECF1F6),
            panel: Color(hex: 0xDFE7EF),
            elevated: Color(hex: 0xF7FAFC),
            control: Color(hex: 0xD0DCE8),
            ink: Color(hex: 0x121C26),
            muted: Color(hex: 0x415263),
            brass: Color(hex: 0x734A0E),
            micro: Color(hex: 0x5B2F8F),
            accentBlue: Color(hex: 0x125088),
            ambientA: Color(hex: 0xD7E3EF),
            ambientB: Color(hex: 0xE6E2D5),
            statusOk: Color(hex: 0x126341),
            statusWarn: Color(hex: 0x82480A),
            statusDanger: Color(hex: 0x9E2229),
            line: Color(hex: 0x121C26, alpha: 0.14),
            lineStrong: Color(hex: 0x125088, alpha: 0.36),
            swatches: [Color(hex: 0xECF1F6), Color(hex: 0xF7FAFC), Color(hex: 0x734A0E), Color(hex: 0x125088), Color(hex: 0x5B2F8F)],
            luthier: LuthierColors(
                soundboard: Color(hex: 0xDFD0B4), soundboardEdge: Color(hex: 0xAB8B5E),
                ebony: Color(hex: 0x162436), ebonyLight: Color(hex: 0x263C57), ebonyDark: Color(hex: 0x0C1521),
                rosetteRing: Color(hex: 0x1F5DA8), inlayStripe: Color(hex: 0xF5F2EA), sadaf: Color(hex: 0xF8F5EE),
                raqma: Color(hex: 0x1D3557), bassString: Color(hex: 0xC77D1E), trebleString: Color(hex: 0xDCE6F2),
                pegWoodLight: Color(hex: 0x2C4C78), pegWoodDark: Color(hex: 0x0E1B2E), pegCollar: Color(hex: 0xE3A634),
                rootGem: Color(hex: 0xB82828), rootGemDark: Color(hex: 0x6E1414),
                ghammazGem: Color(hex: 0xBD7915), ghammazGemDark: Color(hex: 0x693E06),
                fixedGem: Color(hex: 0x345480), microGem: Color(hex: 0x7B3FA8), microGemDark: Color(hex: 0x431B63)
            )
        )
    ]

    public static func find(_ id: String) -> SayrPalette {
        let mapped: String
        switch id {
        case "baghdad_night", "layl": mapped = "damascus_oud"
        case "andalusia_obsidian": mapped = "cairo_night"
        case "damascus_cedar": mapped = "baghdad_cedar"
        case "istanbul_bosphorus": mapped = "samarqand_teal"
        case "cairo_velvet": mapped = "istanbul_ebony"
        default: mapped = id
        }
        return all.first { $0.id == mapped } ?? all[0]
    }

    /// Applies global Colorblind-safe remapping (Okabe-Ito / Deuteranopia / Protanopia / Tritanopia)
    public func applyingColorblind(_ mode: SayrColorblindMode) -> SayrPalette {
        guard mode != .off else { return self }

        let cbBrass: Color
        let cbMicro: Color
        let cbBlue: Color
        let cbOk: Color
        let cbWarn: Color
        let cbDanger: Color
        let cbRoot: Color
        let cbRootDark: Color
        let cbGhammaz: Color
        let cbGhammazDark: Color
        let cbFixed: Color
        let cbMicroGem: Color
        let cbMicroGemDark: Color

        switch mode {
        case .off:
            return self
        case .universal, .deuteranopia, .protanopia:
            if isLight {
                cbBrass = Color(hex: 0xB86B00)
                cbMicro = Color(hex: 0x9C2B70)
                cbBlue = Color(hex: 0x005C99)
                cbOk = Color(hex: 0x006E52)
                cbWarn = Color(hex: 0xB86B00)
                cbDanger = Color(hex: 0xB83D00)
                cbRoot = Color(hex: 0xC44600)
                cbRootDark = Color(hex: 0x7A2B00)
                cbGhammaz = Color(hex: 0xC98200)
                cbGhammazDark = Color(hex: 0x7A4E00)
                cbFixed = Color(hex: 0x0065A8)
                cbMicroGem = Color(hex: 0xA83A7E)
                cbMicroGemDark = Color(hex: 0x621E49)
            } else {
                cbBrass = Color(hex: 0xE69F00)
                cbMicro = Color(hex: 0xCC79A7)
                cbBlue = Color(hex: 0x56B4E9)
                cbOk = Color(hex: 0x009E73)
                cbWarn = Color(hex: 0xF0E442)
                cbDanger = Color(hex: 0xD55E00)
                cbRoot = Color(hex: 0xD55E00)
                cbRootDark = Color(hex: 0x803600)
                cbGhammaz = Color(hex: 0xE69F00)
                cbGhammazDark = Color(hex: 0x8C5E00)
                cbFixed = Color(hex: 0x0072B2)
                cbMicroGem = Color(hex: 0xCC79A7)
                cbMicroGemDark = Color(hex: 0x783C5E)
            }
        case .tritanopia:
            if isLight {
                cbBrass = Color(hex: 0x9E2B3B)
                cbMicro = Color(hex: 0x006D77)
                cbBlue = Color(hex: 0x007A87)
                cbOk = Color(hex: 0x006D77)
                cbWarn = Color(hex: 0xB8384A)
                cbDanger = Color(hex: 0xB01E2E)
                cbRoot = Color(hex: 0xC41E3A)
                cbRootDark = Color(hex: 0x701020)
                cbGhammaz = Color(hex: 0xD95D6F)
                cbGhammazDark = Color(hex: 0x82303C)
                cbFixed = Color(hex: 0x007A87)
                cbMicroGem = Color(hex: 0x0096A6)
                cbMicroGemDark = Color(hex: 0x00525B)
            } else {
                cbBrass = Color(hex: 0xFF6B7A)
                cbMicro = Color(hex: 0x4ECDC4)
                cbBlue = Color(hex: 0x38D9D9)
                cbOk = Color(hex: 0x4ECDC4)
                cbWarn = Color(hex: 0xFF8FA3)
                cbDanger = Color(hex: 0xFF4D6D)
                cbRoot = Color(hex: 0xE63946)
                cbRootDark = Color(hex: 0x8A1C26)
                cbGhammaz = Color(hex: 0xFF85A1)
                cbGhammazDark = Color(hex: 0x993D54)
                cbFixed = Color(hex: 0x2EC4B6)
                cbMicroGem = Color(hex: 0x72EFDD)
                cbMicroGemDark = Color(hex: 0x287A70)
            }
        }

        let newLuthier = LuthierColors(
            soundboard: luthier.soundboard,
            soundboardEdge: luthier.soundboardEdge,
            ebony: luthier.ebony,
            ebonyLight: luthier.ebonyLight,
            ebonyDark: luthier.ebonyDark,
            rosetteRing: cbBrass,
            inlayStripe: luthier.inlayStripe,
            sadaf: luthier.sadaf,
            raqma: luthier.raqma,
            bassString: luthier.bassString,
            trebleString: luthier.trebleString,
            pegWoodLight: luthier.pegWoodLight,
            pegWoodDark: luthier.pegWoodDark,
            pegCollar: cbBrass,
            rootGem: cbRoot,
            rootGemDark: cbRootDark,
            ghammazGem: cbGhammaz,
            ghammazGemDark: cbGhammazDark,
            fixedGem: cbFixed,
            microGem: cbMicroGem,
            microGemDark: cbMicroGemDark
        )

        return SayrPalette(
            id: id,
            name: name,
            fullTitle: fullTitle,
            ornamentTag: ornamentTag,
            subtitle: subtitle,
            isLight: isLight,
            defaultArch: defaultArch,
            motifId: motifId,
            motifFamily: motifFamily,
            material: material,
            oudArtisticForm: oudArtisticForm,
            guitarArtisticForm: guitarArtisticForm,
            fretNodeShape: fretNodeShape,
            ground: ground,
            panel: panel,
            elevated: elevated,
            control: control,
            ink: ink,
            muted: muted,
            brass: cbBrass,
            micro: cbMicro,
            accentBlue: cbBlue,
            ambientA: ambientA,
            ambientB: ambientB,
            statusOk: cbOk,
            statusWarn: cbWarn,
            statusDanger: cbDanger,
            line: line,
            lineStrong: cbBrass.opacity(0.42),
            swatches: [ground, elevated, cbBrass, cbBlue, cbMicro],
            luthier: newLuthier
        )
    }
}

// MARK: - Global Colorblind Accessibility Modes (Suite-wide)

public enum SayrColorblindMode: String, CaseIterable, Identifiable, Codable, Sendable {
    case off
    case universal
    case deuteranopia
    case protanopia
    case tritanopia

    public var id: String { rawValue }

    public var label: String {
        switch self {
        case .off: return "Desligado (Padrão)"
        case .universal: return "Universal (Okabe-Ito)"
        case .deuteranopia: return "Deuteranopia (Verde)"
        case .protanopia: return "Protanopia (Vermelho)"
        case .tritanopia: return "Tritanopia (Azul/Amarelo)"
        }
    }

    public var shortLabel: String {
        switch self {
        case .off: return "Off"
        case .universal: return "Okabe-Ito"
        case .deuteranopia: return "Deuteran."
        case .protanopia: return "Protan."
        case .tritanopia: return "Tritan."
        }
    }

    public var isEnabled: Bool { self != .off }
}
