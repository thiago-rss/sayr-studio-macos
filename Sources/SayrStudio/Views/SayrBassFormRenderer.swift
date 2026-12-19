import Foundation
import SwiftUI

// MARK: - 16 Post-Skeuomorphic Dream-Matter Bass & Contrabaixo (3/4 & 4/4) Forms for Sayr BassLab
// Built with the exact "portals, smoke and mirrors" dream-matter language of SayrArtisticFormRenderer
// (Oud Visualizer): translucent levitating etherealWings, flowing dream-silk lacquer currents,
// counter-phase glass planes, dark-crystal voidCutouts, 3-layer luminous energyRibbons,
// twinkling constellationNodes, volumetric acoustic portals, and the 16 sculpted tuning jewels —
// differentiated into long-scale tectonic bass silhouettes (extended upper cantilever horn + deep
// lower cutaway) and deconstructed orchestral double-bass chambers (3/4 agile vs. 4/4 grand double-tier).

public enum SayrBassFormRenderer {

    // MARK: - 1. Open-Headstock & Sculptural Scroll Tuner Coordinates (4 / 5 / 6 Strings)

    public static func computeBassTuners(
        formId: String,
        instrument: BassInstrumentKind,
        nutX: CGFloat,
        centerY: CGFloat,
        stringNutYs: [CGFloat]
    ) -> [CGPoint] {
        let count = max(1, stringNutYs.count)
        let opt = SayrArtisticFormCatalog.option(for: formId)
        let openAxis = nutX - 8.0
        let availAxis = max(118.0, nutX - 24.0)

        if instrument.isAcousticUpright {
            // Classical / Orchestral Open Pegbox (balanced 2+2 or 3+2 for 5c 4/4, strict top-to-bottom order, zero crossing)
            let topCount = (count + 1) / 2
            let botCount = max(1, count - topCount)
            let spanScale: CGFloat = instrument.isFullConcert44 ? 1.07 : 1.0
            return (0..<count).map { idx in
                let isTop = idx < topCount
                // Outer strings (1ª / lowest) stop closer to nut & wider; inner strings travel deeper along the pegbox
                let depthIdx = isTop ? idx : (count - 1 - idx)
                let sideCount = isTop ? topCount : botCount
                let stepU: CGFloat = (count >= 5 ? 28.0 : 36.0) * spanScale
                let u = 42.0 + CGFloat(depthIdx) * stepU
                let openRel = stringNutYs[idx] - centerY
                let spread: CGFloat = (opt.id == "artdeco" || opt.id == "egyptian" || opt.id == "khatam") ? 1.34 : 1.26
                let minSideV: CGFloat = sideCount >= 3 ? 22.0 : 28.0
                let rawV = openRel * spread
                let v = isTop ? min(-minSideV, rawV) : max(minSideV, rawV)
                return CGPoint(x: openAxis - u, y: centerY + v)
            }
        }

        // Electric & Fretless Bass Open-Headstock Topologies
        // Every theme preserves strict top-to-bottom vertical monotonicity (zero string crossing, immediate 1-to-1 string legibility).
        let half = max(0.5, CGFloat(count - 1) / 2.0)
        return (0..<count).map { idx in
            let openRel = stringNutYs[idx] - centerY
            let norm = (CGFloat(idx) - half) / half

            switch opt.id {
            case "vanguarda", "bauhaus", "ukiyoe", "kufic":
                // Asymmetric cantilevered cascade: upper strings extend along the longer upper wing,
                // lower strings step cleanly along the counter-balanced lower terrace — never all in one direction.
                let topCount = (count + 1) / 2
                let isTop = idx < topCount
                let sideCount = max(1, isTop ? topCount : (count - topCount))
                let localIdx = isTop ? idx : (idx - topCount)
                let frac = sideCount > 1 ? CGFloat(localIdx) / CGFloat(sideCount - 1) : 0.5
                let u: CGFloat
                if isTop {
                    // Upper cantilever sweeps farther left (outermost 1ª string farthest or staggered cleanly)
                    let t = (opt.id == "bauhaus" || opt.id == "ukiyoe") ? (1.0 - frac) : frac
                    u = availAxis * (0.42 + 0.48 * t)
                } else {
                    // Lower counter-terrace stays closer to the nut for unmistakable asymmetric balance
                    let t = (opt.id == "bauhaus" || opt.id == "ukiyoe") ? frac : (1.0 - frac)
                    u = availAxis * (0.28 + 0.38 * t)
                }
                let v = openRel * 1.24
                return CGPoint(x: openAxis - u, y: centerY + v)

            case "arabesque", "artnouveau", "baroque":
                // Swept orbital / whiplash open crescent
                let u = availAxis * (0.54 + 0.28 * sin(norm * 1.42) + 0.10 * abs(norm))
                let v = openRel * 1.24
                return CGPoint(x: openAxis - u, y: centerY + v)

            case "artdeco", "egyptian", "khatam":
                // Stepped chevron / faceted wing 2+2 / 3+2 / 3+3
                let topCount = (count + 1) / 2
                let isTop = idx < topCount
                let rank = isTop ? idx : (count - 1 - idx)
                let perSide = max(1, isTop ? topCount : (count - topCount))
                let frac = perSide > 1 ? CGFloat(rank) / CGFloat(perSide - 1) : 0.5
                let u = availAxis * (0.32 + 0.58 * frac)
                let v = openRel * 1.28
                return CGPoint(x: openAxis - u, y: centerY + v)

            default:
                // Open symmetrical lyre / ogival / totem 2+2 / 3+2 / 3+3
                let u = availAxis * (0.36 + 0.52 * pow(abs(norm), 0.95))
                let v = openRel * 1.26
                return CGPoint(x: openAxis - u, y: centerY + v)
            }
        }
    }

