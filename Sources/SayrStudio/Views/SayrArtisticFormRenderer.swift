import Foundation
import SwiftUI

// MARK: - 16 Post-Skeuomorphic Abstract Instrument Forms Catalog

public struct SayrArtisticFormOption: Identifiable, Hashable {
    public let id: String          // canonical oud / unified id
    public let guitarId: String    // canonical guitar id
    public let label: String       // contemporary Portuguese label
    public let family: String      // short architectural family tag
    public let headstockTopology: Int // 0 = Harpa, 1 = Orbital, 2 = Chevron, 3 = Espiral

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
        SayrArtisticFormOption(id: "arabesque",   guitarId: "orbital",         label: "Arabesco Orbital",     family: "Curvas & Roseta",       headstockTopology: 1),
        SayrArtisticFormOption(id: "iznik",       guitarId: "lyre_wing",       label: "Asa de Lira",          family: "Arcos Flutuantes",      headstockTopology: 0),
        SayrArtisticFormOption(id: "african",     guitarId: "botanical_crown", label: "Coroa Botânica",       family: "Orgânico Esculpido",    headstockTopology: 3),
        SayrArtisticFormOption(id: "mesopotamia", guitarId: "terraces",        label: "Terraços Escalonados", family: "Arquitetura em Degraus",headstockTopology: 2),
        SayrArtisticFormOption(id: "safavid",     guitarId: "ogival",          label: "Arco Ogival",          family: "Cúpula & Geodesia",     headstockTopology: 1),
        SayrArtisticFormOption(id: "khatam",      guitarId: "faceted_prism",   label: "Prisma Facetado",      family: "Poliedros & Facetas",   headstockTopology: 2),
        SayrArtisticFormOption(id: "baroque",     guitarId: "artdeco",         label: "Chiaroscuro",          family: "Leque & Contraste",     headstockTopology: 3),
        SayrArtisticFormOption(id: "artdeco",     guitarId: "totem",           label: "Art Déco",             family: "Raios & Simetria",      headstockTopology: 2),
        SayrArtisticFormOption(id: "zellij",      guitarId: "solar_horizon",   label: "Horizonte Mosaico",    family: "Estrela & Planos",      headstockTopology: 1),
        SayrArtisticFormOption(id: "tezhip",      guitarId: "sumie_wave",      label: "Traço Caligráfico",    family: "Pincelada & Onda",      headstockTopology: 3),
        SayrArtisticFormOption(id: "kufic",       guitarId: "bauhaus",         label: "Portal Ortogonal",     family: "Grade & Minimalismo",   headstockTopology: 2),
        SayrArtisticFormOption(id: "artnouveau",  guitarId: "stained_glass",   label: "Vitral Orgânico",      family: "Linhas Fluidas",        headstockTopology: 0),
        SayrArtisticFormOption(id: "ukiyoe",      guitarId: "baroque",         label: "Onda Esculpida",       family: "Volutas & Movimento",   headstockTopology: 3),
        SayrArtisticFormOption(id: "egyptian",    guitarId: "mosaic_star",     label: "Estrela Solar",        family: "Lótus & Disco",         headstockTopology: 1),
        SayrArtisticFormOption(id: "bauhaus",     guitarId: "monolith_portal", label: "Monolito Bauhaus",     family: "Geometria Pura",        headstockTopology: 2),
        SayrArtisticFormOption(id: "vanguarda",   guitarId: "neoconcrete",     label: "Neoconcreto",          family: "Planos Suspensos",      headstockTopology: 0)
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

// MARK: - Sculptural Headstock Geometry & Hit Testing

public struct SculpturalHeadstockLayout {
    public let tuningNodes: [CGPoint] // 6 clickable sculptural tuning jewels
}

public enum SayrArtisticFormRenderer {

    /// Computes the 6 clickable sculptural tuning jewel positions for the open headstock.
    public static func headstockLayout(
        formId: String,
        nutX: CGFloat,
        headLeftX: CGFloat,
        neckTop: CGFloat,
        neckBottom: CGFloat,
        stringCount: Int,
        isLeftHanded: Bool
    ) -> SculpturalHeadstockLayout {
        let opt = SayrArtisticFormCatalog.option(for: formId)
        let span = max(24, abs(nutX - headLeftX))
        let dir: CGFloat = isLeftHanded ? 1.0 : -1.0 // direction away from nut
        let midY = (neckTop + neckBottom) * 0.5
        let halfH = (neckBottom - neckTop) * 0.5
        let count = max(1, stringCount)

        var pts: [CGPoint] = []
        for i in 0..<count {
            let t = count > 1 ? CGFloat(i) / CGFloat(count - 1) : 0.5
            let y: CGFloat
            let x: CGFloat

            switch opt.headstockTopology {
            case 0:
                // Cascata Diagonal de Harpa
                x = nutX + dir * (span * (0.24 + t * 0.66))
                y = neckTop - 10 + t * ((neckBottom - neckTop) + 20)
            case 1:
                // Arco Solar / Orbital
                let angle = -0.95 + t * 1.90
                let radiusX = span * 0.78
                let radiusY = halfH + 22
                x = nutX + dir * (span * 0.14 + cos(angle) * radiusX * 0.78)
                y = midY + sin(angle) * radiusY
            case 2:
                // Chevron Vazado (3 superiores + 3 inferiores em V)
                let side = i < (count / 2) ? -1.0 : 1.0
                let localIdx = i < (count / 2) ? i : (i - count / 2)
                let lt = CGFloat(localIdx) / CGFloat(max(1, (count / 2) - 1))
                x = nutX + dir * (span * (0.26 + lt * 0.56))
                y = midY + CGFloat(side) * (halfH * 0.45 + 14 + lt * 12)
            default:
                // Espiral Assimétrica em S
                let sCurve = sin((t - 0.5) * .pi * 1.35)
                x = nutX + dir * (span * (0.48 + sCurve * 0.34))
                y = neckTop - 8 + t * ((neckBottom - neckTop) + 16)
            }
            pts.append(CGPoint(x: x, y: y))
        }
        return SculpturalHeadstockLayout(tuningNodes: pts)
    }

