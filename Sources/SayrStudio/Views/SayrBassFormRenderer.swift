import Foundation
import SwiftUI

// MARK: - 16 Themed Sculptural Bass & Double Bass Forms for Sayr BassLab
// Covers Electric 4/5/6c, Fretless 24-TET, Acoustic Upright 3/4, and Orchestral Upright 4/4,
// aligned with the 16 established thematic families of Sayr Studio.

public enum SayrBassFormRenderer {

    // MARK: - 1. Bass Headstock & Upright Scroll Tuner Coordinates (4 / 5 / 6 Strings)

    public static func computeBassTuners(
        formId: String,
        instrument: BassInstrumentKind,
        nutX: CGFloat,
        centerY: CGFloat,
        stringNutYs: [CGFloat]
    ) -> [CGPoint] {
        let count = max(1, stringNutYs.count)
        let opt = SayrArtisticFormCatalog.option(for: formId)

        if instrument.isAcousticUpright {
            // Classical / Orchestral Pegbox (2+2 or 3+2 for 5c 4/4)
            let topCount = (count + 1) / 2
            let spanScale: CGFloat = instrument.isFullConcert44 ? 1.08 : 1.0
            return (0..<count).map { idx in
                let isTop = idx < topCount
                let slot = isTop ? idx : (idx - topCount)
                let stepX: CGFloat = (count >= 5 ? 28.0 : 34.0) * spanScale
                let px = nutX - 50.0 - CGFloat(slot) * stepX
                let flare: CGFloat = (opt.id == "artdeco" || opt.id == "egyptian") ? 11.0 : 8.0
                let py = centerY + (isTop ? (-44.0 - CGFloat(slot) * flare) : (44.0 + CGFloat(slot) * flare))
                return CGPoint(x: px, y: py)
            }
        }

        // Electric & Fretless Bass Headstock Layouts by Theme Family
        switch opt.id {
        case "arabesque", "ukiyoe", "artnouveau", "bauhaus", "kufic", "vanguarda":
            // Long-scale 4-in-line / 4+1 / 4+2 sculptural headstock
            let topCount = count <= 4 ? count : (count == 5 ? 4 : 4)
            let reverse = (opt.id == "vanguarda" || opt.id == "kufic")
            return (0..<count).map { idx in
                if idx < topCount {
                    let t = reverse ? CGFloat(topCount - 1 - idx) : CGFloat(idx)
                    let px = nutX - 40.0 - t * 32.0
                    let py = centerY - 46.0 - t * 8.5
                    return CGPoint(x: px, y: py)
                } else {
                    let bIdx = idx - topCount
                    let px = nutX - 52.0 - CGFloat(bIdx) * 34.0
                    let py = centerY + 52.0 + CGFloat(bIdx) * 10.0
                    return CGPoint(x: px, y: py)
                }
            }

        default:
            // Ergonomic 2+2 / 3+2 / 3+3 boutique bass headstock
            let topCount = (count + 1) / 2
            return (0..<count).map { idx in
                let isTop = idx < topCount
                let slot = isTop ? idx : (idx - topCount)
                let px = nutX - 44.0 - CGFloat(slot) * 34.0
                let py = centerY + (isTop ? (-46.0 - CGFloat(slot) * 9.0) : (46.0 + CGFloat(slot) * 9.0))
                return CGPoint(x: px, y: py)
            }
        }
    }

    // MARK: - 2. 16 Themed Bass Headstocks & Upright Carved Scrolls

    public static func drawBassHeadstock(
        ctx: inout GraphicsContext,
        formId: String,
        instrument: BassInstrumentKind,
        strings: [BassStringSpec],
        nutX: CGFloat,
        centerY: CGFloat,
        nutHH: CGFloat,
        stringNutYs: [CGFloat],
        palette p: SayrPalette,
        activeIndex: Int,
        drawLabel: (inout GraphicsContext, String, Font, Color, CGPoint) -> Void
    ) {
        if instrument.isAcousticUpright {
            drawUprightThemedScroll(
                ctx: &ctx,
                formId: formId,
                isFull44: instrument.isFullConcert44,
                strings: strings,
                nutX: nutX,
                centerY: centerY,
                nutHH: nutHH,
                stringNutYs: stringNutYs,
                palette: p,
                activeIndex: activeIndex,
                drawLabel: drawLabel
            )
        } else {
            drawElectricThemedHeadstock(
                ctx: &ctx,
                formId: formId,
                instrument: instrument,
                strings: strings,
                nutX: nutX,
                centerY: centerY,
                nutHH: nutHH,
                stringNutYs: stringNutYs,
                palette: p,
                activeIndex: activeIndex,
                drawLabel: drawLabel
            )
        }
    }

