import Foundation
import SwiftUI

// MARK: - 16 Post-Skeuomorphic Dream-Matter Guitar Forms for Sayr FretLab
// Shares the exact "portals, smoke and mirrors" dream-matter material vocabulary of
// SayrArtisticFormRenderer (Oud Visualizer) — volumetric ambient aura, levitating translucent
// etherealWings, dream-silk lacquer currents, counter-phase glass planes, dark-crystal voidCutouts,
// 3-layer luminous energyRibbons, twinkling constellationNodes, and volumetric resonance portals —
// while establishing a distinct, unmistakable guitar architectural identity:
// cantilevered asymmetric cutaway wings, waisted negative-space channels, twin magnetic-flux
// resonance filaments, and open sculptural 6/7/8-string guitar headstock topologies.

public enum SayrGuitarFormRenderer {

    // MARK: - 1. Guitar Open-Headstock Tuner Topologies (6 / 7 / 8 Strings)

    public static func evalGuitarTunerUV(
        formId: String,
        slotIndex: Int,
        total: Int,
        openRel: CGFloat,
        availAxis: CGFloat
    ) -> (u: CGFloat, v: CGFloat, straight: Bool) {
        let count = max(1, total)
        let half = max(0.5, CGFloat(count - 1) / 2.0)
        let norm = (CGFloat(slotIndex) - half) / half // -1.0 .. +1.0
        let distEdge = min(slotIndex, count - 1 - slotIndex)
        let edgeRatio = half > 0 ? CGFloat(distEdge) / half : 0.0
        let opt = SayrArtisticFormCatalog.option(for: formId)

        switch opt.id {
        case "vanguarda", "bauhaus", "ukiyoe":
            // Swept cantilevered 6/7/8-in-line diagonal harp cascade
            let frac = CGFloat(slotIndex) / CGFloat(max(1, count - 1))
            let tDiag = opt.id == "bauhaus" ? (1.0 - frac) : frac
            return (availAxis * (0.28 + 0.66 * (1.0 - tDiag)), openRel * 1.08, true)

        case "kufic":
            // Reverse-stepped monolithic orthogonal cascade
            let halfCount = CGFloat(count) * 0.5
            let step: CGFloat = CGFloat(slotIndex) < halfCount
                ? (0.34 + (CGFloat(slotIndex) / max(1.0, half)) * 0.52)
                : (0.88 - ((CGFloat(slotIndex) - half) / max(1.0, half)) * 0.52)
            return (availAxis * max(0.30, min(0.94, step)), openRel * 1.12, true)

        case "artdeco", "egyptian":
            // Asymmetric 4+2 / 5+2 swept streamline blade
            let topCount = max(3, count - 2)
            if slotIndex < topCount {
                let frac = CGFloat(slotIndex) / CGFloat(max(1, topCount - 1))
                return (availAxis * (0.30 + 0.64 * frac), openRel * 1.22, false)
            } else {
                let bIdx = slotIndex - topCount
                return (availAxis * (0.42 + 0.36 * CGFloat(bIdx)), openRel * 1.26, false)
            }

        case "arabesque":
            // Orbital crescent sweep
            return (availAxis * (0.58 + 0.24 * sin(norm * 1.48) + 0.12 * abs(norm)), openRel * 1.20, false)

        case "artnouveau", "baroque":
            // Whiplash S-spiral open scroll
            return (availAxis * (0.60 - 0.26 * sin(norm * .pi * 0.85) - 0.06 * norm), openRel * 1.18, false)

        case "safavid":
            // Ogival pointed crown 3+3 / 4+3 / 4+4
            return (availAxis * (0.42 + 0.48 * (1.0 - pow(abs(norm), 1.45))), openRel * 1.20, false)

        case "khatam":
            // Faceted crystalline staggered chevron
            let zig: CGFloat = (slotIndex % 2 == 0) ? 0.10 : -0.06
            return (availAxis * min(0.94, max(0.32, (0.86 - edgeRatio * 0.42) + zig)), openRel * 1.22, false)

        case "zellij":
            // Open geometric star-arch
            return (availAxis * (0.38 + 0.52 * pow(abs(norm), 1.15)), openRel * 1.24, false)

        case "tezhip":
            // Botanical tulip petal crown
            let petal: CGFloat = edgeRatio < 0.35 ? 0.88 : (edgeRatio < 0.70 ? 0.54 : 0.78)
            return (availAxis * petal, openRel * 1.20, false)

        default:
            // Open chevron / lyre-wing (iznik, mesopotamia, african)
            return (availAxis * (0.88 - edgeRatio * 0.48), openRel * 1.24, false)
        }
    }

    public static func computeGuitarTuners(
        formId: String,
        head: SculpturalHeadFrame,
        stringNutYs: [CGFloat],
        nodeRadius: CGFloat = 14.5
    ) -> [SculpturalCourseNode] {
        var result: [SculpturalCourseNode] = []
        let total = stringNutYs.count
        for i in 0..<total {
            let openRel = stringNutYs[i] - head.centerPerp
            let uv = evalGuitarTunerUV(formId: formId, slotIndex: i, total: total, openRel: openRel, availAxis: head.availAxis)
            let nodePt = head.pt(uv.u, uv.v)
            let anchorU = max(8.0, uv.u - nodeRadius * 0.76)
            let anchorV = openRel + (uv.v - openRel) * (uv.straight ? 0.88 : 0.86)
            let anchorPt = head.pt(anchorU, anchorV)
            result.append(SculpturalCourseNode(slotIndex: i, nodeCenter: nodePt, anchorPoint: anchorPt, u: uv.u, v: uv.v, straight: uv.straight))
        }
        return result
    }

    // MARK: - 2. 16 Open-Air Sculptural Guitar Headstocks (Post-Skeuomorphic Negative Space)

