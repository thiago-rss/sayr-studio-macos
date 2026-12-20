import Foundation
import SwiftUI

// MARK: - 16 Post-Skeuomorphic Abstract Instrument Forms Catalog (1:1 Web SVG Port)

public struct SayrArtisticFormOption: Identifiable, Hashable {
    public let id: String
    public let guitarId: String
    public let label: String
    public let family: String
    public let headstockTopology: Int

    public init(id: String, guitarId: String, label: String, family: String, headstockTopology: Int) {
        self.id = id
        self.guitarId = guitarId
        self.label = label
        self.family = family
        self.headstockTopology = headstockTopology
    }
}

public enum SayrArtisticFormCatalog {
    public static let forms: [SayrArtisticFormOption] = [
        SayrArtisticFormOption(id: "arabesque",   guitarId: "orbital",         label: "Astrolábio Orbital",   family: "Anéis & Crescente",      headstockTopology: 1),
        SayrArtisticFormOption(id: "iznik",       guitarId: "lyre_wing",       label: "Lira & Folhas Saz",    family: "Asas Botânicas",         headstockTopology: 3),
        SayrArtisticFormOption(id: "mesopotamia", guitarId: "terraces",        label: "Terraços Astrais",     family: "Arcos Escalonados",      headstockTopology: 1),
        SayrArtisticFormOption(id: "artdeco",     guitarId: "artdeco",         label: "Art Déco Streamline",  family: "Lâminas em Leque",       headstockTopology: 2),
        SayrArtisticFormOption(id: "african",     guitarId: "totem",           label: "Crescentes Totêmicos", family: "Contraponto Esculpido",  headstockTopology: 2),
        SayrArtisticFormOption(id: "egyptian",    guitarId: "solar_horizon",   label: "Horizonte Solar",      family: "Asas & Colar Usekh",     headstockTopology: 1),
        SayrArtisticFormOption(id: "artnouveau",  guitarId: "stained_glass",   label: "Vitral Assimétrico",   family: "Asa & Espiral em S",     headstockTopology: 3),
        SayrArtisticFormOption(id: "vanguarda",   guitarId: "neoconcrete",     label: "Neoconcreto",          family: "Planos Suspensos",       headstockTopology: 0),
        SayrArtisticFormOption(id: "ukiyoe",      guitarId: "sumie_wave",      label: "Onda Sumi-e & Ouro",   family: "Espaço Negativo",        headstockTopology: 0),
        SayrArtisticFormOption(id: "bauhaus",     guitarId: "bauhaus",         label: "Bauhaus Construtivo",  family: "Formas Primárias",       headstockTopology: 0),
        SayrArtisticFormOption(id: "safavid",     guitarId: "ogival",          label: "Arco Ogival",          family: "Cúpula & Shamsa",        headstockTopology: 1),
        SayrArtisticFormOption(id: "khatam",      guitarId: "faceted_prism",   label: "Prisma Facetado",      family: "Losangos & Estrela",     headstockTopology: 2),
        SayrArtisticFormOption(id: "baroque",     guitarId: "baroque",         label: "Alaúde Barroco",       family: "Bojo & Voluta",          headstockTopology: 3),
        SayrArtisticFormOption(id: "zellij",      guitarId: "mosaic_star",     label: "Mosaico Geométrico",   family: "Arco & Estrela 8p",      headstockTopology: 1),
        SayrArtisticFormOption(id: "tezhip",      guitarId: "botanical_crown", label: "Coroa Botânica",       family: "Tulipa & Rumi",          headstockTopology: 3),
        SayrArtisticFormOption(id: "kufic",       guitarId: "monolith_portal", label: "Pórtico Monolítico",   family: "Chanfro Ortogonal",      headstockTopology: 0)
    ]

    public static func option(for id: String) -> SayrArtisticFormOption {
        forms.first { $0.id == id || $0.guitarId == id } ?? forms[0]
    }

    public static func guitarId(forUnifiedId id: String) -> String {
        option(for: id).guitarId
    }

    public static func displayName(for id: String) -> String {
        if id == "auto" { return "Automática (Tema)" }
        return option(for: id).label
    }
}

// MARK: - Coordinate Frame Helpers (Exact Web SVG mapBodyPt / mapHeadPt)

public struct SculpturalBodyFrame {
    public let dir: CGFloat       // +1 normal (right), -1 left-handed
    public let axisOrigin: CGFloat
    public let farAxis: CGFloat
    public let centerPerp: CGFloat
    public let neckHalfEnd: CGFloat
    public let maxHalfPerp: CGFloat
    public let rosetteU: CGFloat

    public init(dir: CGFloat = 1.0, axisOrigin: CGFloat, farAxis: CGFloat, centerPerp: CGFloat, neckHalfEnd: CGFloat, maxHalfPerp: CGFloat, rosetteU: CGFloat) {
        self.dir = dir
        self.axisOrigin = axisOrigin
        self.farAxis = farAxis
        self.centerPerp = centerPerp
        self.neckHalfEnd = neckHalfEnd
        self.maxHalfPerp = maxHalfPerp
        self.rosetteU = rosetteU
    }

    public func pt(_ u: CGFloat, _ v: CGFloat) -> CGPoint {
        CGPoint(x: axisOrigin + dir * u, y: centerPerp + v)
    }

    public var farU: CGFloat { abs(farAxis - axisOrigin) }
}

public struct SculpturalHeadFrame {
    public let nutAxis: CGFloat
    public let openAxis: CGFloat
    public let awayDir: CGFloat   // -1 normal (left), +1 left-handed
    public let availAxis: CGFloat
    public let centerPerp: CGFloat
    public let nutHalfW: CGFloat

    public init(nutAxis: CGFloat, openAxis: CGFloat, awayDir: CGFloat = -1.0, availAxis: CGFloat, centerPerp: CGFloat, nutHalfW: CGFloat) {
        self.nutAxis = nutAxis
        self.openAxis = openAxis
        self.awayDir = awayDir
        self.availAxis = availAxis
        self.centerPerp = centerPerp
        self.nutHalfW = nutHalfW
    }

    public func pt(_ u: CGFloat, _ v: CGFloat) -> CGPoint {
        CGPoint(x: openAxis + awayDir * u, y: centerPerp + v)
    }
}

public struct SculpturalCourseNode {
    public let slotIndex: Int
    public let nodeCenter: CGPoint
    public let anchorPoint: CGPoint
    public let u: CGFloat
    public let v: CGFloat
    public let straight: Bool
}

public enum SayrArtisticFormRenderer {

    // MARK: - 1. Exact Web evalCourseTunerUV (artisticFormRenderer.js)