    private static func drawElectricThemedHeadstock(
        ctx: inout GraphicsContext,
        formId: String,
        instrument: BassInstrumentKind,
        strings: [BassStringSpec],
        nutX: CGFloat,
        centerY: CGFloat,
        nutHH: CGFloat,
        stringNutYs: [CGFloat],
        palette p: SayrPalette,
        activeIndex: Int,
        drawLabel: (inout GraphicsContext, String, Font, Color, CGPoint) -> Void
    ) {
        let opt = SayrArtisticFormCatalog.option(for: formId)
        let luth = p.luthier
        let accent = luth.rosetteRing
        let inlay = luth.inlayStripe

        var head = Path()
        var detailLines: [(Path, Color, CGFloat)] = []

        switch opt.id {
        case "artdeco", "egyptian":
            // Angular stepped streamline / solar-crest bass headstock
            head.move(to: CGPoint(x: nutX, y: centerY - nutHH))
            head.addLine(to: CGPoint(x: 68, y: centerY - nutHH - 26))
            head.addLine(to: CGPoint(x: 20, y: centerY - nutHH - 8))
            head.addLine(to: CGPoint(x: 34, y: centerY))
            head.addLine(to: CGPoint(x: 22, y: centerY + nutHH + 10))
            head.addLine(to: CGPoint(x: 76, y: centerY + nutHH + 22))
            head.addLine(to: CGPoint(x: nutX, y: centerY + nutHH))
            head.closeSubpath()
            var chev = Path()
            chev.move(to: CGPoint(x: nutX - 24, y: centerY - 14))
            chev.addLine(to: CGPoint(x: 42, y: centerY))
            chev.addLine(to: CGPoint(x: nutX - 24, y: centerY + 14))
            detailLines.append((chev, accent.opacity(0.66), 1.15))

        case "vanguarda", "kufic", "bauhaus":
            // Architectural geometric monolith bass headstock
            head.move(to: CGPoint(x: nutX, y: centerY - nutHH))
            head.addLine(to: CGPoint(x: 34, y: centerY - nutHH - 28))
            head.addLine(to: CGPoint(x: 18, y: centerY - nutHH - 14))
            head.addLine(to: CGPoint(x: 18, y: centerY + nutHH + 6))
            head.addLine(to: CGPoint(x: 64, y: centerY + nutHH + 18))
            head.addLine(to: CGPoint(x: nutX, y: centerY + nutHH))
            head.closeSubpath()
            var diag = Path()
            diag.move(to: CGPoint(x: nutX - 18, y: centerY - nutHH * 0.7))
            diag.addLine(to: CGPoint(x: 28, y: centerY + nutHH * 0.6))
            detailLines.append((diag, inlay.opacity(0.72), 1.35))

        case "khatam", "zellij":
            // Faceted crystalline boutique bass headstock
            head.move(to: CGPoint(x: nutX, y: centerY - nutHH))
            head.addLine(to: CGPoint(x: 82, y: centerY - nutHH - 28))
            head.addLine(to: CGPoint(x: 18, y: centerY - 6))
            head.addLine(to: CGPoint(x: 78, y: centerY + nutHH + 26))
            head.addLine(to: CGPoint(x: nutX, y: centerY + nutHH))
            head.closeSubpath()
            var spine = Path()
            spine.move(to: CGPoint(x: nutX - 12, y: centerY))
            spine.addLine(to: CGPoint(x: 26, y: centerY - 4))
            detailLines.append((spine, accent.opacity(0.68), 1.15))

        case "ukiyoe", "artnouveau":
            // Swept wave-crest / whiplash ergonomic bass headstock
            head.move(to: CGPoint(x: nutX, y: centerY - nutHH))
            head.addCurve(to: CGPoint(x: 24, y: centerY - nutHH - 30), control1: CGPoint(x: nutX - 58, y: centerY - nutHH - 20), control2: CGPoint(x: 74, y: centerY - nutHH - 46))
            head.addCurve(to: CGPoint(x: 34, y: centerY + nutHH + 14), control1: CGPoint(x: 10, y: centerY - 8), control2: CGPoint(x: 16, y: centerY + nutHH + 22))
            head.addCurve(to: CGPoint(x: nutX, y: centerY + nutHH), control1: CGPoint(x: 84, y: centerY + nutHH + 18), control2: CGPoint(x: nutX - 42, y: centerY + nutHH + 8))
            head.closeSubpath()
            var seam = Path()
            seam.move(to: CGPoint(x: nutX - 10, y: centerY - 12))
            seam.addCurve(to: CGPoint(x: 30, y: centerY + 12), control1: CGPoint(x: 112, y: centerY - 26), control2: CGPoint(x: 68, y: centerY + 28))
            detailLines.append((seam, opt.id == "ukiyoe" ? Color(hex: 0xF5C85B, alpha: 0.85) : accent.opacity(0.75), 1.5))

        case "safavid", "tezhip":
            // Pointed ogival / tulip crest symmetrical bass headstock
            head.move(to: CGPoint(x: nutX, y: centerY - nutHH))
            head.addCurve(to: CGPoint(x: 20, y: centerY), control1: CGPoint(x: nutX - 52, y: centerY - nutHH - 28), control2: CGPoint(x: 54, y: centerY - nutHH - 18))
            head.addCurve(to: CGPoint(x: nutX, y: centerY + nutHH), control1: CGPoint(x: 54, y: centerY + nutHH + 18), control2: CGPoint(x: nutX - 52, y: centerY + nutHH + 28))
            head.closeSubpath()
            var rib = Path()
            rib.move(to: CGPoint(x: nutX - 18, y: centerY)); rib.addLine(to: CGPoint(x: 34, y: centerY))
            detailLines.append((rib, accent.opacity(0.70), 1.2))

        default:
            // Sculpted boutique long-scale bass headstock (arabesque, iznik, mesopotamia, african, baroque)
            head.move(to: CGPoint(x: nutX, y: centerY - nutHH))
            head.addCurve(to: CGPoint(x: 28, y: centerY - nutHH - 26), control1: CGPoint(x: nutX - 56, y: centerY - nutHH - 14), control2: CGPoint(x: 78, y: centerY - nutHH - 42))
            head.addQuadCurve(to: CGPoint(x: 24, y: centerY + nutHH * 0.72), control: CGPoint(x: 10, y: centerY - 4))
            head.addCurve(to: CGPoint(x: nutX, y: centerY + nutHH), control1: CGPoint(x: 72, y: centerY + nutHH + 22), control2: CGPoint(x: nutX - 44, y: centerY + nutHH + 8))
            head.closeSubpath()
        }

        ctx.fill(
            head,
            with: .linearGradient(
                Gradient(colors: [luth.ebonyLight, luth.ebony, luth.ebonyDark]),
                startPoint: CGPoint(x: 22, y: centerY - nutHH),
                endPoint: CGPoint(x: nutX, y: centerY + nutHH)
            )
        )
        ctx.stroke(head, with: .color(accent.opacity(0.68)), lineWidth: 1.45)

        for (dp, dc, dw) in detailLines {
            ctx.stroke(dp, with: .color(dc), lineWidth: dw)
        }

        let pegs = computeBassTuners(formId: opt.id, instrument: instrument, nutX: nutX, centerY: centerY, stringNutYs: stringNutYs)
        for i in 0..<strings.count {
            let yNut = stringNutYs[i]
            let peg = pegs[i]
            let active = (i == activeIndex)

            var sLine = Path()
            sLine.move(to: CGPoint(x: nutX, y: yNut))
            sLine.addLine(to: peg)
            ctx.stroke(sLine, with: .color(luth.bassString.opacity(0.72)), lineWidth: CGFloat(strings[i].gauge) * 0.72)

            let keyR: CGFloat = 14.5
            let pegCircle = Path(ellipseIn: CGRect(x: peg.x - keyR, y: peg.y - keyR, width: keyR * 2, height: keyR * 2))
            ctx.fill(pegCircle, with: .radialGradient(Gradient(colors: [active ? p.brass : p.panel, p.ground]), center: peg, startRadius: 1, endRadius: keyR))
            ctx.stroke(pegCircle, with: .color(active ? p.statusOk : accent.opacity(0.86)), lineWidth: active ? 2.2 : 1.4)

            drawLabel(&ctx, strings[i].label, .system(size: 9.5, weight: .bold, design: .monospaced), active ? p.ground : p.brass, peg)
        }
    }