    public static func drawGuitarHeadstock(
        ctx: inout GraphicsContext,
        formId: String,
        palette p: SayrPalette,
        head: SculpturalHeadFrame,
        stringNutYs: [CGFloat],
        stringLabels: [String],
        activeIndex: Int,
        nodeRadius: CGFloat = 14.5,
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
        var fillOpacity: Double = 0.68
        var extraFills: [(Path, Color, Double)] = []
        var accentLayers: [(Path, Color, Double, Bool)] = []
        var extraCircles: [(CGPoint, CGFloat, Color?, Color?, Double)] = []

        switch opt.id {
        case "vanguarda":
            // Cantilevered Neoconcrete twin suspended guitar blades
            mainD.move(to: pt(-2, -H * 0.90))
            mainD.addLine(to: pt(A * 1.02, -H * 1.16))
            mainD.addQuadCurve(to: pt(A * 0.34, H * 1.10), control: pt(A * 0.70, -H * 0.08))
            mainD.addLine(to: pt(-2, H * 0.88))
            mainD.addQuadCurve(to: pt(-2, -H * 0.90), control: pt(A * 0.24, 0))
            mainD.closeSubpath()
            fillOpacity = 0.56
            var planeB = Path()
            planeB.move(to: pt(A * 0.16, -H * 1.06)); planeB.addLine(to: pt(A * 0.96, -H * 0.82))
            planeB.addLine(to: pt(A * 0.56, H * 0.96)); planeB.addLine(to: pt(A * 0.10, H * 0.42)); planeB.closeSubpath()
            extraFills.append((planeB, eye.opacity(0.24), 0.54))
            accentLayers.append((planeB, accent.opacity(0.58), 0.95, false))
            var beam = Path()
            beam.move(to: pt(A * 1.00, -H * 1.18)); beam.addLine(to: pt(A * 0.30, H * 1.16))
            accentLayers.append((beam, collar.opacity(0.92), 2.0, false))

        case "artdeco":
            // Asymmetric Streamline 4+2 cantilevered blade with speed-chevrons
            mainD.move(to: pt(A * 0.10, -H * 0.90))
            mainD.addLine(to: pt(A * 1.04, -H * 1.24))
            mainD.addLine(to: pt(A * 0.82, -H * 0.24))
            mainD.addLine(to: pt(A * 0.36, 0))
            mainD.addLine(to: pt(A * 0.88, H * 1.14))
            mainD.addLine(to: pt(A * 0.58, H * 1.14))
            mainD.addLine(to: pt(A * 0.14, H * 0.18))
            mainD.addLine(to: pt(A * 0.14, -H * 0.18))
            mainD.addLine(to: pt(A * 0.68, -H * 1.06))
            mainD.closeSubpath()
            fillOpacity = 0.72
            for off: CGFloat in [0.14, 0.26] {
                var chev = Path()
                chev.move(to: pt(A * (0.96 - off), -H * 1.12))
                chev.addLine(to: pt(A * (0.34 - off * 0.45), 0))
                chev.addLine(to: pt(A * (0.82 - off), H * 1.06))
                accentLayers.append((chev, accent.opacity(0.64), 1.05, false))
            }

        case "egyptian":
            // Winged Solar-Blade asymmetrical guitar crest
            mainD.move(to: pt(A * 1.04, -H * 1.24))
            mainD.addCurve(to: pt(A * 0.88, H * 1.16), control1: pt(A * 0.56, -H * 0.72), control2: pt(A * 0.52, H * 0.68))
            mainD.addCurve(to: pt(A * 0.22, 0), control1: pt(A * 0.68, H * 1.18), control2: pt(A * 0.22, H * 0.64))
            mainD.addCurve(to: pt(A * 1.04, -H * 1.24), control1: pt(A * 0.22, -H * 0.64), control2: pt(A * 0.78, -H * 1.26))
            mainD.closeSubpath()
            fillOpacity = 0.66
            var arc = Path()
            arc.move(to: pt(A * 0.88, -H * 1.10)); arc.addQuadCurve(to: pt(A * 0.76, H * 1.04), control: pt(A * 0.34, 0))
            accentLayers.append((arc, accent.opacity(0.62), 1.05, false))
            extraCircles.append((pt(A * 0.82, -H * 0.08), 9.5, accent.opacity(0.26), eye, 1.1))

        case "khatam":
            // Faceted open diamond-lattice guitar headstock
            mainD.move(to: pt(A * 0.14, -H * 0.92))
            mainD.addLine(to: pt(A * 0.64, -H * 1.22))
            mainD.addLine(to: pt(A * 1.04, -H * 0.48))
            mainD.addLine(to: pt(A * 0.80, 0))
            mainD.addLine(to: pt(A * 1.00, H * 0.54))
            mainD.addLine(to: pt(A * 0.60, H * 1.20))
            mainD.addLine(to: pt(A * 0.14, H * 0.92))
            mainD.addLine(to: pt(A * 0.44, H * 0.44))
            mainD.addLine(to: pt(A * 0.30, 0))
            mainD.addLine(to: pt(A * 0.44, -H * 0.44))
            mainD.closeSubpath()
            fillOpacity = 0.68
            var dPath = Path()
            dPath.move(to: pt(A * 0.52, -H * 0.86)); dPath.addLine(to: pt(A * 0.80, 0)); dPath.addLine(to: pt(A * 0.52, H * 0.86)); dPath.addLine(to: pt(A * 0.38, 0)); dPath.closeSubpath()
            accentLayers.append((dPath, eye.opacity(0.76), 1.2, false))

        case "ukiyoe":
            // Swept Sumi-e ink-wave cantilevered blade + gold Kintsugi vein
            mainD.move(to: pt(A * 1.04, -H * 1.18))
            mainD.addCurve(to: pt(A * 0.32, H * 1.12), control1: pt(A * 0.88, -H * 0.34), control2: pt(A * 0.64, H * 0.40))
            mainD.addCurve(to: pt(A * 0.74, -H * 0.44), control1: pt(A * 0.16, H * 1.00), control2: pt(A * 0.44, H * 0.28))
            mainD.addCurve(to: pt(A * 1.04, -H * 1.18), control1: pt(A * 0.86, -H * 0.76), control2: pt(A * 0.84, -H * 1.06))
            mainD.closeSubpath()
            fillOpacity = 0.68
            var goldLine = Path()
            goldLine.move(to: pt(A * 1.00, -H * 1.18))
            goldLine.addCurve(to: pt(A * 0.28, H * 1.14), control1: pt(A * 0.76, -H * 0.28), control2: pt(A * 0.60, H * 0.34))
            accentLayers.append((goldLine, Color(hex: 0xF5C85B, alpha: 0.88), 1.8, false))

        case "bauhaus":
            // Constructivist diagonal cantilever + floating primary circle
            mainD.move(to: pt(A * 0.28, -H * 1.14))
            mainD.addLine(to: pt(A * 1.00, H * 1.12))
            mainD.addLine(to: pt(A * 0.70, H * 1.12))
            mainD.addLine(to: pt(A * 0.06, -H * 1.14))
            mainD.closeSubpath()
            fillOpacity = 0.62
            extraCircles.append((pt(A * 0.56, -H * 0.22), H * 0.52, nil, accent.opacity(0.68), 1.25))
            var bLine = Path()
            bLine.move(to: pt(A * 0.26, -H * 1.16)); bLine.addLine(to: pt(A * 1.00, H * 1.14))
            accentLayers.append((bLine, eye.opacity(0.75), 1.5, false))

        case "kufic":
            // Brutalist open orthogonal gantry portal
            mainD.move(to: pt(A * 0.12, -H * 1.10))
            mainD.addLine(to: pt(A * 0.96, -H * 1.10)); mainD.addLine(to: pt(A * 0.96, -H * 0.76))
            mainD.addLine(to: pt(A * 0.40, -H * 0.76)); mainD.addLine(to: pt(A * 0.40, H * 0.76))
            mainD.addLine(to: pt(A * 0.96, H * 0.76)); mainD.addLine(to: pt(A * 0.96, H * 1.10))
            mainD.addLine(to: pt(A * 0.12, H * 1.10))
            mainD.closeSubpath()
            fillOpacity = 0.68
            var kLine = Path()
            kLine.move(to: pt(A * 0.60, -H * 0.54)); kLine.addLine(to: pt(A * 0.86, -H * 0.54))
            kLine.addLine(to: pt(A * 0.86, H * 0.54)); kLine.addLine(to: pt(A * 0.60, H * 0.54))
            accentLayers.append((kLine, eye.opacity(0.74), 1.35, false))

        case "safavid", "tezhip":
            // Open ogival / botanical pointed crown
            mainD.move(to: pt(A * 0.14, -H * 0.92))
            mainD.addCurve(to: pt(A * 1.06, 0), control1: pt(A * 0.56, -H * 1.24), control2: pt(A * 0.88, -H * 0.58))
            mainD.addCurve(to: pt(A * 0.14, H * 0.92), control1: pt(A * 0.88, H * 0.58), control2: pt(A * 0.56, H * 1.24))
            mainD.addCurve(to: pt(A * 0.58, 0), control1: pt(A * 0.44, H * 0.66), control2: pt(A * 0.54, H * 0.24))
            mainD.addCurve(to: pt(A * 0.14, -H * 0.92), control1: pt(A * 0.54, -H * 0.24), control2: pt(A * 0.44, -H * 0.66))
            mainD.closeSubpath()
            fillOpacity = 0.70
            var crest = Path()
            crest.move(to: pt(A * 0.26, -H * 0.74)); crest.addQuadCurve(to: pt(A * 0.94, 0), control: pt(A * 0.80, -H * 0.44))
            crest.addQuadCurve(to: pt(A * 0.26, H * 0.74), control: pt(A * 0.80, H * 0.44))
            accentLayers.append((crest, accent.opacity(0.76), 1.25, false))

        case "artnouveau", "baroque":
            // Swept open whiplash S-scroll ribbon
            mainD.move(to: pt(A * 0.92, -H * 1.18))
            mainD.addCurve(to: pt(A * 0.44, H * 1.14), control1: pt(A * 0.32, -H * 0.74), control2: pt(A * 0.96, H * 0.08))
            mainD.addCurve(to: pt(A * 0.16, -H * 0.72), control1: pt(A * 0.22, H * 1.08), control2: pt(A * 0.70, H * 0.10))
            mainD.addCurve(to: pt(A * 0.92, -H * 1.18), control1: pt(A * 0.40, -H * 1.14), control2: pt(A * 0.74, -H * 1.22))
            mainD.closeSubpath()
            fillOpacity = 0.68
            var sCurve = Path()
            sCurve.move(to: pt(A * 0.86, -H * 1.14))
            sCurve.addCurve(to: pt(A * 0.38, H * 1.14), control1: pt(A * 0.26, -H * 0.68), control2: pt(A * 0.92, H * 0.10))
            accentLayers.append((sCurve, collar.opacity(0.90), 1.55, false))

        case "arabesque":
            // Orbital crescent ribbon + concentric meridian rings
            mainD.move(to: pt(A * 0.86, -H * 1.18))
            mainD.addCurve(to: pt(A * 0.96, H * 1.16), control1: pt(A * 0.40, -H * 0.62), control2: pt(A * 0.94, H * 0.34))
            mainD.addCurve(to: pt(A * 0.20, -H * 0.50), control1: pt(A * 0.72, H * 1.20), control2: pt(A * 0.64, H * 0.32))
            mainD.addCurve(to: pt(A * 0.86, -H * 1.18), control1: pt(A * 0.34, -H * 0.92), control2: pt(A * 0.62, -H * 1.18))
            mainD.closeSubpath()
            fillOpacity = 0.66
            extraCircles.append((pt(A * 0.60, 0), H * 0.84, nil, accent.opacity(0.54), 1.05))
            extraCircles.append((pt(A * 0.60, 0), H * 0.46, nil, eye.opacity(0.44), 0.85))

        default:
            // Open sculptural lyre / chevron wings (iznik, mesopotamia, african, zellij)
            mainD.move(to: pt(A * 0.96, -H * 1.22))
            mainD.addCurve(to: pt(A * 0.32, 0), control1: pt(A * 0.56, -H * 0.84), control2: pt(A * 0.30, -H * 0.36))
            mainD.addCurve(to: pt(A * 0.96, H * 1.22), control1: pt(A * 0.30, H * 0.36), control2: pt(A * 0.56, H * 0.84))
            mainD.addCurve(to: pt(A * 0.16, 0), control1: pt(A * 0.68, H * 1.16), control2: pt(A * 0.16, H * 0.64))
            mainD.addCurve(to: pt(A * 0.96, -H * 1.22), control1: pt(A * 0.16, -H * 0.64), control2: pt(A * 0.68, -H * 1.16))
            mainD.closeSubpath()
            fillOpacity = 0.68
            var vein = Path()
            vein.move(to: pt(A * 0.88, -H * 1.10)); vein.addQuadCurve(to: pt(A * 0.88, H * 1.10), control: pt(A * 0.28, 0))
            accentLayers.append((vein, eye.opacity(0.62), 1.1, opt.id == "african"))
        }

        // Translucent dream-matter ebony lacquer fill (matches Oud Visualizer refinement)
        ctx.fill(
            mainD,
            with: .linearGradient(
                Gradient(colors: [
                    luth.ebonyLight.opacity(0.88 * fillOpacity + 0.10),
                    luth.ebony.opacity(0.76 * fillOpacity + 0.10),
                    luth.ebonyDark.opacity(0.64 * fillOpacity + 0.08)
                ]),
                startPoint: head.pt(0, -H),
                endPoint: head.pt(A, H)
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

        // Converging guitar strings + capstan anchors + 16 sculpted tuning jewels
        let nodes = computeGuitarTuners(formId: opt.id, head: head, stringNutYs: stringNutYs, nodeRadius: nodeRadius)
        let courses = stringNutYs.count

        for (idx, tuner) in nodes.enumerated() {
            let isBass = idx >= max(1, courses - 3)
            let sColor = isBass ? luth.bassString : luth.trebleString
            let isHot = idx == activeIndex
            let openState = idx < openStringStates.count ? openStringStates[idx] : nil
            let startP = stringNutYs[idx]
            let endP = tuner.anchorPoint.y

            var strPath = Path()
            strPath.move(to: CGPoint(x: head.nutAxis, y: startP))
            strPath.addLine(to: CGPoint(x: head.openAxis, y: startP))
            if tuner.straight {
                let midAx = (head.openAxis + tuner.anchorPoint.x) * 0.5
                strPath.addCurve(to: tuner.anchorPoint, control1: CGPoint(x: midAx, y: startP), control2: CGPoint(x: midAx, y: endP))
            } else {
                let c1Ax = head.openAxis + head.awayDir * (tuner.u * 0.48)
                let c2Ax = head.openAxis + head.awayDir * (tuner.u * 0.72)
                strPath.addCurve(to: tuner.anchorPoint, control1: CGPoint(x: c1Ax, y: startP), control2: CGPoint(x: c2Ax, y: endP))
            }
            if let st = openState, st.scaleActive {
                if st.isHarmonicallyActive && st.inFocus {
                    let gemCol = st.accentColor(luth: luth, palette: p)
                    ctx.stroke(strPath, with: .color(gemCol.opacity(0.28 * st.clarityOpacity)), lineWidth: isBass ? 4.4 : 3.4)
                    ctx.stroke(strPath, with: .color(isHot ? accent : gemCol.opacity(0.92 * st.clarityOpacity)), lineWidth: isBass ? 1.65 : 1.2)
                } else if st.inScale && !st.inFocus {
                    ctx.stroke(strPath, with: .color(isHot ? accent : sColor.opacity(0.55)), lineWidth: isBass ? 1.35 : 0.95)
                } else {
                    ctx.stroke(strPath, with: .color(isHot ? accent : sColor.opacity(0.30)), lineWidth: isBass ? 1.25 : 0.85)
                }
            } else {
                ctx.stroke(strPath, with: .color(isHot ? accent : sColor.opacity(0.86)), lineWidth: isBass ? 1.45 : 1.0)
            }

            let spindleAlpha: Double = (openState?.scaleActive == true && openState?.isHarmonicallyActive == false) ? 0.36 : 0.80
            var conn = Path()
            conn.move(to: tuner.anchorPoint); conn.addLine(to: tuner.nodeCenter)
            ctx.stroke(conn, with: .color(collar.opacity(spindleAlpha)), style: StrokeStyle(lineWidth: 2.4, lineCap: .round))
            let capR: CGFloat = 2.8
            let capRect = CGRect(x: tuner.anchorPoint.x - capR, y: tuner.anchorPoint.y - capR, width: capR * 2, height: capR * 2)
            ctx.fill(Path(ellipseIn: capRect), with: .color(luth.ebonyDark))
            let capStroke: Color = {
                if let st = openState, st.isHarmonicallyActive && st.inFocus {
                    return st.accentColor(luth: luth, palette: p)
                }
                return isBass ? Color(hex: 0xD89C46) : Color(hex: 0xDCE6F2)
            }()
            ctx.stroke(Path(ellipseIn: capRect), with: .color(capStroke.opacity(spindleAlpha + 0.18)), lineWidth: 1.2)

            let ordLabel = "\(idx + 1)ª"
            let noteLabel = idx < stringLabels.count ? stringLabels[idx] : ""
            SayrArtisticFormRenderer.drawArtisticTuningNode(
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

    // MARK: - 3. 16 Differentiated Dream-Matter Sculptural Guitar Bodies
    // Distinct from Oud's pear/bowl wings: cantilevered asymmetric cutaway horns, waisted
    // negative-space channels, floating magnetic-flux resonance blades, and sculptural focal portals.

    public static func drawGuitarSoundboard(
        ctx: inout GraphicsContext,
        formId: String,
        palette p: SayrPalette,
        body: SculpturalBodyFrame,
        focalRadius: CGFloat,
        pulseEnergy: Double,
        time: Double = 0.0
    ) {
        let opt = SayrArtisticFormCatalog.option(for: formId)
        let luth = p.luthier
        let farU = body.farU
        let hE = body.neckHalfEnd
        let W = body.maxHalfPerp
        let fU = body.rosetteU
        let accent = luth.rosetteRing
        let inlay = luth.inlayStripe
        let pt: (CGFloat, CGFloat) -> CGPoint = { body.pt($0, $1) }
        let breath = 0.5 + 0.5 * sin(time * 0.65)
        let slowDrift = sin(time * 0.42)

        let sbGrad = Gradient(colors: [luth.soundboard, luth.soundboard, luth.soundboardEdge])
        let glassBGrad = Gradient(colors: [inlay.opacity(0.36), accent.opacity(0.24), luth.ebony.opacity(0.46)])
        let nebulaWingGrad = Gradient(colors: [
            p.accentBlue.opacity(0.24 + pulseEnergy * 0.14),
            accent.opacity(0.22 + pulseEnergy * 0.12),
            inlay.opacity(0.14),
            Color.clear
        ])

        var primaryD = Path()
        var primaryOpacity: Double = 0.88
        var planes: [(Path, Bool, Color?)] = []
        var etherealWings: [(Path, Color)] = []
        var voidCutouts: [(Path, Color)] = []
        var energyRibbons: [(Path, Color, Double)] = []
        var lines: [(Path, Color, Double, Bool)] = []
        var extraCircles: [(CGPoint, CGFloat, Color, Double, Bool)] = []
        var constellationNodes: [(CGPoint, CGFloat, Color)] = []

        switch opt.id {
        case "arabesque":
            // Deconstructed Double-Cutaway Orbital Wings: cantilevered asymmetric horns + waisted astrolabe channel
            primaryD.move(to: pt(-24, -W * 0.84))
            primaryD.addCurve(to: pt(farU * 1.06, -W * 0.48), control1: pt(22, -W * 1.24), control2: pt(farU * 0.72, -W * 1.16))
            primaryD.addCurve(to: pt(26, -W * 0.54), control1: pt(farU * 0.82, -W * 0.54), control2: pt(farU * 0.46, -W * 0.68))
            primaryD.addCurve(to: pt(-24, -W * 0.84), control1: pt(4, -W * 0.52), control2: pt(-10, -W * 0.68))
            primaryD.closeSubpath()
            var lowerHorn = Path()
            lowerHorn.move(to: pt(-12, W * 0.78))
            lowerHorn.addCurve(to: pt(farU * 1.06, W * 0.52), control1: pt(34, W * 1.18), control2: pt(farU * 0.78, W * 1.14))
            lowerHorn.addCurve(to: pt(28, W * 0.48), control1: pt(farU * 0.80, W * 0.58), control2: pt(farU * 0.50, W * 0.66))
            lowerHorn.addCurve(to: pt(-12, W * 0.78), control1: pt(10, W * 0.48), control2: pt(-2, W * 0.64))
            lowerHorn.closeSubpath()
            planes.append((lowerHorn, false, accent))
            var upperHaloWing = Path()
            upperHaloWing.move(to: pt(-14, -W * 1.06))
            upperHaloWing.addCurve(to: pt(farU * 1.10, -W * 0.76), control1: pt(48, -W * 1.34), control2: pt(farU * 0.88, -W * 1.18))
            upperHaloWing.addCurve(to: pt(-14, -W * 1.06), control1: pt(farU * 0.84, -W * 0.96), control2: pt(38, -W * 1.12))
            upperHaloWing.closeSubpath()
            etherealWings.append((upperHaloWing, inlay))
            var fluxArc = Path()
            fluxArc.move(to: pt(12, -W * 0.74)); fluxArc.addCurve(to: pt(farU * 0.98, W * 0.76), control1: pt(fU + 26, -W * 0.28), control2: pt(fU - 24, W * 0.34))
            energyRibbons.append((fluxArc, accent, 1.3))
            extraCircles.append((pt(fU, 0), W * 0.72, accent.opacity(0.50), 1.05, true))
            constellationNodes.append((pt(-24, -W * 0.84), 3.4, accent))
            constellationNodes.append((pt(farU * 1.06, W * 0.52), 3.2, inlay))

        case "iznik":
            // Cantilevered Archtop Saz-Wing Cutaway: sweeping upper botanical shoulder + open lower Florentine blade
            primaryD.move(to: pt(-8, -W * 0.74))
            primaryD.addCurve(to: pt(farU * 1.08, -W * 0.52), control1: pt(28, -W * 1.24), control2: pt(farU * 0.76, -W * 1.16))
            primaryD.addCurve(to: pt(14, -W * 0.42), control1: pt(farU * 0.78, -W * 0.58), control2: pt(48, -W * 0.52))
            primaryD.closeSubpath()
            var florCut = Path()
            florCut.move(to: pt(-18, W * 0.82))
            florCut.addCurve(to: pt(farU * 1.06, W * 0.48), control1: pt(24, W * 1.22), control2: pt(farU * 0.80, W * 1.12))
            florCut.addCurve(to: pt(22, W * 0.52), control1: pt(farU * 0.74, W * 0.62), control2: pt(48, W * 0.64))
            florCut.closeSubpath()
            planes.append((florCut, true, accent))
            for sgn: CGFloat in [-1, 1] {
                var saz = Path()
                saz.move(to: pt(16, sgn * W * 0.96))
                saz.addCurve(to: pt(farU * 1.12, sgn * W * 0.82), control1: pt(farU * 0.52, sgn * W * 1.32), control2: pt(farU * 0.92, sgn * W * 1.16))
                saz.addCurve(to: pt(16, sgn * W * 0.96), control1: pt(farU * 0.82, sgn * W * 0.86), control2: pt(48, sgn * W * 0.94))
                saz.closeSubpath()
                etherealWings.append((saz, p.accentBlue))
                // Ethereal botanical F-slit void cutout
                var fVoid = Path()
                fVoid.move(to: pt(farU * 0.22, sgn * W * 0.54))
                fVoid.addCurve(to: pt(farU * 0.84, sgn * W * 0.64), control1: pt(farU * 0.46, sgn * W * 0.42), control2: pt(farU * 0.66, sgn * W * 0.76))
                fVoid.addCurve(to: pt(farU * 0.22, sgn * W * 0.54), control1: pt(farU * 0.64, sgn * W * 0.62), control2: pt(farU * 0.44, sgn * W * 0.52))
                fVoid.closeSubpath()
                voidCutouts.append((fVoid, p.accentBlue))
            }
            var vein = Path()
            vein.move(to: pt(-6, -W * 0.74)); vein.addCurve(to: pt(farU * 1.06, -W * 0.52), control1: pt(farU * 0.44, -W * 1.08), control2: pt(farU * 0.82, -W * 0.92))
            energyRibbons.append((vein, p.accentBlue, 1.25))

        case "mesopotamia":
            // Stepped Ziggurat Double-Cutaway Terraces with floating acoustic air-gaps
            primaryD.move(to: pt(-20, -W * 0.80)); primaryD.addLine(to: pt(20, -W * 1.10)); primaryD.addLine(to: pt(farU * 1.04, -W * 0.76))
            primaryD.addLine(to: pt(farU * 1.00, -W * 0.44)); primaryD.addLine(to: pt(28, -W * 0.68)); primaryD.addLine(to: pt(-6, -W * 0.56)); primaryD.closeSubpath()
            var botTer = Path()
            botTer.move(to: pt(-10, W * 0.76)); botTer.addLine(to: pt(24, W * 1.08)); botTer.addLine(to: pt(farU * 1.04, W * 0.76))
            botTer.addLine(to: pt(farU * 1.00, W * 0.44)); botTer.addLine(to: pt(28, W * 0.66)); botTer.addLine(to: pt(4, W * 0.54)); botTer.closeSubpath()
            planes.append((botTer, true, accent))
            for sgn: CGFloat in [-1, 1] {
                var tier = Path()
                tier.move(to: pt(22, sgn * W * 1.22)); tier.addLine(to: pt(farU * 1.08, sgn * W * 0.96)); tier.addLine(to: pt(farU * 1.02, sgn * W * 0.82)); tier.addLine(to: pt(26, sgn * W * 1.08)); tier.closeSubpath()
                etherealWings.append((tier, accent))
                constellationNodes.append((pt(20, sgn * W * 1.10), 3.0, inlay))
            }
            var zBar = Path()
            zBar.move(to: pt(farU * 0.96, -W * 0.72)); zBar.addLine(to: pt(farU * 0.96, W * 0.72))
            energyRibbons.append((zBar, inlay, 1.15))

        case "artdeco":
            // Streamline Offset Guitar Turbine: cantilevered swept upper-blade + lower aerodynamic louver fins
            primaryD.move(to: pt(-28, -W * 0.86))
            primaryD.addCurve(to: pt(farU * 1.06, -W * 0.86), control1: pt(34, -W * 1.22), control2: pt(farU * 0.78, -W * 1.14))
            primaryD.addLine(to: pt(farU * 1.00, -W * 0.48))
            primaryD.addCurve(to: pt(-28, -W * 0.86), control1: pt(farU * 0.70, -W * 0.62), control2: pt(24, -W * 0.68))
            primaryD.closeSubpath()
            var pBot = Path()
            pBot.move(to: pt(12, W * 0.84))
            pBot.addCurve(to: pt(farU * 1.06, W * 0.88), control1: pt(56, W * 1.18), control2: pt(farU * 0.82, W * 1.12))
            pBot.addLine(to: pt(farU * 1.00, W * 0.50))
            pBot.addCurve(to: pt(12, W * 0.84), control1: pt(farU * 0.74, W * 0.64), control2: pt(48, W * 0.68))
            pBot.closeSubpath()
            planes.append((pBot, true, accent))
            for sgn: CGFloat in [-1, 1] {
                var midBlade = Path()
                midBlade.move(to: pt(26, sgn * W * 0.42)); midBlade.addLine(to: pt(farU * 1.04, sgn * W * 0.36))
                midBlade.addLine(to: pt(farU * 0.96, sgn * W * 0.18)); midBlade.addLine(to: pt(38, sgn * W * 0.24)); midBlade.closeSubpath()
                planes.append((midBlade, false, inlay))
                var outerFin = Path()
                outerFin.move(to: pt(18, sgn * W * 1.16)); outerFin.addLine(to: pt(farU * 1.10, sgn * W * 1.10))
                outerFin.addLine(to: pt(farU * 1.04, sgn * W * 0.98)); outerFin.addLine(to: pt(34, sgn * W * 1.02)); outerFin.closeSubpath()
                etherealWings.append((outerFin, accent))
                var speed = Path()
                speed.move(to: pt(16, sgn * W * 0.48)); speed.addLine(to: pt(farU * 1.12, sgn * W * 0.48))
                energyRibbons.append((speed, accent, 1.15))
            }

        case "african":
            // Sculptural Double-Horn Offset Crescents: deep sweeping cantilevered horns + scarification dashes
            primaryD.move(to: pt(-30, -W * 0.80))
            primaryD.addCurve(to: pt(farU * 1.06, -W * 0.68), control1: pt(24, -W * 1.26), control2: pt(farU * 0.78, -W * 1.16))
            primaryD.addCurve(to: pt(18, -W * 0.40), control1: pt(farU * 0.74, -W * 0.68), control2: pt(44, -W * 0.64))
            primaryD.closeSubpath()
            var pBot = Path()
            pBot.move(to: pt(-20, W * 0.78))
            pBot.addCurve(to: pt(farU * 1.06, W * 0.68), control1: pt(28, W * 1.24), control2: pt(farU * 0.78, W * 1.16))
            pBot.addCurve(to: pt(20, W * 0.40), control1: pt(farU * 0.74, W * 0.68), control2: pt(44, W * 0.64))
            pBot.closeSubpath()
            planes.append((pBot, true, accent))
            for sgn: CGFloat in [-1, 1] {
                var hornWing = Path()
                hornWing.move(to: pt(8, sgn * W * 1.08))
                hornWing.addCurve(to: pt(farU * 1.10, sgn * W * 0.96), control1: pt(farU * 0.52, sgn * W * 1.32), control2: pt(farU * 0.88, sgn * W * 1.20))
                hornWing.addCurve(to: pt(8, sgn * W * 1.08), control1: pt(farU * 0.78, sgn * W * 0.96), control2: pt(46, sgn * W * 1.00))
                hornWing.closeSubpath()
                etherealWings.append((hornWing, inlay))
                var scar = Path()
                scar.move(to: pt(10, sgn * W * 0.58)); scar.addQuadCurve(to: pt(farU * 0.94, sgn * W * 0.54), control: pt(farU * 0.52, sgn * W * 0.82))
                lines.append((scar, inlay.opacity(0.62), 1.2, true))
            }
            var bridge = Path()
            bridge.move(to: pt(farU * 0.96, -W * 0.68)); bridge.addQuadCurve(to: pt(farU * 0.96, W * 0.68), control: pt(farU * 1.16, 0))
            energyRibbons.append((bridge, accent, 1.4))

        case "egyptian":
            // Deconstructed Winged Solar Wedge (abstracted Explorer silhouette in levitating falcon-wing planes)
            primaryD.move(to: pt(-26, -W * 0.82)); primaryD.addLine(to: pt(farU * 0.46, -W * 1.18)); primaryD.addLine(to: pt(farU * 1.08, -W * 0.74))
            primaryD.addLine(to: pt(farU * 0.96, -W * 0.36)); primaryD.addLine(to: pt(24, -W * 0.54)); primaryD.closeSubpath()
            var lowWing = Path()
            lowWing.move(to: pt(8, W * 0.72)); lowWing.addLine(to: pt(farU * 0.32, W * 1.12)); lowWing.addLine(to: pt(farU * 1.08, W * 0.84))
            lowWing.addLine(to: pt(farU * 0.94, W * 0.40)); lowWing.addLine(to: pt(26, W * 0.48)); lowWing.closeSubpath()
            planes.append((lowWing, true, accent))
            for sgn: CGFloat in [-1, 1] {
                var feather = Path()
                feather.move(to: pt(18, sgn * W * 1.14)); feather.addLine(to: pt(farU * 1.12, sgn * W * 1.04))
                feather.addLine(to: pt(farU * 1.04, sgn * W * 0.88)); feather.addLine(to: pt(34, sgn * W * 0.98)); feather.closeSubpath()
                etherealWings.append((feather, accent))
                var ray = Path()
                ray.move(to: pt(12, sgn * hE * 0.78)); ray.addLine(to: pt(farU * 1.06, sgn * W * 0.64))
                energyRibbons.append((ray, accent, 1.15))
            }
            extraCircles.append((pt(fU, 0), W * 0.78, accent.opacity(0.42), 1.0, true))

        case "artnouveau":
            // Asymmetric Whiplash Offset Hollowbody Plumes + opal apertures
            primaryD.move(to: pt(-24, -W * 0.84))
            primaryD.addCurve(to: pt(farU * 1.08, -W * 0.56), control1: pt(20, -W * 1.28), control2: pt(farU * 0.76, -W * 1.20))
            primaryD.addCurve(to: pt(24, -W * 0.24), control1: pt(farU * 0.82, -W * 0.24), control2: pt(farU * 0.48, -W * 0.16))
            primaryD.addCurve(to: pt(-24, -W * 0.84), control1: pt(0, -W * 0.42), control2: pt(-10, -W * 0.62))
            primaryD.closeSubpath()
            var p2 = Path()
            p2.move(to: pt(14, W * 0.66))
            p2.addCurve(to: pt(farU * 1.06, W * 0.80), control1: pt(58, W * 1.20), control2: pt(farU * 0.84, W * 1.14))
            p2.addCurve(to: pt(14, W * 0.66), control1: pt(farU * 0.78, W * 0.78), control2: pt(50, W * 0.72))
            p2.closeSubpath()
            planes.append((p2, false, accent))
            var opalWing = Path()
            opalWing.move(to: pt(22, -W * 1.22))
            opalWing.addCurve(to: pt(farU * 1.12, -W * 0.18), control1: pt(farU * 0.66, -W * 1.34), control2: pt(farU * 1.10, -W * 0.70))
            opalWing.addCurve(to: pt(22, -W * 1.22), control1: pt(farU * 0.82, -W * 0.66), control2: pt(54, -W * 1.02))
            opalWing.closeSubpath()
            etherealWings.append((opalWing, inlay))
            var whip = Path()
            whip.move(to: pt(-10, -W * 0.76)); whip.addCurve(to: pt(farU * 1.04, W * 0.76), control1: pt(farU * 0.62, -W * 0.94), control2: pt(farU * 0.30, W * 0.94))
            energyRibbons.append((whip, accent, 1.45))
            constellationNodes.append((pt(-24, -W * 0.84), 3.2, inlay))
            constellationNodes.append((pt(farU * 1.06, W * 0.80), 3.0, accent))

        case "vanguarda":
            // Neoconcrete Multi-Plane Ergonomic Guitar Origami: asymmetric floating planes + tension laser
            primaryD.move(to: pt(-24, -W * 0.86)); primaryD.addLine(to: pt(farU * 0.62, -W * 1.18))
            primaryD.addLine(to: pt(farU * 1.06, -W * 0.54)); primaryD.addLine(to: pt(farU * 0.84, -W * 0.18))
            primaryD.addLine(to: pt(12, -W * 0.44)); primaryD.closeSubpath()
            var p2 = Path()
            p2.move(to: pt(20, W * 0.34)); p2.addLine(to: pt(farU * 1.06, W * 0.10)); p2.addLine(to: pt(farU * 0.88, W * 1.12)); p2.addLine(to: pt(36, W * 0.96)); p2.closeSubpath()
            planes.append((p2, false, accent))
            var w1 = Path()
            w1.move(to: pt(30, -W * 1.24)); w1.addLine(to: pt(farU * 1.10, -W * 0.88)); w1.addLine(to: pt(farU * 0.78, -W * 0.36)); w1.addLine(to: pt(18, -W * 0.72)); w1.closeSubpath()
            etherealWings.append((w1, inlay))
            var vSlice = Path()
            vSlice.move(to: pt(38, -W * 0.24)); vSlice.addLine(to: pt(farU * 0.84, -W * 0.08)); vSlice.addLine(to: pt(farU * 0.74, W * 0.14)); vSlice.addLine(to: pt(28, W * 0.06)); vSlice.closeSubpath()
            voidCutouts.append((vSlice, accent))
            var rib = Path()
            rib.move(to: pt(-14, -W * 0.88)); rib.addCurve(to: pt(farU * 0.92, W * 1.08), control1: pt(farU * 0.40, -W * 0.22), control2: pt(farU * 0.60, W * 0.32))
            energyRibbons.append((rib, inlay, 1.45))
            constellationNodes.append((pt(farU * 0.62, -W * 1.18), 3.6, accent))
            constellationNodes.append((pt(farU * 0.88, W * 1.12), 3.6, inlay))

        case "ukiyoe":
            // Sumi-e Offset Wave Islands split by a golden Kintsugi lightning river
            primaryD.move(to: pt(-26, -W * 0.88))
            primaryD.addCurve(to: pt(farU * 1.08, -W * 0.64), control1: pt(26, -W * 1.28), control2: pt(farU * 0.78, -W * 1.12))
            primaryD.addCurve(to: pt(-26, -W * 0.88), control1: pt(farU * 0.74, -W * 0.46), control2: pt(24, -W * 0.56))
            primaryD.closeSubpath()
            var p2 = Path()
            p2.move(to: pt(14, W * 0.92))
            p2.addCurve(to: pt(farU * 1.06, W * 0.50), control1: pt(52, W * 0.46), control2: pt(farU * 0.78, W * 0.28))
            p2.addLine(to: pt(farU * 1.06, W * 1.12))
            p2.addCurve(to: pt(14, W * 0.92), control1: pt(farU * 0.74, W * 1.16), control2: pt(48, W * 1.14))
            p2.closeSubpath()
            planes.append((p2, true, accent))
            var mistFin = Path()
            mistFin.move(to: pt(28, -W * 0.16))
            mistFin.addCurve(to: pt(farU * 1.10, W * 0.26), control1: pt(farU * 0.52, -W * 0.34), control2: pt(farU * 0.88, 0))
            mistFin.addCurve(to: pt(28, -W * 0.16), control1: pt(farU * 0.78, W * 0.22), control2: pt(farU * 0.48, -W * 0.02))
            mistFin.closeSubpath()
            etherealWings.append((mistFin, Color(hex: 0xEAB949)))
            var kintsugi = Path()
            kintsugi.move(to: pt(-18, -W * 0.82))
            kintsugi.addCurve(to: pt(fU, W * 0.16), control1: pt(34, -W * 0.52), control2: pt(fU - 24, -12))
            kintsugi.addQuadCurve(to: pt(farU * 1.06, W * 0.94), control: pt(farU * 0.84, W * 0.56))
            energyRibbons.append((kintsugi, Color(hex: 0xF5C85B), 2.2))

        case "bauhaus":
            // Constructivist Offset Guitar Mobile: primary cantilevered horn-triangle + lower quarter-arc
            primaryD.move(to: pt(-20, -W * 0.96)); primaryD.addLine(to: pt(farU * 1.04, -W * 1.06))
            primaryD.addLine(to: pt(farU * 1.04, -W * 0.12)); primaryD.addQuadCurve(to: pt(-20, -W * 0.96), control: pt(farU * 0.40, -W * 0.26))
            primaryD.closeSubpath()
            primaryOpacity = 0.84
            var p2 = Path()
            p2.move(to: pt(18, W * 0.42)); p2.addCurve(to: pt(farU * 1.04, W * 1.06), control1: pt(farU * 0.48, W * 0.20), control2: pt(farU * 0.82, W * 0.46))
            p2.addLine(to: pt(32, W * 1.14)); p2.addCurve(to: pt(18, W * 0.42), control1: pt(10, W * 0.96), control2: pt(6, W * 0.62)); p2.closeSubpath()
            planes.append((p2, false, accent))
            var triWing = Path()
            triWing.move(to: pt(-4, -W * 1.24)); triWing.addLine(to: pt(farU * 0.88, -W * 1.24)); triWing.addLine(to: pt(farU * 0.48, -W * 0.52)); triWing.closeSubpath()
            etherealWings.append((triWing, inlay))
            var rod = Path()
            rod.move(to: pt(-12, -W * 1.08)); rod.addLine(to: pt(farU * 1.06, W * 1.10))
            energyRibbons.append((rod, accent, 1.8))
            extraCircles.append((pt(farU * 0.36, -W * 0.62), 24, accent.opacity(0.78), 1.45, false))
            constellationNodes.append((pt(farU * 0.36, -W * 0.62), 3.8, accent))

        case "safavid":
            // Ogival Double-Cutaway Split-Dome Archtop Wings
            primaryD.move(to: pt(-18, -W * 0.82))
            primaryD.addCurve(to: pt(farU * 1.08, -W * 0.38), control1: pt(20, -W * 1.26), control2: pt(farU * 0.72, -W * 1.20))
            primaryD.addCurve(to: pt(14, -W * 0.46), control1: pt(farU * 0.68, -W * 0.68), control2: pt(34, -W * 0.68))
            primaryD.closeSubpath()
            var lowDome = Path()
            lowDome.move(to: pt(-18, W * 0.82))
            lowDome.addCurve(to: pt(farU * 1.08, W * 0.38), control1: pt(20, W * 1.26), control2: pt(farU * 0.72, W * 1.20))
            lowDome.addCurve(to: pt(14, W * 0.46), control1: pt(farU * 0.68, W * 0.68), control2: pt(34, W * 0.68))
            lowDome.closeSubpath()
            planes.append((lowDome, true, accent))
            for sgn: CGFloat in [-1, 1] {
                var fin = Path()
                fin.move(to: pt(24, sgn * W * 1.02))
                fin.addCurve(to: pt(farU * 1.10, sgn * W * 0.56), control1: pt(farU * 0.56, sgn * W * 1.32), control2: pt(farU * 0.90, sgn * W * 1.04))
                fin.addCurve(to: pt(24, sgn * W * 1.02), control1: pt(farU * 0.78, sgn * W * 0.84), control2: pt(52, sgn * W * 1.02))
                fin.closeSubpath()
                etherealWings.append((fin, accent))
                var rib = Path()
                rib.move(to: pt(8, sgn * W * 0.76)); rib.addQuadCurve(to: pt(farU * 1.04, 0), control: pt(farU * 0.62, sgn * W * 0.94))
                energyRibbons.append((rib, inlay, 1.15))
            }
            constellationNodes.append((pt(farU * 1.06, 0), 3.8, accent))

        case "khatam":
            // Fractured Stealth Diamond-Bevel Cutaway Shards
            primaryD.move(to: pt(-26, -W * 0.82)); primaryD.addLine(to: pt(28, -W * 1.14)); primaryD.addLine(to: pt(farU * 0.84, -W * 0.94))
            primaryD.addLine(to: pt(farU * 0.92, -W * 0.42)); primaryD.addLine(to: pt(24, -W * 0.46)); primaryD.closeSubpath()
            var botShard = Path()
            botShard.move(to: pt(-18, W * 0.80)); botShard.addLine(to: pt(28, W * 1.14)); botShard.addLine(to: pt(farU * 0.84, W * 0.94))
            botShard.addLine(to: pt(farU * 0.92, W * 0.42)); botShard.addLine(to: pt(24, W * 0.46)); botShard.closeSubpath()
            planes.append((botShard, true, accent))
            var tailPrism = Path()
            tailPrism.move(to: pt(farU * 0.78, -W * 0.46)); tailPrism.addLine(to: pt(farU * 1.12, 0)); tailPrism.addLine(to: pt(farU * 0.78, W * 0.46)); tailPrism.addLine(to: pt(farU * 0.64, 0)); tailPrism.closeSubpath()
            planes.append((tailPrism, false, inlay))
            for sgn: CGFloat in [-1, 1] {
                var shard = Path()
                shard.move(to: pt(34, sgn * W * 1.08)); shard.addLine(to: pt(farU * 0.68, sgn * W * 1.26)); shard.addLine(to: pt(farU * 1.08, sgn * W * 0.74)); shard.addLine(to: pt(farU * 0.60, sgn * W * 0.72)); shard.closeSubpath()
                etherealWings.append((shard, inlay))
                var rib = Path()
                rib.move(to: pt(28, sgn * W * 1.14)); rib.addLine(to: pt(farU * 1.12, 0))
                energyRibbons.append((rib, accent, 1.1))
            }

        case "baroque":
            // Deconstructed Archtop Jazz Volute: full carved upper bout + cantilevered lower Venetian cutaway + ethereal F-voids
            primaryD.move(to: pt(-6, -W * 0.74))
            primaryD.addCurve(to: pt(farU * 1.06, -W * 0.64), control1: pt(22, -W * 1.22), control2: pt(farU * 0.74, -W * 1.24))
            primaryD.addCurve(to: pt(28, -W * 0.36), control1: pt(farU * 0.78, -W * 0.44), control2: pt(54, -W * 0.56))
            primaryD.closeSubpath()
            var lowVol = Path()
            lowVol.move(to: pt(-18, W * 0.78))
            lowVol.addCurve(to: pt(farU * 1.06, W * 0.64), control1: pt(24, W * 1.22), control2: pt(farU * 0.74, W * 1.24))
            lowVol.addCurve(to: pt(28, W * 0.36), control1: pt(farU * 0.78, W * 0.44), control2: pt(54, W * 0.56))
            lowVol.closeSubpath()
            planes.append((lowVol, true, accent))
            for sgn: CGFloat in [-1, 1] {
                var ribWing = Path()
                ribWing.move(to: pt(12, sgn * W * 0.96))
                ribWing.addCurve(to: pt(farU * 1.10, sgn * W * 0.84), control1: pt(farU * 0.48, sgn * W * 1.32), control2: pt(farU * 0.86, sgn * W * 1.18))
                ribWing.addCurve(to: pt(12, sgn * W * 0.96), control1: pt(farU * 0.76, sgn * W * 0.96), control2: pt(44, sgn * W * 1.06))
                ribWing.closeSubpath()
                etherealWings.append((ribWing, accent))
                var fVoid = Path()
                fVoid.move(to: pt(farU * 0.20, sgn * W * 0.52))
                fVoid.addCurve(to: pt(farU * 0.82, sgn * W * 0.64), control1: pt(farU * 0.44, sgn * W * 0.38), control2: pt(farU * 0.60, sgn * W * 0.78))
                fVoid.addCurve(to: pt(farU * 0.20, sgn * W * 0.52), control1: pt(farU * 0.60, sgn * W * 0.64), control2: pt(farU * 0.44, sgn * W * 0.48))
                fVoid.closeSubpath()
                voidCutouts.append((fVoid, accent))
            }

        case "zellij":
            // Exploded Octagonal Semi-Hollow Archipelago: floating star-tile cutaway islands
            primaryD.move(to: pt(-18, -W * 0.82)); primaryD.addLine(to: pt(28, -W * 1.12)); primaryD.addLine(to: pt(farU * 0.64, -W * 0.92))
            primaryD.addLine(to: pt(farU * 0.48, -W * 0.42)); primaryD.addLine(to: pt(8, -W * 0.46)); primaryD.closeSubpath()
            var botTile = Path()
            botTile.move(to: pt(-18, W * 0.82)); botTile.addLine(to: pt(28, W * 1.12)); botTile.addLine(to: pt(farU * 0.64, W * 0.92))
            botTile.addLine(to: pt(farU * 0.48, W * 0.42)); botTile.addLine(to: pt(8, W * 0.46)); botTile.closeSubpath()
            planes.append((botTile, true, accent))
            for sgn: CGFloat in [-1, 1] {
                var island = Path()
                island.move(to: pt(farU * 0.58, sgn * W * 1.02)); island.addLine(to: pt(farU * 1.08, sgn * W * 0.84))
                island.addLine(to: pt(farU * 0.96, sgn * W * 0.36)); island.addLine(to: pt(farU * 0.52, sgn * W * 0.56)); island.closeSubpath()
                planes.append((island, false, inlay))
                var outerWing = Path()
                outerWing.move(to: pt(30, sgn * W * 1.22)); outerWing.addLine(to: pt(farU * 0.72, sgn * W * 1.22))
                outerWing.addLine(to: pt(farU * 0.60, sgn * W * 1.00)); outerWing.addLine(to: pt(22, sgn * W * 1.00)); outerWing.closeSubpath()
                etherealWings.append((outerWing, accent))
                var bridge = Path()
                bridge.move(to: pt(28, sgn * W * 1.12)); bridge.addLine(to: pt(farU * 1.08, sgn * W * 0.84))
                energyRibbons.append((bridge, accent, 1.15))
            }

        case "tezhip":
            // Ethereal Tulip Double-Cutaway Rumi Wings
            primaryD.move(to: pt(-22, -W * 0.82))
            primaryD.addCurve(to: pt(farU * 1.06, -W * 0.86), control1: pt(30, -W * 1.28), control2: pt(farU * 0.76, -W * 1.18))
            primaryD.addCurve(to: pt(24, -W * 0.36), control1: pt(farU * 0.74, -W * 0.62), control2: pt(48, -W * 0.58))
            primaryD.closeSubpath()
            var botLeaf = Path()
            botLeaf.move(to: pt(-22, W * 0.82))
            botLeaf.addCurve(to: pt(farU * 1.06, W * 0.86), control1: pt(30, W * 1.28), control2: pt(farU * 0.76, W * 1.18))
            botLeaf.addCurve(to: pt(24, W * 0.36), control1: pt(farU * 0.74, W * 0.62), control2: pt(48, W * 0.58))
            botLeaf.closeSubpath()
            planes.append((botLeaf, true, accent))
            for sgn: CGFloat in [-1, 1] {
                var rumi = Path()
                rumi.move(to: pt(14, sgn * W * 1.00))
                rumi.addCurve(to: pt(farU * 1.12, sgn * W * 0.54), control1: pt(farU * 0.50, sgn * W * 1.32), control2: pt(farU * 0.88, sgn * W * 1.02))
                rumi.addCurve(to: pt(14, sgn * W * 1.00), control1: pt(farU * 0.76, sgn * W * 0.74), control2: pt(44, sgn * W * 0.98))
                rumi.closeSubpath()
                etherealWings.append((rumi, accent))
                var vine = Path()
                vine.move(to: pt(-10, sgn * W * 0.78)); vine.addCurve(to: pt(farU * 1.08, sgn * W * 0.30), control1: pt(farU * 0.44, sgn * W * 1.04), control2: pt(farU * 0.78, sgn * W * 0.64))
                energyRibbons.append((vine, accent, 1.3))
            }

        default: // kufic
            // Brutalist Cantilevered Orthogonal Guitar Monolith with Light-Slits
            primaryD.move(to: pt(-20, -W * 1.02)); primaryD.addLine(to: pt(farU * 1.04, -W * 1.02)); primaryD.addLine(to: pt(farU * 1.04, -W * 0.56))
            primaryD.addLine(to: pt(28, -W * 0.56)); primaryD.addLine(to: pt(28, -W * 0.34)); primaryD.addLine(to: pt(-6, -W * 0.34)); primaryD.closeSubpath()
            var botSlab = Path()
            botSlab.move(to: pt(-10, W * 1.02)); botSlab.addLine(to: pt(farU * 1.04, W * 1.02)); botSlab.addLine(to: pt(farU * 1.04, W * 0.56))
            botSlab.addLine(to: pt(28, W * 0.56)); botSlab.addLine(to: pt(28, W * 0.34)); botSlab.addLine(to: pt(4, W * 0.34)); botSlab.closeSubpath()
            planes.append((botSlab, true, accent))
            for sgn: CGFloat in [-1, 1] {
                var lintel = Path()
                lintel.move(to: pt(14, sgn * W * 1.22)); lintel.addLine(to: pt(farU * 1.08, sgn * W * 1.22))
                lintel.addLine(to: pt(farU * 1.08, sgn * W * 1.10)); lintel.addLine(to: pt(14, sgn * W * 1.10)); lintel.closeSubpath()
                etherealWings.append((lintel, accent))
                var bar = Path()
                bar.move(to: pt(38, sgn * W * 0.44)); bar.addLine(to: pt(farU * 0.96, sgn * W * 0.44))
                energyRibbons.append((bar, inlay, 1.4))
            }
            var endPillar = Path()
            endPillar.move(to: pt(farU * 0.90, -W * 0.44)); endPillar.addLine(to: pt(farU * 1.04, -W * 0.44))
            endPillar.addLine(to: pt(farU * 1.04, W * 0.44)); endPillar.addLine(to: pt(farU * 0.90, W * 0.44)); endPillar.closeSubpath()
            planes.append((endPillar, false, inlay))
        }

        // Render the unified 6-Layer Dream-Matter Sculptural Stack
        renderDreamMatterLayers(
            ctx: &ctx,
            body: body,
            palette: p,
            primaryD: primaryD,
            primaryOpacity: primaryOpacity,
            planes: planes,
            etherealWings: etherealWings,
            voidCutouts: voidCutouts,
            energyRibbons: energyRibbons,
            lines: lines,
            extraCircles: extraCircles,
            constellationNodes: constellationNodes,
            sbGrad: sbGrad,
            glassBGrad: glassBGrad,
            nebulaWingGrad: nebulaWingGrad,
            pulseEnergy: pulseEnergy,
            time: time,
            breath: breath,
            slowDrift: slowDrift
        )

        // Ethereal Twin Magnetic-Flux Resonance Filaments flanking the portal (abstract guitar signature)
        let fluxH = hE * 0.82
        for (idx, uOff) in [CGFloat(-26), CGFloat(26)].enumerated() {
            let ux = fU + uOff
            let shimmer = 0.5 + 0.5 * sin(time * 1.15 + Double(idx) * 2.0)
            var flux = Path()
            flux.move(to: pt(ux, -fluxH))
            flux.addQuadCurve(to: pt(ux, fluxH), control: pt(ux + (idx == 0 ? -5 : 5), 0))
            ctx.stroke(flux, with: .color(accent.opacity(0.18 + shimmer * 0.12 + pulseEnergy * 0.24)), style: StrokeStyle(lineWidth: 4.5, lineCap: .round))
            ctx.stroke(flux, with: .color(inlay.opacity(0.58 + shimmer * 0.16 + pulseEnergy * 0.22)), style: StrokeStyle(lineWidth: 1.15, lineCap: .round))
        }

        // Clickable Sculptural Acoustic/Magnetic Resonance Portal
        SayrArtisticFormRenderer.drawArtisticAcousticFocal(
            ctx: &ctx,
            formId: opt.id,
            palette: p,
            body: body,
            focalRadius: focalRadius,
            pulseEnergy: pulseEnergy,
            time: time
        )
    }

    // MARK: - Shared 6-Layer Dream-Matter Renderer (100% Oud Visualizer Material Parity)

    static func renderDreamMatterLayers(
        ctx: inout GraphicsContext,
        body: SculpturalBodyFrame,
        palette p: SayrPalette,
        primaryD: Path,
        primaryOpacity: Double,
        planes: [(Path, Bool, Color?)],
        etherealWings: [(Path, Color)],
        voidCutouts: [(Path, Color)],
        energyRibbons: [(Path, Color, Double)],
        lines: [(Path, Color, Double, Bool)],
        extraCircles: [(CGPoint, CGFloat, Color, Double, Bool)],
        constellationNodes: [(CGPoint, CGFloat, Color)],
        sbGrad: Gradient,
        glassBGrad: Gradient,
        nebulaWingGrad: Gradient,
        pulseEnergy: Double,
        time: Double,
        breath: Double,
        slowDrift: Double
    ) {
        let luth = p.luthier
        let farU = body.farU
        let W = body.maxHalfPerp
        let accent = luth.rosetteRing
        let inlay = luth.inlayStripe
        let pt: (CGFloat, CGFloat) -> CGPoint = { body.pt($0, $1) }
        let portalCenter = pt(body.rosetteU, 0)

        // 0. Volumetric dream-matter ambient under-aura
        let haloR = max(farU, W) * (1.22 + CGFloat(breath) * 0.05 + CGFloat(pulseEnergy) * 0.16)
        ctx.fill(
            Path(ellipseIn: CGRect(x: portalCenter.x - haloR, y: portalCenter.y - haloR, width: haloR * 2, height: haloR * 2)),
            with: .radialGradient(
                Gradient(colors: [
                    accent.opacity(0.14 + breath * 0.05 + pulseEnergy * 0.18),
                    p.accentBlue.opacity(0.09 + breath * 0.04 + pulseEnergy * 0.12),
                    Color.clear
                ]),
                center: portalCenter,
                startRadius: 10,
                endRadius: haloR
            )
        )

        // 1. Cantilevered translucent dream-matter outer wings
        for (wIdx, (wing, rimColor)) in etherealWings.enumerated() {
            let phase = time * 0.52 + Double(wIdx) * 1.85
            let floatDx = CGFloat(cos(phase * 0.72)) * 1.4
            let floatDy = CGFloat(sin(phase)) * 2.2
            let wingShimmer = 0.5 + 0.5 * sin(phase * 1.35)
            ctx.drawLayer { wingLayer in
                wingLayer.translateBy(x: floatDx, y: floatDy)
                wingLayer.drawLayer { wShadow in
                    wShadow.translateBy(x: 2.5, y: 6.5 - floatDy * 0.35)
                    wShadow.fill(wing, with: .color(Color.black.opacity(0.17)))
                }
                wingLayer.fill(wing, with: .linearGradient(nebulaWingGrad, startPoint: pt(0, -W * 1.1), endPoint: pt(farU, W * 1.1)))
                wingLayer.stroke(wing, with: .color(rimColor.opacity(0.62 + wingShimmer * 0.14 + pulseEnergy * 0.24)), lineWidth: 1.1)
                wingLayer.stroke(wing, with: .color(Color.white.opacity(0.22 + wingShimmer * 0.12)), lineWidth: 0.55)
            }
        }

        // 2. Grounded contact shadow beneath primary dream-matter plane
        let bodyFloatY = CGFloat(slowDrift) * 0.9
        ctx.drawLayer { shadowLayer in
            shadowLayer.translateBy(x: 2.2, y: 6.0 - bodyFloatY * 0.3)
            shadowLayer.fill(primaryD, with: .color(Color.black.opacity(0.36)))
        }

        // 3. Primary sculptural body in dream-matter nebular silk lacquer + harmonic currents
        ctx.drawLayer { primaryLayer in
            primaryLayer.translateBy(x: 0, y: bodyFloatY)
            primaryLayer.fill(primaryD, with: .linearGradient(sbGrad, startPoint: pt(-20, -W), endPoint: pt(farU, W)))
            primaryLayer.drawLayer { dreamLayer in
                dreamLayer.clip(to: primaryD)
                let auraR = max(farU, W) * (1.18 + CGFloat(breath) * 0.06)
                dreamLayer.fill(
                    Path(ellipseIn: CGRect(x: portalCenter.x - auraR, y: portalCenter.y - auraR, width: auraR * 2, height: auraR * 2)),
                    with: .radialGradient(
                        Gradient(colors: [
                            accent.opacity(0.25 + breath * 0.06 + pulseEnergy * 0.26),
                            inlay.opacity(0.13 + breath * 0.04 + pulseEnergy * 0.12),
                            p.accentBlue.opacity(0.11),
                            Color.clear
                        ]),
                        center: portalCenter,
                        startRadius: 8,
                        endRadius: auraR
                    )
                )
                for idx in stride(from: -8, through: 8, by: 2) {
                    let frac = CGFloat(idx) / 9.0
                    let vPos = frac * W * 0.98 + CGFloat(sin(time * 0.48 + Double(idx) * 0.6)) * 1.8
                    let wave = CGFloat(sin(Double(idx) * 0.95 + time * 0.62)) * 12.5
                    var silk = Path()
                    silk.move(to: pt(-36, vPos))
                    silk.addCurve(
                        to: pt(farU + 10, vPos - wave * 0.35),
                        control1: pt(farU * 0.34, vPos + wave),
                        control2: pt(farU * 0.72, vPos - wave * 0.85)
                    )
                    let isLuminous = (idx % 4 == 0)
                    let silkPulse = 0.5 + 0.5 * sin(time * 0.85 + Double(idx) * 0.7)
                    dreamLayer.stroke(
                        silk,
                        with: .color((isLuminous ? inlay : Color.white).opacity(isLuminous ? (0.17 + silkPulse * 0.08 + pulseEnergy * 0.18) : (0.07 + silkPulse * 0.03))),
                        lineWidth: isLuminous ? 1.45 : 0.75
                    )
                }
                dreamLayer.fill(
                    primaryD,
                    with: .linearGradient(
                        Gradient(colors: [Color.white.opacity(0.22 + breath * 0.05), inlay.opacity(0.10), Color.clear, Color.black.opacity(0.22)]),
                        startPoint: pt(-20, -W),
                        endPoint: pt(farU * 0.95, W)
                    )
                )
            }
            primaryLayer.stroke(primaryD, with: .color(accent.opacity((0.88 + breath * 0.08) * primaryOpacity)), lineWidth: 1.55)
            primaryLayer.stroke(primaryD, with: .color(Color.white.opacity(0.26 + breath * 0.08)), lineWidth: 0.7)
        }

        // 4. Floating counter-planes with counter-phase levitation
        for (pIdx, (pl, useSB, strokeColor)) in planes.enumerated() {
            let pPhase = time * 0.46 + Double(pIdx + 1) * 2.15
            let plDy = CGFloat(sin(pPhase)) * 1.45
            let plDx = CGFloat(cos(pPhase * 0.7)) * 0.8
            ctx.drawLayer { plLayer in
                plLayer.translateBy(x: plDx, y: plDy)
                plLayer.drawLayer { plShadow in
                    plShadow.translateBy(x: 1.8, y: 4.5 - plDy * 0.35)
                    plShadow.fill(pl, with: .color(Color.black.opacity(0.25)))
                }
                if useSB {
                    plLayer.fill(pl, with: .linearGradient(sbGrad, startPoint: pt(-20, -W), endPoint: pt(farU, W)))
                    plLayer.drawLayer { plGrain in
                        plGrain.clip(to: pl)
                        plGrain.fill(
                            pl,
                            with: .linearGradient(
                                Gradient(colors: [Color.white.opacity(0.18), inlay.opacity(0.06), Color.clear, Color.black.opacity(0.16)]),
                                startPoint: pt(-20, -W),
                                endPoint: pt(farU, W)
                            )
                        )
                    }
                } else {
                    plLayer.fill(pl, with: .linearGradient(glassBGrad, startPoint: pt(farU, -W), endPoint: pt(0, W)))
                }
                if let strokeColor {
                    plLayer.stroke(pl, with: .color(strokeColor.opacity(0.82 + breath * 0.10)), lineWidth: 1.2)
                }
            }
        }

        // 4b. Suspended dark-crystal negative-space voids
        for (vIdx, (vPath, rimCol)) in voidCutouts.enumerated() {
            let vPulse = 0.5 + 0.5 * sin(time * 0.9 + Double(vIdx) * 1.7)
            ctx.fill(
                vPath,
                with: .radialGradient(
                    Gradient(colors: [Color(hex: 0x050304, alpha: 0.78), luth.ebonyDark.opacity(0.52), Color.clear]),
                    center: portalCenter,
                    startRadius: 2,
                    endRadius: W * 0.9
                )
            )
            ctx.stroke(vPath, with: .color(rimCol.opacity(0.58 + vPulse * 0.18 + pulseEnergy * 0.22)), lineWidth: 1.0)
        }

        // 4c. Glowing hyperbolic tension ribbons (3-layer glow)
        for (rIdx, (rPath, rCol, rWidth)) in energyRibbons.enumerated() {
            let shimmer = 0.5 + 0.5 * sin(time * 1.25 + Double(rIdx) * 1.9)
            ctx.stroke(
                rPath,
                with: .color(rCol.opacity(0.20 + shimmer * 0.14 + pulseEnergy * 0.28)),
                style: StrokeStyle(lineWidth: rWidth * (3.1 + shimmer * 0.6), lineCap: .round)
            )
            ctx.stroke(
                rPath,
                with: .color(rCol.opacity(0.76 + shimmer * 0.14 + pulseEnergy * 0.12)),
                style: StrokeStyle(lineWidth: rWidth, lineCap: .round)
            )
            ctx.stroke(
                rPath,
                with: .color(Color.white.opacity(0.36 + shimmer * 0.18)),
                style: StrokeStyle(lineWidth: max(0.5, rWidth * 0.4), lineCap: .round)
            )
        }

        // 5. Filigree lines, orbital rings & twinkling constellation nodes
        for (lp, lc, lw, dashed) in lines {
            if dashed {
                ctx.stroke(lp, with: .color(lc), style: StrokeStyle(lineWidth: lw, dash: [5, 4]))
            } else {
                ctx.stroke(lp, with: .color(lc), lineWidth: lw)
            }
        }

        for (cIdx, (cc, cr, cs, lw, dashed)) in extraCircles.enumerated() {
            let rScale = 1.0 + CGFloat(sin(time * 0.55 + Double(cIdx) * 1.4)) * 0.015
            let rad = cr * rScale
            let rect = CGRect(x: cc.x - rad, y: cc.y - rad, width: rad * 2, height: rad * 2)
            if dashed {
                ctx.stroke(Path(ellipseIn: rect), with: .color(cs), style: StrokeStyle(lineWidth: lw, dash: [5, 4], dashPhase: CGFloat(time * 6.0)))
            } else {
                ctx.stroke(Path(ellipseIn: rect), with: .color(cs), lineWidth: lw)
            }
        }

        for (nIdx, (nc, nr, ncol)) in constellationNodes.enumerated() {
            let twinkle = 0.5 + 0.5 * sin(time * 1.8 + Double(nIdx) * 2.35)
            let nodeDy = CGFloat(sin(time * 0.68 + Double(nIdx) * 1.9)) * 1.5
            let ptNode = CGPoint(x: nc.x, y: nc.y + nodeDy)
            let glowR = nr * (2.4 + CGFloat(twinkle) * 0.9 + CGFloat(pulseEnergy) * 1.2)
            ctx.fill(
                Path(ellipseIn: CGRect(x: ptNode.x - glowR, y: ptNode.y - glowR, width: glowR * 2, height: glowR * 2)),
                with: .radialGradient(Gradient(colors: [ncol.opacity(0.38 + twinkle * 0.26), Color.clear]), center: ptNode, startRadius: 0.5, endRadius: glowR)
            )
            ctx.fill(
                Path(ellipseIn: CGRect(x: ptNode.x - nr, y: ptNode.y - nr, width: nr * 2, height: nr * 2)),
                with: .color(Color(hex: 0xFFFDF8).opacity(0.84 + twinkle * 0.16))
            )
            ctx.stroke(
                Path(ellipseIn: CGRect(x: ptNode.x - nr, y: ptNode.y - nr, width: nr * 2, height: nr * 2)),
                with: .color(ncol),
                lineWidth: 1.0
            )
        }
    }
}