    public static func evalCourseTunerUV(formId: String, slotIndex: Int, total: Int, openRel: CGFloat, availAxis: CGFloat) -> (u: CGFloat, v: CGFloat, straight: Bool) {
        let count = max(1, total)
        let half = max(0.5, CGFloat(count - 1) / 2.0)
        let norm = (CGFloat(slotIndex) - half) / half // -1.0 .. +1.0
        let tier = min(slotIndex, count - 1 - slotIndex) // 0=outer, 1=mid, 2=inner
        let opt = SayrArtisticFormCatalog.option(for: formId)

        switch opt.id {
        case "vanguarda", "bauhaus", "ukiyoe":
            let tDiag = opt.id == "bauhaus" ? (1.0 - CGFloat(slotIndex) / CGFloat(max(1, count - 1))) : (CGFloat(slotIndex) / CGFloat(max(1, count - 1)))
            return (availAxis * (0.34 + 0.62 * (1.0 - tDiag)), openRel * 1.08, true)

        case "egyptian":
            return (availAxis * (0.42 + 0.50 * pow(abs(norm), 1.35)), openRel * 1.24, false)

        case "arabesque":
            return (availAxis * (0.64 + 0.24 * sin(norm * 1.48) + 0.12 * abs(norm)), openRel * 1.22, false)

        case "mesopotamia":
            let tierU: CGFloat = tier == 0 ? 0.92 : (tier == 1 ? 0.68 : 0.44)
            return (availAxis * tierU, openRel * 1.24, false)

        case "artdeco", "african":
            let tierU: CGFloat = tier == 0 ? 0.92 : (tier == 1 ? 0.66 : 0.42)
            return (availAxis * tierU, openRel * (opt.id == "artdeco" ? 1.26 : 1.28), false)

        case "artnouveau":
            return (availAxis * (0.64 - 0.28 * sin(norm * .pi * 0.88) - 0.06 * norm), openRel * 1.20, false)

        case "safavid":
            return (availAxis * (0.46 + 0.46 * (1.0 - pow(abs(norm), 1.45))), openRel * 1.24, false)

        case "khatam":
            let zig: CGFloat = (slotIndex % 2 == 0) ? 0.10 : -0.06
            let tierU: CGFloat = tier == 0 ? 0.86 : (tier == 1 ? 0.64 : 0.44)
            return (availAxis * min(0.95, max(0.36, tierU + zig)), openRel * 1.25, false)

        case "baroque":
            return (availAxis * (0.60 + 0.26 * cos(norm * .pi * 0.72) - 0.08 * norm), openRel * 1.18, false)

        case "zellij":
            return (availAxis * (0.44 + 0.48 * pow(abs(norm), 0.85)), openRel * 1.30, false)

        case "tezhip":
            let petal: CGFloat = tier == 0 ? 0.88 : (tier == 1 ? 0.56 : 0.78)
            return (availAxis * petal, openRel * 1.22, false)

        case "kufic":
            let stepU: CGFloat = slotIndex < 3
                ? (0.40 + CGFloat(slotIndex) * 0.24)
                : (0.88 - CGFloat(slotIndex - 3) * 0.24)
            return (availAxis * max(0.34, min(0.94, stepU)), openRel * 1.12, true)

        default: // iznik
            let tierU: CGFloat = tier == 0 ? 0.90 : (tier == 1 ? 0.64 : 0.40)
            return (availAxis * tierU, openRel * 1.26, false)
        }
    }

    public static func computeCourseTuners(
        formId: String,
        head: SculpturalHeadFrame,
        stringNutYs: [CGFloat],
        nodeRadius: CGFloat = 15.2
    ) -> [SculpturalCourseNode] {
        var result: [SculpturalCourseNode] = []
        let total = stringNutYs.count
        for i in 0..<total {
            let openRel = stringNutYs[i] - head.centerPerp
            let uv = evalCourseTunerUV(formId: formId, slotIndex: i, total: total, openRel: openRel, availAxis: head.availAxis)
            let nodePt = head.pt(uv.u, uv.v)
            let anchorU = max(8.0, uv.u - nodeRadius * 0.76)
            let anchorV = openRel + (uv.v - openRel) * (uv.straight ? 0.88 : 0.86)
            let anchorPt = head.pt(anchorU, anchorV)
            result.append(SculpturalCourseNode(slotIndex: i, nodeCenter: nodePt, anchorPoint: anchorPt, u: uv.u, v: uv.v, straight: uv.straight))
        }
        return result
    }

    // MARK: - 2. Exact Web renderArtisticPegboxBody (All 16 Open Headstocks)