    private static func drawUprightThemedScroll(
        ctx: inout GraphicsContext,
        formId: String,
        isFull44: Bool,
        strings: [BassStringSpec],
        nutX: CGFloat,
        centerY: CGFloat,
        nutHH: CGFloat,
        stringNutYs: [CGFloat],
        palette p: SayrPalette,
        activeIndex: Int,
        drawLabel: (inout GraphicsContext, String, Font, Color, CGPoint) -> Void
    ) {
        let opt = SayrArtisticFormCatalog.option(for: formId)
        let luth = p.luthier
        let accent = luth.rosetteRing
        let scale: CGFloat = isFull44 ? 1.10 : 1.0

        // Pegbox trunk
        var box = Path()
        let scrollX: CGFloat = isFull44 ? 18.0 : 26.0
        box.move(to: CGPoint(x: nutX, y: centerY - nutHH * 0.86))
        box.addLine(to: CGPoint(x: scrollX + 46, y: centerY - 22 * scale))
        box.addQuadCurve(to: CGPoint(x: scrollX, y: centerY), control: CGPoint(x: scrollX + 12, y: centerY - 38 * scale))
        box.addQuadCurve(to: CGPoint(x: scrollX + 46, y: centerY + 22 * scale), control: CGPoint(x: scrollX + 12, y: centerY + 38 * scale))
        box.addLine(to: CGPoint(x: nutX, y: centerY + nutHH * 0.86))
        box.closeSubpath()

        let woodA = isFull44 ? Color(hex: 0x4A2916) : Color(hex: 0x3D2314)
        let woodB = isFull44 ? Color(hex: 0x261309) : Color(hex: 0x24140B)
        ctx.fill(
            box,
            with: .linearGradient(
                Gradient(colors: [woodA, woodB]),
                startPoint: CGPoint(x: scrollX, y: centerY - 32),
                endPoint: CGPoint(x: nutX, y: centerY + 32)
            )
        )
        ctx.stroke(box, with: .color(accent.opacity(0.75)), lineWidth: isFull44 ? 1.7 : 1.45)

        // Thematic Finial / Carved Scroll Ornament
        let sc = CGPoint(x: scrollX + 20, y: centerY)
        switch opt.id {
        case "artdeco", "kufic", "bauhaus", "vanguarda":
            // Architectural stepped geometric scroll finial
            let s: CGFloat = 24.0 * scale
            let rect = CGRect(x: sc.x - s * 0.5, y: sc.y - s * 0.5, width: s, height: s)
            ctx.stroke(Path(roundedRect: rect, cornerRadius: 3), with: .color(accent.opacity(0.72)), lineWidth: 1.3)
            ctx.stroke(Path(roundedRect: rect.insetBy(dx: 5, dy: 5), cornerRadius: 1.5), with: .color(luth.inlayStripe.opacity(0.65)), lineWidth: 1.0)
        case "arabesque", "safavid", "zellij", "khatam":
            // Orbital star volute
            for r in [16.5 * scale, 10.5 * scale] {
                ctx.stroke(Path(ellipseIn: CGRect(x: sc.x - r, y: sc.y - r, width: r * 2, height: r * 2)), with: .color(accent.opacity(0.68)), lineWidth: 1.15)
            }
            var star = Path()
            for k in 0..<8 {
                let a = Double(k) * .pi / 4.0
                let rad: CGFloat = (k % 2 == 0) ? 11.0 * scale : 4.5 * scale
                let pt = CGPoint(x: sc.x + CGFloat(cos(a)) * rad, y: sc.y + CGFloat(sin(a)) * rad)
                if k == 0 { star.move(to: pt) } else { star.addLine(to: pt) }
            }
            star.closeSubpath()
            ctx.stroke(star, with: .color(luth.inlayStripe.opacity(0.80)), lineWidth: 1.0)
        default:
            // Carved Baroque / Botanical spiral volute
            for r in [17.0 * scale, 11.0 * scale, 5.2 * scale] {
                ctx.stroke(Path(ellipseIn: CGRect(x: sc.x - r, y: sc.y - r, width: r * 2, height: r * 2)), with: .color(accent.opacity(0.62)), lineWidth: 1.15)
            }
        }

        // Orchestral 4/4 badge near pegbox
        if isFull44 {
            drawLabel(&ctx, "4/4", .system(size: 8.5, weight: .heavy, design: .monospaced), accent.opacity(0.85), CGPoint(x: nutX - 24, y: centerY))
        }

        let instrument: BassInstrumentKind = isFull44 ? .upright44 : .upright34
        let pegs = computeBassTuners(formId: opt.id, instrument: instrument, nutX: nutX, centerY: centerY, stringNutYs: stringNutYs)
        let topCount = (strings.count + 1) / 2
        for i in 0..<strings.count {
            let yNut = stringNutYs[i]
            let peg = pegs[i]
            let active = (i == activeIndex)

            var sLine = Path()
            sLine.move(to: CGPoint(x: nutX, y: yNut))
            sLine.addLine(to: CGPoint(x: peg.x, y: centerY + (i < topCount ? -10 : 10)))
            ctx.stroke(sLine, with: .color(luth.sadaf.opacity(0.62)), lineWidth: CGFloat(strings[i].gauge) * 0.62)

            let r: CGFloat = 14.0
            let c = Path(ellipseIn: CGRect(x: peg.x - r, y: peg.y - r, width: r * 2, height: r * 2))
            ctx.fill(c, with: .color(active ? p.brass : p.panel.opacity(0.95)))
            ctx.stroke(c, with: .color(active ? p.statusOk : accent.opacity(0.86)), lineWidth: active ? 2.0 : 1.4)
            drawLabel(&ctx, strings[i].label, .system(size: 9.5, weight: .bold, design: .monospaced), active ? p.ground : p.brass, peg)
        }
    }