    /// Draws the open sculptural headstock (4 topologies) + filaments + 6 tuning jewels.
    public static func drawOpenHeadstock(
        ctx: inout GraphicsContext,
        formId: String,
        palette: SayrPalette,
        nutX: CGFloat,
        headLeftX: CGFloat,
        neckTop: CGFloat,
        neckBottom: CGFloat,
        stringYs: [CGFloat],
        activeStringIndex: Int,
        isLeftHanded: Bool
    ) -> SculpturalHeadstockLayout {
        let opt = SayrArtisticFormCatalog.option(for: formId)
        let layout = headstockLayout(
            formId: formId,
            nutX: nutX,
            headLeftX: headLeftX,
            neckTop: neckTop,
            neckBottom: neckBottom,
            stringCount: stringYs.count,
            isLeftHanded: isLeftHanded
        )
        let dir: CGFloat = isLeftHanded ? 1.0 : -1.0
        let span = max(24, abs(nutX - headLeftX))
        let midY = (neckTop + neckBottom) * 0.5
        let halfH = (neckBottom - neckTop) * 0.5
        let luthier = palette.luthier

        // 1. Open architectural headstock armature (negative space, no closed wooden box)
        var frame = Path()
        switch opt.headstockTopology {
        case 0:
            // Cascata Diagonal de Harpa: sweeping diagonal spine + counter-rib
            let p0 = CGPoint(x: nutX + dir * span * 0.16, y: neckTop - 16)
            let p1 = CGPoint(x: nutX + dir * span * 0.94, y: neckBottom + 16)
            frame.move(to: p0)
            frame.addQuadCurve(to: p1, control: CGPoint(x: nutX + dir * span * 0.72, y: midY - 14))
            var rib = Path()
            rib.move(to: CGPoint(x: nutX, y: neckTop))
            rib.addLine(to: CGPoint(x: nutX + dir * span * 0.88, y: neckBottom + 6))
            ctx.stroke(rib, with: .color(palette.brass.opacity(0.28)), lineWidth: 1.0)
        case 1:
            // Arco Solar / Orbital: double floating open crescent
            let arcCenter = CGPoint(x: nutX + dir * span * 0.10, y: midY)
            let rOuter = min(span * 0.86, halfH + 34)
            let startAngle = Angle.degrees(isLeftHanded ? -74 : 106)
            let endAngle = Angle.degrees(isLeftHanded ? 74 : 254)
            frame.addArc(center: arcCenter, radius: rOuter, startAngle: startAngle, endAngle: endAngle, clockwise: false)
            var innerArc = Path()
            innerArc.addArc(center: arcCenter, radius: rOuter * 0.74, startAngle: startAngle, endAngle: endAngle, clockwise: false)
            ctx.stroke(innerArc, with: .color(palette.accentBlue.opacity(0.32)), lineWidth: 1.1)
        case 2:
            // Chevron Vazado: open faceted V-truss
            let tipX = nutX + dir * span * 0.92
            frame.move(to: CGPoint(x: nutX, y: neckTop - 4))
            frame.addLine(to: CGPoint(x: tipX, y: midY - 12))
            frame.move(to: CGPoint(x: nutX, y: neckBottom + 4))
            frame.addLine(to: CGPoint(x: tipX, y: midY + 12))
            var cross = Path()
            cross.move(to: CGPoint(x: nutX + dir * span * 0.48, y: neckTop - 10))
            cross.addLine(to: CGPoint(x: nutX + dir * span * 0.48, y: neckBottom + 10))
            ctx.stroke(cross, with: .color(palette.brass.opacity(0.25)), lineWidth: 1.0)
        default:
            // Espiral Assimétrica em S
            frame.move(to: CGPoint(x: nutX + dir * span * 0.18, y: neckTop - 16))
            frame.addCurve(
                to: CGPoint(x: nutX + dir * span * 0.78, y: neckBottom + 16),
                control1: CGPoint(x: nutX + dir * span * 0.98, y: midY - halfH * 0.55),
                control2: CGPoint(x: nutX + dir * span * 0.08, y: midY + halfH * 0.55)
            )
        }

        // Translucent backing glow along the open armature
        ctx.stroke(frame, with: .color(palette.brass.opacity(0.16)), style: StrokeStyle(lineWidth: 7.0, lineCap: .round))
        ctx.stroke(frame, with: .color(palette.brass.opacity(0.75)), style: StrokeStyle(lineWidth: 1.6, lineCap: .round))

        // 2. String tension filaments from nut to each sculptural tuning jewel
        for (idx, nodePt) in layout.tuningNodes.enumerated() {
            let sy = idx < stringYs.count ? stringYs[idx] : midY
            var filament = Path()
            filament.move(to: CGPoint(x: nutX, y: sy))
            filament.addLine(to: nodePt)
            let isHot = idx == activeStringIndex
            ctx.stroke(
                filament,
                with: .color(isHot ? palette.brass : luthier.trebleString.opacity(0.42)),
                lineWidth: isHot ? 1.5 : 0.85
            )

            // 3. Clickable Sculptural Tuning Jewel
            let r: CGFloat = isHot ? 6.8 : 5.2
            let jewelRect = CGRect(x: nodePt.x - r, y: nodePt.y - r, width: r * 2, height: r * 2)
            let jewelPath: Path = (opt.headstockTopology == 2)
                ? diamondPath(center: nodePt, radius: r * 1.15)
                : Path(ellipseIn: jewelRect)

            if isHot {
                ctx.fill(
                    Path(ellipseIn: jewelRect.insetBy(dx: -5, dy: -5)),
                    with: .color(palette.brass.opacity(0.26))
                )
            }
            ctx.fill(
                jewelPath,
                with: .radialGradient(
                    Gradient(colors: [isHot ? palette.brass : luthier.pegCollar, luthier.ebonyDark]),
                    center: CGPoint(x: nodePt.x - 1.5, y: nodePt.y - 1.5),
                    startRadius: 0.5,
                    endRadius: r * 1.3
                )
            )
            ctx.stroke(jewelPath, with: .color(palette.brass.opacity(isHot ? 1.0 : 0.72)), lineWidth: isHot ? 1.4 : 0.9)
        }

        return layout
    }

