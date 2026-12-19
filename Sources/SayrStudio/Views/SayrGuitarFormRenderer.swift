import Foundation
import SwiftUI

// MARK: - 16 Differentiated Sculptural Guitar Forms for Sayr FretLab
// Completely distinct from Oud's pear/rosette silhouettes in SayrArtisticFormRenderer.swift,
// while sharing the 16 thematic aesthetic families of Sayr Studio.

public enum SayrGuitarFormRenderer {

    // MARK: - 1. Guitar Headstock Tuner Layout (6 / 7 / 8 Strings)

    public static func evalGuitarTunerUV(
        formId: String,
        slotIndex: Int,
        total: Int,
        openRel: CGFloat,
        availAxis: CGFloat
    ) -> (u: CGFloat, v: CGFloat, straight: Bool) {
        let count = max(1, total)
        let opt = SayrArtisticFormCatalog.option(for: formId)
        let topHalf = (count + 1) / 2

        switch opt.id {
        case "arabesque", "artnouveau", "ukiyoe", "vanguarda", "bauhaus", "kufic":
            // 6/7/8-in-line or reverse-inline sculptural guitar headstock
            let reverse = (opt.id == "vanguarda" || opt.id == "kufic")
            let frac = CGFloat(slotIndex) / CGFloat(max(1, count - 1))
            let t = reverse ? (1.0 - frac) : frac
            let u = availAxis * (0.28 + 0.68 * t)
            let sweep: CGFloat = (opt.id == "ukiyoe" || opt.id == "artnouveau") ? sin(frac * .pi) * 10.0 : 0.0
            let v = openRel * 1.12 - sweep
            return (u, v, true)

        case "artdeco", "egyptian", "khatam":
            // Aggressive swept 4+2 / 5+2 / 5+3 modern-offset headstock
            let topCount = max(3, count - 2)
            if slotIndex < topCount {
                let frac = CGFloat(slotIndex) / CGFloat(max(1, topCount - 1))
                let u = availAxis * (0.30 + 0.64 * frac)
                let v = openRel * 1.24 - 6.0
                return (u, v, true)
            } else {
                let bIdx = slotIndex - topCount
                let u = availAxis * (0.36 + 0.42 * CGFloat(bIdx))
                let v = openRel * 1.24 + 8.0
                return (u, v, true)
            }

        default:
            // Classic carved 3+3 / 4+3 / 4+4 symmetrical guitar headstock
            let isTop = slotIndex < topHalf
            let rank = isTop ? slotIndex : (count - 1 - slotIndex)
            let perSide = max(1, isTop ? topHalf : (count - topHalf))
            let frac = perSide > 1 ? CGFloat(rank) / CGFloat(perSide - 1) : 0.5
            let u = availAxis * (0.32 + 0.60 * frac)
            let v = openRel * 1.26
            return (u, v, false)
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
            let anchorU = max(8.0, uv.u - nodeRadius * 0.72)
            let anchorV = openRel + (uv.v - openRel) * 0.84
            let anchorPt = head.pt(anchorU, anchorV)
            result.append(SculpturalCourseNode(slotIndex: i, nodeCenter: nodePt, anchorPoint: anchorPt, u: uv.u, v: uv.v, straight: uv.straight))
        }
        return result
    }

    // MARK: - 2. 16 Sculptural Guitar Headstocks