    // MARK: - 3. 16 Themed Electric / Fretless Bass Bodies & Upright 3/4 / 4/4 Soundboards

    public static func drawBassBody(
        ctx: inout GraphicsContext,
        formId: String,
        instrument: BassInstrumentKind,
        stringCount: Int,
        neckEndX: CGFloat,
        bridgeX: CGFloat,
        farX: CGFloat,
        centerY: CGFloat,
        endHH: CGFloat,
        stringYAtEnd: (Int) -> CGFloat,
        palette p: SayrPalette,
        pulseEnergy: Double,
        now: TimeInterval
    ) {
        if instrument.isAcousticUpright {
            drawUprightThemedSoundboard(
                ctx: &ctx,
                formId: formId,
                isFull44: instrument.isFullConcert44,
                neckEndX: neckEndX,
                bridgeX: bridgeX,
                farX: farX,
                centerY: centerY,
                endHH: endHH,
                palette: p,
                pulseEnergy: pulseEnergy,
                now: now
            )
        } else {
            drawElectricThemedBassBody(
                ctx: &ctx,
                formId: formId,
                isFretless: instrument.isFretless,
                stringCount: stringCount,
                neckEndX: neckEndX,
                bridgeX: bridgeX,
                farX: farX,
                centerY: centerY,
                endHH: endHH,
                stringYAtEnd: stringYAtEnd,
                palette: p,
                pulseEnergy: pulseEnergy,
                now: now
            )
        }
    }

    // MARK: - 3A. Electric & Fretless Bass (16 Sculptural Theme Silhouettes)