    // MARK: - 16 Post-Skeuomorphic Abstract Soundboards (Oud & Guitar)

    public static func drawAbstractInstrumentBody(
        ctx: inout GraphicsContext,
        formId: String,
        isGuitar: Bool,
        palette: SayrPalette,
        center: CGPoint,
        radiusX: CGFloat,
        radiusY: CGFloat,
        neckJoinX: CGFloat,
        neckTop: CGFloat,
        neckBottom: CGFloat,
        pulseEnergy: Double,
        isLeftHanded: Bool
    ) {
        let opt = SayrArtisticFormCatalog.option(for: formId)
        let dir: CGFloat = isLeftHanded ? -1.0 : 1.0 // direction of body relative to neck join
        let p = palette
        let luthier = palette.luthier
        let planeFillA = luthier.soundboard.opacity(p.isLight ? 0.24 : 0.19)
        let planeFillB = p.brass.opacity(p.isLight ? 0.13 : 0.12)
        let planeFillC = p.accentBlue.opacity(p.isLight ? 0.11 : 0.10)
        let linePrimary = p.brass.opacity(p.isLight ? 0.72 : 0.66)
        let lineSecondary = p.accentBlue.opacity(p.isLight ? 0.48 : 0.44)
        let lineMicro = p.micro.opacity(p.isLight ? 0.42 : 0.38)
        let pulse = CGFloat(min(1.0, max(0.0, pulseEnergy)))

        // Subtle atmospheric resonance halo behind the floating sculptural planes
        let haloRect = CGRect(
            x: center.x - radiusX * (1.08 + pulse * 0.08),
            y: center.y - radiusY * (1.08 + pulse * 0.08),
            width: radiusX * 2 * (1.08 + pulse * 0.08),
            height: radiusY * 2 * (1.08 + pulse * 0.08)
        )
        ctx.fill(
            Path(ellipseIn: haloRect),
            with: .radialGradient(
                Gradient(colors: [
                    p.brass.opacity((p.isLight ? 0.10 : 0.14) + Double(pulse) * 0.12),
                    luthier.soundboard.opacity(0.04),
                    .clear
                ]),
                center: center,
                startRadius: 8,
                endRadius: max(radiusX, radiusY) * 1.15
            )
        )

        // Dispatch across all 16 sculptural negative-space forms
        switch opt.id {
        case "arabesque":
            let outer = Path(ellipseIn: CGRect(x: center.x - radiusX * 0.96, y: center.y - radiusY * 0.90, width: radiusX * 1.92, height: radiusY * 1.80))
            ctx.fill(outer, with: .color(planeFillA))
            ctx.stroke(outer, with: .color(linePrimary), lineWidth: 1.4)

            let inner = Path(ellipseIn: CGRect(x: center.x - radiusX * 0.72 + dir * 10, y: center.y - radiusY * 0.78, width: radiusX * 1.44, height: radiusY * 1.56))
            ctx.fill(inner, with: .color(planeFillB))
            ctx.stroke(inner, with: .color(lineSecondary), style: StrokeStyle(lineWidth: 1.1, dash: [6, 5]))

            var wing = Path()
            wing.move(to: CGPoint(x: center.x - dir * radiusX * 0.9, y: center.y - radiusY * 0.55))
            wing.addCurve(
                to: CGPoint(x: center.x + dir * radiusX * 0.98, y: center.y + radiusY * 0.35),
                control1: CGPoint(x: center.x - dir * radiusX * 0.1, y: center.y - radiusY * 1.15),
                control2: CGPoint(x: center.x + dir * radiusX * 0.45, y: center.y + radiusY * 0.95)
            )
            ctx.stroke(wing, with: .color(linePrimary), lineWidth: 1.6)

        case "iznik":
            var upperWing = Path()
            upperWing.move(to: CGPoint(x: center.x - dir * radiusX * 0.85, y: center.y - radiusY * 0.12))
            upperWing.addQuadCurve(
                to: CGPoint(x: center.x + dir * radiusX * 0.95, y: center.y - radiusY * 0.20),
                control: CGPoint(x: center.x + dir * radiusX * 0.08, y: center.y - radiusY * 1.18)
            )
            upperWing.addQuadCurve(
                to: CGPoint(x: center.x - dir * radiusX * 0.85, y: center.y - radiusY * 0.12),
                control: CGPoint(x: center.x + dir * radiusX * 0.08, y: center.y - radiusY * 0.62)
            )
            ctx.fill(upperWing, with: .color(planeFillA))
            ctx.stroke(upperWing, with: .color(linePrimary), lineWidth: 1.35)

            var lowerWing = Path()
            lowerWing.move(to: CGPoint(x: center.x - dir * radiusX * 0.85, y: center.y + radiusY * 0.12))
            lowerWing.addQuadCurve(
                to: CGPoint(x: center.x + dir * radiusX * 0.95, y: center.y + radiusY * 0.20),
                control: CGPoint(x: center.x + dir * radiusX * 0.08, y: center.y + radiusY * 1.18)
            )
            lowerWing.addQuadCurve(
                to: CGPoint(x: center.x - dir * radiusX * 0.85, y: center.y + radiusY * 0.12),
                control: CGPoint(x: center.x + dir * radiusX * 0.08, y: center.y + radiusY * 0.62)
            )
            ctx.fill(lowerWing, with: .color(planeFillC))
            ctx.stroke(lowerWing, with: .color(lineSecondary), lineWidth: 1.35)

        case "mesopotamia":
            for tier in 0..<3 {
                let scale = 1.0 - CGFloat(tier) * 0.22
                let w = radiusX * 1.84 * scale
                let h = radiusY * 1.72 * scale
                let rect = CGRect(x: center.x - w * 0.5 + dir * CGFloat(tier) * 6, y: center.y - h * 0.5, width: w, height: h)
                let pth = chamferedRectPath(rect: rect, chamfer: 14 - CGFloat(tier) * 3)
                ctx.fill(pth, with: .color(tier == 0 ? planeFillA : (tier == 1 ? planeFillB : planeFillC)))
                ctx.stroke(pth, with: .color(tier == 0 ? linePrimary : lineSecondary), lineWidth: tier == 0 ? 1.4 : 1.0)
            }

        case "artdeco":
            let fanPoly = polygonPath(center: center, rx: radiusX * 0.96, ry: radiusY * 0.90, sides: 8, rotation: .pi / 8)
            ctx.fill(fanPoly, with: .color(planeFillA))
            ctx.stroke(fanPoly, with: .color(linePrimary), lineWidth: 1.45)

            for ray in -3...3 {
                let ang = CGFloat(ray) * 0.22
                var rPath = Path()
                rPath.move(to: center)
                rPath.addLine(to: CGPoint(x: center.x + dir * cos(ang) * radiusX * 1.02, y: center.y + sin(ang) * radiusY * 0.96))
                ctx.stroke(rPath, with: .color(p.brass.opacity(0.32)), lineWidth: 1.0)
            }
            let innerOct = polygonPath(center: center, rx: radiusX * 0.64, ry: radiusY * 0.64, sides: 8, rotation: 0)
            ctx.stroke(innerOct, with: .color(lineSecondary), lineWidth: 1.1)

        case "african":
            let petalA = Path(ellipseIn: CGRect(x: center.x - radiusX * 0.85, y: center.y - radiusY * 0.92, width: radiusX * 1.55, height: radiusY * 1.24))
            let petalB = Path(ellipseIn: CGRect(x: center.x - radiusX * 0.65, y: center.y - radiusY * 0.30, width: radiusX * 1.58, height: radiusY * 1.24))
            ctx.fill(petalA, with: .color(planeFillA))
            ctx.fill(petalB, with: .color(planeFillB))
            ctx.stroke(petalA, with: .color(linePrimary), lineWidth: 1.35)
            ctx.stroke(petalB, with: .color(lineMicro), lineWidth: 1.2)
            for k in -2...2 {
                let y = center.y + CGFloat(k) * (radiusY * 0.30)
                var rib = Path()
                rib.move(to: CGPoint(x: center.x + dir * radiusX * 0.52, y: y))
                rib.addLine(to: CGPoint(x: center.x + dir * radiusX * 0.90, y: y))
                ctx.stroke(rib, with: .color(linePrimary.opacity(0.65)), lineWidth: 1.3)
            }

        case "egyptian":
            let disk = Path(ellipseIn: CGRect(x: center.x - radiusY * 0.78, y: center.y - radiusY * 0.78, width: radiusY * 1.56, height: radiusY * 1.56))
            ctx.fill(disk, with: .color(planeFillB))
            ctx.stroke(disk, with: .color(linePrimary), lineWidth: 1.5)

            for sign in [-1.0, 1.0] {
                var lotus = Path()
                lotus.move(to: CGPoint(x: center.x - dir * radiusX * 0.88, y: center.y))
                lotus.addCurve(
                    to: CGPoint(x: center.x + dir * radiusX * 0.96, y: center.y),
                    control1: CGPoint(x: center.x - dir * radiusX * 0.25, y: center.y + CGFloat(sign) * radiusY * 1.15),
                    control2: CGPoint(x: center.x + dir * radiusX * 0.55, y: center.y + CGFloat(sign) * radiusY * 0.85)
                )
                ctx.fill(lotus, with: .color(planeFillA))
                ctx.stroke(lotus, with: .color(sign < 0 ? linePrimary : lineSecondary), lineWidth: 1.25)
            }

        case "artnouveau":
            var glass = Path()
            glass.move(to: CGPoint(x: center.x - dir * radiusX * 0.92, y: center.y - radiusY * 0.36))
            glass.addCurve(
                to: CGPoint(x: center.x + dir * radiusX * 0.96, y: center.y),
                control1: CGPoint(x: center.x - dir * radiusX * 0.12, y: center.y - radiusY * 1.18),
                control2: CGPoint(x: center.x + dir * radiusX * 0.88, y: center.y - radiusY * 0.78)
            )
            glass.addCurve(
                to: CGPoint(x: center.x - dir * radiusX * 0.92, y: center.y + radiusY * 0.36),
                control1: CGPoint(x: center.x + dir * radiusX * 0.88, y: center.y + radiusY * 0.78),
                control2: CGPoint(x: center.x - dir * radiusX * 0.12, y: center.y + radiusY * 1.18)
            )
            ctx.fill(glass, with: .color(planeFillA))
            ctx.stroke(glass, with: .color(linePrimary), lineWidth: 1.45)

            var stem = Path()
            stem.move(to: CGPoint(x: center.x - dir * radiusX * 0.80, y: center.y + radiusY * 0.62))
            stem.addCurve(
                to: CGPoint(x: center.x + dir * radiusX * 0.86, y: center.y - radiusY * 0.48),
                control1: CGPoint(x: center.x, y: center.y + radiusY * 0.40),
                control2: CGPoint(x: center.x + dir * radiusX * 0.15, y: center.y - radiusY * 0.88)
            )
            ctx.stroke(stem, with: .color(lineMicro), lineWidth: 1.3)

        case "vanguarda":
            let p1 = CGRect(x: center.x - radiusX * 0.88, y: center.y - radiusY * 0.86, width: radiusX * 1.18, height: radiusY * 1.14)
            let p2 = CGRect(x: center.x - radiusX * 0.18, y: center.y - radiusY * 0.34, width: radiusX * 1.12, height: radiusY * 1.22)
            ctx.fill(Path(roundedRect: p1, cornerRadius: 4), with: .color(planeFillA))
            ctx.fill(Path(roundedRect: p2, cornerRadius: 4), with: .color(planeFillC))
            ctx.stroke(Path(roundedRect: p1, cornerRadius: 4), with: .color(linePrimary), lineWidth: 1.35)
            ctx.stroke(Path(roundedRect: p2, cornerRadius: 4), with: .color(lineSecondary), lineWidth: 1.25)

            var diag = Path()
            diag.move(to: CGPoint(x: p1.minX, y: p1.maxY))
            diag.addLine(to: CGPoint(x: p2.maxX, y: p1.minY))
            ctx.stroke(diag, with: .color(linePrimary.opacity(0.6)), lineWidth: 1.1)

        case "ukiyoe":
            for layer in 0..<3 {
                let offset = CGFloat(layer) * 14
                var wave = Path()
                wave.move(to: CGPoint(x: center.x - dir * radiusX * 0.92, y: center.y + radiusY * 0.55 - offset))
                wave.addCurve(
                    to: CGPoint(x: center.x + dir * radiusX * 0.94, y: center.y - radiusY * 0.45 + offset * 0.6),
                    control1: CGPoint(x: center.x - dir * radiusX * 0.25, y: center.y - radiusY * 1.05 + offset),
                    control2: CGPoint(x: center.x + dir * radiusX * 0.35, y: center.y + radiusY * 0.95 - offset)
                )
                ctx.stroke(wave, with: .color(layer == 0 ? linePrimary : lineSecondary), lineWidth: layer == 0 ? 2.0 : 1.15)
            }
            let crest = Path(ellipseIn: CGRect(x: center.x - radiusX * 0.76, y: center.y - radiusY * 0.76, width: radiusX * 1.52, height: radiusY * 1.52))
            ctx.fill(crest, with: .color(planeFillA))

        case "bauhaus":
            let circle = Path(ellipseIn: CGRect(x: center.x - radiusY * 0.88, y: center.y - radiusY * 0.88, width: radiusY * 1.76, height: radiusY * 1.76))
            let sq = Path(CGRect(x: center.x - radiusX * 0.78, y: center.y - radiusY * 0.62, width: radiusX * 1.56, height: radiusY * 1.24))
            ctx.fill(circle, with: .color(planeFillB))
            ctx.fill(sq, with: .color(planeFillA))
            ctx.stroke(circle, with: .color(linePrimary), lineWidth: 1.5)
            ctx.stroke(sq, with: .color(lineSecondary), lineWidth: 1.2)
            var axis = Path()
            axis.move(to: CGPoint(x: center.x, y: center.y - radiusY * 0.96))
            axis.addLine(to: CGPoint(x: center.x, y: center.y + radiusY * 0.96))
            ctx.stroke(axis, with: .color(linePrimary.opacity(0.55)), lineWidth: 1.0)

        case "safavid":
            var ogive = Path()
            ogive.move(to: CGPoint(x: center.x - dir * radiusX * 0.94, y: center.y))
            ogive.addQuadCurve(
                to: CGPoint(x: center.x + dir * radiusX * 1.00, y: center.y),
                control: CGPoint(x: center.x + dir * radiusX * 0.08, y: center.y - radiusY * 1.22)
            )
            ogive.addQuadCurve(
                to: CGPoint(x: center.x - dir * radiusX * 0.94, y: center.y),
                control: CGPoint(x: center.x + dir * radiusX * 0.08, y: center.y + radiusY * 1.22)
            )
            ctx.fill(ogive, with: .color(planeFillA))
            ctx.stroke(ogive, with: .color(linePrimary), lineWidth: 1.5)

            var innerOgive = Path()
            innerOgive.move(to: CGPoint(x: center.x - dir * radiusX * 0.68, y: center.y))
            innerOgive.addQuadCurve(
                to: CGPoint(x: center.x + dir * radiusX * 0.74, y: center.y),
                control: CGPoint(x: center.x + dir * radiusX * 0.06, y: center.y - radiusY * 0.84)
            )
            innerOgive.addQuadCurve(
                to: CGPoint(x: center.x - dir * radiusX * 0.68, y: center.y),
                control: CGPoint(x: center.x + dir * radiusX * 0.06, y: center.y + radiusY * 0.84)
            )
            ctx.fill(innerOgive, with: .color(planeFillC))
            ctx.stroke(innerOgive, with: .color(lineSecondary), lineWidth: 1.1)

        case "khatam":
            let hexOuter = polygonPath(center: center, rx: radiusX * 0.96, ry: radiusY * 0.92, sides: 6, rotation: 0)
            let hexInner = polygonPath(center: center, rx: radiusX * 0.72, ry: radiusY * 0.70, sides: 6, rotation: .pi / 6)
            ctx.fill(hexOuter, with: .color(planeFillA))
            ctx.fill(hexInner, with: .color(planeFillB))
            ctx.stroke(hexOuter, with: .color(linePrimary), lineWidth: 1.45)
            ctx.stroke(hexInner, with: .color(lineSecondary), lineWidth: 1.15)

        case "baroque":
            let outer = Path(ellipseIn: CGRect(x: center.x - radiusX * 0.94, y: center.y - radiusY * 0.88, width: radiusX * 1.88, height: radiusY * 1.76))
            ctx.fill(outer, with: .color(planeFillA))
            ctx.stroke(outer, with: .color(linePrimary), lineWidth: 1.8)
            let ring = Path(ellipseIn: CGRect(x: center.x - radiusX * 0.82, y: center.y - radiusY * 0.76, width: radiusX * 1.64, height: radiusY * 1.52))
            ctx.stroke(ring, with: .color(linePrimary.opacity(0.45)), lineWidth: 0.9)

            var volute = Path()
            volute.move(to: CGPoint(x: center.x - dir * radiusX * 0.82, y: center.y - radiusY * 0.62))
            volute.addCurve(
                to: CGPoint(x: center.x + dir * radiusX * 0.86, y: center.y + radiusY * 0.62),
                control1: CGPoint(x: center.x + dir * radiusX * 0.55, y: center.y - radiusY * 0.95),
                control2: CGPoint(x: center.x - dir * radiusX * 0.55, y: center.y + radiusY * 0.95)
            )
            ctx.stroke(volute, with: .color(p.brass.opacity(0.75)), lineWidth: 1.4)

        case "zellij":
            let starA = polygonPath(center: center, rx: radiusX * 0.88, ry: radiusY * 0.84, sides: 4, rotation: 0)
            let starB = polygonPath(center: center, rx: radiusX * 0.88, ry: radiusY * 0.84, sides: 4, rotation: .pi / 4)
            ctx.fill(starA, with: .color(planeFillA))
            ctx.fill(starB, with: .color(planeFillC))
            ctx.stroke(starA, with: .color(linePrimary), lineWidth: 1.35)
            ctx.stroke(starB, with: .color(lineSecondary), lineWidth: 1.35)

        case "tezhip":
            let cartouche = Path(roundedRect: CGRect(x: center.x - radiusX * 0.92, y: center.y - radiusY * 0.84, width: radiusX * 1.84, height: radiusY * 1.68), cornerRadius: radiusY * 0.45)
            let innerC = Path(roundedRect: CGRect(x: center.x - radiusX * 0.82, y: center.y - radiusY * 0.74, width: radiusX * 1.64, height: radiusY * 1.48), cornerRadius: radiusY * 0.38)
            ctx.fill(cartouche, with: .color(planeFillA))
            ctx.stroke(cartouche, with: .color(linePrimary), lineWidth: 1.45)
            ctx.stroke(innerC, with: .color(lineMicro), style: StrokeStyle(lineWidth: 1.0, dash: [4, 4]))

        default: // "kufic" / Monolith Portal
            let outerRect = CGRect(x: center.x - radiusX * 0.90, y: center.y - radiusY * 0.84, width: radiusX * 1.80, height: radiusY * 1.68)
            let innerRect = CGRect(x: center.x - radiusX * 0.66, y: center.y - radiusY * 0.58, width: radiusX * 1.32, height: radiusY * 1.16)
            ctx.fill(Path(outerRect), with: .color(planeFillA))
            ctx.stroke(Path(outerRect), with: .color(linePrimary), lineWidth: 1.5)
            ctx.fill(Path(innerRect), with: .color(planeFillB))
            ctx.stroke(Path(innerRect), with: .color(lineSecondary), lineWidth: 1.1)
            for sx in [-1.0, 1.0] {
                for sy in [-1.0, 1.0] {
                    let cx = center.x + CGFloat(sx) * radiusX * 0.78
                    let cy = center.y + CGFloat(sy) * radiusY * 0.70
                    ctx.fill(Path(CGRect(x: cx - 3, y: cy - 3, width: 6, height: 6)), with: .color(linePrimary))
                }
            }
        }

        // Liquid Neck Dissolution at the body junction
        let dissolveW: CGFloat = 34
        let dissolveRect = CGRect(
            x: isLeftHanded ? (neckJoinX - dissolveW) : neckJoinX,
            y: neckTop - 10,
            width: dissolveW,
            height: (neckBottom - neckTop) + 20
        )
        ctx.fill(
            Path(dissolveRect),
            with: .linearGradient(
                Gradient(colors: [
                    luthier.ebony.opacity(isLeftHanded ? 0.0 : 0.45),
                    luthier.ebony.opacity(isLeftHanded ? 0.45 : 0.0)
                ]),
                startPoint: CGPoint(x: dissolveRect.minX, y: dissolveRect.midY),
                endPoint: CGPoint(x: dissolveRect.maxX, y: dissolveRect.midY)
            )
        )

        // Clickable Abstract Acoustic Focal Aperture
        drawAcousticFocalAperture(
            ctx: &ctx,
            formId: opt.id,
            isGuitar: isGuitar,
            palette: palette,
            center: center,
            baseRadius: min(radiusX, radiusY) * (isGuitar ? 0.34 : 0.42),
            pulse: pulse
        )
    }