    public static func drawArtisticPegbox(
        ctx: inout GraphicsContext,
        formId: String,
        palette p: SayrPalette,
        head: SculpturalHeadFrame,
        stringNutYs: [CGFloat],
        stringLabels: [String],
        isDoubleCourse: Bool,
        activeIndex: Int,
        nodeRadius: CGFloat = 15.2,
        openStringStates: [SayrOpenStringScaleState] = [],
        colorblindActive: Bool = false,
        isLeftHanded: Bool = false
    ) -> [SculpturalCourseNode] {
        let opt = SayrArtisticFormCatalog.option(for: formId)
        let luth = p.luthier
        let A = head.availAxis
        let H = head.nutHalfW
        let accent = luth.rosetteRing
        let eye = luth.inlayStripe
        let collar = luth.pegCollar
        let pt: (CGFloat, CGFloat) -> CGPoint = { head.pt($0, $1) }

        var mainD = Path()
        var fillOpacity: Double = 0.72
        var accentLayers: [(Path, Color, Double, Bool)] = [] // (path, color, lineWidth, dashed)
        var extraFills: [(Path, Color, Double)] = []
        var extraCircles: [(CGPoint, CGFloat, Color?, Color?, Double)] = [] // (center, r, fill, stroke, lw)

        switch opt.id {
        case "vanguarda":
            mainD.move(to: pt(-4, -(H * 0.92)))
            mainD.addLine(to: pt(A * 1.04, -(H * 1.14)))
            mainD.addQuadCurve(to: pt(A * 0.34, H * 1.12), control: pt(A * 0.72, 0))
            mainD.addLine(to: pt(-4, H * 0.88))
            mainD.addQuadCurve(to: pt(-4, -(H * 0.92)), control: pt(A * 0.24, 0))
            mainD.closeSubpath()
            fillOpacity = 0.56
            var planeB = Path()
            planeB.move(to: pt(A * 0.14, -(H * 1.08)))
            planeB.addLine(to: pt(A * 0.96, -(H * 0.82)))
            planeB.addLine(to: pt(A * 0.56, H * 0.96))
            planeB.addLine(to: pt(A * 0.08, H * 0.42))
            planeB.closeSubpath()
            extraFills.append((planeB, eye.opacity(0.24), 0.52))
            accentLayers.append((planeB, accent.opacity(0.55), 0.9, false))
            var beam = Path()
            beam.move(to: pt(A * 1.02, -(H * 1.18)))
            beam.addLine(to: pt(A * 0.30, H * 1.18))
            accentLayers.append((beam, collar.opacity(0.92), 2.2, false))

        case "safavid":
            mainD.move(to: pt(A * 0.14, -(H * 0.88)))
            mainD.addCurve(to: pt(A * 1.06, 0), control1: pt(A * 0.56, -(H * 1.22)), control2: pt(A * 0.86, -(H * 0.62)))
            mainD.addCurve(to: pt(A * 0.14, H * 0.88), control1: pt(A * 0.86, H * 0.62), control2: pt(A * 0.56, H * 1.22))
            mainD.addCurve(to: pt(A * 0.62, 0), control1: pt(A * 0.44, H * 0.66), control2: pt(A * 0.54, H * 0.28))
            mainD.addCurve(to: pt(A * 0.14, -(H * 0.88)), control1: pt(A * 0.54, -(H * 0.28)), control2: pt(A * 0.44, -(H * 0.66)))
            mainD.closeSubpath()
            fillOpacity = 0.70
            var innerQ = Path()
            innerQ.move(to: pt(A * 0.24, -(H * 0.72)))
            innerQ.addQuadCurve(to: pt(A * 0.24, H * 0.72), control: pt(A * 0.78, 0))
            accentLayers.append((innerQ, eye.opacity(0.68), 1.2, false))
            var outerQ = Path()
            outerQ.move(to: pt(A * 0.36, -(H * 0.96)))
            outerQ.addQuadCurve(to: pt(A * 0.36, H * 0.96), control: pt(A * 0.94, 0))
            accentLayers.append((outerQ, accent.opacity(0.62), 1.0, false))

        case "khatam":
            mainD.move(to: pt(A * 0.16, -(H * 0.94)))
            mainD.addLine(to: pt(A * 0.64, -(H * 1.24)))
            mainD.addLine(to: pt(A * 1.04, -(H * 0.52)))
            mainD.addLine(to: pt(A * 0.84, 0))
            mainD.addLine(to: pt(A * 1.04, H * 0.52))
            mainD.addLine(to: pt(A * 0.64, H * 1.24))
            mainD.addLine(to: pt(A * 0.16, H * 0.94))
            mainD.addLine(to: pt(A * 0.46, H * 0.46))
            mainD.addLine(to: pt(A * 0.32, 0))
            mainD.addLine(to: pt(A * 0.46, -(H * 0.46)))
            mainD.closeSubpath()
            fillOpacity = 0.68
            var dPath = Path()
            dPath.move(to: pt(A * 0.52, -(H * 0.88)))
            dPath.addLine(to: pt(A * 0.82, 0))
            dPath.addLine(to: pt(A * 0.52, H * 0.88))
            dPath.addLine(to: pt(A * 0.38, 0))
            dPath.closeSubpath()
            accentLayers.append((dPath, eye.opacity(0.78), 1.25, false))

        case "baroque":
            mainD.move(to: pt(A * 0.12, -(H * 0.82)))
            mainD.addCurve(to: pt(A * 1.02, -(H * 0.24)), control1: pt(A * 0.44, -(H * 1.26)), control2: pt(A * 0.98, -(H * 1.04)))
            mainD.addCurve(to: pt(A * 0.24, H * 1.04), control1: pt(A * 1.06, H * 0.46), control2: pt(A * 0.82, H * 1.24))
            mainD.addCurve(to: pt(A * 0.56, -(H * 0.18)), control1: pt(A * 0.52, H * 0.78), control2: pt(A * 0.66, H * 0.24))
            mainD.addCurve(to: pt(A * 0.12, -(H * 0.82)), control1: pt(A * 0.48, -(H * 0.54)), control2: pt(A * 0.30, -(H * 0.72)))
            mainD.closeSubpath()
            fillOpacity = 0.74
            var rib = Path()
            rib.move(to: pt(A * 0.26, -(H * 0.86)))
            rib.addCurve(to: pt(A * 0.36, H * 0.86), control1: pt(A * 0.74, -(H * 0.76)), control2: pt(A * 0.88, H * 0.58))
            accentLayers.append((rib, accent.opacity(0.76), 1.35, false))

        case "zellij":
            mainD.move(to: pt(A * 0.96, -(H * 1.28)))
            mainD.addCurve(to: pt(A * 0.28, 0), control1: pt(A * 0.36, -(H * 1.26)), control2: pt(A * 0.12, -(H * 0.58)))
            mainD.addCurve(to: pt(A * 0.96, H * 1.28), control1: pt(A * 0.12, H * 0.58), control2: pt(A * 0.36, H * 1.26))
            mainD.addLine(to: pt(A * 0.78, H * 0.94))
            mainD.addCurve(to: pt(A * 0.52, 0), control1: pt(A * 0.48, H * 0.86), control2: pt(A * 0.42, H * 0.34))
            mainD.addCurve(to: pt(A * 0.78, -(H * 0.94)), control1: pt(A * 0.42, -(H * 0.34)), control2: pt(A * 0.48, -(H * 0.86)))
            mainD.closeSubpath()
            fillOpacity = 0.68
            var zLine = Path()
            zLine.move(to: pt(A * 0.86, -(H * 1.12)))
            zLine.addLine(to: pt(A * 0.46, -(H * 0.54)))
            zLine.addLine(to: pt(A * 0.46, H * 0.54))
            zLine.addLine(to: pt(A * 0.86, H * 1.12))
            accentLayers.append((zLine, eye.opacity(0.72), 1.15, false))

        case "tezhip":
            mainD.move(to: pt(A * 0.16, -(H * 0.96)))
            mainD.addCurve(to: pt(A * 0.92, -(H * 0.38)), control1: pt(A * 0.58, -(H * 1.28)), control2: pt(A * 0.98, -(H * 0.92)))
            mainD.addLine(to: pt(A * 1.08, 0))
            mainD.addLine(to: pt(A * 0.92, H * 0.38))
            mainD.addCurve(to: pt(A * 0.16, H * 0.96), control1: pt(A * 0.98, H * 0.92), control2: pt(A * 0.58, H * 1.28))
            mainD.addCurve(to: pt(A * 0.42, 0), control1: pt(A * 0.48, H * 0.70), control2: pt(A * 0.58, H * 0.24))
            mainD.addCurve(to: pt(A * 0.16, -(H * 0.96)), control1: pt(A * 0.58, -(H * 0.24)), control2: pt(A * 0.48, -(H * 0.70)))
            mainD.closeSubpath()
            fillOpacity = 0.70
            var tLine = Path()
            tLine.move(to: pt(A * 0.28, -(H * 0.78)))
            tLine.addQuadCurve(to: pt(A * 0.98, 0), control: pt(A * 0.84, -(H * 0.48)))
            tLine.addQuadCurve(to: pt(A * 0.28, H * 0.78), control: pt(A * 0.84, H * 0.48))
            accentLayers.append((tLine, accent.opacity(0.76), 1.3, false))

        case "kufic":
            mainD.move(to: pt(A * 0.14, -(H * 1.10)))
            mainD.addLine(to: pt(A * 0.96, -(H * 1.10)))
            mainD.addLine(to: pt(A * 0.96, -(H * 0.78)))
            mainD.addLine(to: pt(A * 0.42, -(H * 0.78)))
            mainD.addLine(to: pt(A * 0.42, H * 0.78))
            mainD.addLine(to: pt(A * 0.96, H * 0.78))
            mainD.addLine(to: pt(A * 0.96, H * 1.10))
            mainD.addLine(to: pt(A * 0.14, H * 1.10))
            mainD.closeSubpath()
            fillOpacity = 0.68
            var kLine = Path()
            kLine.move(to: pt(A * 0.62, -(H * 0.56)))
            kLine.addLine(to: pt(A * 0.88, -(H * 0.56)))
            kLine.addLine(to: pt(A * 0.88, H * 0.56))
            kLine.addLine(to: pt(A * 0.62, H * 0.56))
            accentLayers.append((kLine, eye.opacity(0.74), 1.4, false))

        case "bauhaus":
            mainD.move(to: pt(A * 0.28, -(H * 1.14)))
            mainD.addLine(to: pt(A * 1.02, H * 1.14))
            mainD.addLine(to: pt(A * 0.72, H * 1.14))
            mainD.addLine(to: pt(A * 0.06, -(H * 1.14)))
            mainD.closeSubpath()
            fillOpacity = 0.62
            extraCircles.append((pt(A * 0.58, -(H * 0.24)), H * 0.56, nil, accent.opacity(0.66), 1.3))
            var bLine = Path()
            bLine.move(to: pt(A * 0.26, -(H * 1.16)))
            bLine.addLine(to: pt(A * 1.02, H * 1.16))
            accentLayers.append((bLine, eye.opacity(0.75), 1.6, false))

        case "ukiyoe":
            mainD.move(to: pt(A * 1.06, -(H * 1.16)))
            mainD.addCurve(to: pt(A * 0.34, H * 1.14), control1: pt(A * 0.92, -(H * 0.36)), control2: pt(A * 0.68, H * 0.42))
            mainD.addCurve(to: pt(A * 0.76, -(H * 0.44)), control1: pt(A * 0.18, H * 1.04), control2: pt(A * 0.44, H * 0.30))
            mainD.addCurve(to: pt(A * 1.06, -(H * 1.16)), control1: pt(A * 0.88, -(H * 0.78)), control2: pt(A * 0.86, -(H * 1.08)))
            mainD.closeSubpath()
            fillOpacity = 0.68
            var goldLine = Path()
            goldLine.move(to: pt(A * 1.02, -(H * 1.18)))
            goldLine.addCurve(to: pt(A * 0.30, H * 1.16), control1: pt(A * 0.78, -(H * 0.30)), control2: pt(A * 0.62, H * 0.36))
            accentLayers.append((goldLine, Color(hex: 0xEAB949, alpha: 0.86), 1.8, false))
            var faintArc = Path()
            faintArc.move(to: pt(A * 0.12, -(H * 0.82)))
            faintArc.addQuadCurve(to: pt(A * 0.18, H * 0.86), control: pt(A * 0.48, -(H * 0.20)))
            accentLayers.append((faintArc, accent.opacity(0.42), 0.95, false))

        case "egyptian":
            mainD.move(to: pt(A * 1.02, -(H * 1.24)))
            mainD.addCurve(to: pt(A * 1.02, H * 1.24), control1: pt(A * 0.56, -(H * 0.78)), control2: pt(A * 0.56, H * 0.78))
            mainD.addCurve(to: pt(A * 0.24, 0), control1: pt(A * 0.80, H * 1.26), control2: pt(A * 0.24, H * 0.72))
            mainD.addCurve(to: pt(A * 1.02, -(H * 1.24)), control1: pt(A * 0.24, -(H * 0.72)), control2: pt(A * 0.80, -(H * 1.26)))
            mainD.closeSubpath()
            fillOpacity = 0.66
            for k: CGFloat in [0.54, 0.72] {
                var arc = Path()
                arc.move(to: pt(A * (k + 0.28), -(H * 1.16)))
                arc.addQuadCurve(to: pt(A * (k + 0.28), H * 1.16), control: pt(A * (k - 0.24), 0))
                accentLayers.append((arc, accent.opacity(0.58), 1.05, false))
            }
            extraCircles.append((pt(A * 0.84, 0), 10.5, accent.opacity(0.28), eye, 1.1))

        case "arabesque":
            mainD.move(to: pt(A * 0.86, -(H * 1.22)))
            mainD.addCurve(to: pt(A * 0.98, H * 1.18), control1: pt(A * 0.42, -(H * 0.64)), control2: pt(A * 0.96, H * 0.36))
            mainD.addCurve(to: pt(A * 0.22, -(H * 0.52)), control1: pt(A * 0.74, H * 1.22), control2: pt(A * 0.66, H * 0.34))
            mainD.addCurve(to: pt(A * 0.86, -(H * 1.22)), control1: pt(A * 0.36, -(H * 0.96)), control2: pt(A * 0.64, -(H * 1.22)))
            mainD.closeSubpath()
            fillOpacity = 0.66
            extraCircles.append((pt(A * 0.62, 0), H * 0.88, nil, accent.opacity(0.52), 1.05))
            extraCircles.append((pt(A * 0.62, 0), H * 0.48, nil, eye.opacity(0.42), 0.85))

        case "mesopotamia":
            mainD.move(to: pt(A * 1.00, -(H * 1.22)))
            mainD.addCurve(to: pt(A * 0.36, 0), control1: pt(A * 0.62, -(H * 0.88)), control2: pt(A * 0.36, -(H * 0.36)))
            mainD.addCurve(to: pt(A * 1.00, H * 1.22), control1: pt(A * 0.36, H * 0.36), control2: pt(A * 0.62, H * 0.88))
            mainD.addLine(to: pt(A * 0.78, H * 1.22))
            mainD.addCurve(to: pt(A * 0.20, 0), control1: pt(A * 0.42, H * 0.86), control2: pt(A * 0.20, H * 0.34))
            mainD.addCurve(to: pt(A * 0.78, -(H * 1.22)), control1: pt(A * 0.20, -(H * 0.34)), control2: pt(A * 0.42, -(H * 0.86)))
            mainD.closeSubpath()
            fillOpacity = 0.70
            var mLine = Path()
            mLine.move(to: pt(A * 0.94, -(H * 0.96)))
            mLine.addQuadCurve(to: pt(A * 0.94, H * 0.96), control: pt(A * 0.48, 0))
            accentLayers.append((mLine, collar.opacity(0.9), 1.4, false))

        case "artdeco":
            mainD.move(to: pt(A * 1.02, -(H * 1.26)))
            mainD.addLine(to: pt(A * 0.34, -(H * 0.14)))
            mainD.addLine(to: pt(A * 1.02, H * 1.26))
            mainD.addLine(to: pt(A * 0.74, H * 1.26))
            mainD.addLine(to: pt(A * 0.16, H * 0.14))
            mainD.addLine(to: pt(A * 0.16, -(H * 0.14)))
            mainD.addLine(to: pt(A * 0.74, -(H * 1.26)))
            mainD.closeSubpath()
            fillOpacity = 0.74
            for off: CGFloat in [0.14, 0.28] {
                var chev = Path()
                chev.move(to: pt(A * (1.00 - off), -(H * 1.20)))
                chev.addLine(to: pt(A * (0.34 - off * 0.5), 0))
                chev.addLine(to: pt(A * (1.00 - off), H * 1.20))
                accentLayers.append((chev, accent.opacity(0.62), 1.05, false))
            }

        case "african":
            mainD.move(to: pt(A * 1.00, -(H * 1.28)))
            mainD.addCurve(to: pt(A * 0.30, 0), control1: pt(A * 0.62, -(H * 1.02)), control2: pt(A * 0.32, -(H * 0.56)))
            mainD.addCurve(to: pt(A * 1.00, H * 1.28), control1: pt(A * 0.32, H * 0.56), control2: pt(A * 0.62, H * 1.02))
            mainD.addCurve(to: pt(A * 0.12, 0), control1: pt(A * 0.72, H * 1.32), control2: pt(A * 0.12, H * 0.72))
            mainD.addCurve(to: pt(A * 1.00, -(H * 1.28)), control1: pt(A * 0.12, -(H * 0.72)), control2: pt(A * 0.72, -(H * 1.32)))
            mainD.closeSubpath()
            fillOpacity = 0.74
            var inc = Path()
            inc.move(to: pt(A * 0.88, -(H * 1.12)))
            inc.addQuadCurve(to: pt(A * 0.88, H * 1.12), control: pt(A * 0.44, 0))
            accentLayers.append((inc, eye.opacity(0.56), 1.2, true))

        case "artnouveau":
            mainD.move(to: pt(A * 0.94, -(H * 1.20)))
            mainD.addCurve(to: pt(A * 0.46, H * 1.16), control1: pt(A * 0.34, -(H * 0.76)), control2: pt(A * 0.98, H * 0.08))
            mainD.addCurve(to: pt(A * 0.18, -(H * 0.74)), control1: pt(A * 0.24, H * 1.12), control2: pt(A * 0.72, H * 0.10))
            mainD.addCurve(to: pt(A * 0.94, -(H * 1.20)), control1: pt(A * 0.42, -(H * 1.16)), control2: pt(A * 0.76, -(H * 1.24)))
            mainD.closeSubpath()
            fillOpacity = 0.68
            var sCurve = Path()
            sCurve.move(to: pt(A * 0.88, -(H * 1.18)))
            sCurve.addCurve(to: pt(A * 0.40, H * 1.16), control1: pt(A * 0.28, -(H * 0.72)), control2: pt(A * 0.94, H * 0.10))
            accentLayers.append((sCurve, collar.opacity(0.92), 1.65, false))

        default: // iznik
            mainD.move(to: pt(A * 0.98, -(H * 1.26)))
            mainD.addCurve(to: pt(A * 0.34, 0), control1: pt(A * 0.56, -(H * 0.86)), control2: pt(A * 0.30, -(H * 0.38)))
            mainD.addCurve(to: pt(A * 0.98, H * 1.26), control1: pt(A * 0.30, H * 0.38), control2: pt(A * 0.56, H * 0.86))
            mainD.addCurve(to: pt(A * 0.18, 0), control1: pt(A * 0.70, H * 1.18), control2: pt(A * 0.16, H * 0.64))
            mainD.addCurve(to: pt(A * 0.98, -(H * 1.26)), control1: pt(A * 0.16, -(H * 0.64)), control2: pt(A * 0.70, -(H * 1.18)))
            mainD.closeSubpath()
            fillOpacity = 0.68
            var iLine = Path()
            iLine.move(to: pt(A * 0.92, -(H * 1.16)))
            iLine.addQuadCurve(to: pt(A * 0.92, H * 1.16), control: pt(A * 0.28, 0))
            accentLayers.append((iLine, eye.opacity(0.62), 1.1, false))
        }

        // Fill main sculptural pegbox piece (matches artHeadSculptGrad)
        let gradStart = head.pt(0, -H)
        let gradEnd = head.pt(A, H)
        ctx.fill(
            mainD,
            with: .linearGradient(
                Gradient(colors: [
                    luth.ebonyLight.opacity(0.88 * fillOpacity + 0.10),
                    luth.ebony.opacity(0.76 * fillOpacity + 0.10),
                    luth.ebonyDark.opacity(0.64 * fillOpacity + 0.08)
                ]),
                startPoint: gradStart,
                endPoint: gradEnd
            )
        )
        ctx.stroke(mainD, with: .color(accent.opacity(0.80)), lineWidth: 1.2)

        for (fp, fc, fo) in extraFills {
            ctx.fill(fp, with: .color(fc.opacity(fo)))
        }
        for (ap, ac, aw, dashed) in accentLayers {
            if dashed {
                ctx.stroke(ap, with: .color(ac), style: StrokeStyle(lineWidth: aw, dash: [6, 4]))
            } else {
                ctx.stroke(ap, with: .color(ac), lineWidth: aw)
            }
        }
        for (cc, cr, cf, cs, lw) in extraCircles {
            let rect = CGRect(x: cc.x - cr, y: cc.y - cr, width: cr * 2, height: cr * 2)
            if let cf { ctx.fill(Path(ellipseIn: rect), with: .color(cf)) }
            if let cs { ctx.stroke(Path(ellipseIn: rect), with: .color(cs), lineWidth: lw) }
        }

        // Compute exact web tuning nodes and draw converging double-course / single strings
        let nodes = computeCourseTuners(formId: opt.id, head: head, stringNutYs: stringNutYs, nodeRadius: nodeRadius)
        let courses = stringNutYs.count

        for (idx, tuner) in nodes.enumerated() {
            let isBass = idx >= max(1, courses - 2)
            let sColor = isBass ? luth.bassString : luth.trebleString
            let isHot = idx == activeIndex
            let openState = idx < openStringStates.count ? openStringStates[idx] : nil
            let offsets: [CGFloat] = isDoubleCourse ? [-1.5, 1.5] : [0.0]

            for off in offsets {
                let startP = stringNutYs[idx] + off
                let endP = tuner.anchorPoint.y + off * 0.42
                let axNut = head.nutAxis
                let axOpen = head.openAxis
                let axEnd = tuner.anchorPoint.x

                var strPath = Path()
                strPath.move(to: CGPoint(x: axNut, y: startP))
                strPath.addLine(to: CGPoint(x: axOpen, y: startP))
                if tuner.straight {
                    let midAx = (axOpen + axEnd) * 0.5
                    strPath.addCurve(to: CGPoint(x: axEnd, y: endP), control1: CGPoint(x: midAx, y: startP), control2: CGPoint(x: midAx, y: endP))
                } else {
                    let c1Ax = axOpen + head.awayDir * (tuner.u * 0.48)
                    let c2Ax = axOpen + head.awayDir * (tuner.u * 0.72)
                    strPath.addCurve(to: CGPoint(x: axEnd, y: endP), control1: CGPoint(x: c1Ax, y: startP), control2: CGPoint(x: c2Ax, y: endP))
                }

                if let st = openState, st.scaleActive {
                    if st.isHarmonicallyActive && st.inFocus {
                        let gemCol = st.accentColor(luth: luth, palette: p)
                        ctx.stroke(strPath, with: .color(gemCol.opacity(0.28 * st.clarityOpacity)), lineWidth: isBass ? 4.4 : 3.6)
                        ctx.stroke(strPath, with: .color(isHot ? accent : gemCol.opacity(0.92 * st.clarityOpacity)), lineWidth: isBass ? 1.7 : 1.25)
                    } else if st.inScale && !st.inFocus {
                        ctx.stroke(strPath, with: .color(isHot ? accent : sColor.opacity(0.55)), lineWidth: isBass ? 1.4 : 1.0)
                    } else {
                        ctx.stroke(strPath, with: .color(isHot ? accent : sColor.opacity(0.30)), lineWidth: isBass ? 1.3 : 0.9)
                    }
                } else {
                    ctx.stroke(strPath, with: .color(isHot ? accent : sColor.opacity(0.86)), lineWidth: isBass ? 1.5 : 1.05)
                }
            }

            // Metal spindle connector + anchor capstan
            let spindleAlpha: Double = (openState?.scaleActive == true && openState?.isHarmonicallyActive == false) ? 0.36 : 0.80
            var conn = Path()
            conn.move(to: tuner.anchorPoint)
            conn.addLine(to: tuner.nodeCenter)
            ctx.stroke(conn, with: .color(collar.opacity(spindleAlpha)), style: StrokeStyle(lineWidth: 2.6, lineCap: .round))
            let capR: CGFloat = 3.1
            let capRect = CGRect(x: tuner.anchorPoint.x - capR, y: tuner.anchorPoint.y - capR, width: capR * 2, height: capR * 2)
            ctx.fill(Path(ellipseIn: capRect), with: .color(luth.ebonyDark))
            let capStroke: Color = {
                if let st = openState, st.isHarmonicallyActive && st.inFocus {
                    return st.accentColor(luth: luth, palette: p)
                }
                return isBass ? Color(hex: 0xD89C46) : Color(hex: 0xDCE6F2)
            }()
            ctx.stroke(Path(ellipseIn: capRect), with: .color(capStroke.opacity(spindleAlpha + 0.18)), lineWidth: 1.25)

            // Draw exact sculptural tuning jewel (r = 15.2 horizontal!)
            let ordLabel = "\(idx + 1)ª"
            let noteLabel = idx < stringLabels.count ? stringLabels[idx] : ""
            drawArtisticTuningNode(
                ctx: &ctx,
                center: tuner.nodeCenter,
                radius: nodeRadius,
                formId: opt.id,
                palette: p,
                ordLabel: ordLabel,
                noteLabel: noteLabel,
                isHot: isHot,
                openState: openState,
                colorblindActive: colorblindActive,
                isLeftHanded: isLeftHanded
            )
        }

        return nodes
    }