    private static func drawElectricThemedBassBody(
        ctx: inout GraphicsContext,
        formId: String,
        isFretless: Bool,
        stringCount: Int,
        neckEndX: CGFloat,
        bridgeX: CGFloat,
        farX: CGFloat,
        centerY: CGFloat,
        endHH: CGFloat,
        stringYAtEnd: (Int) -> CGFloat,
        palette p: SayrPalette,
        pulseEnergy: Double,
        now: TimeInterval
    ) {
        let opt = SayrArtisticFormCatalog.option(for: formId)
        let luth = p.luthier
        let accent = luth.rosetteRing
        let inlay = luth.inlayStripe
        let bx0 = neckEndX - 18

        var body = Path()
        var bevelLines: [(Path, Color, CGFloat)] = []
        var decorativeCutouts: [Path] = []

        switch opt.id {
        case "artdeco":
            // Streamline Deco Long-Horn Bass with aerodynamic louver channels
            body = makeOffsetBassPath(bx0: bx0, farX: farX, centerY: centerY, endHH: endHH, upperHornX: bx0 - 66, upperHornY: 152, lowerHornX: bx0 - 20, lowerHornY: 132)
            for sgn: CGFloat in [-1, 1] {
                for k in 0..<3 {
                    let yOff = centerY + sgn * (104 + CGFloat(k) * 10)
                    var l = Path()
                    l.move(to: CGPoint(x: bx0 + 18 + CGFloat(k) * 10, y: yOff))
                    l.addLine(to: CGPoint(x: farX - 14 - CGFloat(k) * 8, y: yOff - sgn * 8))
                    bevelLines.append((l, k == 0 ? accent.opacity(0.80) : inlay.opacity(0.50), k == 0 ? 1.6 : 1.0))
                }
            }

        case "vanguarda", "kufic":
            // Architectural Monolith / Neoconcrete Angular Bass
            body.move(to: CGPoint(x: bx0, y: centerY - endHH * 0.90))
            body.addLine(to: CGPoint(x: bx0 - 62, y: centerY - 142))
            body.addLine(to: CGPoint(x: farX - 10, y: centerY - 150))
            body.addLine(to: CGPoint(x: farX + 6, y: centerY - 114))
            body.addLine(to: CGPoint(x: farX + 6, y: centerY + 114))
            body.addLine(to: CGPoint(x: farX - 16, y: centerY + 146))
            body.addLine(to: CGPoint(x: bx0 - 12, y: centerY + 132))
            body.addLine(to: CGPoint(x: bx0, y: centerY + endHH * 0.90))
            body.closeSubpath()
            var slit = Path()
            slit.move(to: CGPoint(x: bx0 - 24, y: centerY - 126))
            slit.addLine(to: CGPoint(x: farX - 14, y: centerY + 124))
            bevelLines.append((slit, inlay.opacity(0.68), 1.45))

        case "bauhaus":
            // Constructivist Geometric Long-Horn Bass
            body.move(to: CGPoint(x: bx0, y: centerY - endHH * 0.90))
            body.addLine(to: CGPoint(x: bx0 - 58, y: centerY - 144))
            body.addLine(to: CGPoint(x: farX - 24, y: centerY - 144))
            body.addArc(center: CGPoint(x: farX - 30, y: centerY), radius: 144, startAngle: .degrees(-86), endAngle: .degrees(86), clockwise: false)
            body.addLine(to: CGPoint(x: bx0 - 8, y: centerY + 140))
            body.addLine(to: CGPoint(x: bx0, y: centerY + endHH * 0.90))
            body.closeSubpath()
            let ring = Path(ellipseIn: CGRect(x: bridgeX - 58, y: centerY - 118, width: 42, height: 42))
            bevelLines.append((ring, accent.opacity(0.64), 1.25))

        case "egyptian", "khatam":
            // Winged Faceted Explorer / Prism Boutique Bass
            body.move(to: CGPoint(x: bx0, y: centerY - endHH * 0.88))
            body.addLine(to: CGPoint(x: bx0 - 70, y: centerY - 150))
            body.addLine(to: CGPoint(x: bx0 + 44, y: centerY - 168))
            body.addLine(to: CGPoint(x: farX + 8, y: centerY - 108))
            body.addLine(to: CGPoint(x: farX - 8, y: centerY))
            body.addLine(to: CGPoint(x: farX + 8, y: centerY + 114))
            body.addLine(to: CGPoint(x: bx0 + 28, y: centerY + 162))
            body.addLine(to: CGPoint(x: bx0 - 24, y: centerY + 126))
            body.addLine(to: CGPoint(x: bx0, y: centerY + endHH * 0.88))
            body.closeSubpath()
            var facet = Path()
            facet.move(to: CGPoint(x: bx0 - 44, y: centerY - 134))
            facet.addLine(to: CGPoint(x: farX - 18, y: centerY))
            facet.addLine(to: CGPoint(x: bx0 + 18, y: centerY + 144))
            bevelLines.append((facet, accent.opacity(0.62), 1.2))

        case "ukiyoe":
            // Sumi-e Wave Offset Bass with Kintsugi Gold Seam
            body = makeOffsetBassPath(bx0: bx0, farX: farX, centerY: centerY, endHH: endHH, upperHornX: bx0 - 72, upperHornY: 158, lowerHornX: bx0 - 10, lowerHornY: 142)
            var kintsugi = Path()
            kintsugi.move(to: CGPoint(x: bx0 - 22, y: centerY - 122))
            kintsugi.addCurve(to: CGPoint(x: bridgeX - 16, y: centerY + 12), control1: CGPoint(x: bx0 + 36, y: centerY - 64), control2: CGPoint(x: bridgeX - 54, y: centerY - 18))
            kintsugi.addQuadCurve(to: CGPoint(x: farX - 12, y: centerY + 128), control: CGPoint(x: bridgeX + 42, y: centerY + 72))
            bevelLines.append((kintsugi, Color(hex: 0xF5C85B, alpha: 0.90), 2.1))

        case "baroque", "iznik", "safavid", "tezhip":
            // Single-Cut Boutique Neck-Through Bass (luthier organic top + sound-slit)
            body.move(to: CGPoint(x: bx0 - 66, y: centerY - endHH * 0.94))
            body.addCurve(to: CGPoint(x: farX, y: centerY - 134), control1: CGPoint(x: bx0 - 20, y: centerY - 178), control2: CGPoint(x: farX - 52, y: centerY - 176))
            body.addCurve(to: CGPoint(x: farX, y: centerY + 136), control1: CGPoint(x: farX + 18, y: centerY - 46), control2: CGPoint(x: farX + 18, y: centerY + 46))
            body.addCurve(to: CGPoint(x: bx0 - 20, y: centerY + 134), control1: CGPoint(x: farX - 52, y: centerY + 180), control2: CGPoint(x: bx0 + 24, y: centerY + 168))
            body.addCurve(to: CGPoint(x: bx0, y: centerY + endHH * 0.86), control1: CGPoint(x: bx0 - 28, y: centerY + 102), control2: CGPoint(x: bx0 - 10, y: centerY + endHH + 10))
            body.closeSubpath()
            // Upper-bout chamber slit
            var slit = Path()
            slit.move(to: CGPoint(x: bx0 + 6, y: centerY - 104))
            slit.addQuadCurve(to: CGPoint(x: bridgeX + 26, y: centerY - 96), control: CGPoint(x: neckEndX + 48, y: centerY - 132))
            slit.addQuadCurve(to: CGPoint(x: bx0 + 6, y: centerY - 104), control: CGPoint(x: neckEndX + 44, y: centerY - 114))
            slit.closeSubpath()
            decorativeCutouts.append(slit)

        default:
            // Sculpted Offset Long-Horn Bass (arabesque, mesopotamia, african, artnouveau, zellij)
            let hornReach: CGFloat = (opt.id == "african" || opt.id == "artnouveau") ? 68 : 56
            body = makeOffsetBassPath(bx0: bx0, farX: farX, centerY: centerY, endHH: endHH, upperHornX: bx0 - hornReach, upperHornY: 150, lowerHornX: bx0 - 18, lowerHornY: 134)
            var contour = Path()
            contour.move(to: CGPoint(x: bx0 - hornReach + 16, y: centerY - 136))
            contour.addQuadCurve(to: CGPoint(x: farX - 18, y: centerY - 108), control: CGPoint(x: neckEndX + 64, y: centerY - 166))
            bevelLines.append((contour, accent.opacity(0.56), 1.15))
        }

        // Contact shadow
        ctx.drawLayer { sh in
            sh.translateBy(x: 2.5, y: 6.5)
            sh.fill(body, with: .color(Color.black.opacity(0.42)))
        }

        // Sculpted Body Fill
        ctx.fill(
            body,
            with: .radialGradient(
                Gradient(colors: [
                    p.brass.opacity(0.20 + pulseEnergy * 0.14),
                    luth.soundboard.opacity(0.86),
                    luth.ebonyDark.opacity(0.96)
                ]),
                center: CGPoint(x: bridgeX - 18, y: centerY),
                startRadius: 16,
                endRadius: 215
            )
        )
        ctx.stroke(body, with: .color(accent.opacity(0.68 + pulseEnergy * 0.24)), lineWidth: 1.65)

        for cut in decorativeCutouts {
            ctx.fill(cut, with: .color(Color(hex: 0x050302, alpha: 0.88)))
            ctx.stroke(cut, with: .color(accent.opacity(0.72)), lineWidth: 1.1)
        }
        for (bp, bc, bw) in bevelLines {
            ctx.stroke(bp, with: .color(bc), style: StrokeStyle(lineWidth: bw, lineCap: .round))
        }

        // Magnetic Bass Pickups (Soapbar / Jazz / Fretless Ebony Piezo)
        let pickupXs: [CGFloat] = isFretless ? [neckEndX + 44] : [neckEndX + 26, neckEndX + 66]
        for px in pickupXs {
            let pRect = CGRect(x: px - 11, y: centerY - endHH * 0.84, width: 22, height: endHH * 1.68)
            ctx.fill(Path(roundedRect: pRect, cornerRadius: 5), with: .color(Color.black.opacity(0.78)))
            ctx.stroke(Path(roundedRect: pRect, cornerRadius: 5), with: .color(accent.opacity(0.62)), lineWidth: 1.15)
            for k in 0..<stringCount {
                let py = stringYAtEnd(k)
                ctx.fill(Path(ellipseIn: CGRect(x: px - 3.2, y: py - 3.2, width: 6.4, height: 6.4)), with: .color(accent.opacity(0.88)))
            }
        }

        // High-Mass Brass Bass Bridge
        let brRect = CGRect(x: bridgeX - 9, y: centerY - endHH * 0.90, width: 22, height: endHH * 1.80)
        ctx.fill(
            Path(roundedRect: brRect, cornerRadius: 4),
            with: .linearGradient(
                Gradient(colors: [p.brass.opacity(0.76), luth.ebonyLight, p.brass.opacity(0.46)]),
                startPoint: CGPoint(x: brRect.minX, y: brRect.midY),
                endPoint: CGPoint(x: brRect.maxX, y: brRect.midY)
            )
        )
        ctx.stroke(Path(roundedRect: brRect, cornerRadius: 4), with: .color(accent.opacity(0.88)), lineWidth: 1.05)

        // Active Preamp Brass Knobs on lower bout
        for (kx, ky) in [(neckEndX + 54, centerY + 108), (neckEndX + 82, centerY + 114), (neckEndX + 110, centerY + 106)] as [(CGFloat, CGFloat)] {
            let r: CGFloat = 8.2
            ctx.fill(Path(ellipseIn: CGRect(x: kx - r, y: ky - r, width: r * 2, height: r * 2)), with: .color(luth.ebonyDark))
            ctx.stroke(Path(ellipseIn: CGRect(x: kx - r, y: ky - r, width: r * 2, height: r * 2)), with: .color(accent.opacity(0.76)), lineWidth: 1.15)
        }

        // Sub-bass resonance aura ripple
        if pulseEnergy > 0.04 {
            let r1 = 36 + CGFloat(1.0 - min(1.0, pulseEnergy)) * 42 + CGFloat(sin(now * 3.0)) * 3
            ctx.stroke(
                Path(ellipseIn: CGRect(x: bridgeX - 24 - r1, y: centerY - r1, width: r1 * 2, height: r1 * 2)),
                with: .color((isFretless ? p.micro : p.brass).opacity(pulseEnergy * 0.36)),
                lineWidth: 1.4
            )
        }
    }