    // MARK: - 16 Clickable Acoustic Focal Apertures

    private static func drawAcousticFocalAperture(
        ctx: inout GraphicsContext,
        formId: String,
        isGuitar: Bool,
        palette: SayrPalette,
        center: CGPoint,
        baseRadius: CGFloat,
        pulse: CGFloat
    ) {
        let r = baseRadius * (1.0 + pulse * 0.07)
        let p = palette

        if pulse > 0.05 {
            let rippleR = r * (1.2 + (1.0 - pulse) * 0.75)
            ctx.stroke(
                Path(ellipseIn: CGRect(x: center.x - rippleR, y: center.y - rippleR, width: rippleR * 2, height: rippleR * 2)),
                with: .color(p.brass.opacity(Double(pulse) * 0.55)),
                lineWidth: 1.5
            )
        }

        let wellRect = CGRect(x: center.x - r, y: center.y - r, width: r * 2, height: r * 2)
        ctx.fill(
            Path(ellipseIn: wellRect),
            with: .radialGradient(
                Gradient(colors: [
                    p.isLight ? p.ink.opacity(0.14) : Color.black.opacity(0.68),
                    p.isLight ? p.brass.opacity(0.08) : p.elevated.opacity(0.45),
                    .clear
                ]),
                center: center,
                startRadius: 2,
                endRadius: r
            )
        )

        let outerPath: Path
        switch formId {
        case "khatam", "mesopotamia":
            outerPath = polygonPath(center: center, rx: r, ry: r, sides: 6, rotation: 0)
        case "kufic", "bauhaus", "vanguarda":
            outerPath = Path(roundedRect: wellRect, cornerRadius: formId == "bauhaus" ? r : 5)
        case "zellij", "artdeco":
            outerPath = polygonPath(center: center, rx: r, ry: r, sides: 8, rotation: .pi / 8)
        default:
            outerPath = Path(ellipseIn: wellRect)
        }
        ctx.stroke(outerPath, with: .color(p.brass.opacity(0.86)), lineWidth: 1.5)

        if isGuitar {
            for dx in [-r * 0.28, r * 0.28] {
                let bar = CGRect(x: center.x + dx - 3.5, y: center.y - r * 0.72, width: 7, height: r * 1.44)
                ctx.fill(Path(roundedRect: bar, cornerRadius: 3.5), with: .color(p.elevated.opacity(0.85)))
                ctx.stroke(Path(roundedRect: bar, cornerRadius: 3.5), with: .color(p.brass.opacity(0.75)), lineWidth: 1.0)
            }
        } else {
            let spokes = (formId == "khatam" || formId == "mesopotamia") ? 6 : 8
            for i in 0..<spokes {
                let a = (Double(i) / Double(spokes)) * .pi * 2.0
                var spoke = Path()
                spoke.move(to: CGPoint(x: center.x + cos(a) * Double(r * 0.28), y: center.y + sin(a) * Double(r * 0.28)))
                spoke.addLine(to: CGPoint(x: center.x + cos(a) * Double(r * 0.92), y: center.y + sin(a) * Double(r * 0.92)))
                ctx.stroke(spoke, with: .color(p.brass.opacity(0.44)), lineWidth: 0.9)
            }
            let innerR = r * 0.48
            ctx.stroke(
                Path(ellipseIn: CGRect(x: center.x - innerR, y: center.y - innerR, width: innerR * 2, height: innerR * 2)),
                with: .color(p.accentBlue.opacity(0.60)),
                lineWidth: 1.0
            )
        }

        ctx.fill(
            Path(ellipseIn: CGRect(x: center.x - 3.5, y: center.y - 3.5, width: 7, height: 7)),
            with: .color(p.brass)
        )
    }