    // MARK: - 3. Exact Web renderArtisticTuningNode (16 Distinct Jewel Silhouettes)

    public static func drawArtisticTuningNode(
        ctx: inout GraphicsContext,
        center: CGPoint,
        radius r: CGFloat,
        formId: String,
        palette p: SayrPalette,
        ordLabel: String,
        noteLabel: String,
        isHot: Bool,
        openState: SayrOpenStringScaleState? = nil,
        colorblindActive: Bool = false,
        isLeftHanded: Bool = false
    ) {
        let luth = p.luthier
        let scaleActive = openState?.scaleActive ?? false
        let isScaleIlluminated = scaleActive && (openState?.isHarmonicallyActive == true) && (openState?.inFocus == true)
        let isScaleDimmed = scaleActive && !(openState?.isHarmonicallyActive == true)
        let isOutOfFocus = scaleActive && (openState?.isHarmonicallyActive == true) && (openState?.inFocus == false)
        let isIntiqalOnly = isScaleIlluminated && (openState?.inScale == false) && (openState?.isIntiqalTarget == true)

        let gemColor: Color = (isScaleIlluminated ? openState?.accentColor(luth: luth, palette: p) : nil) ?? luth.rosetteRing
        let gemDark: Color = (isScaleIlluminated ? openState?.accentDarkColor(luth: luth, palette: p) : nil) ?? luth.ebonyDark
        let hasColoredCore = isScaleIlluminated && (openState?.isRoot == true || openState?.isMicro == true || openState?.isGhammaz == true)

        let accent = isHot ? Color(hex: 0xFFF3C8) : (isScaleIlluminated ? gemColor : luth.rosetteRing)
        let collar = luth.pegCollar
        let eye = luth.inlayStripe
        let nodeAlpha: Double = isScaleDimmed ? 0.42 : (isOutOfFocus ? 0.64 : max(0.72, openState?.clarityOpacity ?? 1.0))

        ctx.drawLayer { layer in
            layer.opacity = nodeAlpha

            // Contact shadow beneath sculpted tuning jewel
            let shadowRect = CGRect(x: center.x - r * 1.08 + 1.5, y: center.y - r * 1.08 + 3.0, width: r * 2.16, height: r * 2.16)
            layer.fill(Path(ellipseIn: shadowRect), with: .radialGradient(Gradient(colors: [Color.black.opacity(0.42), Color.clear]), center: CGPoint(x: center.x + 1.5, y: center.y + 3.0), startRadius: r * 0.3, endRadius: r * 1.15))

            // Harmonic scale aura behind illuminated open-string jewel
            if isScaleIlluminated {
                let auraScale: CGFloat = (openState?.isRoot == true) ? 1.72 : 1.56
                let auraRect = CGRect(x: center.x - r * auraScale, y: center.y - r * auraScale, width: r * auraScale * 2, height: r * auraScale * 2)
                layer.fill(
                    Path(ellipseIn: auraRect),
                    with: .radialGradient(
                        Gradient(colors: [gemColor.opacity(openState?.isRoot == true ? 0.46 : 0.32), gemColor.opacity(0.10), Color.clear]),
                        center: center,
                        startRadius: r * 0.35,
                        endRadius: r * auraScale
                    )
                )
            }

            if isHot {
                let glow = CGRect(x: center.x - r * 1.55, y: center.y - r * 1.55, width: r * 3.1, height: r * 3.1)
                layer.fill(Path(ellipseIn: glow), with: .radialGradient(Gradient(colors: [p.brass.opacity(0.44), p.brass.opacity(0.12), Color.clear]), center: center, startRadius: r * 0.4, endRadius: r * 1.55))
            }

            // Optional outer rings for harmonic roles on illuminated open strings
            if isScaleIlluminated, let st = openState {
                if st.isSympathetic {
                    let sr = r * 1.32
                    layer.stroke(
                        Path(ellipseIn: CGRect(x: center.x - sr, y: center.y - sr, width: sr * 2, height: sr * 2)),
                        with: .color(p.brass.opacity(0.84)),
                        style: StrokeStyle(lineWidth: 1.3, dash: [4, 3])
                    )
                }
                if st.isPivot || st.isVoicingMatch {
                    let pr = r * 1.28
                    layer.stroke(
                        Path(ellipseIn: CGRect(x: center.x - pr, y: center.y - pr, width: pr * 2, height: pr * 2)),
                        with: .color(p.statusOk.opacity(0.95)),
                        lineWidth: 2.0
                    )
                }
                if st.isChordTone {
                    let cr = r * 1.24
                    var dia = Path()
                    dia.move(to: CGPoint(x: center.x, y: center.y - cr))
                    dia.addLine(to: CGPoint(x: center.x + cr, y: center.y))
                    dia.addLine(to: CGPoint(x: center.x, y: center.y + cr))
                    dia.addLine(to: CGPoint(x: center.x - cr, y: center.y))
                    dia.closeSubpath()
                    layer.stroke(dia, with: .color(p.accentBlue.opacity(0.92)), lineWidth: 1.5)
                }
            }

            let outerGrad = Gradient(colors: [luth.ebonyLight, luth.ebony, luth.ebonyDark])
            let coreGrad = hasColoredCore
                ? Gradient(colors: [gemColor, gemDark, luth.ebonyDark])
                : Gradient(colors: [luth.ebonyLight.opacity(0.92), luth.ebony, luth.ebonyDark, Color(hex: 0x050302)])
            let bezelWidth: CGFloat = isScaleIlluminated ? (openState?.isRoot == true ? 2.1 : 1.75) : 1.2

            func strokeBezel(_ path: Path, color: Color, lw: CGFloat) {
                if isIntiqalOnly {
                    layer.stroke(path, with: .color(color), style: StrokeStyle(lineWidth: max(lw, 1.7), dash: [4, 3]))
                } else {
                    layer.stroke(path, with: .color(color), lineWidth: lw)
                }
            }

            func fillCoreCircle(_ cr: CGFloat, strokeColor: Color, lw: CGFloat = 0.65) {
                let rect = CGRect(x: center.x - cr, y: center.y - cr, width: cr * 2, height: cr * 2)
                layer.fill(Path(ellipseIn: rect), with: .radialGradient(coreGrad, center: CGPoint(x: center.x - cr * 0.30, y: center.y - cr * 0.32), startRadius: 0.8, endRadius: cr * 1.28))
                layer.stroke(Path(ellipseIn: rect), with: .color(isScaleIlluminated ? gemColor.opacity(0.90) : strokeColor), lineWidth: isScaleIlluminated ? max(lw, 1.15) : lw)
                // Top-left cabochon specular crescent
                var specArc = Path()
                specArc.addArc(center: center, radius: cr * 0.78, startAngle: .degrees(205), endAngle: .degrees(315), clockwise: false)
                layer.stroke(specArc, with: .color(Color.white.opacity(isHot || isScaleIlluminated ? 0.38 : 0.20)), style: StrokeStyle(lineWidth: 1.15, lineCap: .round))
            }

            switch formId {
            case "arabesque":
                let st = starPath(center: center, points: 8, outerR: r * 1.14, innerR: r * 0.88)
                layer.fill(st, with: .linearGradient(outerGrad, startPoint: CGPoint(x: center.x - r, y: center.y - r), endPoint: CGPoint(x: center.x + r, y: center.y + r)))
                strokeBezel(st, color: accent, lw: bezelWidth)
                fillCoreCircle(r * 0.78, strokeColor: eye.opacity(0.45))

            case "artdeco":
                let d = r * 1.06
                let c = d * 0.48
                var oct = Path()
                oct.move(to: CGPoint(x: center.x - c, y: center.y - d))
                oct.addLine(to: CGPoint(x: center.x + c, y: center.y - d))
                oct.addLine(to: CGPoint(x: center.x + d, y: center.y - c))
                oct.addLine(to: CGPoint(x: center.x + d, y: center.y + c))
                oct.addLine(to: CGPoint(x: center.x + c, y: center.y + d))
                oct.addLine(to: CGPoint(x: center.x - c, y: center.y + d))
                oct.addLine(to: CGPoint(x: center.x - d, y: center.y + c))
                oct.addLine(to: CGPoint(x: center.x - d, y: center.y - c))
                oct.closeSubpath()
                layer.fill(oct, with: .linearGradient(outerGrad, startPoint: CGPoint(x: center.x - r, y: center.y - r), endPoint: CGPoint(x: center.x + r, y: center.y + r)))
                strokeBezel(oct, color: accent, lw: bezelWidth)
                fillCoreCircle(r * 0.76, strokeColor: collar.opacity(0.55))

            case "ukiyoe":
                let s = r * 1.92
                let rect = CGRect(x: center.x - s * 0.5, y: center.y - s * 0.5, width: s, height: s)
                layer.fill(Path(roundedRect: rect, cornerRadius: 6.5), with: .linearGradient(outerGrad, startPoint: rect.origin, endPoint: CGPoint(x: rect.maxX, y: rect.maxY)))
                strokeBezel(Path(roundedRect: rect, cornerRadius: 6.5), color: isScaleIlluminated ? accent : Color(hex: 0xEAB949), lw: bezelWidth)
                let inner = rect.insetBy(dx: s * 0.10, dy: s * 0.10)
                layer.fill(Path(roundedRect: inner, cornerRadius: 4.5), with: .radialGradient(coreGrad, center: CGPoint(x: center.x - r * 0.25, y: center.y - r * 0.25), startRadius: 0.8, endRadius: r * 1.1))
                layer.stroke(Path(roundedRect: inner, cornerRadius: 4.5), with: .color(isScaleIlluminated ? gemColor.opacity(0.75) : eye.opacity(0.35)), lineWidth: 0.75)

            case "vanguarda":
                var arc = Path()
                arc.addArc(center: center, radius: r * 1.18, startAngle: .degrees(192), endAngle: .degrees(-36), clockwise: false)
                layer.stroke(arc, with: .color(accent), style: StrokeStyle(lineWidth: 2.0, lineCap: .round))
                fillCoreCircle(r * 0.98, strokeColor: accent, lw: bezelWidth)

            case "safavid":
                let st = starPath(center: center, points: 6, outerR: r * 1.18, innerR: r * 0.88)
                layer.fill(st, with: .linearGradient(outerGrad, startPoint: CGPoint(x: center.x - r, y: center.y - r), endPoint: CGPoint(x: center.x + r, y: center.y + r)))
                strokeBezel(st, color: accent, lw: bezelWidth)
                fillCoreCircle(r * 0.74, strokeColor: eye.opacity(0.58))

            case "khatam":
                let st = starPath(center: center, points: 8, outerR: r * 1.16, innerR: r * 0.86, rotation: .pi / 8.0)
                layer.fill(st, with: .linearGradient(outerGrad, startPoint: CGPoint(x: center.x - r, y: center.y - r), endPoint: CGPoint(x: center.x + r, y: center.y + r)))
                strokeBezel(st, color: isScaleIlluminated ? accent : eye, lw: bezelWidth)
                fillCoreCircle(r * 0.72, strokeColor: accent, lw: 0.85)

            case "baroque", "egyptian":
                let outer = Path(ellipseIn: CGRect(x: center.x - r * 1.12, y: center.y - r * 0.95, width: r * 2.24, height: r * 1.90))
                layer.fill(outer, with: .linearGradient(outerGrad, startPoint: CGPoint(x: center.x - r, y: center.y - r), endPoint: CGPoint(x: center.x + r, y: center.y + r)))
                strokeBezel(outer, color: accent, lw: max(bezelWidth, 1.35))
                let inner = Path(ellipseIn: CGRect(x: center.x - r * 0.84, y: center.y - r * 0.72, width: r * 1.68, height: r * 1.44))
                layer.fill(inner, with: .radialGradient(coreGrad, center: CGPoint(x: center.x - r * 0.25, y: center.y - r * 0.25), startRadius: 0.8, endRadius: r * 1.05))
                layer.stroke(inner, with: .color(isScaleIlluminated ? gemColor.opacity(0.82) : (formId == "baroque" ? collar : eye.opacity(0.45))), lineWidth: 0.85)

            case "zellij":
                let sq = r * 1.72
                let sqPath1 = Path(roundedRect: CGRect(x: center.x - sq * 0.5, y: center.y - sq * 0.5, width: sq, height: sq), cornerRadius: 1.6)
                let sqPath2 = rotatedRectPath(center: center, size: sq, angle: .pi / 4.0)
                layer.fill(sqPath1, with: .color(luth.ebony))
                strokeBezel(sqPath1, color: accent, lw: bezelWidth)
                layer.fill(sqPath2, with: .radialGradient(coreGrad, center: CGPoint(x: center.x - r * 0.22, y: center.y - r * 0.22), startRadius: 0.8, endRadius: r * 1.05))
                layer.stroke(sqPath2, with: .color(isScaleIlluminated ? gemColor : eye), lineWidth: 0.95)

            case "tezhip":
                var tulip = Path()
                tulip.move(to: CGPoint(x: center.x, y: center.y - r * 1.18))
                tulip.addCurve(to: CGPoint(x: center.x, y: center.y + r * 1.12), control1: CGPoint(x: center.x + r * 0.95, y: center.y - r * 0.75), control2: CGPoint(x: center.x + r * 1.05, y: center.y + r * 0.55))
                tulip.addCurve(to: CGPoint(x: center.x, y: center.y - r * 1.18), control1: CGPoint(x: center.x - r * 1.05, y: center.y + r * 0.55), control2: CGPoint(x: center.x - r * 0.95, y: center.y - r * 0.75))
                layer.fill(tulip, with: .linearGradient(outerGrad, startPoint: CGPoint(x: center.x - r, y: center.y - r), endPoint: CGPoint(x: center.x + r, y: center.y + r)))
                strokeBezel(tulip, color: accent, lw: bezelWidth)
                fillCoreCircle(r * 0.72, strokeColor: collar, lw: 0.75)

            case "kufic":
                let s = r * 1.92
                let outer = CGRect(x: center.x - s * 0.5, y: center.y - s * 0.5, width: s, height: s)
                layer.fill(Path(roundedRect: outer, cornerRadius: 2.2), with: .linearGradient(outerGrad, startPoint: outer.origin, endPoint: CGPoint(x: outer.maxX, y: outer.maxY)))
                strokeBezel(Path(roundedRect: outer, cornerRadius: 2.2), color: accent, lw: bezelWidth)
                let inner = outer.insetBy(dx: r * 0.22, dy: r * 0.22)
                layer.fill(Path(roundedRect: inner, cornerRadius: 1.2), with: .radialGradient(coreGrad, center: CGPoint(x: center.x - r * 0.22, y: center.y - r * 0.22), startRadius: 0.8, endRadius: r * 1.05))
                layer.stroke(Path(roundedRect: inner, cornerRadius: 1.2), with: .color(isScaleIlluminated ? gemColor.opacity(0.80) : eye.opacity(0.65)), lineWidth: 0.85)

            case "bauhaus":
                let ringR = r * 1.06
                strokeBezel(Path(ellipseIn: CGRect(x: center.x - ringR, y: center.y - ringR, width: ringR * 2, height: ringR * 2)), color: accent.opacity(0.82), lw: bezelWidth)
                fillCoreCircle(r * 0.88, strokeColor: eye, lw: 0.95)
                let dotC = CGPoint(x: center.x - r * 0.82, y: center.y - r * 0.62)
                layer.fill(Path(ellipseIn: CGRect(x: dotC.x - 2.3, y: dotC.y - 2.3, width: 4.6, height: 4.6)), with: .color(accent))

            default:
                let ringR = r * 1.06
                layer.fill(Path(ellipseIn: CGRect(x: center.x - ringR, y: center.y - ringR, width: ringR * 2, height: ringR * 2)), with: .linearGradient(outerGrad, startPoint: CGPoint(x: center.x - r, y: center.y - r), endPoint: CGPoint(x: center.x + r, y: center.y + r)))
                strokeBezel(Path(ellipseIn: CGRect(x: center.x - ringR, y: center.y - ringR, width: ringR * 2, height: ringR * 2)), color: accent, lw: bezelWidth)
                fillCoreCircle(r * 0.80, strokeColor: eye.opacity(0.50))
            }

            // Colorblind secondary geometric badge on top-right corner when scale is active
            if colorblindActive && isScaleIlluminated, let st = openState, (st.isRoot || st.isGhammaz || st.isMicro) {
                let badgeC = CGPoint(x: center.x + r * 0.84, y: center.y - r * 0.84)
                let cbGlyph = SayrFretboardCanvasHelpers.degreeMarkerPath(
                    center: badgeC,
                    radius: 4.2,
                    isRoot: st.isRoot,
                    isGhammaz: st.isGhammaz,
                    isMicro: st.isMicro,
                    colorblindActive: true
                )
                layer.fill(cbGlyph, with: .color(gemColor))
                layer.stroke(cbGlyph, with: .color(luth.ebonyDark), lineWidth: 1.0)
            }

            // Crisp high-contrast course ordinal (+ optional degree/cents badge) & note label inside jewel
            let topText: String
            if isScaleIlluminated, let badge = openState?.badgeText, !badge.isEmpty, badge != noteLabel {
                topText = badge
            } else {
                topText = ordLabel
            }
            let topColor: Color = hasColoredCore ? Color(hex: 0x160C04) : (isScaleIlluminated ? gemColor : collar)
            let noteColor: Color = hasColoredCore ? Color(hex: 0x120A04) : Color(hex: 0xFBF6EC)

            func drawTextUnflipped(_ str: String, font: Font, color: Color, at pt: CGPoint) {
                if isLeftHanded {
                    layer.drawLayer { tLayer in
                        tLayer.translateBy(x: pt.x, y: pt.y)
                        tLayer.scaleBy(x: -1, y: 1)
                        tLayer.draw(Text(str).font(font).foregroundStyle(color), at: .zero)
                    }
                } else {
                    layer.draw(Text(str).font(font).foregroundStyle(color), at: pt)
                }
            }

            drawTextUnflipped(topText, font: .system(size: 7.2, weight: .bold), color: topColor, at: CGPoint(x: center.x, y: center.y - r * 0.30))
            drawTextUnflipped(noteLabel, font: .system(size: 10.6, weight: .heavy), color: noteColor, at: CGPoint(x: center.x, y: center.y + r * 0.28))
        }
    }

}