    private static func makeOffsetBassPath(
        bx0: CGFloat,
        farX: CGFloat,
        centerY: CGFloat,
        endHH: CGFloat,
        upperHornX: CGFloat,
        upperHornY: CGFloat,
        lowerHornX: CGFloat,
        lowerHornY: CGFloat
    ) -> Path {
        var body = Path()
        body.move(to: CGPoint(x: bx0, y: centerY - endHH * 0.85))
        body.addCurve(to: CGPoint(x: upperHornX, y: centerY - upperHornY), control1: CGPoint(x: bx0 - 8, y: centerY - 112), control2: CGPoint(x: upperHornX + 24, y: centerY - upperHornY))
        body.addCurve(to: CGPoint(x: farX, y: centerY - 122), control1: CGPoint(x: bx0 + 38, y: centerY - 186), control2: CGPoint(x: farX - 42, y: centerY - 168))
        body.addCurve(to: CGPoint(x: farX, y: centerY + 124), control1: CGPoint(x: farX + 18, y: centerY - 40), control2: CGPoint(x: farX + 18, y: centerY + 42))
        body.addCurve(to: CGPoint(x: lowerHornX, y: centerY + lowerHornY), control1: CGPoint(x: farX - 52, y: centerY + 178), control2: CGPoint(x: bx0 + 26, y: centerY + 168))
        body.addCurve(to: CGPoint(x: bx0, y: centerY + endHH * 0.85), control1: CGPoint(x: lowerHornX - 8, y: centerY + 104), control2: CGPoint(x: bx0 - 8, y: centerY + endHH + 10))
        body.closeSubpath()
        return body
    }

    // MARK: - 3B. Contrabaixo Acústico 3/4 & 4/4 (16 Themed Orchestral & Sculptural Soundboards)