    // MARK: - 2. 16 Open-Air Dream-Matter Bass Headstocks & Upright Sculptural Scrolls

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
        openStringStates: [SayrOpenStringScaleState] = [],
        colorblindActive: Bool = false,
        isLeftHanded: Bool = false,
        drawLabel: (inout GraphicsContext, String, Font, Color, CGPoint) -> Void
    ) {
        let opt = SayrArtisticFormCatalog.option(for: formId)
        let luth = p.luthier
        let openAxis = nutX - 8.0
        let A = max(118.0, nutX - 24.0)
        let H = nutHH
        let accent = luth.rosetteRing
        let eye = luth.inlayStripe
        let collar = luth.pegCollar
        let pt: (CGFloat, CGFloat) -> CGPoint = { CGPoint(x: openAxis - $0, y: centerY + $1) }

        var mainD = Path()
        var fillOpacity: Double = 0.66
        var accentLayers: [(Path, Color, Double, Bool)] = []
        var extraCircles: [(CGPoint, CGFloat, Color?, Color?, Double)] = []

        if instrument.isAcousticUpright {
            // Deconstructed Open-Air Upright Pegbox & Levitating Thematic Scroll Volute
            let is44 = instrument.isFullConcert44
            let scScale: CGFloat = is44 ? 1.12 : 1.0
            let scrollCenter = pt(A * 0.90, 0)

            // Slender open-air sculptural pegbox ribs converging toward the floating volute
            mainD.move(to: pt(0, -H * 0.86))
            mainD.addCurve(to: pt(A * 0.78, -H * 0.36 * scScale), control1: pt(A * 0.30, -H * 1.02), control2: pt(A * 0.62, -H * 0.72))
            mainD.addCurve(to: pt(A * 0.98, 0), control1: pt(A * 0.92, -H * 0.42 * scScale), control2: pt(A * 1.02, -H * 0.16))
            mainD.addCurve(to: pt(A * 0.78, H * 0.36 * scScale), control1: pt(A * 1.02, H * 0.16), control2: pt(A * 0.92, H * 0.42 * scScale))
            mainD.addCurve(to: pt(0, H * 0.86), control1: pt(A * 0.62, H * 0.72), control2: pt(A * 0.30, H * 1.02))
            mainD.addCurve(to: pt(A * 0.48, 0), control1: pt(A * 0.28, H * 0.50), control2: pt(A * 0.44, H * 0.22))
            mainD.addCurve(to: pt(0, -H * 0.86), control1: pt(A * 0.44, -H * 0.22), control2: pt(A * 0.28, -H * 0.50))
            mainD.closeSubpath()
            fillOpacity = 0.64

            // Thematic carved/floating scroll volute ornament
            switch opt.id {
            case "artdeco", "kufic", "bauhaus", "vanguarda":
                // Architectural stepped / geometric floating scroll finial
                let s: CGFloat = 24.0 * scScale
                let r1 = CGRect(x: scrollCenter.x - s * 0.5, y: scrollCenter.y - s * 0.5, width: s, height: s)
                accentLayers.append((Path(roundedRect: r1, cornerRadius: 2.5), accent.opacity(0.76), 1.35, false))
                accentLayers.append((Path(roundedRect: r1.insetBy(dx: 5, dy: 5), cornerRadius: 1.5), eye.opacity(0.72), 1.0, false))
                if is44 {
                    extraCircles.append((scrollCenter, s * 0.72, nil, accent.opacity(0.45), 0.9))
                }

            case "arabesque", "safavid", "zellij", "khatam":
                // Orbital 8-point astrolabe nebula volute
                extraCircles.append((scrollCenter, 17.0 * scScale, accent.opacity(0.14), accent.opacity(0.74), 1.25))
                extraCircles.append((scrollCenter, 10.5 * scScale, nil, eye.opacity(0.68), 0.95))
                var star = Path()
                for k in 0..<16 {
                    let a = Double(k) * .pi / 8.0
                    let rad: CGFloat = (k % 2 == 0) ? 13.0 * scScale : 5.4 * scScale
                    let sp = CGPoint(x: scrollCenter.x + CGFloat(cos(a)) * rad, y: scrollCenter.y + CGFloat(sin(a)) * rad)
                    if k == 0 { star.move(to: sp) } else { star.addLine(to: sp) }
                }
                star.closeSubpath()
                accentLayers.append((star, eye.opacity(0.84), 1.0, false))

            case "ukiyoe":
                // Sumi-e wave crest with golden Kintsugi spiral
                var wave = Path()
                wave.move(to: pt(A * 0.14, -H * 0.64))
                wave.addCurve(to: scrollCenter, control1: pt(A * 0.52, -H * 0.84), control2: pt(A * 0.76, H * 0.42))
                accentLayers.append((wave, Color(hex: 0xF5C85B, alpha: 0.88), 1.75, false))
                extraCircles.append((scrollCenter, 14.5 * scScale, nil, Color(hex: 0xF5C85B, alpha: 0.72), 1.2))

            default:
                // Ethereal Baroque / Botanical / Solar spiral volute
                for (r, op) in [(17.5 * scScale, 0.72), (11.5 * scScale, 0.60), (5.5 * scScale, 0.82)] {
                    extraCircles.append((scrollCenter, r, nil, accent.opacity(op), 1.15))
                }
                var rib = Path()
                rib.move(to: pt(A * 0.18, -H * 0.70)); rib.addQuadCurve(to: scrollCenter, control: pt(A * 0.62, -H * 0.44))
                rib.addQuadCurve(to: pt(A * 0.18, H * 0.70), control: pt(A * 0.62, H * 0.44))
                accentLayers.append((rib, eye.opacity(0.60), 1.05, opt.id == "african"))
            }
        } else {
            // Open-Air Sculptural Electric & Fretless Bass Headstock (16 Themes)
            switch opt.id {
            case "vanguarda", "kufic", "bauhaus":
                // Cantilevered architectural long-scale bass blade
                mainD.move(to: pt(-2, -H * 0.90))
                mainD.addLine(to: pt(A * 1.04, -H * 1.24))
                mainD.addQuadCurve(to: pt(A * 0.36, H * 1.12), control: pt(A * 0.70, -H * 0.08))
                mainD.addLine(to: pt(-2, H * 0.88))
                mainD.addQuadCurve(to: pt(-2, -H * 0.90), control: pt(A * 0.24, 0))
                mainD.closeSubpath()
                fillOpacity = 0.58
                var beam = Path()
                beam.move(to: pt(A * 1.02, -H * 1.26)); beam.addLine(to: pt(A * 0.32, H * 1.16))
                accentLayers.append((beam, collar.opacity(0.92), 1.9, false))
                if opt.id == "bauhaus" {
                    extraCircles.append((pt(A * 0.56, -H * 0.22), H * 0.50, nil, accent.opacity(0.68), 1.2))
                }

            case "artdeco", "egyptian":
                // Streamline chevron / winged solar open bass headstock
                mainD.move(to: pt(A * 1.02, -H * 1.24))
                mainD.addLine(to: pt(A * 0.34, -H * 0.14))
                mainD.addLine(to: pt(A * 0.98, H * 1.20))
                mainD.addLine(to: pt(A * 0.70, H * 1.20))
                mainD.addLine(to: pt(A * 0.14, H * 0.14))
                mainD.addLine(to: pt(A * 0.14, -H * 0.14))
                mainD.addLine(to: pt(A * 0.72, -H * 1.24))
                mainD.closeSubpath()
                fillOpacity = 0.70
                var chev = Path()
                chev.move(to: pt(A * 0.88, -H * 1.14)); chev.addLine(to: pt(A * 0.28, 0)); chev.addLine(to: pt(A * 0.84, H * 1.12))
                accentLayers.append((chev, accent.opacity(0.66), 1.1, false))

            case "ukiyoe":
                // Sumi-e wave long-scale cantilever + golden Kintsugi vein
                mainD.move(to: pt(A * 1.06, -H * 1.22))
                mainD.addCurve(to: pt(A * 0.30, H * 1.14), control1: pt(A * 0.88, -H * 0.34), control2: pt(A * 0.64, H * 0.42))
                mainD.addCurve(to: pt(A * 0.74, -H * 0.44), control1: pt(A * 0.14, H * 1.02), control2: pt(A * 0.44, H * 0.28))
                mainD.addCurve(to: pt(A * 1.06, -H * 1.22), control1: pt(A * 0.88, -H * 0.76), control2: pt(A * 0.86, -H * 1.08))
                mainD.closeSubpath()
                fillOpacity = 0.68
                var gold = Path()
                gold.move(to: pt(A * 1.02, -H * 1.22))
                gold.addCurve(to: pt(A * 0.26, H * 1.16), control1: pt(A * 0.76, -H * 0.28), control2: pt(A * 0.60, H * 0.36))
                accentLayers.append((gold, Color(hex: 0xF5C85B, alpha: 0.88), 1.8, false))

            case "khatam", "zellij":
                // Faceted crystalline open diamond headstock
                mainD.move(to: pt(A * 0.14, -H * 0.92))
                mainD.addLine(to: pt(A * 0.64, -H * 1.24)); mainD.addLine(to: pt(A * 1.04, -H * 0.48))
                mainD.addLine(to: pt(A * 0.80, 0)); mainD.addLine(to: pt(A * 1.00, H * 0.52))
                mainD.addLine(to: pt(A * 0.60, H * 1.22)); mainD.addLine(to: pt(A * 0.14, H * 0.92))
                mainD.addLine(to: pt(A * 0.44, H * 0.44)); mainD.addLine(to: pt(A * 0.30, 0)); mainD.addLine(to: pt(A * 0.44, -H * 0.44))
                mainD.closeSubpath()
                fillOpacity = 0.68
                var dPath = Path()
                dPath.move(to: pt(A * 0.52, -H * 0.86)); dPath.addLine(to: pt(A * 0.80, 0)); dPath.addLine(to: pt(A * 0.52, H * 0.86)); dPath.addLine(to: pt(A * 0.38, 0)); dPath.closeSubpath()
                accentLayers.append((dPath, eye.opacity(0.76), 1.2, false))

            case "safavid", "tezhip":
                // Open ogival / tulip crest
                mainD.move(to: pt(A * 0.14, -H * 0.92))
                mainD.addCurve(to: pt(A * 1.06, 0), control1: pt(A * 0.56, -H * 1.24), control2: pt(A * 0.88, -H * 0.58))
                mainD.addCurve(to: pt(A * 0.14, H * 0.92), control1: pt(A * 0.88, H * 0.58), control2: pt(A * 0.56, H * 1.24))
                mainD.addCurve(to: pt(A * 0.58, 0), control1: pt(A * 0.44, H * 0.66), control2: pt(A * 0.54, H * 0.24))
                mainD.addCurve(to: pt(A * 0.14, -H * 0.92), control1: pt(A * 0.54, -H * 0.24), control2: pt(A * 0.44, -H * 0.66))
                mainD.closeSubpath()
                fillOpacity = 0.70

            case "arabesque":
                // Orbital crescent ribbon + astrolabe rings
                mainD.move(to: pt(A * 0.88, -H * 1.20))
                mainD.addCurve(to: pt(A * 0.96, H * 1.18), control1: pt(A * 0.40, -H * 0.62), control2: pt(A * 0.94, H * 0.34))
                mainD.addCurve(to: pt(A * 0.20, -H * 0.50), control1: pt(A * 0.72, H * 1.22), control2: pt(A * 0.64, H * 0.32))
                mainD.addCurve(to: pt(A * 0.88, -H * 1.20), control1: pt(A * 0.34, -H * 0.94), control2: pt(A * 0.62, -H * 1.20))
                mainD.closeSubpath()
                fillOpacity = 0.66
                extraCircles.append((pt(A * 0.60, 0), H * 0.86, nil, accent.opacity(0.54), 1.05))
                extraCircles.append((pt(A * 0.60, 0), H * 0.46, nil, eye.opacity(0.44), 0.85))

            default:
                // Swept open whiplash / lyre / crescent (artnouveau, baroque, iznik, mesopotamia, african)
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
        }

        // Translucent dream-matter ebony lacquer fill (identical refinement to Oud Visualizer)
        ctx.fill(
            mainD,
            with: .linearGradient(
                Gradient(colors: [
                    luth.ebonyLight.opacity(0.88 * fillOpacity + 0.10),
                    luth.ebony.opacity(0.76 * fillOpacity + 0.10),
                    luth.ebonyDark.opacity(0.64 * fillOpacity + 0.08)
                ]),
                startPoint: pt(0, -H),
                endPoint: pt(A, H)
            )
        )
        ctx.stroke(mainD, with: .color(accent.opacity(0.80)), lineWidth: 1.25)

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

        if instrument.isFullConcert44 {
            drawLabel(&ctx, "4/4", .system(size: 8.5, weight: .bold, design: .monospaced), collar.opacity(0.88), pt(A * 0.24, 0))
        }

        // Converging heavy-gauge strings + capstan anchors + 16 sculpted tuning jewels!
        let pegs = computeBassTuners(formId: opt.id, instrument: instrument, nutX: nutX, centerY: centerY, stringNutYs: stringNutYs)
        let nodeR: CGFloat = strings.count >= 6 ? 13.4 : 14.8

        for i in 0..<strings.count {
            let yNut = stringNutYs[i]
            let peg = pegs[i]
            let isHot = (i == activeIndex)
            let openState = i < openStringStates.count ? openStringStates[i] : nil
            let anchorPt = CGPoint(x: peg.x + nodeR * 0.72, y: yNut + (peg.y - yNut) * 0.84)

            var strPath = Path()
            strPath.move(to: CGPoint(x: nutX, y: yNut))
            strPath.addLine(to: CGPoint(x: openAxis, y: yNut))
            let midX = (openAxis + anchorPt.x) * 0.5
            strPath.addCurve(to: anchorPt, control1: CGPoint(x: midX, y: yNut), control2: CGPoint(x: midX, y: anchorPt.y))

            let baseLW = max(1.3, CGFloat(strings[i].gauge) * 0.68)
            if let st = openState, st.scaleActive {
                if st.isHarmonicallyActive && st.inFocus {
                    let gemCol = st.accentColor(luth: luth, palette: p)
                    ctx.stroke(strPath, with: .color(gemCol.opacity(0.28 * st.clarityOpacity)), lineWidth: baseLW + 2.8)
                    ctx.stroke(strPath, with: .color(isHot ? accent : gemCol.opacity(0.92 * st.clarityOpacity)), lineWidth: baseLW + 0.35)
                } else if st.inScale && !st.inFocus {
                    ctx.stroke(strPath, with: .color(isHot ? accent : luth.bassString.opacity(0.52)), lineWidth: baseLW)
                } else {
                    ctx.stroke(strPath, with: .color(isHot ? accent : luth.bassString.opacity(0.28)), lineWidth: max(1.0, baseLW * 0.85))
                }
            } else {
                ctx.stroke(strPath, with: .color(isHot ? accent : luth.bassString.opacity(0.84)), lineWidth: baseLW)
            }

            // Metal spindle + capstan
            let spindleAlpha: Double = (openState?.scaleActive == true && openState?.isHarmonicallyActive == false) ? 0.36 : 0.80
            var conn = Path()
            conn.move(to: anchorPt); conn.addLine(to: peg)
            ctx.stroke(conn, with: .color(collar.opacity(spindleAlpha)), style: StrokeStyle(lineWidth: 2.5, lineCap: .round))
            let capR: CGFloat = 3.0
            ctx.fill(Path(ellipseIn: CGRect(x: anchorPt.x - capR, y: anchorPt.y - capR, width: capR * 2, height: capR * 2)), with: .color(luth.ebonyDark))
            let capStroke: Color = {
                if let st = openState, st.isHarmonicallyActive && st.inFocus {
                    return st.accentColor(luth: luth, palette: p)
                }
                return Color(hex: 0xD89C46)
            }()
            ctx.stroke(Path(ellipseIn: CGRect(x: anchorPt.x - capR, y: anchorPt.y - capR, width: capR * 2, height: capR * 2)), with: .color(capStroke.opacity(spindleAlpha + 0.18)), lineWidth: 1.2)

            // Exact 16-theme sculpted tuning jewel from SayrArtisticFormRenderer
            SayrArtisticFormRenderer.drawArtisticTuningNode(
                ctx: &ctx,
                center: peg,
                radius: nodeR,
                formId: opt.id,
                palette: p,
                ordLabel: "\(i + 1)ª",
                noteLabel: strings[i].label,
                isHot: isHot,
                openState: openState,
                colorblindActive: colorblindActive,
                isLeftHanded: isLeftHanded
            )
        }
    }

    // MARK: - 3. 16 Dream-Matter Bass & Contrabaixo (3/4 & 4/4) Bodies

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
            drawUprightDreamChamber(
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
                time: now
            )
        } else {
            drawElectricDreamMonolith(
                ctx: &ctx,
                formId: formId,
                isFretless: instrument.isFretless,
                neckEndX: neckEndX,
                bridgeX: bridgeX,
                farX: farX,
                centerY: centerY,
                endHH: endHH,
                palette: p,
                pulseEnergy: pulseEnergy,
                time: now
            )
        }
    }

    // MARK: - 3A. Electric & Fretless Bass (16 Long-Scale Tectonic Dream-Matter Sculptures)

    private static func drawElectricDreamMonolith(
        ctx: inout GraphicsContext,
        formId: String,
        isFretless: Bool,
        neckEndX: CGFloat,
        bridgeX: CGFloat,
        farX: CGFloat,
        centerY: CGFloat,
        endHH: CGFloat,
        palette p: SayrPalette,
        pulseEnergy: Double,
        time: Double
    ) {
        let opt = SayrArtisticFormCatalog.option(for: formId)
        let luth = p.luthier
        let W: CGFloat = 152.0
        let farU = farX - neckEndX
        let bridgeU = bridgeX - neckEndX
        let body = SculpturalBodyFrame(
            dir: 1.0,
            axisOrigin: neckEndX,
            farAxis: farX,
            centerPerp: centerY,
            neckHalfEnd: endHH,
            maxHalfPerp: W,
            rosetteU: bridgeU - 24.0
        )
        let pt: (CGFloat, CGFloat) -> CGPoint = { body.pt($0, $1) }
        let accent = luth.rosetteRing
        let inlay = luth.inlayStripe
        let breath = 0.5 + 0.5 * sin(time * 0.52)
        let slowDrift = sin(time * 0.34)

        let sbGrad = Gradient(colors: [luth.soundboard, luth.soundboard, luth.soundboardEdge])
        let glassBGrad = Gradient(colors: [inlay.opacity(0.36), accent.opacity(0.24), luth.ebony.opacity(0.46)])
        let nebulaWingGrad = Gradient(colors: [
            p.accentBlue.opacity(0.24 + pulseEnergy * 0.14),
            accent.opacity(0.22 + pulseEnergy * 0.12),
            inlay.opacity(0.14),
            Color.clear
        ])

        var primaryD = Path()
        var planes: [(Path, Bool, Color?)] = []
        var etherealWings: [(Path, Color)] = []
        var voidCutouts: [(Path, Color)] = []
        var energyRibbons: [(Path, Color, Double)] = []
        var lines: [(Path, Color, Double, Bool)] = []
        var extraCircles: [(CGPoint, CGFloat, Color, Double, Bool)] = []
        var constellationNodes: [(CGPoint, CGFloat, Color)] = []

        // Distinct Long-Scale Bass Signature across all 16 themes:
        // Extended cantilevered upper wing-horn sweeping forward at |v| >= W*0.76 (zero neck collision)
        // paired with a deep asymmetric lower cutaway and low-gravity rear resonance monolith.
        switch opt.id {
        case "artdeco":
            primaryD.move(to: pt(-54, -W * 0.90))
            primaryD.addCurve(to: pt(farU * 1.02, -W * 0.88), control1: pt(12, -W * 1.24), control2: pt(farU * 0.72, -W * 1.18))
            primaryD.addLine(to: pt(farU * 0.98, -W * 0.46))
            primaryD.addCurve(to: pt(-54, -W * 0.90), control1: pt(farU * 0.64, -W * 0.62), control2: pt(4, -W * 0.72))
            primaryD.closeSubpath()
            var pBot = Path()
            pBot.move(to: pt(16, W * 0.86))
            pBot.addCurve(to: pt(farU * 1.02, W * 0.88), control1: pt(64, W * 1.18), control2: pt(farU * 0.82, W * 1.14))
            pBot.addLine(to: pt(farU * 0.98, W * 0.48))
            pBot.addCurve(to: pt(16, W * 0.86), control1: pt(farU * 0.72, W * 0.62), control2: pt(48, W * 0.66))
            pBot.closeSubpath()
            planes.append((pBot, true, accent))
            for sgn: CGFloat in [-1, 1] {
                var fin = Path()
                fin.move(to: pt(sgn < 0 ? -36 : 24, sgn * W * 1.12))
                fin.addLine(to: pt(farU * 1.06, sgn * W * 1.10)); fin.addLine(to: pt(farU * 1.00, sgn * W * 0.96))
                fin.addLine(to: pt(sgn < 0 ? -18 : 38, sgn * W * 1.00)); fin.closeSubpath()
                etherealWings.append((fin, accent))
                var speed = Path()
                speed.move(to: pt(sgn < 0 ? -20 : 20, sgn * W * 0.56)); speed.addLine(to: pt(farU * 1.06, sgn * W * 0.56))
                energyRibbons.append((speed, accent, 1.2))
            }

        case "vanguarda", "kufic":
            // Tectonic Architectural Monolith with long cantilevered upper lintel
            primaryD.move(to: pt(-56, -W * 0.96)); primaryD.addLine(to: pt(farU * 1.02, -W * 1.04))
            primaryD.addLine(to: pt(farU * 1.04, -W * 0.50)); primaryD.addLine(to: pt(24, -W * 0.56))
            primaryD.addLine(to: pt(-24, -W * 0.74)); primaryD.closeSubpath()
            var pBot = Path()
            pBot.move(to: pt(12, W * 0.86)); pBot.addLine(to: pt(farU * 1.02, W * 0.98))
            pBot.addLine(to: pt(farU * 1.04, W * 0.44)); pBot.addLine(to: pt(28, W * 0.54)); pBot.closeSubpath()
            planes.append((pBot, opt.id == "kufic", accent))
            var upperWing = Path()
            upperWing.move(to: pt(-34, -W * 1.18)); upperWing.addLine(to: pt(farU * 1.06, -W * 1.18))
            upperWing.addLine(to: pt(farU * 1.00, -W * 1.06)); upperWing.addLine(to: pt(-20, -W * 1.06)); upperWing.closeSubpath()
            etherealWings.append((upperWing, inlay))
            var diag = Path()
            diag.move(to: pt(-44, -W * 0.94)); diag.addCurve(to: pt(farU * 0.98, W * 0.96), control1: pt(farU * 0.36, -W * 0.30), control2: pt(farU * 0.62, W * 0.34))
            energyRibbons.append((diag, inlay, 1.45))
            constellationNodes.append((pt(-56, -W * 0.96), 3.6, accent))
            constellationNodes.append((pt(farU * 1.02, W * 0.98), 3.4, inlay))

        case "bauhaus":
            primaryD.move(to: pt(-48, -W * 0.96)); primaryD.addLine(to: pt(farU * 1.02, -W * 1.04))
            primaryD.addLine(to: pt(farU * 1.02, -W * 0.18)); primaryD.addQuadCurve(to: pt(-48, -W * 0.96), control: pt(farU * 0.32, -W * 0.38))
            primaryD.closeSubpath()
            var pBot = Path()
            pBot.move(to: pt(18, W * 0.46)); pBot.addCurve(to: pt(farU * 1.02, W * 1.02), control1: pt(farU * 0.50, W * 0.24), control2: pt(farU * 0.84, W * 0.48))
            pBot.addLine(to: pt(34, W * 1.08)); pBot.addCurve(to: pt(18, W * 0.46), control1: pt(12, W * 0.92), control2: pt(8, W * 0.64)); pBot.closeSubpath()
            planes.append((pBot, false, accent))
            var rod = Path()
            rod.move(to: pt(-40, -W * 1.04)); rod.addLine(to: pt(farU * 1.04, W * 1.04))
            energyRibbons.append((rod, accent, 1.75))
            extraCircles.append((pt(farU * 0.30, -W * 0.66), 24, accent.opacity(0.76), 1.4, false))
            constellationNodes.append((pt(farU * 0.30, -W * 0.66), 3.8, accent))

        case "ukiyoe":
            primaryD.move(to: pt(-56, -W * 0.92))
            primaryD.addCurve(to: pt(farU * 1.04, -W * 0.62), control1: pt(8, -W * 1.28), control2: pt(farU * 0.72, -W * 1.14))
            primaryD.addCurve(to: pt(-56, -W * 0.92), control1: pt(farU * 0.68, -W * 0.48), control2: pt(6, -W * 0.62))
            primaryD.closeSubpath()
            var pBot = Path()
            pBot.move(to: pt(14, W * 0.90))
            pBot.addCurve(to: pt(farU * 1.04, W * 0.48), control1: pt(52, W * 0.46), control2: pt(farU * 0.78, W * 0.28))
            pBot.addLine(to: pt(farU * 1.04, W * 1.08))
            pBot.addCurve(to: pt(14, W * 0.90), control1: pt(farU * 0.72, W * 1.14), control2: pt(48, W * 1.12))
            pBot.closeSubpath()
            planes.append((pBot, true, accent))
            var kintsugi = Path()
            kintsugi.move(to: pt(-48, -W * 0.88))
            kintsugi.addCurve(to: pt(bridgeU - 18, W * 0.14), control1: pt(14, -W * 0.56), control2: pt(bridgeU - 44, -14))
            kintsugi.addQuadCurve(to: pt(farU * 1.04, W * 0.92), control: pt(farU * 0.82, W * 0.58))
            energyRibbons.append((kintsugi, Color(hex: 0xF5C85B), 2.2))

        case "egyptian", "khatam":
            // Winged Faceted Prism Long-Horn Bass
            primaryD.move(to: pt(-58, -W * 0.88)); primaryD.addLine(to: pt(24, -W * 1.18)); primaryD.addLine(to: pt(farU * 0.86, -W * 0.96))
            primaryD.addLine(to: pt(farU * 0.96, -W * 0.42)); primaryD.addLine(to: pt(18, -W * 0.52)); primaryD.closeSubpath()
            var pBot = Path()
            pBot.move(to: pt(8, W * 0.82)); pBot.addLine(to: pt(34, W * 1.12)); pBot.addLine(to: pt(farU * 0.88, W * 0.92))
            pBot.addLine(to: pt(farU * 0.96, W * 0.42)); pBot.addLine(to: pt(24, W * 0.48)); pBot.closeSubpath()
            planes.append((pBot, true, accent))
            for sgn: CGFloat in [-1, 1] {
                var shard = Path()
                shard.move(to: pt(sgn < 0 ? -24 : 28, sgn * W * 1.12)); shard.addLine(to: pt(farU * 0.72, sgn * W * 1.24))
                shard.addLine(to: pt(farU * 1.08, sgn * W * 0.74)); shard.addLine(to: pt(farU * 0.58, sgn * W * 0.76)); shard.closeSubpath()
                etherealWings.append((shard, inlay))
                var rib = Path()
                rib.move(to: pt(sgn < 0 ? -48 : 28, sgn * W * 0.94)); rib.addLine(to: pt(farU * 1.06, 0))
                energyRibbons.append((rib, accent, 1.15))
            }

        case "baroque", "safavid", "iznik", "tezhip":
            // Single-Cut Boutique Neck-Through Dream-Matter Wings (sweeping upper arch + deep lower cutaway)
            primaryD.move(to: pt(-58, -W * 0.84))
            primaryD.addCurve(to: pt(farU * 1.04, -W * 0.48), control1: pt(6, -W * 1.28), control2: pt(farU * 0.72, -W * 1.20))
            primaryD.addCurve(to: pt(14, -W * 0.48), control1: pt(farU * 0.70, -W * 0.62), control2: pt(38, -W * 0.58))
            primaryD.closeSubpath()
            var pBot = Path()
            pBot.move(to: pt(6, W * 0.82))
            pBot.addCurve(to: pt(farU * 1.04, W * 0.52), control1: pt(48, W * 1.22), control2: pt(farU * 0.80, W * 1.14))
            pBot.addCurve(to: pt(24, W * 0.52), control1: pt(farU * 0.72, W * 0.66), control2: pt(48, W * 0.64))
            pBot.closeSubpath()
            planes.append((pBot, true, accent))
            for sgn: CGFloat in [-1, 1] {
                var wing = Path()
                wing.move(to: pt(sgn < 0 ? -24 : 24, sgn * W * 1.04))
                wing.addCurve(to: pt(farU * 1.08, sgn * W * 0.76), control1: pt(farU * 0.44, sgn * W * 1.30), control2: pt(farU * 0.86, sgn * W * 1.14))
                wing.addCurve(to: pt(sgn < 0 ? -24 : 24, sgn * W * 1.04), control1: pt(farU * 0.76, sgn * W * 0.86), control2: pt(32, sgn * W * 0.98))
                wing.closeSubpath()
                etherealWings.append((wing, opt.id == "iznik" ? p.accentBlue : accent))
            }
            var slit = Path()
            slit.move(to: pt(-10, -W * 0.78))
            slit.addQuadCurve(to: pt(farU * 0.78, -W * 0.68), control: pt(farU * 0.34, -W * 0.96))
            slit.addQuadCurve(to: pt(-10, -W * 0.78), control: pt(farU * 0.32, -W * 0.82))
            slit.closeSubpath()
            voidCutouts.append((slit, accent))

        default:
            // Sculpted Offset Long-Horn Orbital / Totem / Whiplash / Terraces / Zellij
            primaryD.move(to: pt(-54, -W * 0.88))
            primaryD.addCurve(to: pt(farU * 1.04, -W * 0.44), control1: pt(12, -W * 1.24), control2: pt(farU * 0.74, -W * 1.16))
            primaryD.addCurve(to: pt(18, -W * 0.48), control1: pt(farU * 0.74, -W * 0.56), control2: pt(42, -W * 0.64))
            primaryD.closeSubpath()
            var pBot = Path()
            pBot.move(to: pt(-8, W * 0.80))
            pBot.addCurve(to: pt(farU * 1.04, W * 0.50), control1: pt(38, W * 1.20), control2: pt(farU * 0.78, W * 1.14))
            pBot.addCurve(to: pt(24, W * 0.46), control1: pt(farU * 0.74, W * 0.60), control2: pt(48, W * 0.62))
            pBot.closeSubpath()
            planes.append((pBot, false, accent))
            var wing = Path()
            wing.move(to: pt(-30, -W * 1.08))
            wing.addCurve(to: pt(farU * 1.08, -W * 0.76), control1: pt(42, -W * 1.32), control2: pt(farU * 0.86, -W * 1.14))
            wing.addCurve(to: pt(-30, -W * 1.08), control1: pt(farU * 0.78, -W * 0.94), control2: pt(28, -W * 1.08))
            wing.closeSubpath()
            etherealWings.append((wing, inlay))
            var meridian = Path()
            meridian.move(to: pt(-38, -W * 0.86)); meridian.addCurve(to: pt(farU * 0.98, W * 0.84), control1: pt(bridgeU + 16, -W * 0.30), control2: pt(bridgeU - 24, W * 0.38))
            energyRibbons.append((meridian, accent, 1.35))
            extraCircles.append((pt(body.rosetteU, 0), W * 0.72, accent.opacity(0.46), 1.05, true))
            if opt.id == "african" {
                var scar = Path()
                scar.move(to: pt(-24, -W * 0.72)); scar.addQuadCurve(to: pt(farU * 0.88, -W * 0.64), control: pt(farU * 0.38, -W * 0.92))
                lines.append((scar, inlay.opacity(0.62), 1.2, true))
            }
            constellationNodes.append((pt(-54, -W * 0.88), 3.6, accent))
            constellationNodes.append((pt(farU * 1.04, W * 0.50), 3.2, inlay))
        }

        // Render the unified 6-Layer Dream-Matter Sculptural Stack
        SayrGuitarFormRenderer.renderDreamMatterLayers(
            ctx: &ctx,
            body: body,
            palette: p,
            primaryD: primaryD,
            primaryOpacity: 0.88,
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

        // Ethereal Sub-Bass Magnetic-Flux Slits (luminous non-skeuomorphic resonance filaments)
        let fluxUs: [CGFloat] = isFretless ? [bridgeU - 42] : [bridgeU - 56, bridgeU - 24]
        let fluxH = endHH * 0.84
        for (idx, ux) in fluxUs.enumerated() {
            let shimmer = 0.5 + 0.5 * sin(time * 0.95 + Double(idx) * 2.1)
            var slit = Path()
            slit.move(to: pt(ux, -fluxH))
            slit.addQuadCurve(to: pt(ux, fluxH), control: pt(ux + (idx == 0 ? -4 : 4), 0))
            ctx.stroke(slit, with: .color((isFretless ? p.micro : accent).opacity(0.22 + shimmer * 0.14 + pulseEnergy * 0.26)), style: StrokeStyle(lineWidth: 5.0, lineCap: .round))
            ctx.stroke(slit, with: .color(inlay.opacity(0.62 + shimmer * 0.16 + pulseEnergy * 0.22)), style: StrokeStyle(lineWidth: 1.25, lineCap: .round))
        }

        // Sleek Floating Obsidian & Brass Tension Bridge Bar (where wound strings anchor cleanly)
        let brRect = CGRect(x: bridgeX - 5.5, y: centerY - endHH * 0.90, width: 11.0, height: endHH * 1.80)
        ctx.fill(
            Path(roundedRect: brRect, cornerRadius: 4.5),
            with: .linearGradient(
                Gradient(colors: [luth.ebonyDark.opacity(0.94), luth.ebonyLight.opacity(0.88), accent.opacity(0.54)]),
                startPoint: CGPoint(x: brRect.minX, y: brRect.midY),
                endPoint: CGPoint(x: brRect.maxX, y: brRect.midY)
            )
        )
        ctx.stroke(Path(roundedRect: brRect, cornerRadius: 4.5), with: .color(accent.opacity(0.84)), lineWidth: 1.0)

        // Deep Sub-Bass Resonance Portal
        SayrArtisticFormRenderer.drawArtisticAcousticFocal(
            ctx: &ctx,
            formId: opt.id,
            palette: p,
            body: body,
            focalRadius: 34.0,
            pulseEnergy: pulseEnergy,
            time: time
        )
    }

    // MARK: - 3B. Contrabaixo Acústico 3/4 & 4/4 (16 Deconstructed Orchestral Dream-Matter Chambers)

    private static func drawUprightDreamChamber(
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
        time: Double
    ) {
        let opt = SayrArtisticFormCatalog.option(for: formId)
        let luth = p.luthier
        // 4/4 Orquestral has a visibly grander symphonic span & double-tier cantilevered wings
        let W: CGFloat = isFull44 ? 166.0 : 148.0
        let farEdge = farX + (isFull44 ? 6.0 : 0.0)
        let farU = farEdge - neckEndX
        let bridgeU = bridgeX - neckEndX
        let body = SculpturalBodyFrame(
            dir: 1.0,
            axisOrigin: neckEndX,
            farAxis: farEdge,
            centerPerp: centerY,
            neckHalfEnd: endHH,
            maxHalfPerp: W,
            rosetteU: bridgeU - 14.0
        )
        let pt: (CGFloat, CGFloat) -> CGPoint = { body.pt($0, $1) }
        let accent = luth.rosetteRing
        let inlay = luth.inlayStripe
        let breath = 0.5 + 0.5 * sin(time * 0.45)
        let slowDrift = sin(time * 0.30)

        let sbGrad = Gradient(colors: [luth.soundboard, luth.soundboard, luth.soundboardEdge])
        let glassBGrad = Gradient(colors: [inlay.opacity(0.38), accent.opacity(0.24), luth.ebony.opacity(0.48)])
        let nebulaWingGrad = Gradient(colors: [
            p.accentBlue.opacity(0.24 + pulseEnergy * 0.14),
            accent.opacity(0.24 + pulseEnergy * 0.14),
            inlay.opacity(0.14),
            Color.clear
        ])

        var primaryD = Path()
        var planes: [(Path, Bool, Color?)] = []
        var etherealWings: [(Path, Color)] = []
        var voidCutouts: [(Path, Color)] = []
        var energyRibbons: [(Path, Color, Double)] = []
        let lines: [(Path, Color, Double, Bool)] = []
        var extraCircles: [(CGPoint, CGFloat, Color, Double, Bool)] = []
        var constellationNodes: [(CGPoint, CGFloat, Color)] = []

        // Deconstructed Orchestral C-Bout Wings flanking the bridge in negative space (16 Themes)
        let shoulderStart: CGFloat = isFull44 ? -66.0 : -46.0
        switch opt.id {
        case "artdeco", "mesopotamia":
            // Stepped Ziggurat / Streamline Orchestral Shoulders
            primaryD.move(to: pt(shoulderStart, -W * 0.78)); primaryD.addLine(to: pt(12, -W * 1.06)); primaryD.addLine(to: pt(farU * 1.02, -W * 0.94))
            primaryD.addLine(to: pt(farU * 0.98, -W * 0.52)); primaryD.addLine(to: pt(24, -W * 0.62)); primaryD.addLine(to: pt(shoulderStart + 20, -W * 0.58)); primaryD.closeSubpath()
            var botWing = Path()
            botWing.move(to: pt(shoulderStart, W * 0.78)); botWing.addLine(to: pt(12, W * 1.06)); botWing.addLine(to: pt(farU * 1.02, W * 0.94))
            botWing.addLine(to: pt(farU * 0.98, W * 0.52)); botWing.addLine(to: pt(24, W * 0.62)); botWing.addLine(to: pt(shoulderStart + 20, W * 0.58)); botWing.closeSubpath()
            planes.append((botWing, true, accent))

        case "vanguarda", "kufic", "bauhaus", "khatam":
            // Architectural Chamfered / Faceted Concert Chamber Monoliths
            primaryD.move(to: pt(shoulderStart, -W * 0.80)); primaryD.addLine(to: pt(20, -W * 1.08)); primaryD.addLine(to: pt(farU * 1.04, -W * 0.86))
            primaryD.addLine(to: pt(farU * 0.94, -W * 0.44)); primaryD.addLine(to: pt(16, -W * 0.56)); primaryD.closeSubpath()
            var botWing = Path()
            botWing.move(to: pt(shoulderStart, W * 0.80)); botWing.addLine(to: pt(20, W * 1.08)); botWing.addLine(to: pt(farU * 1.04, W * 0.86))
            botWing.addLine(to: pt(farU * 0.94, W * 0.44)); botWing.addLine(to: pt(16, W * 0.56)); botWing.closeSubpath()
            planes.append((botWing, opt.id != "vanguarda", accent))
            var diag = Path()
            diag.move(to: pt(shoulderStart + 10, -W * 0.86)); diag.addLine(to: pt(farU * 0.96, W * 0.88))
            energyRibbons.append((diag, inlay, 1.35))

        case "baroque", "safavid", "tezhip", "artnouveau":
            // Violin-Cornered Carved C-Bout Concert Wings (suspended sculptural S-arcs)
            primaryD.move(to: pt(shoulderStart, -W * 0.76))
            primaryD.addCurve(to: pt(16, -W * 1.02), control1: pt(shoulderStart + 22, -W * 0.98), control2: pt(-8, -W * 1.08))
            primaryD.addQuadCurve(to: pt(48, -W * 0.88), control: pt(34, -W * 1.02)) // Sculptural C-bout corner
            primaryD.addCurve(to: pt(farU * 1.04, -W * 0.72), control1: pt(farU * 0.54, -W * 1.12), control2: pt(farU * 0.86, -W * 1.04))
            primaryD.addCurve(to: pt(20, -W * 0.52), control1: pt(farU * 0.72, -W * 0.54), control2: pt(48, -W * 0.62))
            primaryD.closeSubpath()
            var botWing = Path()
            botWing.move(to: pt(shoulderStart, W * 0.76))
            botWing.addCurve(to: pt(16, W * 1.02), control1: pt(shoulderStart + 22, W * 0.98), control2: pt(-8, W * 1.08))
            botWing.addQuadCurve(to: pt(48, W * 0.88), control: pt(34, W * 1.02))
            botWing.addCurve(to: pt(farU * 1.04, W * 0.72), control1: pt(farU * 0.54, W * 1.12), control2: pt(farU * 0.86, W * 1.04))
            botWing.addCurve(to: pt(20, W * 0.52), control1: pt(farU * 0.72, W * 0.54), control2: pt(48, W * 0.62))
            botWing.closeSubpath()
            planes.append((botWing, true, accent))

        default:
            // Classical Gamba-Shouldered Levitating Chamber Arcs (arabesque, iznik, african, egyptian, ukiyoe, zellij)
            primaryD.move(to: pt(shoulderStart, -W * 0.74))
            primaryD.addCurve(to: pt(farU * 1.04, -W * 0.64), control1: pt(8, -W * 1.18), control2: pt(farU * 0.72, -W * 1.16))
            primaryD.addCurve(to: pt(14, -W * 0.48), control1: pt(farU * 0.70, -W * 0.52), control2: pt(42, -W * 0.62))
            primaryD.closeSubpath()
            var botWing = Path()
            botWing.move(to: pt(shoulderStart, W * 0.74))
            botWing.addCurve(to: pt(farU * 1.04, W * 0.64), control1: pt(8, W * 1.18), control2: pt(farU * 0.72, W * 1.16))
            botWing.addCurve(to: pt(14, W * 0.48), control1: pt(farU * 0.70, W * 0.52), control2: pt(42, W * 0.62))
            botWing.closeSubpath()
            planes.append((botWing, opt.id != "arabesque", accent))
            if opt.id == "ukiyoe" {
                var kintsugi = Path()
                kintsugi.move(to: pt(shoulderStart + 10, -W * 0.72))
                kintsugi.addCurve(to: pt(farU * 0.98, W * 0.78), control1: pt(bridgeU - 18, -W * 0.24), control2: pt(bridgeU + 16, W * 0.28))
                energyRibbons.append((kintsugi, Color(hex: 0xF5C85B), 2.1))
            }
        }

        // Cantilevered Outer Chamber Wings (1 tier for 3/4, DOUBLE-TIER symphonic wings for 4/4!)
        for sgn: CGFloat in [-1, 1] {
            var outer1 = Path()
            outer1.move(to: pt(shoulderStart + 18, sgn * W * 0.96))
            outer1.addCurve(to: pt(farU * 1.08, sgn * W * 0.86), control1: pt(farU * 0.36, sgn * W * 1.24), control2: pt(farU * 0.84, sgn * W * 1.16))
            outer1.addCurve(to: pt(shoulderStart + 18, sgn * W * 0.96), control1: pt(farU * 0.74, sgn * W * 0.94), control2: pt(26, sgn * W * 1.02))
            outer1.closeSubpath()
            etherealWings.append((outer1, opt.id == "iznik" ? p.accentBlue : accent))

            if isFull44 {
                var outer2 = Path()
                outer2.move(to: pt(10, sgn * W * 1.12))
                outer2.addCurve(to: pt(farU * 1.10, sgn * W * 1.02), control1: pt(farU * 0.48, sgn * W * 1.26), control2: pt(farU * 0.88, sgn * W * 1.18))
                outer2.addCurve(to: pt(10, sgn * W * 1.12), control1: pt(farU * 0.78, sgn * W * 1.06), control2: pt(44, sgn * W * 1.10))
                outer2.closeSubpath()
                etherealWings.append((outer2, inlay))
            }

            // Ethereal Dark-Crystal F-Aperture Voids (refined negative-space cutouts, zero thick cartoon black strokes!)
            let vy = sgn * W * 0.64
            var fVoid = Path()
            switch opt.id {
            case "kufic", "bauhaus", "vanguarda", "artdeco":
                fVoid.move(to: pt(14, vy - sgn * 8)); fVoid.addLine(to: pt(bridgeU + 36, vy + sgn * 8))
                fVoid.addLine(to: pt(bridgeU + 30, vy + sgn * 15)); fVoid.addLine(to: pt(8, vy - sgn * 1)); fVoid.closeSubpath()
            case "arabesque", "safavid", "egyptian":
                fVoid.move(to: pt(12, vy))
                fVoid.addQuadCurve(to: pt(bridgeU + 36, vy + sgn * 6), control: pt(bridgeU - 10, vy + sgn * 22))
                fVoid.addQuadCurve(to: pt(12, vy), control: pt(bridgeU - 10, vy + sgn * 10))
                fVoid.closeSubpath()
            default:
                fVoid.move(to: pt(12, vy - sgn * 6))
                fVoid.addCurve(to: pt(bridgeU + 38, vy + sgn * 10), control1: pt(bridgeU - 24, vy - sgn * 22), control2: pt(bridgeU + 2, vy + sgn * 24))
                fVoid.addCurve(to: pt(12, vy - sgn * 6), control1: pt(bridgeU + 4, vy + sgn * 14), control2: pt(bridgeU - 22, vy - sgn * 12))
                fVoid.closeSubpath()
            }
            voidCutouts.append((fVoid, opt.id == "iznik" ? p.accentBlue : accent))

            // Harmonic meridian tension ribbons
            var rib = Path()
            rib.move(to: pt(shoulderStart + 12, sgn * W * 0.72))
            rib.addCurve(to: pt(farU * 1.02, sgn * W * 0.60), control1: pt(farU * 0.36, sgn * W * 1.06), control2: pt(farU * 0.76, sgn * W * 0.94))
            energyRibbons.append((rib, sgn < 0 ? accent : inlay, isFull44 ? 1.35 : 1.15))

            constellationNodes.append((pt(farU * 1.04, sgn * W * 0.64), isFull44 ? 3.5 : 3.0, sgn < 0 ? accent : inlay))
        }

        // Orbital standing-wave rings around the orchestral bridge portal (double ring for 4/4!)
        extraCircles.append((pt(bridgeU - 14, 0), W * 0.68, accent.opacity(0.46), 1.05, true))
        if isFull44 {
            extraCircles.append((pt(bridgeU - 14, 0), W * 0.92, inlay.opacity(0.32), 0.95, false))
        }

        // Render unified 6-Layer Dream-Matter Sculptural Stack
        SayrGuitarFormRenderer.renderDreamMatterLayers(
            ctx: &ctx,
            body: body,
            palette: p,
            primaryD: primaryD,
            primaryOpacity: 0.88,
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

        // Floating Sculpted Maple-and-Brass Upright Bridge Arch
        let brW: CGFloat = isFull44 ? 10.5 : 9.0
        let brRect = CGRect(x: bridgeX - brW - 2, y: centerY - endHH * 0.92, width: brW, height: endHH * 1.84)
        ctx.fill(
            Path(roundedRect: brRect, cornerRadius: 3.5),
            with: .linearGradient(
                Gradient(colors: [luth.sadaf.opacity(0.86), accent.opacity(0.76), luth.ebonyLight.opacity(0.84)]),
                startPoint: CGPoint(x: brRect.minX, y: brRect.midY),
                endPoint: CGPoint(x: brRect.maxX, y: brRect.midY)
            )
        )
        ctx.stroke(Path(roundedRect: brRect, cornerRadius: 3.5), with: .color(accent.opacity(0.90)), lineWidth: 1.0)

        // Minimalist Floating Obsidian Tailpiece Spine extending to the tail edge
        var tail = Path()
        tail.move(to: CGPoint(x: bridgeX + 16, y: centerY - endHH * 0.56))
        tail.addLine(to: CGPoint(x: farEdge - 2, y: centerY - endHH * 0.34))
        tail.addLine(to: CGPoint(x: farEdge - 2, y: centerY + endHH * 0.34))
        tail.addLine(to: CGPoint(x: bridgeX + 16, y: centerY + endHH * 0.56))
        tail.closeSubpath()
        ctx.fill(tail, with: .linearGradient(Gradient(colors: [luth.ebonyLight.opacity(0.78), luth.ebonyDark.opacity(0.88)]), startPoint: CGPoint(x: bridgeX + 16, y: centerY), endPoint: CGPoint(x: farEdge, y: centerY)))
        ctx.stroke(tail, with: .color(accent.opacity(0.62)), lineWidth: 1.05)

        // Volumetric Orchestral Resonance Portal
        SayrArtisticFormRenderer.drawArtisticAcousticFocal(
            ctx: &ctx,
            formId: opt.id,
            palette: p,
            body: body,
            focalRadius: isFull44 ? 38.0 : 33.0,
            pulseEnergy: pulseEnergy,
            time: time
        )
    }
}