    // MARK: - 16 Sculptural Iqa' Wheel Auras

    public static func drawAbstractIqaAura(
        ctx: inout GraphicsContext,
        formId: String,
        palette: SayrPalette,
        center: CGPoint,
        radius: CGFloat,
        pulse: CGFloat
    ) {
        let opt = SayrArtisticFormCatalog.option(for: formId)
        let r = radius * (1.0 + pulse * 0.04)
        let strokeColor = palette.brass.opacity(0.28 + Double(pulse) * 0.25)

        switch opt.id {
        case "khatam", "mesopotamia":
            let hex = polygonPath(center: center, rx: r * 1.14, ry: r * 1.14, sides: 6, rotation: 0)
            ctx.stroke(hex, with: .color(strokeColor), lineWidth: 1.1)
        case "zellij", "artdeco":
            let sq1 = polygonPath(center: center, rx: r * 1.15, ry: r * 1.15, sides: 4, rotation: 0)
            let sq2 = polygonPath(center: center, rx: r * 1.15, ry: r * 1.15, sides: 4, rotation: .pi / 4)
            ctx.stroke(sq1, with: .color(strokeColor), lineWidth: 1.0)
            ctx.stroke(sq2, with: .color(palette.accentBlue.opacity(0.22)), lineWidth: 1.0)
        case "kufic", "bauhaus", "vanguarda":
            let box = CGRect(x: center.x - r * 1.12, y: center.y - r * 1.12, width: r * 2.24, height: r * 2.24)
            ctx.stroke(Path(roundedRect: box, cornerRadius: 8), with: .color(strokeColor), style: StrokeStyle(lineWidth: 1.0, dash: [8, 6]))
        default:
            let ring = Path(ellipseIn: CGRect(x: center.x - r * 1.14, y: center.y - r * 1.14, width: r * 2.28, height: r * 2.28))
            ctx.stroke(ring, with: .color(strokeColor), style: StrokeStyle(lineWidth: 1.0, dash: [5, 5]))
        }
    }