    public static func drawGuitarHeadstock(
        ctx: inout GraphicsContext,
        formId: String,
        palette p: SayrPalette,
        head: SculpturalHeadFrame,
        stringNutYs: [CGFloat],
        stringLabels: [String],
        activeIndex: Int,
        nodeRadius: CGFloat = 14.5
    ) -> [SculpturalCourseNode] {
        let opt = SayrArtisticFormCatalog.option(for: formId)
        let luth = p.luthier
        let A = head.availAxis
        let H = head.nutHalfW
        let accent = luth.rosetteRing
        let inlay = luth.inlayStripe
        let collar = luth.pegCollar
        let pt: (CGFloat, CGFloat) -> CGPoint = { head.pt($0, $1) }

        var plate = Path()
        var ornamentLines: [(Path, Color, CGFloat)] = []

        switch opt.id {
        case "arabesque":
            // Swept 6-in-line orbital crescent guitar headstock
            plate.move(to: pt(0, -H * 0.92))
            plate.addCurve(to: pt(A * 1.04, -H * 1.18), control1: pt(A * 0.42, -H * 1.06), control2: pt(A * 0.78, -H * 1.28))
            plate.addQuadCurve(to: pt(A * 0.96, H * 0.56), control: pt(A * 1.14, -H * 0.24))
            plate.addCurve(to: pt(0, H * 0.92), control1: pt(A * 0.56, H * 0.88), control2: pt(A * 0.28, H * 0.76))
            plate.closeSubpath()
            var arc = Path()
            arc.move(to: pt(A * 0.22, -H * 0.86))
            arc.addQuadCurve(to: pt(A * 0.88, H * 0.36), control: pt(A * 0.76, -H * 0.48))
            ornamentLines.append((arc, accent.opacity(0.66), 1.1))

        case "artdeco":
            // Streamline stepped Art Deco blade headstock
            plate.move(to: pt(0, -H * 0.90))
            plate.addLine(to: pt(A * 0.72, -H * 1.22))
            plate.addLine(to: pt(A * 1.06, -H * 0.82))
            plate.addLine(to: pt(A * 0.94, 0))
            plate.addLine(to: pt(A * 1.02, H * 0.76))
            plate.addLine(to: pt(A * 0.48, H * 1.12))
            plate.addLine(to: pt(0, H * 0.90))
            plate.closeSubpath()
            for off: CGFloat in [0.22, 0.42] {
                var chev = Path()
                chev.move(to: pt(A * off, -H * 0.72))
                chev.addLine(to: pt(A * (off + 0.38), 0))
                chev.addLine(to: pt(A * off, H * 0.72))
                ornamentLines.append((chev, accent.opacity(0.62), 1.0))
            }

        case "egyptian":
            // Winged Solar-Blade Explorer-inspired guitar headstock
            plate.move(to: pt(0, -H * 0.86))
            plate.addLine(to: pt(A * 1.08, -H * 1.26))
            plate.addLine(to: pt(A * 0.86, -H * 0.14))
            plate.addLine(to: pt(A * 1.04, H * 0.86))
            plate.addLine(to: pt(A * 0.42, H * 1.10))
            plate.addLine(to: pt(0, H * 0.86))
            plate.closeSubpath()
            var ray = Path()
            ray.move(to: pt(A * 0.16, 0)); ray.addLine(to: pt(A * 0.92, -H * 0.82))
            ornamentLines.append((ray, inlay.opacity(0.65), 1.15))

        case "khatam":
            // Faceted Stealth / Diamond-Bevel headstock
            plate.move(to: pt(0, -H * 0.88))
            plate.addLine(to: pt(A * 0.56, -H * 1.26))
            plate.addLine(to: pt(A * 1.08, -H * 0.46))
            plate.addLine(to: pt(A * 0.88, H * 0.88))
            plate.addLine(to: pt(A * 0.36, H * 1.14))
            plate.addLine(to: pt(0, H * 0.88))
            plate.closeSubpath()
            var spine = Path()
            spine.move(to: pt(A * 0.12, 0)); spine.addLine(to: pt(A * 0.98, -H * 0.24))
            ornamentLines.append((spine, inlay.opacity(0.70), 1.2))

        case "vanguarda", "kufic":
            // Architectural reverse-angled monolith guitar headstock
            plate.move(to: pt(0, -H * 0.94))
            plate.addLine(to: pt(A * 0.52, -H * 1.14))
            plate.addLine(to: pt(A * 1.04, -H * 0.92))
            plate.addLine(to: pt(A * 1.04, H * 1.08))
            plate.addLine(to: pt(A * 0.38, H * 1.08))
            plate.addLine(to: pt(0, H * 0.94))
            plate.closeSubpath()
            var bar = Path()
            bar.move(to: pt(A * 0.16, -H * 0.72)); bar.addLine(to: pt(A * 0.90, H * 0.78))
            ornamentLines.append((bar, accent.opacity(0.75), 1.4))

        case "bauhaus":
            // Constructivist diagonal wedge guitar headstock
            plate.move(to: pt(0, -H * 0.92))
            plate.addLine(to: pt(A * 1.04, -H * 1.20))
            plate.addLine(to: pt(A * 1.04, H * 0.36))
            plate.addLine(to: pt(A * 0.42, H * 1.12))
            plate.addLine(to: pt(0, H * 0.92))
            plate.closeSubpath()
            var diag = Path()
            diag.move(to: pt(A * 0.18, -H * 0.96)); diag.addLine(to: pt(A * 0.92, H * 0.44))
            ornamentLines.append((diag, inlay.opacity(0.74), 1.3))

        case "ukiyoe", "artnouveau":
            // Wave-crest / Whiplash ergonomic 6-in-line headstock
            plate.move(to: pt(0, -H * 0.92))
            plate.addCurve(to: pt(A * 1.06, -H * 1.24), control1: pt(A * 0.36, -H * 1.22), control2: pt(A * 0.82, -H * 1.32))
            plate.addCurve(to: pt(A * 0.78, H * 0.98), control1: pt(A * 1.14, -H * 0.42), control2: pt(A * 1.02, H * 0.44))
            plate.addQuadCurve(to: pt(0, H * 0.92), control: pt(A * 0.36, H * 1.12))
            plate.closeSubpath()
            var seam = Path()
            seam.move(to: pt(A * 0.12, -H * 0.64))
            seam.addCurve(to: pt(A * 0.96, H * 0.42), control1: pt(A * 0.48, -H * 0.82), control2: pt(A * 0.68, H * 0.56))
            ornamentLines.append((seam, opt.id == "ukiyoe" ? Color(hex: 0xF5C85B, alpha: 0.85) : accent.opacity(0.75), 1.5))

        case "safavid", "tezhip":
            // Pointed ogival / tulip-crown symmetrical 3+3 headstock
            plate.move(to: pt(0, -H * 0.90))
            plate.addCurve(to: pt(A * 0.82, -H * 1.18), control1: pt(A * 0.28, -H * 1.08), control2: pt(A * 0.58, -H * 1.22))
            plate.addQuadCurve(to: pt(A * 1.10, 0), control: pt(A * 0.96, -H * 0.46))
            plate.addQuadCurve(to: pt(A * 0.82, H * 1.18), control: pt(A * 0.96, H * 0.46))
            plate.addCurve(to: pt(0, H * 0.90), control1: pt(A * 0.58, H * 1.22), control2: pt(A * 0.28, H * 1.08))
            plate.closeSubpath()
            var crest = Path()
            crest.move(to: pt(A * 0.22, 0)); crest.addLine(to: pt(A * 0.96, 0))
            ornamentLines.append((crest, accent.opacity(0.72), 1.2))

        default:
            // Classic carved 3+3 luthier paddle headstock (baroque, iznik, mesopotamia, african, zellij)
            let notch: CGFloat = (opt.id == "baroque" || opt.id == "mesopotamia") ? 14.0 : 0.0
            plate.move(to: pt(0, -H * 0.92))
            plate.addCurve(to: pt(A * 1.02, -H * 1.16), control1: pt(A * 0.34, -H * 1.12), control2: pt(A * 0.72, -H * 1.20))
            plate.addQuadCurve(to: pt(A * 1.02 - notch, 0), control: pt(A * 1.06, -H * 0.48))
            plate.addQuadCurve(to: pt(A * 1.02, H * 1.16), control: pt(A * 1.06, H * 0.48))
            plate.addCurve(to: pt(0, H * 0.92), control1: pt(A * 0.72, H * 1.20), control2: pt(A * 0.34, H * 1.12))
            plate.closeSubpath()
            var centerVein = Path()
            centerVein.move(to: pt(A * 0.14, -H * 0.42))
            centerVein.addLine(to: pt(A * 0.86, 0))
            centerVein.addLine(to: pt(A * 0.14, H * 0.42))
            ornamentLines.append((centerVein, inlay.opacity(0.62), 1.05))
        }

        // Fill sculpted guitar headstock with ebony/veneer sheen
        ctx.fill(
            plate,
            with: .linearGradient(
                Gradient(colors: [luth.ebonyLight, luth.ebony, luth.ebonyDark]),
                startPoint: pt(0, -H),
                endPoint: pt(A, H)
            )
        )
        ctx.stroke(plate, with: .color(accent.opacity(0.80)), lineWidth: 1.35)

        for (op, oc, ow) in ornamentLines {
            ctx.stroke(op, with: .color(oc), lineWidth: ow)
        }

        // Truss-rod cover bell right behind nut (authentic guitar detail)
        var truss = Path()
        truss.move(to: pt(4, -10)); truss.addQuadCurve(to: pt(26, 0), control: pt(18, -11))
        truss.addQuadCurve(to: pt(4, 10), control: pt(18, 11)); truss.closeSubpath()
        ctx.fill(truss, with: .color(Color.black.opacity(0.55)))
        ctx.stroke(truss, with: .color(accent.opacity(0.55)), lineWidth: 0.8)

        // Compute tuner positions and draw guitar strings + tuning machines
        let nodes = computeGuitarTuners(formId: opt.id, head: head, stringNutYs: stringNutYs, nodeRadius: nodeRadius)
        let courses = stringNutYs.count

        for (idx, tuner) in nodes.enumerated() {
            let isBass = idx >= max(1, courses - 3)
            let sColor = isBass ? luth.bassString : luth.trebleString
            let isHot = idx == activeIndex

            var strPath = Path()
            strPath.move(to: CGPoint(x: head.nutAxis, y: stringNutYs[idx]))
            strPath.addLine(to: CGPoint(x: head.openAxis, y: stringNutYs[idx]))
            strPath.addLine(to: tuner.anchorPoint)
            ctx.stroke(strPath, with: .color(isHot ? accent : sColor.opacity(0.86)), lineWidth: isBass ? 1.45 : 1.0)

            // Chrome/Brass machine-head post
            var post = Path()
            post.move(to: tuner.anchorPoint); post.addLine(to: tuner.nodeCenter)
            ctx.stroke(post, with: .color(collar.opacity(0.82)), style: StrokeStyle(lineWidth: 2.5, lineCap: .round))
            let capR: CGFloat = 3.0
            ctx.fill(Path(ellipseIn: CGRect(x: tuner.anchorPoint.x - capR, y: tuner.anchorPoint.y - capR, width: capR * 2, height: capR * 2)), with: .color(luth.ebonyDark))
            ctx.stroke(Path(ellipseIn: CGRect(x: tuner.anchorPoint.x - capR, y: tuner.anchorPoint.y - capR, width: capR * 2, height: capR * 2)), with: .color(accent.opacity(0.85)), lineWidth: 1.1)

            // Tuning jewel button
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
                isHot: isHot
            )
        }