    private static func drawUprightThemedSoundboard(
        ctx: inout GraphicsContext,
        formId: String,
        isFull44: Bool,
        neckEndX: CGFloat,
        bridgeX: CGFloat,
        farX: CGFloat,
        centerY: CGFloat,
        endHH: CGFloat,
        palette p: SayrPalette,
        pulseEnergy: Double,
        now: TimeInterval
    ) {
        let opt = SayrArtisticFormCatalog.option(for: formId)
        let luth = p.luthier
        let accent = luth.rosetteRing
        let inlay = luth.inlayStripe

        // 4/4 Orchestral has a visibly fuller, deeper, broader acoustic chamber than 3/4!
        let chamberScale: CGFloat = isFull44 ? 1.12 : 1.0
        let bx0 = neckEndX - (isFull44 ? 128 : 98)
        let maxHalfH: CGFloat = min(204, 158 * chamberScale)
        let farEdge = farX + (isFull44 ? 8 : 0)

        var body = Path()
        var purfling = Path()
        var thematicLines: [(Path, Color, CGFloat)] = []

        switch opt.id {
        case "artdeco", "mesopotamia":
            // Stepped Streamline / Ziggurat Shouldered Upright Bass
            body.move(to: CGPoint(x: bx0, y: centerY - endHH * 0.70))
            body.addLine(to: CGPoint(x: bx0 + 44, y: centerY - maxHalfH * 0.82))
            body.addLine(to: CGPoint(x: neckEndX + 12, y: centerY - maxHalfH))
            body.addLine(to: CGPoint(x: farEdge, y: centerY - maxHalfH * 0.96))
            body.addLine(to: CGPoint(x: farEdge, y: centerY + maxHalfH * 0.96))
            body.addLine(to: CGPoint(x: neckEndX + 12, y: centerY + maxHalfH))
            body.addLine(to: CGPoint(x: bx0 + 44, y: centerY + maxHalfH * 0.82))
            body.addLine(to: CGPoint(x: bx0, y: centerY + endHH * 0.70))
            body.closeSubpath()
            for sgn: CGFloat in [-1, 1] {
                var rib = Path()
                rib.move(to: CGPoint(x: bx0 + 48, y: centerY + sgn * maxHalfH * 0.74))
                rib.addLine(to: CGPoint(x: farEdge - 10, y: centerY + sgn * maxHalfH * 0.84))
                thematicLines.append((rib, accent.opacity(0.65), 1.3))
            }

        case "baroque", "safavid", "tezhip":
            // Classic Violin-Cornered / Carved Arch Concert Double Bass
            body.move(to: CGPoint(x: bx0, y: centerY - endHH * 0.74))
            body.addCurve(to: CGPoint(x: neckEndX - 6, y: centerY - maxHalfH * 0.94), control1: CGPoint(x: bx0 + 26, y: centerY - maxHalfH * 0.84), control2: CGPoint(x: neckEndX - 38, y: centerY - maxHalfH))
            // Violin C-bout corner accent
            body.addQuadCurve(to: CGPoint(x: neckEndX + 24, y: centerY - maxHalfH * 0.84), control: CGPoint(x: neckEndX + 12, y: centerY - maxHalfH * 0.96))
            body.addCurve(to: CGPoint(x: farEdge, y: centerY - maxHalfH), control1: CGPoint(x: neckEndX + 54, y: centerY - maxHalfH * 1.06), control2: CGPoint(x: farEdge - 36, y: centerY - maxHalfH * 1.04))
            body.addLine(to: CGPoint(x: farEdge, y: centerY + maxHalfH))
            body.addCurve(to: CGPoint(x: neckEndX + 24, y: centerY + maxHalfH * 0.84), control1: CGPoint(x: farEdge - 36, y: centerY + maxHalfH * 1.04), control2: CGPoint(x: neckEndX + 54, y: centerY + maxHalfH * 1.06))
            body.addQuadCurve(to: CGPoint(x: neckEndX - 6, y: centerY + maxHalfH * 0.94), control: CGPoint(x: neckEndX + 12, y: centerY + maxHalfH * 0.96))
            body.addCurve(to: CGPoint(x: bx0, y: centerY + endHH * 0.74), control1: CGPoint(x: neckEndX - 38, y: centerY + maxHalfH), control2: CGPoint(x: bx0 + 26, y: centerY + maxHalfH * 0.84))
            body.closeSubpath()

        case "vanguarda", "kufic", "bauhaus", "khatam":
            // Architectural Faceted / Chamfered Concert Double Bass
            body.move(to: CGPoint(x: bx0, y: centerY - endHH * 0.74))
            body.addLine(to: CGPoint(x: bx0 + 58, y: centerY - maxHalfH * 0.92))
            body.addLine(to: CGPoint(x: farEdge, y: centerY - maxHalfH))
            body.addLine(to: CGPoint(x: farEdge, y: centerY + maxHalfH))
            body.addLine(to: CGPoint(x: bx0 + 58, y: centerY + maxHalfH * 0.92))
            body.addLine(to: CGPoint(x: bx0, y: centerY + endHH * 0.74))
            body.closeSubpath()
            var diag = Path()
            diag.move(to: CGPoint(x: bx0 + 58, y: centerY - maxHalfH * 0.86))
            diag.addLine(to: CGPoint(x: farEdge - 14, y: centerY + maxHalfH * 0.86))
            thematicLines.append((diag, inlay.opacity(0.55), 1.3))

        default:
            // Classical Gamba-Shouldered Acoustic Upright Soundboard (arabesque, iznik, african, egyptian, artnouveau, ukiyoe, zellij)
            body.move(to: CGPoint(x: bx0, y: centerY - endHH * 0.72))
            body.addCurve(to: CGPoint(x: farEdge, y: centerY - maxHalfH), control1: CGPoint(x: bx0 + 54, y: centerY - maxHalfH * 0.98), control2: CGPoint(x: farEdge - 64, y: centerY - maxHalfH * 1.12))
            body.addLine(to: CGPoint(x: farEdge, y: centerY + maxHalfH))
            body.addCurve(to: CGPoint(x: bx0, y: centerY + endHH * 0.72), control1: CGPoint(x: farEdge - 64, y: centerY + maxHalfH * 1.12), control2: CGPoint(x: bx0 + 54, y: centerY + maxHalfH * 0.98))
            body.closeSubpath()
            if opt.id == "ukiyoe" {
                var kintsugi = Path()
                kintsugi.move(to: CGPoint(x: bx0 + 24, y: centerY - maxHalfH * 0.62))
                kintsugi.addCurve(to: CGPoint(x: farEdge - 14, y: centerY + maxHalfH * 0.72), control1: CGPoint(x: neckEndX + 26, y: centerY - 22), control2: CGPoint(x: bridgeX + 18, y: centerY + 34))
                thematicLines.append((kintsugi, Color(hex: 0xF5C85B, alpha: 0.88), 2.0))
            }
        }

        // Contact shadow
        ctx.drawLayer { sh in
            sh.translateBy(x: 3.0, y: 7.0)
            sh.fill(body, with: .color(Color.black.opacity(0.46)))
        }

        // Warm Carved Spruce / Theme-Tinted Soundboard Fill
        let coreTone = isFull44 ? Color(hex: 0x673D20, alpha: 0.82 + pulseEnergy * 0.16) : Color(hex: 0x5A361C, alpha: 0.78 + pulseEnergy * 0.16)
        ctx.fill(
            body,
            with: .radialGradient(
                Gradient(colors: [coreTone, luth.soundboardEdge.opacity(0.92), Color(hex: 0x1A0F08, alpha: 0.97)]),
                center: CGPoint(x: bridgeX - 12, y: centerY),
                startRadius: 18,
                endRadius: 248 * chamberScale
            )
        )
        ctx.stroke(body, with: .color(accent.opacity(0.72)), lineWidth: isFull44 ? 2.1 : 1.75)

        // Double inlaid purfling for Orchestral 4/4
        if isFull44 {
            purfling = body.applying(CGAffineTransform(translationX: 5, y: 0))
            ctx.drawLayer { pLayer in
                pLayer.clip(to: body)
                pLayer.stroke(purfling, with: .color(inlay.opacity(0.45)), lineWidth: 1.0)
            }
        }

        for (tp, tc, tw) in thematicLines {
            ctx.stroke(tp, with: .color(tc), style: StrokeStyle(lineWidth: tw, lineCap: .round))
        }

        // Thematic Sound Apertures (F-Holes tailored to the 16 themes)
        drawUprightThemedFHoles(
            ctx: &ctx,
            formId: opt.id,
            neckEndX: neckEndX,
            bridgeX: bridgeX,
            centerY: centerY,
            chamberScale: chamberScale,
            accent: accent
        )

        // Carved Maple Upright Bridge (broader for 4/4)
        let bridgeW: CGFloat = isFull44 ? 14.0 : 12.0
        let brRect = CGRect(x: bridgeX - bridgeW - 2, y: centerY - endHH * 0.94, width: bridgeW, height: endHH * 1.88)
        ctx.fill(Path(roundedRect: brRect, cornerRadius: 3), with: .color(Color(hex: 0xDEC08E, alpha: 0.90)))
        ctx.stroke(Path(roundedRect: brRect, cornerRadius: 3), with: .color(accent.opacity(0.88)), lineWidth: 1.05)

        // Carved Ebony Tailpiece extending to tail-edge (prominent on 4/4 & 3/4)
        var tail = Path()
        tail.move(to: CGPoint(x: bridgeX + 20, y: centerY - endHH * 0.66))
        tail.addLine(to: CGPoint(x: farEdge - 2, y: centerY - endHH * 0.44))
        tail.addLine(to: CGPoint(x: farEdge - 2, y: centerY + endHH * 0.44))
        tail.addLine(to: CGPoint(x: bridgeX + 20, y: centerY + endHH * 0.66))
        tail.closeSubpath()
        ctx.fill(tail, with: .color(luth.ebonyDark.opacity(0.92)))
        ctx.stroke(tail, with: .color(accent.opacity(0.62)), lineWidth: 1.1)

        // Resonant chamber acoustic wave
        if pulseEnergy > 0.04 {
            let r1 = (44 + CGFloat(sin(now * 2.5)) * 4) * chamberScale
            ctx.stroke(
                Path(ellipseIn: CGRect(x: bridgeX - 8 - r1, y: centerY - r1, width: r1 * 2, height: r1 * 2)),
                with: .color(accent.opacity(pulseEnergy * 0.36)),
                lineWidth: 1.35
            )
        }
    }