    // MARK: - Geometric Path Helpers

    private static func polygonPath(center: CGPoint, rx: CGFloat, ry: CGFloat, sides: Int, rotation: Double) -> Path {
        var path = Path()
        for i in 0..<sides {
            let a = rotation + (Double(i) / Double(sides)) * .pi * 2.0
            let pt = CGPoint(x: center.x + CGFloat(cos(a)) * rx, y: center.y + CGFloat(sin(a)) * ry)
            if i == 0 { path.move(to: pt) } else { path.addLine(to: pt) }
        }
        path.closeSubpath()
        return path
    }

    private static func diamondPath(center: CGPoint, radius: CGFloat) -> Path {
        polygonPath(center: center, rx: radius, ry: radius, sides: 4, rotation: 0)
    }

    private static func chamferedRectPath(rect: CGRect, chamfer: CGFloat) -> Path {
        let c = max(2, min(chamfer, min(rect.width, rect.height) * 0.25))
        var p = Path()
        p.move(to: CGPoint(x: rect.minX + c, y: rect.minY))
        p.addLine(to: CGPoint(x: rect.maxX - c, y: rect.minY))
        p.addLine(to: CGPoint(x: rect.maxX, y: rect.minY + c))
        p.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY - c))
        p.addLine(to: CGPoint(x: rect.maxX - c, y: rect.maxY))
        p.addLine(to: CGPoint(x: rect.minX + c, y: rect.maxY))
        p.addLine(to: CGPoint(x: rect.minX, y: rect.maxY - c))
        p.addLine(to: CGPoint(x: rect.minX, y: rect.minY + c))
        p.closeSubpath()
        return p
    }
}