        return nodes
    }

    // MARK: - 3. 16 Differentiated Sculptural Guitar Bodies (Carved Horns, Pickups, F-Holes & Bridges)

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
        let accent = luth.rosetteRing
        let inlay = luth.inlayStripe
        let pt: (CGFloat, CGFloat) -> CGPoint = { body.pt($0, $1) }
        let breath = 0.5 + 0.5 * sin(time * 0.65)

        var silhouette = Path()
        var carvedBevels: [(Path, Color, CGFloat)] = []
        var soundHoles: [Path] = []
        var floatingAccents: [(Path, Color)] = []
        var pickupStyle: GuitarPickupStyle = .dualHumbucker

        switch opt.id {
        case "arabesque":
            // Semi-Hollow Double-Cutaway Orbital Guitar
            silhouette = makeDoubleCutGuitarPath(pt: pt, farU: farU, hE: hE, W: W, upperHornReach: 34, lowerHornReach: 22, waistPinch: 0.74)
            pickupStyle = .dualHumbucker
            soundHoles = makeSymmetricCrescentSlits(pt: pt, farU: farU, W: W)
            var orbit = Path()
            orbit.addArc(center: pt(body.rosetteU, 0), radius: W * 0.68, startAngle: .degrees(-120), endAngle: .degrees(120), clockwise: false)
            carvedBevels.append((orbit, accent.opacity(0.52), 1.15))

        case "iznik":
            // Botanical Archtop Cutaway with Saz-leaf F-holes
            silhouette = makeSingleCutArchtopPath(pt: pt, farU: farU, hE: hE, W: W, hornReach: 28, upperBout: 0.96, lowerBout: 1.06)
            pickupStyle = .floatingJazz
            soundHoles = makeSazLeafFHoles(pt: pt, farU: farU, W: W)
            var vine = Path()
            vine.move(to: pt(12, -W * 0.72)); vine.addCurve(to: pt(farU * 0.92, -W * 0.54), control1: pt(farU * 0.42, -W * 0.98), control2: pt(farU * 0.76, -W * 0.84))
            carvedBevels.append((vine, p.accentBlue.opacity(0.68), 1.3))

        case "mesopotamia":
            // Stepped Ziggurat Carved-Top Guitar
            silhouette.move(to: pt(0, -hE * 0.96))
            silhouette.addLine(to: pt(-24, -W * 0.78))
            silhouette.addLine(to: pt(16, -W * 1.04))
            silhouette.addLine(to: pt(farU * 0.56, -W * 0.96))
            silhouette.addLine(to: pt(farU * 1.04, -W * 0.72))
            silhouette.addLine(to: pt(farU * 1.06, W * 0.72))
            silhouette.addLine(to: pt(farU * 0.56, W * 0.96))
            silhouette.addLine(to: pt(16, W * 1.04))
            silhouette.addLine(to: pt(-14, W * 0.72))
            silhouette.addLine(to: pt(0, hE * 0.96))
            silhouette.closeSubpath()
            pickupStyle = .dualRail
            for sgn: CGFloat in [-1, 1] {
                var terrace = Path()
                terrace.move(to: pt(16, sgn * W * 0.86)); terrace.addLine(to: pt(farU * 0.88, sgn * W * 0.62))
                carvedBevels.append((terrace, accent.opacity(0.58), 1.25))
            }

        case "artdeco":
            // Streamline Deco Offset with Aerodynamic Louvers
            silhouette = makeOffsetGuitarPath(pt: pt, farU: farU, hE: hE, W: W, upperSkew: -32, lowerSkew: 18)
            pickupStyle = .dualHumbucker
            for sgn: CGFloat in [-1, 1] {
                for k in 0..<3 {
                    let vOff = sgn * (W * 0.56 + CGFloat(k) * 11.0)
                    var louver = Path()
                    louver.move(to: pt(26 + CGFloat(k) * 10, vOff))
                    louver.addLine(to: pt(farU * 0.94 - CGFloat(k) * 8, vOff * 0.88))
                    carvedBevels.append((louver, k == 0 ? accent.opacity(0.78) : inlay.opacity(0.52), k == 0 ? 1.6 : 1.0))
                }
            }

        case "african":
            // Carved Double-Horn Sculptural Offset
            silhouette = makeDoubleCutGuitarPath(pt: pt, farU: farU, hE: hE, W: W, upperHornReach: 44, lowerHornReach: 34, waistPinch: 0.68)
            pickupStyle = .dualRail
            for sgn: CGFloat in [-1, 1] {
                var bevel = Path()
                bevel.move(to: pt(-24, sgn * W * 0.72))
                bevel.addQuadCurve(to: pt(farU * 0.94, sgn * W * 0.66), control: pt(farU * 0.44, sgn * W * 1.04))
                carvedBevels.append((bevel, inlay.opacity(0.64), 1.3))
            }

        case "egyptian":
            // Winged Solar-Horizon Explorer / Wedge Guitar
            silhouette.move(to: pt(0, -hE * 0.92))
            silhouette.addLine(to: pt(-32, -W * 0.84))
            silhouette.addLine(to: pt(farU * 0.42, -W * 1.08))
            silhouette.addLine(to: pt(farU * 1.08, -W * 0.62))
            silhouette.addLine(to: pt(farU * 0.92, 0))
            silhouette.addLine(to: pt(farU * 1.08, W * 0.78))
            silhouette.addLine(to: pt(farU * 0.24, W * 1.04))
            silhouette.addLine(to: pt(-10, W * 0.64))
            silhouette.addLine(to: pt(0, hE * 0.92))
            silhouette.closeSubpath()
            pickupStyle = .dualHumbucker
            var collar = Path()
            collar.move(to: pt(18, -W * 0.78)); collar.addQuadCurve(to: pt(18, W * 0.78), control: pt(farU * 0.72, 0))
            carvedBevels.append((collar, accent.opacity(0.62), 1.35))

        case "artnouveau":
            // Whiplash Asymmetric Hollowbody Guitar
            silhouette = makeOffsetGuitarPath(pt: pt, farU: farU, hE: hE, W: W, upperSkew: -26, lowerSkew: 28)
            pickupStyle = .floatingJazz
            soundHoles = makeClassicFHoles(pt: pt, farU: farU, W: W, sway: 1.25)
            var whip = Path()
            whip.move(to: pt(8, -W * 0.78))
            whip.addCurve(to: pt(farU * 0.96, W * 0.74), control1: pt(farU * 0.68, -W * 0.96), control2: pt(farU * 0.34, W * 0.94))
            carvedBevels.append((whip, accent.opacity(0.68), 1.4))

        case "vanguarda":
            // Neoconcrete Multi-Plane Ergonomic Guitar
            silhouette.move(to: pt(0, -hE * 0.96))
            silhouette.addLine(to: pt(-28, -W * 0.88))
            silhouette.addLine(to: pt(farU * 0.68, -W * 1.06))
            silhouette.addLine(to: pt(farU * 1.06, -W * 0.34))
            silhouette.addLine(to: pt(farU * 0.88, W * 0.98))
            silhouette.addLine(to: pt(24, W * 0.92))
            silhouette.addLine(to: pt(0, hE * 0.96))
            silhouette.closeSubpath()
            pickupStyle = .slantedModern
            var facet = Path()
            facet.move(to: pt(28, -W * 0.92)); facet.addLine(to: pt(farU * 0.98, -W * 0.22)); facet.addLine(to: pt(farU * 0.76, W * 0.82)); facet.closeSubpath()
            floatingAccents.append((facet, inlay))

        case "ukiyoe":
            // Sumi-e Wave Offset Guitar with Kintsugi Gold Seam
            silhouette = makeOffsetGuitarPath(pt: pt, farU: farU, hE: hE, W: W, upperSkew: -38, lowerSkew: 24)
            pickupStyle = .slantedModern
            var kintsugi = Path()
            kintsugi.move(to: pt(4, -W * 0.72))
            kintsugi.addCurve(to: pt(farU * 0.56, W * 0.08), control1: pt(farU * 0.26, -W * 0.42), control2: pt(farU * 0.42, -W * 0.14))
            kintsugi.addQuadCurve(to: pt(farU * 0.98, W * 0.78), control: pt(farU * 0.82, W * 0.44))
            carvedBevels.append((kintsugi, Color(hex: 0xF5C85B, alpha: 0.90), 2.1))

        case "bauhaus":
            // Constructivist Geometric Offset Solidbody
            silhouette.move(to: pt(0, -hE * 0.94))
            silhouette.addLine(to: pt(-22, -W * 0.92))
            silhouette.addLine(to: pt(farU * 0.84, -W * 0.92))
            silhouette.addArc(center: pt(farU * 0.78, 0), radius: W * 0.92, startAngle: .degrees(-85), endAngle: .degrees(85), clockwise: false)
            silhouette.addLine(to: pt(12, W * 0.92))
            silhouette.addLine(to: pt(0, hE * 0.94))
            silhouette.closeSubpath()
            pickupStyle = .dualRail
            var diag = Path()
            diag.move(to: pt(6, -W * 0.92)); diag.addLine(to: pt(farU * 0.92, W * 0.86))
            carvedBevels.append((diag, accent.opacity(0.75), 1.6))

        case "safavid":
            // Ogival Carved Archtop Guitar
            silhouette = makeDoubleCutGuitarPath(pt: pt, farU: farU, hE: hE, W: W, upperHornReach: 30, lowerHornReach: 30, waistPinch: 0.72)
            pickupStyle = .floatingJazz
            soundHoles = makeSymmetricCrescentSlits(pt: pt, farU: farU, W: W)
            var arch = Path()
            arch.move(to: pt(14, -W * 0.68)); arch.addQuadCurve(to: pt(farU * 0.96, 0), control: pt(farU * 0.64, -W * 0.88))
            arch.addQuadCurve(to: pt(14, W * 0.68), control: pt(farU * 0.64, W * 0.88))
            carvedBevels.append((arch, accent.opacity(0.60), 1.2))

        case "khatam":
            // Faceted Stealth / Diamond-Bevel Modern Guitar
            silhouette.move(to: pt(0, -hE * 0.90))
            silhouette.addLine(to: pt(-36, -W * 0.82))
            silhouette.addLine(to: pt(28, -W * 1.06))
            silhouette.addLine(to: pt(farU * 0.86, -W * 0.88))
            silhouette.addLine(to: pt(farU * 1.08, 0))
            silhouette.addLine(to: pt(farU * 0.86, W * 0.88))
            silhouette.addLine(to: pt(28, W * 1.06))
            silhouette.addLine(to: pt(-24, W * 0.76))
            silhouette.addLine(to: pt(0, hE * 0.90))
            silhouette.closeSubpath()
            pickupStyle = .slantedModern
            var innerDiamond = Path()
            innerDiamond.move(to: pt(24, -W * 0.86)); innerDiamond.addLine(to: pt(farU * 0.92, 0)); innerDiamond.addLine(to: pt(24, W * 0.86))
            carvedBevels.append((innerDiamond, inlay.opacity(0.68), 1.2))

        case "baroque":
            // Carved Jazz Archtop Guitar (Classic Violin Bouts + F-Holes)
            silhouette = makeSingleCutArchtopPath(pt: pt, farU: farU, hE: hE, W: W, hornReach: 24, upperBout: 0.94, lowerBout: 1.04)
            pickupStyle = .floatingJazz
            soundHoles = makeClassicFHoles(pt: pt, farU: farU, W: W, sway: 1.0)
            var purfling = Path()
            purfling.move(to: pt(18, -W * 0.86)); purfling.addCurve(to: pt(18, W * 0.86), control1: pt(farU * 1.04, -W * 1.02), control2: pt(farU * 1.04, W * 1.02))
            carvedBevels.append((purfling, accent.opacity(0.55), 1.1))

        case "zellij":
            // Octagonal Tessellated Semi-Hollow Guitar
            silhouette = makeDoubleCutGuitarPath(pt: pt, farU: farU, hE: hE, W: W, upperHornReach: 28, lowerHornReach: 28, waistPinch: 0.78)
            pickupStyle = .dualHumbucker
            for sgn: CGFloat in [-1, 1] {
                var tile = Path()
                tile.move(to: pt(34, sgn * W * 0.62)); tile.addLine(to: pt(72, sgn * W * 0.84))
                tile.addLine(to: pt(106, sgn * W * 0.62)); tile.addLine(to: pt(72, sgn * W * 0.42)); tile.closeSubpath()
                floatingAccents.append((tile, accent))
            }

        case "tezhip":
            // Carved Tulip Double-Cutaway Guitar
            silhouette = makeDoubleCutGuitarPath(pt: pt, farU: farU, hE: hE, W: W, upperHornReach: 38, lowerHornReach: 38, waistPinch: 0.70)
            pickupStyle = .dualHumbucker
            soundHoles = makeSazLeafFHoles(pt: pt, farU: farU, W: W)

        default: // kufic
            // Brutalist Orthogonal Monolith Guitar
            silhouette.move(to: pt(0, -hE * 0.96))
            silhouette.addLine(to: pt(-24, -W * 0.94))
            silhouette.addLine(to: pt(farU * 1.02, -W * 0.94))
            silhouette.addLine(to: pt(farU * 1.06, -W * 0.78))
            silhouette.addLine(to: pt(farU * 1.06, W * 0.78))
            silhouette.addLine(to: pt(farU * 1.02, W * 0.94))
            silhouette.addLine(to: pt(-14, W * 0.94))
            silhouette.addLine(to: pt(0, hE * 0.96))
            silhouette.closeSubpath()
            pickupStyle = .dualRail
            for sgn: CGFloat in [-1, 1] {
                var slit = Path()
                slit.move(to: pt(14, sgn * W * 0.74)); slit.addLine(to: pt(farU * 0.92, sgn * W * 0.74))
                carvedBevels.append((slit, inlay.opacity(0.72), 1.45))
            }
        }

        // 0. Volumetric Dream-Matter Aura behind Guitar Body
        let focalCenter = pt(body.rosetteU, 0)
        let auraR = max(farU, W) * (1.18 + CGFloat(breath) * 0.05 + CGFloat(pulseEnergy) * 0.14)
        ctx.fill(
            Path(ellipseIn: CGRect(x: focalCenter.x - auraR, y: focalCenter.y - auraR, width: auraR * 2, height: auraR * 2)),
            with: .radialGradient(
                Gradient(colors: [
                    accent.opacity(0.14 + breath * 0.04 + pulseEnergy * 0.16),
                    p.accentBlue.opacity(0.08 + pulseEnergy * 0.10),
                    Color.clear
                ]),
                center: focalCenter,
                startRadius: 12,
                endRadius: auraR
            )
        )

        // 1. Contact Drop Shadow
        ctx.drawLayer { shadowLayer in
            shadowLayer.translateBy(x: 2.5, y: 6.5)
            shadowLayer.fill(silhouette, with: .color(Color.black.opacity(0.42)))
        }

        // 2. Sculpted Carved Guitar Body Fill (Flame/Sunburst Lacquer + Dream-Silk Sheen)
        ctx.fill(
            silhouette,
            with: .radialGradient(
                Gradient(colors: [
                    luth.soundboard.opacity(0.95),
                    luth.soundboardEdge.opacity(0.94),
                    luth.ebonyDark.opacity(0.98)
                ]),
                center: pt(farU * 0.42, 0),
                startRadius: 16,
                endRadius: max(farU, W) * 1.12
            )
        )

        // Interior satin highlight & subtle carved-top contour
        ctx.drawLayer { sheen in
            sheen.clip(to: silhouette)
            sheen.fill(
                silhouette,
                with: .linearGradient(
                    Gradient(colors: [Color.white.opacity(0.20 + breath * 0.04), Color.clear, Color.black.opacity(0.26)]),
                    startPoint: pt(-20, -W),
                    endPoint: pt(farU, W)
                )
            )
        }
        ctx.stroke(silhouette, with: .color(accent.opacity(0.84 + pulseEnergy * 0.14)), lineWidth: 1.7)
        ctx.stroke(silhouette, with: .color(Color.white.opacity(0.22)), lineWidth: 0.7)

        // 3. Floating Geometric Accents
        for (ap, ac) in floatingAccents {
            ctx.fill(ap, with: .color(ac.opacity(0.16)))
            ctx.stroke(ap, with: .color(ac.opacity(0.68)), lineWidth: 1.1)
        }

        // 4. Carved Bevels / Purfling / Speedlines
        for (bp, bc, bw) in carvedBevels {
            ctx.stroke(bp, with: .color(bc), style: StrokeStyle(lineWidth: bw, lineCap: .round))
        }

        // 5. Archtop / Semi-Hollow Sound Apertures (F-holes / Saz Slits)
        for hole in soundHoles {
            ctx.fill(hole, with: .color(Color(hex: 0x060403, alpha: 0.90)))
            ctx.stroke(hole, with: .color(accent.opacity(0.70)), lineWidth: 1.15)
        }

        // 6. Sculptural Guitar Pickups & Tone/Volume Control Knobs
        drawGuitarPickupsAndControls(
            ctx: &ctx,
            style: pickupStyle,
            pt: pt,
            farU: farU,
            hE: hE,
            W: W,
            rosetteU: body.rosetteU,
            palette: p,
            pulseEnergy: pulseEnergy
        )
    }

    // MARK: - Guitar Body Geometry Builders

    private enum GuitarPickupStyle {
        case dualHumbucker
        case dualRail
        case slantedModern
        case floatingJazz
    }

    private static func makeDoubleCutGuitarPath(
        pt: (CGFloat, CGFloat) -> CGPoint,
        farU: CGFloat,
        hE: CGFloat,
        W: CGFloat,
        upperHornReach: CGFloat,
        lowerHornReach: CGFloat,
        waistPinch: CGFloat
    ) -> Path {
        var path = Path()
        path.move(to: pt(0, -hE * 0.90))
        // Upper carved horn
        path.addCurve(to: pt(-upperHornReach, -W * 0.76), control1: pt(-6, -hE * 1.18), control2: pt(-upperHornReach * 0.65, -W * 0.56))
        path.addCurve(to: pt(farU * 0.34, -W * 0.88), control1: pt(-upperHornReach * 0.92, -W * 1.06), control2: pt(16, -W * 1.06))
        // Upper waist -> rear bout
        path.addCurve(to: pt(farU * 1.04, -W * 0.56), control1: pt(farU * 0.56, -W * waistPinch), control2: pt(farU * 0.92, -W * 1.04))
        path.addCurve(to: pt(farU * 1.04, W * 0.56), control1: pt(farU * 1.12, -W * 0.22), control2: pt(farU * 1.12, W * 0.22))
        // Lower bout -> waist -> lower horn
        path.addCurve(to: pt(farU * 0.34, W * 0.88), control1: pt(farU * 0.92, W * 1.04), control2: pt(farU * 0.56, W * waistPinch))
        path.addCurve(to: pt(-lowerHornReach, W * 0.72), control1: pt(16, W * 1.04), control2: pt(-lowerHornReach * 0.86, W * 0.98))
        path.addCurve(to: pt(0, hE * 0.90), control1: pt(-lowerHornReach * 0.52, W * 0.52), control2: pt(-4, hE * 1.12))
        path.closeSubpath()
        return path
    }

    private static func makeSingleCutArchtopPath(
        pt: (CGFloat, CGFloat) -> CGPoint,
        farU: CGFloat,
        hE: CGFloat,
        W: CGFloat,
        hornReach: CGFloat,
        upperBout: CGFloat,
        lowerBout: CGFloat
    ) -> Path {
        var path = Path()
        path.move(to: pt(0, -hE * 0.92))
        // Full rounded upper archtop shoulder
        path.addCurve(to: pt(farU * 0.42, -W * upperBout), control1: pt(-10, -W * 0.82), control2: pt(14, -W * upperBout))
        path.addCurve(to: pt(farU * 1.05, -W * 0.54), control1: pt(farU * 0.74, -W * upperBout), control2: pt(farU * 1.02, -W * 0.96))
        path.addCurve(to: pt(farU * 1.05, W * 0.58), control1: pt(farU * 1.12, -W * 0.16), control2: pt(farU * 1.12, W * 0.20))
        path.addCurve(to: pt(farU * 0.32, W * lowerBout), control1: pt(farU * 0.98, W * 1.06), control2: pt(farU * 0.64, W * lowerBout))
        // Florentine / Venetian lower cutaway horn
        path.addCurve(to: pt(-hornReach, W * 0.68), control1: pt(12, W * 0.98), control2: pt(-hornReach * 0.85, W * 0.92))
        path.addCurve(to: pt(0, hE * 0.92), control1: pt(-hornReach * 0.45, W * 0.50), control2: pt(-2, hE * 1.08))
        path.closeSubpath()
        return path
    }

    private static func makeOffsetGuitarPath(
        pt: (CGFloat, CGFloat) -> CGPoint,
        farU: CGFloat,
        hE: CGFloat,
        W: CGFloat,
        upperSkew: CGFloat,
        lowerSkew: CGFloat
    ) -> Path {
        var path = Path()
        path.move(to: pt(0, -hE * 0.90))
        path.addCurve(to: pt(upperSkew, -W * 0.82), control1: pt(upperSkew * 0.25, -W * 0.64), control2: pt(upperSkew * 0.75, -W * 0.68))
        path.addCurve(to: pt(farU * 1.04, -W * 0.66), control1: pt(upperSkew * 0.6, -W * 1.16), control2: pt(farU * 0.82, -W * 1.12))
        path.addCurve(to: pt(farU * 1.06, W * 0.52), control1: pt(farU * 1.14, -W * 0.28), control2: pt(farU * 1.16, W * 0.14))
        path.addCurve(to: pt(lowerSkew, W * 0.88), control1: pt(farU * 0.88, W * 1.08), control2: pt(farU * 0.46, W * 1.08))
        path.addCurve(to: pt(0, hE * 0.90), control1: pt(lowerSkew * 0.4, W * 0.76), control2: pt(2, hE * 1.05))
        path.closeSubpath()
        return path
    }

    private static func makeClassicFHoles(pt: (CGFloat, CGFloat) -> CGPoint, farU: CGFloat, W: CGFloat, sway: CGFloat) -> [Path] {
        var holes: [Path] = []
        for sgn: CGFloat in [-1, 1] {
            let vy = sgn * W * 0.66
            var f = Path()
            f.move(to: pt(farU * 0.18, vy - sgn * 8 * sway))
            f.addCurve(to: pt(farU * 0.86, vy + sgn * 10 * sway), control1: pt(farU * 0.42, vy - sgn * 22 * sway), control2: pt(farU * 0.62, vy + sgn * 24 * sway))
            f.addCurve(to: pt(farU * 0.18, vy - sgn * 8 * sway), control1: pt(farU * 0.64, vy + sgn * 14 * sway), control2: pt(farU * 0.44, vy - sgn * 12 * sway))
            f.closeSubpath()
            holes.append(f)
        }
        return holes
    }

    private static func makeSymmetricCrescentSlits(pt: (CGFloat, CGFloat) -> CGPoint, farU: CGFloat, W: CGFloat) -> [Path] {
        var holes: [Path] = []
        for sgn: CGFloat in [-1, 1] {
            let vy = sgn * W * 0.66
            var c = Path()
            c.move(to: pt(farU * 0.20, vy))
            c.addQuadCurve(to: pt(farU * 0.84, vy + sgn * 4), control: pt(farU * 0.52, vy + sgn * 22))
            c.addQuadCurve(to: pt(farU * 0.20, vy), control: pt(farU * 0.52, vy + sgn * 9))
            c.closeSubpath()
            holes.append(c)
        }
        return holes
    }

    private static func makeSazLeafFHoles(pt: (CGFloat, CGFloat) -> CGPoint, farU: CGFloat, W: CGFloat) -> [Path] {
        var holes: [Path] = []
        for sgn: CGFloat in [-1, 1] {
            let vy = sgn * W * 0.64
            var leaf = Path()
            leaf.move(to: pt(farU * 0.16, vy - sgn * 4))
            leaf.addCurve(to: pt(farU * 0.88, vy + sgn * 8), control1: pt(farU * 0.42, vy - sgn * 18), control2: pt(farU * 0.68, vy + sgn * 22))
            leaf.addCurve(to: pt(farU * 0.16, vy - sgn * 4), control1: pt(farU * 0.64, vy + sgn * 6), control2: pt(farU * 0.38, vy - sgn * 6))
            leaf.closeSubpath()
            holes.append(leaf)
        }
        return holes
    }

    private static func drawGuitarPickupsAndControls(
        ctx: inout GraphicsContext,
        style: GuitarPickupStyle,
        pt: (CGFloat, CGFloat) -> CGPoint,
        farU: CGFloat,
        hE: CGFloat,
        W: CGFloat,
        rosetteU: CGFloat,
        palette p: SayrPalette,
        pulseEnergy: Double
    ) {
        let accent = p.luthier.rosetteRing
        let pickupH = hE * 1.56
        let puXs: [CGFloat]
        switch style {
        case .floatingJazz:
            puXs = [farU * 0.26]
        case .dualHumbucker, .dualRail, .slantedModern:
            puXs = [farU * 0.26, farU * 0.66]
        }

        for (idx, u) in puXs.enumerated() {
            let slant: CGFloat = (style == .slantedModern && idx == 1) ? 8.0 : 0.0
            let w: CGFloat = (style == .dualRail) ? 16.0 : 22.0
            var box = Path()
            box.move(to: pt(u - w * 0.5 + slant, -pickupH * 0.5))
            box.addLine(to: pt(u + w * 0.5 + slant, -pickupH * 0.5))
            box.addLine(to: pt(u + w * 0.5 - slant, pickupH * 0.5))
            box.addLine(to: pt(u - w * 0.5 - slant, pickupH * 0.5))
            box.closeSubpath()

            ctx.fill(box, with: .color(Color(hex: 0x0A0807, alpha: 0.88)))
            ctx.stroke(box, with: .color(accent.opacity(0.72 + pulseEnergy * 0.20)), lineWidth: 1.25)

            if style == .dualRail {
                for off: CGFloat in [-3.5, 3.5] {
                    var rail = Path()
                    rail.move(to: pt(u + off, -pickupH * 0.42))
                    rail.addLine(to: pt(u + off, pickupH * 0.42))
                    ctx.stroke(rail, with: .color(p.luthier.sadaf.opacity(0.82)), lineWidth: 1.8)
                }
            } else {
                // 6 magnetic pole-pieces
                for k in 0..<6 {
                    let frac = CGFloat(k) / 5.0 - 0.5
                    let v = frac * pickupH * 0.78
                    let uOff = slant * (-frac * 2.0)
                    let pole = pt(u + uOff, v)
                    ctx.fill(Path(ellipseIn: CGRect(x: pole.x - 2.3, y: pole.y - 2.3, width: 4.6, height: 4.6)), with: .color(accent.opacity(0.88)))
                }
            }
        }

        // Knurled Volume & Tone Brass Control Knobs on lower bout
        let knobs: [CGPoint] = [
            pt(farU * 0.54, W * 0.64),
            pt(farU * 0.74, W * 0.56)
        ]
        for kPt in knobs {
            let r: CGFloat = 9.0
            ctx.fill(Path(ellipseIn: CGRect(x: kPt.x - r, y: kPt.y - r, width: r * 2, height: r * 2)), with: .radialGradient(Gradient(colors: [p.luthier.ebonyLight, p.luthier.ebonyDark]), center: kPt, startRadius: 1, endRadius: r))
            ctx.stroke(Path(ellipseIn: CGRect(x: kPt.x - r, y: kPt.y - r, width: r * 2, height: r * 2)), with: .color(accent.opacity(0.78)), lineWidth: 1.2)
            ctx.fill(Path(ellipseIn: CGRect(x: kPt.x - 2.4, y: kPt.y - 2.4, width: 4.8, height: 4.8)), with: .color(accent.opacity(0.85)))
        }

        // Clickable Acoustic Resonance Focal Core at rosetteU
        let focalPt = pt(rosetteU, 0)
        let coreR: CGFloat = 4.2 + CGFloat(pulseEnergy) * 2.4
        ctx.fill(
            Path(ellipseIn: CGRect(x: focalPt.x - coreR, y: focalPt.y - coreR, width: coreR * 2, height: coreR * 2)),
            with: .radialGradient(Gradient(colors: [Color(hex: 0xFFFDF8), accent, Color.clear]), center: focalPt, startRadius: 0.4, endRadius: coreR)
        )
    }
}