    private static func drawUprightThemedFHoles(
        ctx: inout GraphicsContext,
        formId: String,
        neckEndX: CGFloat,
        bridgeX: CGFloat,
        centerY: CGFloat,
        chamberScale: CGFloat,
        accent: Color
    ) {
        let fyOff: CGFloat = 96.0 * chamberScale
        for sign in [-1.0, 1.0] as [CGFloat] {
            let fy = centerY + sign * fyOff
            var fHole = Path()
            switch formId {
            case "kufic", "bauhaus", "vanguarda", "artdeco":
                // Geometric stepped acoustic slot
                fHole.move(to: CGPoint(x: neckEndX + 12, y: fy - sign * 8))
                fHole.addLine(to: CGPoint(x: bridgeX + 36, y: fy + sign * 8))
            case "arabesque", "safavid", "egyptian":
                // Crescent arc sound aperture
                fHole.move(to: CGPoint(x: neckEndX + 12, y: fy))
                fHole.addQuadCurve(to: CGPoint(x: bridgeX + 34, y: fy + sign * 6), control: CGPoint(x: neckEndX + 68, y: fy + sign * 24))
            default:
                // Classic carved S-curve violin/double-bass F-hole
                fHole.move(to: CGPoint(x: neckEndX + 14, y: fy - sign * 8))
                fHole.addCurve(
                    to: CGPoint(x: bridgeX + 36, y: fy + sign * 12),
                    control1: CGPoint(x: neckEndX + 48, y: fy - sign * 26),
                    control2: CGPoint(x: bridgeX + 4, y: fy + sign * 28)
                )
            }
            ctx.stroke(fHole, with: .color(Color.black.opacity(0.86)), style: StrokeStyle(lineWidth: 6.8 * chamberScale, lineCap: .round))
            ctx.stroke(fHole, with: .color(accent.opacity(0.68)), style: StrokeStyle(lineWidth: 1.25, lineCap: .round))
        }
    }
}
