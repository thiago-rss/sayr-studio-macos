import SwiftUI
import AppKit

// MARK: - Sayr Dream Suite · Observatório Óptico-Cinético Visual Kit
// Port 1:1 dos 4 renderers Web (tape-canvas.js, kinetix-canvas.js, body-canvas.js, optic-canvas.js)

struct DreamObservatoryTheme: Identifiable, Hashable {
    let id: String
    let name: String
    let isLight: Bool
    let bg: Color
    let surface: Color
    let surface2: Color
    let text: Color
    let muted: Color
    let accent: Color
    let cyan: Color
    let violet: Color
    let coral: Color
    let border: Color

    static let sayrGold = Color(red: 0.875, green: 0.722, blue: 0.424) // #DFB86C
    static let instTape = Color(red: 1.000, green: 0.620, blue: 0.290) // #FF9E4A
    static let instKinetix = Color(red: 0.212, green: 0.961, blue: 0.882) // #36F5E1
    static let instBody = Color(red: 0.706, green: 0.486, blue: 1.000) // #B47CFF
    static let instOptic = Color(red: 1.000, green: 0.310, blue: 0.545) // #FF4F8B

    static let all: [DreamObservatoryTheme] = [
        DreamObservatoryTheme(
            id: "abyssal_dichroic", name: "Abyssal Dichroic", isLight: false,
            bg: Color(red: 0.020, green: 0.024, blue: 0.047),
            surface: Color(red: 0.043, green: 0.051, blue: 0.094),
            surface2: Color(red: 0.035, green: 0.043, blue: 0.082),
            text: Color(red: 0.933, green: 0.953, blue: 1.000),
            muted: Color(red: 0.576, green: 0.627, blue: 0.745),
            accent: Color(red: 0.212, green: 0.961, blue: 0.882),
            cyan: Color(red: 0.212, green: 0.961, blue: 0.882),
            violet: Color(red: 0.706, green: 0.486, blue: 1.000),
            coral: Color(red: 1.000, green: 0.310, blue: 0.545),
            border: Color(red: 0.212, green: 0.961, blue: 0.882).opacity(0.26)
        ),
        DreamObservatoryTheme(
            id: "obsidian_mercury", name: "Obsidian Mercury", isLight: false,
            bg: Color(red: 0.024, green: 0.027, blue: 0.039),
            surface: Color(red: 0.055, green: 0.063, blue: 0.082),
            surface2: Color(red: 0.039, green: 0.047, blue: 0.063),
            text: Color(red: 0.957, green: 0.969, blue: 0.984),
            muted: Color(red: 0.561, green: 0.612, blue: 0.678),
            accent: Color(red: 0.831, green: 0.894, blue: 0.969),
            cyan: Color(red: 0.282, green: 0.941, blue: 0.878),
            violet: Color(red: 0.545, green: 0.659, blue: 1.000),
            coral: Color(red: 1.000, green: 0.369, blue: 0.545),
            border: Color(red: 0.831, green: 0.894, blue: 0.969).opacity(0.26)
        ),
        DreamObservatoryTheme(
            id: "astral_velvet", name: "Astral Velvet", isLight: false,
            bg: Color(red: 0.035, green: 0.020, blue: 0.078),
            surface: Color(red: 0.075, green: 0.047, blue: 0.133),
            surface2: Color(red: 0.059, green: 0.035, blue: 0.110),
            text: Color(red: 0.957, green: 0.925, blue: 1.000),
            muted: Color(red: 0.678, green: 0.608, blue: 0.780),
            accent: Color(red: 0.851, green: 0.471, blue: 1.000),
            cyan: Color(red: 0.298, green: 0.941, blue: 0.847),
            violet: Color(red: 1.000, green: 0.369, blue: 0.659),
            coral: Color(red: 1.000, green: 0.369, blue: 0.659),
            border: Color(red: 0.851, green: 0.471, blue: 1.000).opacity(0.30)
        ),
        DreamObservatoryTheme(
            id: "volcanic_prism", name: "Volcanic Prism", isLight: false,
            bg: Color(red: 0.043, green: 0.027, blue: 0.035),
            surface: Color(red: 0.094, green: 0.055, blue: 0.067),
            surface2: Color(red: 0.075, green: 0.043, blue: 0.055),
            text: Color(red: 0.988, green: 0.945, blue: 0.910),
            muted: Color(red: 0.725, green: 0.620, blue: 0.573),
            accent: Color(red: 1.000, green: 0.573, blue: 0.282),
            cyan: Color(red: 0.169, green: 0.894, blue: 0.784),
            violet: Color(red: 1.000, green: 0.357, blue: 0.498),
            coral: Color(red: 1.000, green: 0.357, blue: 0.498),
            border: Color(red: 1.000, green: 0.573, blue: 0.282).opacity(0.30)
        ),
        DreamObservatoryTheme(
            id: "solar_caustic", name: "Solar Caustic", isLight: true,
            bg: Color(red: 0.929, green: 0.949, blue: 0.969),
            surface: Color(red: 0.922, green: 0.941, blue: 0.973),
            surface2: Color(red: 0.957, green: 0.969, blue: 0.988),
            text: Color(red: 0.071, green: 0.090, blue: 0.157),
            muted: Color(red: 0.294, green: 0.337, blue: 0.447),
            accent: Color(red: 0.275, green: 0.306, blue: 0.784),
            cyan: Color(red: 0.043, green: 0.541, blue: 0.533),
            violet: Color(red: 0.839, green: 0.200, blue: 0.424),
            coral: Color(red: 0.839, green: 0.200, blue: 0.424),
            border: Color(red: 0.275, green: 0.306, blue: 0.784).opacity(0.28)
        ),
        DreamObservatoryTheme(
            id: "opal_mist", name: "Opal Mist", isLight: true,
            bg: Color(red: 0.945, green: 0.961, blue: 0.957),
            surface: Color(red: 0.925, green: 0.953, blue: 0.949),
            surface2: Color(red: 0.961, green: 0.980, blue: 0.976),
            text: Color(red: 0.063, green: 0.129, blue: 0.141),
            muted: Color(red: 0.278, green: 0.376, blue: 0.388),
            accent: Color(red: 0.043, green: 0.478, blue: 0.471),
            cyan: Color(red: 0.043, green: 0.478, blue: 0.471),
            violet: Color(red: 0.486, green: 0.302, blue: 1.000),
            coral: Color(red: 0.902, green: 0.286, blue: 0.502),
            border: Color(red: 0.043, green: 0.478, blue: 0.471).opacity(0.28)
        )
    ]
}

// MARK: - Bundled Visual Asset Loader (PNG Emblems & Motor Icons)

struct SayrBundleEmblemView: View {
    let resourceName: String
    let fallbackSymbol: String
    let accent: Color
    let size: CGFloat

    private static var cache: [String: NSImage] = [:]

    private func loadBundledImage() -> NSImage? {
        if let cached = Self.cache[resourceName] { return cached }
        if let url = Bundle.main.url(forResource: resourceName, withExtension: "png"),
           let img = NSImage(contentsOf: url) {
            Self.cache[resourceName] = img
            return img
        }
        return nil
    }

    var body: some View {
        if let img = loadBundledImage() {
            Image(nsImage: img)
                .resizable()
                .interpolation(.high)
                .aspectRatio(contentMode: .fit)
                .frame(width: size, height: size)
                .clipShape(RoundedRectangle(cornerRadius: size * 0.22, style: .continuous))
        } else {
            ZStack {
                RoundedRectangle(cornerRadius: size * 0.22, style: .continuous)
                    .fill(accent.opacity(0.18))
                Image(systemName: fallbackSymbol)
                    .font(.system(size: size * 0.52, weight: .semibold))
                    .foregroundStyle(accent)
            }
            .frame(width: size, height: size)
        }
    }
}

// MARK: - Shared Types for Interactive Web-Fidelity Canvases

enum DreamBodyGeometry: String, CaseIterable, Identifiable {
    case monolith = "Monólito"
    case membrane = "Medusa"
    case plate = "Möbius"
    case tube = "Klein"
    var id: String { rawValue }
}

struct DreamOpticStroke: Identifiable {
    let id = UUID()
    var points: [CGPoint] // Normalized 0...1 in X and Y
    var pigmentIndex: Int
}

// MARK: - Dichroic Observatory Backdrop (Alive in Standby)

struct DreamObservatoryBackdrop: View {
    let theme: DreamObservatoryTheme
    var activeAccent: Color

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 24.0)) { ctx in
            let t = ctx.date.timeIntervalSinceReferenceDate
            Canvas { g, size in
                let w = size.width
                let h = size.height
                g.fill(Path(CGRect(origin: .zero, size: size)), with: .color(theme.bg))

                let driftX = cos(t * 0.21) * w * 0.07
                let driftY = sin(t * 0.16) * h * 0.06
                let veilOpacity = theme.isLight ? 0.14 : 0.22

                g.fill(
                    Path(CGRect(origin: .zero, size: size)),
                    with: .radialGradient(
                        Gradient(colors: [activeAccent.opacity(veilOpacity), theme.violet.opacity(veilOpacity * 0.4), .clear]),
                        center: CGPoint(x: w * 0.20 + driftX, y: h * 0.18 + driftY),
                        startRadius: 12,
                        endRadius: max(w, h) * 0.62
                    )
                )
                g.fill(
                    Path(CGRect(origin: .zero, size: size)),
                    with: .radialGradient(
                        Gradient(colors: [theme.coral.opacity(veilOpacity * 0.75), theme.cyan.opacity(veilOpacity * 0.35), .clear]),
                        center: CGPoint(x: w * 0.82 - driftX, y: h * 0.80 - driftY),
                        startRadius: 12,
                        endRadius: max(w, h) * 0.58
                    )
                )

                let cx = w * 0.5
                let cy = h * 0.5
                let rBase = min(w, h) * 0.44
                for factor in [0.52, 0.85, 1.12] {
                    let r = rBase * factor
                    g.stroke(
                        Path(ellipseIn: CGRect(x: cx - r, y: cy - r, width: r * 2, height: r * 2)),
                        with: .color(DreamObservatoryTheme.sayrGold.opacity(theme.isLight ? 0.08 : 0.045)),
                        lineWidth: 0.9
                    )
                }
            }
        }
        .ignoresSafeArea()
    }
}

// MARK: - 1. Sayr Tape: Órbitas Não-Euclidianas & Matéria dos Sonhos (1:1 tape-canvas.js)

struct DreamTapeOrbitsCanvas: View {
    let iqaName: String
    let ratios: [Double]
    let varispeed24: Int
    let oxidation: Double
    let freeze: Bool
    let clockRunning: Bool
    let bpm: Double
    let macroX: Double
    let macroY: Double
    let activeOrbitIndex: Int
    let scrubPhaseOffset: Double
    let onScrub: (Int, Double) -> Void
    let theme: DreamObservatoryTheme

    private static let orbitPalette: [Color] = [
        Color(red: 0.875, green: 0.722, blue: 0.424), // #dfb86c
        Color(red: 0.482, green: 0.722, blue: 0.871), // #7bb8de
        Color(red: 0.784, green: 0.639, blue: 0.871), // #c8a3de
        Color(red: 0.369, green: 0.639, blue: 0.580), // #5ea394
        Color(red: 0.851, green: 0.545, blue: 0.373), // #d98b5f
        Color(red: 0.553, green: 0.651, blue: 0.839), // #8da6d6
        Color(red: 0.788, green: 0.471, blue: 0.510), // #c97882
        Color(red: 0.659, green: 0.722, blue: 0.471)  // #a8b878
    ]

    private func orbitPoint(i: Int, angle a: Double, t: Double, cx: Double, cy: Double, baseR: Double, extraR: Double) -> CGPoint {
        let seed = Double(i) * 1.6180339
        let lobeA = Double(2 + (i % 3))
        let lobeB = Double(3 + ((i * 2) % 4))
        let drift = t * (0.28 + Double(i) * 0.07) * (i % 2 == 0 ? 1.0 : -1.0)
        let warpScale = 1.0 + oxidation * 0.45 + macroX * 0.35
        let warp = (0.115 * sin(lobeA * a + drift + seed)
            + 0.068 * cos(lobeB * a - drift * 0.72 + seed * 1.7)
            + 0.032 * sin((lobeA + lobeB) * a + t * 0.6 + Double(i))) * warpScale
        let r = (baseR + extraR) * (1.0 + warp)
        let sx = 1.07
        let sy = 0.91
        let tilt = Double(i) * 0.42 + sin(t * 0.14 + Double(i)) * 0.18
        let lx = cos(a) * r * sx
        let ly = sin(a) * r * sy
        let ct = cos(tilt)
        let st = sin(tilt)
        return CGPoint(x: cx + lx * ct - ly * st, y: cy + lx * st + ly * ct)
    }

    private func drawShard(in g: inout GraphicsContext, x: Double, y: Double, tangent: Double, size: Double, color: Color) {
        var p = Path()
        let ct = cos(tangent)
        let st = sin(tangent)
        func rot(_ lx: Double, _ ly: Double) -> CGPoint {
            CGPoint(x: x + lx * ct - ly * st, y: y + lx * st + ly * ct)
        }
        p.move(to: rot(size * 1.75, 0))
        p.addLine(to: rot(-size * 0.45, -size * 0.65))
        p.addLine(to: rot(-size * 1.15, 0))
        p.addLine(to: rot(-size * 0.45, size * 0.65))
        p.closeSubpath()
        g.fill(p, with: .color(color.opacity(0.28)))
        g.stroke(p, with: .color(color), lineWidth: 1.4)

        var core = Path()
        core.move(to: rot(size * 1.05, 0))
        core.addLine(to: rot(-size * 0.2, -size * 0.28))
        core.addLine(to: rot(-size * 0.6, 0))
        core.addLine(to: rot(-size * 0.2, size * 0.28))
        core.closeSubpath()
        g.fill(core, with: .color(.white.opacity(0.92)))
    }

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 30.0)) { ctx in
            let t = ctx.date.timeIntervalSinceReferenceDate
            let speedMul = pow(2.0, Double(varispeed24) / 24.0) * (bpm / 100.0)
            let accent = freeze ? theme.cyan : DreamObservatoryTheme.instTape

            GeometryReader { geo in
                Canvas { g, size in
                    let w = Double(size.width)
                    let h = Double(size.height)
                    let cx = w * 0.5
                    let cy = h * 0.52
                    let minDim = min(w, h)
                    let maxR = minDim * 0.42
                    let minR = minDim * 0.14

                    // Atmospheric nebula veil
                    g.fill(
                        Path(CGRect(origin: .zero, size: size)),
                        with: .radialGradient(
                            Gradient(colors: [accent.opacity(0.14), theme.violet.opacity(0.06), .clear]),
                            center: CGPoint(x: cx, y: cy),
                            startRadius: 6,
                            endRadius: maxR * 1.35
                        )
                    )

                    // 5 asymmetric floating horizon arcs
                    for aIdx in 0..<5 {
                        let rArc = minR + (maxR - minR) * (0.22 + Double(aIdx) * 0.21)
                        let startA = t * (0.09 + Double(aIdx) * 0.025) * (aIdx % 2 == 0 ? 1 : -1) + Double(aIdx) * 1.3
                        let span = 0.55 + Double(aIdx % 3) * 0.35
                        var arc = Path()
                        arc.addArc(center: CGPoint(x: cx, y: cy), radius: rArc, startAngle: .radians(startA), endAngle: .radians(startA + span), clockwise: false)
                        g.stroke(arc, with: .color(DreamObservatoryTheme.sayrGold.opacity(0.14)), lineWidth: 0.9)
                    }

                    // 4 Non-Euclidean Tape Orbits
                    let count = 4
                    var headPoints: [CGPoint] = []
                    for i in 0..<count {
                        let frac = Double(i) / Double(max(1, count - 1))
                        let baseR = minR + (maxR - minR) * (0.20 + frac * 0.78)
                        let col = freeze ? theme.cyan : Self.orbitPalette[i % Self.orbitPalette.count]
                        let ratio = i < ratios.count ? ratios[i] : 1.0
                        let isFocused = (i == activeOrbitIndex)
                        let phase = (freeze ? Double(i) * 1.15 : t * (clockRunning ? 1.15 : 0.32) * speedMul / max(0.25, ratio)) + (isFocused ? scrubPhaseOffset : 0)

                        // Recessed silk-matter ribbon + contour hairline
                        let steps = 72
                        var outerPath = Path()
                        var echoPath = Path()
                        for s in 0...steps {
                            let ang = (Double(s) / Double(steps)) * 2.0 * Double.pi
                            let pt = orbitPoint(i: i, angle: ang, t: t, cx: cx, cy: cy, baseR: baseR, extraR: 0)
                            let ptEcho = orbitPoint(i: i, angle: ang + 0.14, t: t, cx: cx, cy: cy, baseR: baseR, extraR: 4.5)
                            if s == 0 {
                                outerPath.move(to: pt)
                                echoPath.move(to: ptEcho)
                            } else {
                                outerPath.addLine(to: pt)
                                echoPath.addLine(to: ptEcho)
                            }
                        }
                        outerPath.closeSubpath()
                        echoPath.closeSubpath()

                        g.stroke(outerPath, with: .color(col.opacity(isFocused ? 0.22 : 0.11)), lineWidth: isFocused ? 9.0 : 6.0)
                        g.stroke(echoPath, with: .color(col.opacity(0.18)), lineWidth: 0.8)
                        g.stroke(outerPath, with: .color(col.opacity(isFocused ? 0.85 : 0.48)), lineWidth: isFocused ? 1.6 : 1.0)

                        // Liquid-light comet wake along contour
                        let wakeLen = 0.75 + macroY * 0.95
                        let wakeSteps = 22
                        for wStep in 0..<wakeSteps {
                            let f0 = Double(wStep) / Double(wakeSteps)
                            let f1 = Double(wStep + 1) / Double(wakeSteps)
                            let a0 = phase - f0 * wakeLen
                            let a1 = phase - f1 * wakeLen
                            let p0 = orbitPoint(i: i, angle: a0, t: t, cx: cx, cy: cy, baseR: baseR, extraR: 0)
                            let p1 = orbitPoint(i: i, angle: a1, t: t, cx: cx, cy: cy, baseR: baseR, extraR: 0)
                            var seg = Path()
                            seg.move(to: p0); seg.addLine(to: p1)
                            let alpha = pow(1.0 - f0, 1.8) * (isFocused ? 0.92 : 0.65)
                            g.stroke(seg, with: .color(col.opacity(alpha)), lineWidth: CGFloat(3.4 * (1.0 - f0 * 0.65)))
                        }

                        // Primary tangential luminous shard head
                        let headPt = orbitPoint(i: i, angle: phase, t: t, cx: cx, cy: cy, baseR: baseR, extraR: 0)
                        let headNext = orbitPoint(i: i, angle: phase + 0.04, t: t, cx: cx, cy: cy, baseR: baseR, extraR: 0)
                        let tangent = atan2(Double(headNext.y - headPt.y), Double(headNext.x - headPt.x))
                        drawShard(in: &g, x: Double(headPt.x), y: Double(headPt.y), tangent: tangent, size: isFocused ? 7.5 : 5.8, color: col)
                        headPoints.append(headPt)

                        // Secondary Dual-Head Canon diamond (180 deg offset)
                        let canonPt = orbitPoint(i: i, angle: phase + Double.pi * 0.62, t: t, cx: cx, cy: cy, baseR: baseR, extraR: 0)
                        var dia = Path()
                        let ds: CGFloat = 3.5
                        dia.move(to: CGPoint(x: canonPt.x, y: canonPt.y - ds))
                        dia.addLine(to: CGPoint(x: canonPt.x + ds, y: canonPt.y))
                        dia.addLine(to: CGPoint(x: canonPt.x, y: canonPt.y + ds))
                        dia.addLine(to: CGPoint(x: canonPt.x - ds, y: canonPt.y))
                        dia.closeSubpath()
                        g.fill(dia, with: .color(DreamObservatoryTheme.sayrGold.opacity(0.85)))
                    }

                    // Curved Bezier resonance filaments between heads
                    if headPoints.count >= 2 {
                        for i in 0..<headPoints.count {
                            let p1 = headPoints[i]
                            let p2 = headPoints[(i + 1) % headPoints.count]
                            var fil = Path()
                            fil.move(to: p1)
                            let ctrl = CGPoint(
                                x: cx + (Double(p1.x + p2.x) * 0.5 - cx) * 0.32,
                                y: cy + (Double(p1.y + p2.y) * 0.5 - cy) * 0.32
                            )
                            fil.addQuadCurve(to: p2, control: ctrl)
                            g.stroke(fil, with: .color(DreamObservatoryTheme.sayrGold.opacity(0.24 + macroX * 0.25)), lineWidth: 1.0)
                        }
                    }

                    // Morphing Dream-Core Hub: 2 intertwined torus-knot ribbons (p=3,q=5 & p=2,q=3) + obsidian disk
                    let coreR = minR * 0.68
                    for (pVal, qVal, knotCol) in [(3.0, 5.0, accent), (2.0, 3.0, theme.violet)] {
                        var knot = Path()
                        let kSteps = 64
                        for s in 0...kSteps {
                            let u = (Double(s) / Double(kSteps)) * 2.0 * Double.pi
                            let rr = coreR * (0.68 + 0.32 * cos(qVal * u + t * 0.85))
                            let kx = cx + rr * cos(pVal * u + t * 0.45)
                            let ky = cy + rr * sin(pVal * u + t * 0.45) * 0.88
                            if s == 0 { knot.move(to: CGPoint(x: kx, y: ky)) }
                            else { knot.addLine(to: CGPoint(x: kx, y: ky)) }
                        }
                        knot.closeSubpath()
                        g.stroke(knot, with: .color(knotCol.opacity(0.65)), lineWidth: 1.25)
                    }
                    let obsR = coreR * 0.38
                    g.fill(Path(ellipseIn: CGRect(x: cx - obsR, y: cy - obsR, width: obsR * 2, height: obsR * 2)), with: .color(theme.bg))
                    g.stroke(Path(ellipseIn: CGRect(x: cx - obsR, y: cy - obsR, width: obsR * 2, height: obsR * 2)), with: .color(DreamObservatoryTheme.sayrGold.opacity(0.75)), lineWidth: 1.2)
                }
                .contentShape(Rectangle())
                .gesture(
                    DragGesture(minimumDistance: 0)
                        .onChanged { val in
                            let cx = geo.size.width * 0.5
                            let cy = geo.size.height * 0.52
                            let dx = Double(val.location.x - cx)
                            let dy = Double(val.location.y - cy)
                            let dist = hypot(dx, dy)
                            let maxR = Double(min(geo.size.width, geo.size.height)) * 0.42
                            let minR = Double(min(geo.size.width, geo.size.height)) * 0.14
                            let norm = max(0, min(0.99, (dist - minR) / max(1, maxR - minR)))
                            let idx = min(3, max(0, Int(norm * 4.0)))
                            let angle = atan2(dy, dx)
                            onScrub(idx, angle)
                        }
                )
            }
            .background(theme.surface2.opacity(0.90))
            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).stroke(accent.opacity(0.35), lineWidth: 1))
            .overlay(alignment: .topLeading) {
                Text("IQA' \(iqaName.uppercased()) · VARISPEED \(varispeed24 >= 0 ? "+\(varispeed24)" : "\(varispeed24)") qT · ÓRBITA \(activeOrbitIndex + 1)")
                    .font(.system(size: 8.5, weight: .bold, design: .monospaced))
                    .foregroundStyle(accent)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
            }
        }
    }
}

// MARK: - 2. Sayr Kinetix: Singularidade Não-Euclidiana & Hiper-Artefato Exótico (1:1 kinetix-canvas.js)

struct DreamKinetixPlanetariumCanvas: View {
    let modeName: String
    let audioDriven: Bool
    let macroX: Double
    let macroY: Double
    let bpm: Double
    let clockRunning: Bool
    let lastShockDate: Date
    let onShockwave: () -> Void
    let theme: DreamObservatoryTheme

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 30.0)) { ctx in
            let t = ctx.date.timeIntervalSinceReferenceDate
            let shockAge = max(0, ctx.date.timeIntervalSince(lastShockDate))
            let accent = DreamObservatoryTheme.instKinetix
            let speed = (clockRunning ? 1.0 : 0.36) * (bpm / 100.0) * (0.55 + macroY * 1.15)

            Canvas { g, size in
                let w = Double(size.width)
                let h = Double(size.height)
                let cx = w * 0.5
                let cy = h * 0.52
                let maxR = min(w, h) * 0.43

                // Abyssal gravitational well halo
                g.fill(
                    Path(CGRect(origin: .zero, size: size)),
                    with: .radialGradient(
                        Gradient(colors: [accent.opacity(0.22), theme.violet.opacity(0.10), .clear]),
                        center: CGPoint(x: cx, y: cy),
                        startRadius: 4,
                        endRadius: maxR * 1.25
                    )
                )

                // Engraved Harmonic Trigger Zones (+0, +3, +7, +10)
                let zoneSpecs: [(frac: Double, label: String)] = [
                    (0.32, "+0"), (0.54, "+3"), (0.76, "+7"), (0.96, "+10")
                ]
                for (zIdx, zone) in zoneSpecs.enumerated() {
                    let r = maxR * zone.frac
                    let pulse = 0.5 + 0.5 * sin(t * 2.4 + Double(zIdx) * 1.4)
                    g.stroke(
                        Path(ellipseIn: CGRect(x: cx - r, y: cy - r, width: r * 2, height: r * 2)),
                        with: .color(accent.opacity(0.12 + pulse * 0.14)),
                        style: StrokeStyle(lineWidth: 0.9, dash: [4, 5])
                    )
                    g.draw(
                        Text(zone.label)
                            .font(.system(size: 7.5, weight: .bold, design: .monospaced))
                            .foregroundStyle(DreamObservatoryTheme.sayrGold.opacity(0.55 + pulse * 0.35)),
                        at: CGPoint(x: cx + r * 0.72, y: cy - r * 0.72)
                    )
                }

                // 6 broken elliptic horizon arcs
                for i in 0..<6 {
                    let r = maxR * (0.24 + Double(i) * 0.125)
                    let a0 = t * (0.25 + Double(i) * 0.06) * (i % 2 == 0 ? 1 : -1)
                    var arc = Path()
                    arc.addArc(center: CGPoint(x: cx, y: cy), radius: r, startAngle: .radians(a0), endAngle: .radians(a0 + 0.95), clockwise: false)
                    g.stroke(arc, with: .color(theme.violet.opacity(0.26)), lineWidth: 1.0)
                }

                // 3 asymmetric 4D-projected hyper-torus ribbons (p=3,q=7; p=2,q=5; p=5,q=8)
                let coreR = maxR * 0.30
                let torusConfigs: [(Double, Double, Color)] = [
                    (3, 7, accent),
                    (2, 5, theme.violet),
                    (5, 8, DreamObservatoryTheme.sayrGold)
                ]
                for (idx, cfg) in torusConfigs.enumerated() {
                    var path = Path()
                    let steps = 72
                    let twist = t * (0.42 + Double(idx) * 0.18) * (idx % 2 == 0 ? 1 : -1)
                    for s in 0...steps {
                        let u = (Double(s) / Double(steps)) * 2.0 * Double.pi
                        let w4d = 1.0 / (1.55 - 0.45 * sin(cfg.1 * u + twist))
                        let rad = coreR * (0.58 + 0.42 * cos(cfg.1 * u + twist)) * w4d
                        let px = cx + rad * cos(cfg.0 * u + twist * 0.6)
                        let py = cy + rad * sin(cfg.0 * u + twist * 0.6) * 0.86
                        if s == 0 { path.move(to: CGPoint(x: px, y: py)) }
                        else { path.addLine(to: CGPoint(x: px, y: py)) }
                    }
                    path.closeSubpath()
                    g.stroke(path, with: .color(cfg.2.opacity(0.45)), lineWidth: 1.05)
                }

                // 5 fractured gravitational lensing shards orbiting in counter-phase
                for sIdx in 0..<5 {
                    let ang = -t * 0.85 + Double(sIdx) * (2.0 * Double.pi / 5.0)
                    let r = coreR * 0.92
                    let sx = cx + cos(ang) * r
                    let sy = cy + sin(ang) * r
                    var shard = Path()
                    shard.move(to: CGPoint(x: sx + cos(ang) * 9, y: sy + sin(ang) * 9))
                    shard.addLine(to: CGPoint(x: sx - sin(ang) * 3.5, y: sy + cos(ang) * 3.5))
                    shard.addLine(to: CGPoint(x: sx - cos(ang) * 6, y: sy - sin(ang) * 6))
                    shard.addLine(to: CGPoint(x: sx + sin(ang) * 3.5, y: sy - cos(ang) * 3.5))
                    shard.closeSubpath()
                    g.fill(shard, with: .color(accent.opacity(0.55)))
                }

                // Simultaneous 3 kinetic layers (Pendulums + Diamond Orbits + Colliding Particles)
                var bodyPts: [(CGPoint, Color)] = []

                // Layer A: Articulated multi-link pendulum
                let th1 = sin(t * 1.45 * speed) * (1.05 + macroX * 0.6) + Double.pi * 0.5
                let th2 = th1 + sin(t * 2.35 * speed + 0.7) * 1.25
                let p1 = CGPoint(x: cx + cos(th1) * maxR * 0.44, y: cy + sin(th1) * maxR * 0.44)
                let p2 = CGPoint(x: Double(p1.x) + cos(th2) * maxR * 0.36, y: Double(p1.y) + sin(th2) * maxR * 0.36)
                var arm = Path()
                arm.move(to: CGPoint(x: cx, y: cy)); arm.addLine(to: p1); arm.addLine(to: p2)
                g.stroke(arm, with: .color(DreamObservatoryTheme.sayrGold.opacity(modeName == "Pêndulos" ? 0.85 : 0.35)), lineWidth: modeName == "Pêndulos" ? 1.8 : 1.0)
                bodyPts.append((p2, DreamObservatoryTheme.sayrGold))

                // Layer B: Rotating diamond celestial bodies with comet trails
                for b in 0..<4 {
                    let orbitR = maxR * (0.38 + Double(b) * 0.145)
                    let freq = (0.55 + Double(b) * 0.24) * speed * (b % 2 == 0 ? 1 : -1)
                    let ecc = 0.72 + 0.25 * macroX
                    let a = t * freq + Double(b) * 1.57
                    let col: Color = (b % 2 == 0) ? accent : (b == 1 ? theme.violet : theme.coral)

                    var trail = Path()
                    for k in 0..<18 {
                        let ak = a - Double(k) * 0.08 * (b % 2 == 0 ? 1 : -1)
                        let tx = cx + cos(ak) * orbitR
                        let ty = cy + sin(ak) * orbitR * ecc
                        if k == 0 { trail.move(to: CGPoint(x: tx, y: ty)) }
                        else { trail.addLine(to: CGPoint(x: tx, y: ty)) }
                    }
                    g.stroke(trail, with: .color(col.opacity(0.42)), lineWidth: 1.6)

                    let pt = CGPoint(x: cx + cos(a) * orbitR, y: cy + sin(a) * orbitR * ecc)
                    bodyPts.append((pt, col))

                    // Rotating diamond body
                    var dia = Path()
                    let ds: CGFloat = modeName == "Órbitas" ? 6.5 : 5.0
                    dia.move(to: CGPoint(x: pt.x, y: pt.y - ds))
                    dia.addLine(to: CGPoint(x: pt.x + ds, y: pt.y))
                    dia.addLine(to: CGPoint(x: pt.x, y: pt.y + ds))
                    dia.addLine(to: CGPoint(x: pt.x - ds, y: pt.y))
                    dia.closeSubpath()
                    g.fill(dia, with: .color(col))
                    g.stroke(dia, with: .color(.white.opacity(0.8)), lineWidth: 0.9)
                }

                // Organic curved quadratic Bezier plasma tendrils from singularity to bodies
                for (idx, pair) in bodyPts.enumerated() {
                    var tendril = Path()
                    tendril.move(to: CGPoint(x: cx, y: cy))
                    let midX = (cx + Double(pair.0.x)) * 0.5 + sin(t * 2.6 + Double(idx)) * 18.0
                    let midY = (cy + Double(pair.0.y)) * 0.5 + cos(t * 2.1 + Double(idx)) * 18.0
                    tendril.addQuadCurve(to: pair.0, control: CGPoint(x: midX, y: midY))
                    g.stroke(tendril, with: .color(pair.1.opacity(0.32)), lineWidth: 1.0)
                }

                // Obsidian Event Horizon Void + Chromatic Accretion Rim + Inner Plasma Iris
                let horizonR = maxR * 0.13
                g.fill(Path(ellipseIn: CGRect(x: cx - horizonR, y: cy - horizonR, width: horizonR * 2, height: horizonR * 2)), with: .color(Color.black.opacity(0.92)))
                g.stroke(Path(ellipseIn: CGRect(x: cx - horizonR, y: cy - horizonR, width: horizonR * 2, height: horizonR * 2)), with: .color(accent.opacity(0.9)), lineWidth: 1.8)
                let irisR = horizonR * (0.45 + 0.18 * sin(t * 4.2))
                g.fill(Path(ellipseIn: CGRect(x: cx - irisR, y: cy - irisR, width: irisR * 2, height: irisR * 2)), with: .color(DreamObservatoryTheme.sayrGold))

                // Warped Radial Shockwave on tap/excite
                if shockAge < 1.2 {
                    let prog = shockAge / 1.2
                    let sr = maxR * (0.15 + prog * 1.05)
                    var shock = Path()
                    for k in 0...48 {
                        let ang = Double(k) / 48.0 * 2.0 * Double.pi
                        let rr = sr * (1.0 + 0.06 * sin(ang * 6.0 + t * 5.0))
                        let pt = CGPoint(x: cx + cos(ang) * rr, y: cy + sin(ang) * rr)
                        if k == 0 { shock.move(to: pt) } else { shock.addLine(to: pt) }
                    }
                    shock.closeSubpath()
                    g.stroke(shock, with: .color(accent.opacity((1.0 - prog) * 0.9)), lineWidth: CGFloat(3.0 * (1.0 - prog)))
                }
            }
            .contentShape(Rectangle())
            .onTapGesture {
                onShockwave()
            }
            .background(theme.surface2.opacity(0.90))
            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).stroke(accent.opacity(0.35), lineWidth: 1))
            .overlay(alignment: .topLeading) {
                Text("SINGULARIDADE \(modeName.uppercased()) · \(audioDriven ? "AUDIO-DRIVEN ON" : "AUTÔNOMA") · CLIQUE P/ EXCITAR")
                    .font(.system(size: 8.5, weight: .bold, design: .monospaced))
                    .foregroundStyle(accent)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
            }
        }
    }
}

// MARK: - 3. Sayr Body: Relicário Não-Euclidiano 3D + Aurora Espectral (1:1 body-canvas.js)

struct DreamBodyReliquaryCanvas: View {
    let materialName: String
    let geometryKind: DreamBodyGeometry
    let pitchLock: Bool
    let decaySec: Double
    let macroX: Double
    let macroY: Double
    let userRotY: Double
    let userRotX: Double
    let lastStrikeDate: Date
    let onStrike: () -> Void
    let onSculpt: (Double, Double) -> Void
    let theme: DreamObservatoryTheme

    private func sampleRelicSurface(geom: DreamBodyGeometry, u: Double, v: Double, t: Double, absAmt: Double) -> (Double, Double, Double) {
        let breath = 1.0 + 0.08 * sin(t * 2.1 + u * 3.0) + absAmt * 0.14 * cos(v * 5.0 - t * 1.7)
        switch geom {
        case .monolith:
            let theta = u * 2.0 * Double.pi
            let y = (v - 0.5) * 1.95
            let rad = (0.62 + 0.18 * cos(v * Double.pi * 2.0) + 0.10 * sin(theta * 3.0 + t)) * breath
            return (cos(theta) * rad, y, sin(theta) * rad)
        case .membrane:
            let theta = u * 2.0 * Double.pi
            let phi = v * Double.pi
            let r = (0.78 + 0.22 * sin(phi * 3.0 - t * 1.8) * cos(theta * 2.0 + t)) * breath
            return (r * sin(phi) * cos(theta), r * cos(phi) * 0.85, r * sin(phi) * sin(theta))
        case .plate:
            // Lâmina de Möbius
            let theta = u * 2.0 * Double.pi
            let w = (v - 0.5) * 0.92
            let half = theta * 0.5
            let rad = (0.82 + w * cos(half)) * breath
            return (rad * cos(theta), w * sin(half) * 1.25, rad * sin(theta))
        case .tube:
            // Vórtice de Klein / Toro torcido
            let theta = u * 2.0 * Double.pi
            let phi = v * 2.0 * Double.pi
            let R = 0.72
            let r = (0.30 + 0.08 * sin(theta * 2.0 + t)) * breath
            let x = (R + r * cos(phi)) * cos(theta)
            let y = r * sin(phi) * 1.35 + 0.18 * sin(theta * 2.0)
            let z = (R + r * cos(phi)) * sin(theta)
            return (x, y, z)
        }
    }

    private func project3D(_ p: (Double, Double, Double), rotY: Double, rotX: Double, cx: Double, cy: Double, scale: Double) -> (CGPoint, Double) {
        let cyr = cos(rotY), syr = sin(rotY)
        let x1 = p.0 * cyr - p.2 * syr
        let z1 = p.0 * syr + p.2 * cyr
        let cxr = cos(rotX), sxr = sin(rotX)
        let y2 = p.1 * cxr - z1 * sxr
        let z2 = p.1 * sxr + z1 * cxr
        let fov = 3.2
        let persp = fov / max(0.8, fov + z2)
        return (CGPoint(x: cx + x1 * scale * persp, y: cy + y2 * scale * persp), z2)
    }

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 30.0)) { ctx in
            let t = ctx.date.timeIntervalSinceReferenceDate
            let strikeAge = max(0, ctx.date.timeIntervalSince(lastStrikeDate))
            let accent = DreamObservatoryTheme.instBody

            GeometryReader { geo in
                Canvas { g, size in
                    let w = Double(size.width)
                    let h = Double(size.height)
                    let cx = w * 0.5
                    let cy = h * 0.44
                    let scale = min(w * 0.30, h * 0.34)
                    let rotY = t * (0.38 + macroY * 0.4) + userRotY
                    let rotX = 0.35 * sin(t * 0.25) + userRotX

                    // Astrolabe containment ring with 48 vernier ticks
                    let astroR = scale * 1.38
                    g.stroke(
                        Path(ellipseIn: CGRect(x: cx - astroR, y: cy - astroR, width: astroR * 2, height: astroR * 2)),
                        with: .color(accent.opacity(0.22)),
                        lineWidth: 0.9
                    )
                    for k in 0..<48 {
                        let a = Double(k) / 48.0 * 2.0 * Double.pi + t * 0.05
                        let r1 = astroR * (k % 4 == 0 ? 0.93 : 0.96)
                        let r2 = astroR * 1.02
                        var tick = Path()
                        tick.move(to: CGPoint(x: cx + cos(a) * r1, y: cy + sin(a) * r1))
                        tick.addLine(to: CGPoint(x: cx + cos(a) * r2, y: cy + sin(a) * r2))
                        g.stroke(tick, with: .color(DreamObservatoryTheme.sayrGold.opacity(k % 4 == 0 ? 0.42 : 0.16)), lineWidth: 0.9)
                    }

                    // 2 tilted singularity orbital rings
                    for ringIdx in 0..<2 {
                        var ring = Path()
                        let tilt = ringIdx == 0 ? 0.55 : -0.62
                        let rr = scale * (1.22 + Double(ringIdx) * 0.12)
                        for s in 0...48 {
                            let a = Double(s) / 48.0 * 2.0 * Double.pi
                            let lx = cos(a) * rr
                            let ly = sin(a) * rr * 0.34
                            let px = cx + lx * cos(tilt) - ly * sin(tilt)
                            let py = cy + lx * sin(tilt) + ly * cos(tilt)
                            if s == 0 { ring.move(to: CGPoint(x: px, y: py)) } else { ring.addLine(to: CGPoint(x: px, y: py)) }
                        }
                        ring.closeSubpath()
                        g.stroke(ring, with: .color((ringIdx == 0 ? theme.cyan : accent).opacity(0.28)), lineWidth: 1.0)
                    }

                    // Exo-shell 3D lattice (18x8)
                    let uCount = 18
                    let vCount = 8
                    var grid: [[(CGPoint, Double)]] = []
                    for iu in 0...uCount {
                        var row: [(CGPoint, Double)] = []
                        let u = Double(iu) / Double(uCount)
                        for iv in 0...vCount {
                            let v = Double(iv) / Double(vCount)
                            let pt3 = sampleRelicSurface(geom: geometryKind, u: u, v: v, t: t, absAmt: macroX)
                            row.append(project3D(pt3, rotY: rotY, rotX: rotX, cx: cx, cy: cy, scale: scale))
                        }
                        grid.append(row)
                    }

                    for iu in 0..<uCount {
                        for iv in 0..<vCount {
                            let a = grid[iu][iv]
                            let b = grid[iu + 1][iv]
                            let c = grid[iu][iv + 1]
                            let depthAlpha = max(0.14, min(0.88, 0.55 - a.1 * 0.25))
                            var seg = Path()
                            seg.move(to: a.0); seg.addLine(to: b.0)
                            seg.move(to: a.0); seg.addLine(to: c.0)
                            let wireCol = (pitchLock && (iu + iv) % 4 == 0) ? DreamObservatoryTheme.sayrGold : accent
                            g.stroke(seg, with: .color(wireCol.opacity(depthAlpha * 0.72)), lineWidth: 0.95)

                            // Luminous harmonic vertices on front-facing points
                            if a.1 < -0.15 && (iu % 3 == 0 && iv % 2 == 0) {
                                g.fill(
                                    Path(ellipseIn: CGRect(x: a.0.x - 2.2, y: a.0.y - 2.2, width: 4.4, height: 4.4)),
                                    with: .color(theme.cyan.opacity(0.85))
                                )
                            }
                        }
                    }

                    // Counter-rotating Endo-Core (10x5)
                    let endoScale = scale * 0.46
                    for iu in 0..<10 {
                        let u0 = Double(iu) / 10.0
                        let u1 = Double(iu + 1) / 10.0
                        for iv in 0..<5 {
                            let v0 = Double(iv) / 5.0
                            let pA = project3D(sampleRelicSurface(geom: geometryKind, u: u0, v: v0, t: -t * 1.3, absAmt: 0.4), rotY: -rotY * 1.4, rotX: -rotX, cx: cx, cy: cy, scale: endoScale)
                            let pB = project3D(sampleRelicSurface(geom: geometryKind, u: u1, v: v0, t: -t * 1.3, absAmt: 0.4), rotY: -rotY * 1.4, rotX: -rotX, cx: cx, cy: cy, scale: endoScale)
                            var seg = Path()
                            seg.move(to: pA.0); seg.addLine(to: pB.0)
                            g.stroke(seg, with: .color(DreamObservatoryTheme.sayrGold.opacity(0.55)), lineWidth: 0.85)
                        }
                    }

                    // Incandescent singularity core
                    let corePulse = 5.0 + 2.5 * sin(t * 3.5)
                    g.fill(Path(ellipseIn: CGRect(x: cx - corePulse * 2.2, y: cy - corePulse * 2.2, width: corePulse * 4.4, height: corePulse * 4.4)), with: .color(accent.opacity(0.28)))
                    g.fill(Path(ellipseIn: CGRect(x: cx - corePulse, y: cy - corePulse, width: corePulse * 2, height: corePulse * 2)), with: .color(.white.opacity(0.92)))

                    // Strike shockwave rings on click
                    if strikeAge < 1.1 {
                        let prog = strikeAge / 1.1
                        let sr = scale * (0.2 + prog * 1.55)
                        g.stroke(
                            Path(ellipseIn: CGRect(x: cx - sr, y: cy - sr, width: sr * 2, height: sr * 2)),
                            with: .color(DreamObservatoryTheme.sayrGold.opacity((1.0 - prog) * 0.9)),
                            lineWidth: CGFloat(2.8 * (1.0 - prog))
                        )
                    }

                    // Lower Abstract Spectral Aurora (16 vertical modal glow beams + Dry/Wet aurora curve)
                    let auroraTop = h * 0.72
                    let auroraBottom = h * 0.96
                    let auroraH = auroraBottom - auroraTop
                    var wetCurve = Path()
                    for m in 0..<16 {
                        let u = Double(m) / 15.0
                        let x = w * (0.06 + u * 0.88)
                        let env = 0.22 + 0.74 * abs(sin(t * (1.3 + Double(m) * 0.17) + macroX * 3.5)) * min(1.0, decaySec / 3.5 + 0.3)
                        let bh = auroraH * env
                        let col = (pitchLock && m % 3 == 0) ? DreamObservatoryTheme.sayrGold : (m % 2 == 0 ? accent : theme.cyan)
                        g.fill(
                            Path(roundedRect: CGRect(x: x - 2.5, y: auroraBottom - bh, width: 5, height: bh), cornerRadius: 2),
                            with: .linearGradient(
                                Gradient(colors: [col.opacity(0.85), col.opacity(0.08)]),
                                startPoint: CGPoint(x: x, y: auroraBottom - bh),
                                endPoint: CGPoint(x: x, y: auroraBottom)
                            )
                        )
                        let pt = CGPoint(x: x, y: auroraBottom - bh)
                        if m == 0 { wetCurve.move(to: pt) } else { wetCurve.addLine(to: pt) }
                    }
                    g.stroke(wetCurve, with: .color(theme.cyan.opacity(0.75)), lineWidth: 1.3)
                }
                .contentShape(Rectangle())
                .onTapGesture {
                    onStrike()
                }
                .gesture(
                    DragGesture(minimumDistance: 4)
                        .onChanged { val in
                            onSculpt(Double(val.translation.width) * 0.012, Double(val.translation.height) * 0.012)
                        }
                )
            }
            .background(theme.surface2.opacity(0.90))
            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).stroke(accent.opacity(0.35), lineWidth: 1))
            .overlay(alignment: .topLeading) {
                Text("RELICÁRIO \(geometryKind.rawValue.uppercased()) · \(materialName.uppercased()) · \(pitchLock ? "PITCH LOCK" : "FREE") · ARRASTE 3D")
                    .font(.system(size: 8.5, weight: .bold, design: .monospaced))
                    .foregroundStyle(accent)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
            }
        }
    }
}

// MARK: - 4. Sayr Optic: Prancheta Prismática · Espectro Mineral (1:1 optic-canvas.js)

struct DreamOpticPrismCanvas: View {
    let paletteName: String
    let sidechainFilterOn: Bool
    let macroX: Double
    let macroY: Double
    let clockRunning: Bool
    let bpm: Double
    let strokes: [DreamOpticStroke]
    let onBeginStroke: (CGPoint) -> Void
    let onAppendPoint: (CGPoint) -> Void
    let theme: DreamObservatoryTheme

    private static let mineralPigments: [Color] = [
        Color(red: 0.875, green: 0.722, blue: 0.424), // #dfb86c
        Color(red: 0.298, green: 0.788, blue: 0.941), // #4cc9f0
        Color(red: 0.784, green: 0.639, blue: 0.871), // #c8a3de
        Color(red: 0.204, green: 0.827, blue: 0.600), // #34d399
        Color(red: 0.910, green: 0.569, blue: 0.329), // #e89154
        Color(red: 0.376, green: 0.647, blue: 0.980), // #60a5fa
        Color(red: 0.910, green: 0.447, blue: 0.573), // #e87292
        Color(red: 0.639, green: 0.812, blue: 0.384)  // #a3cf62
    ]

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 30.0)) { ctx in
            let t = ctx.date.timeIntervalSinceReferenceDate
            let accent = DreamObservatoryTheme.instOptic
            let scanNorm = clockRunning ? (t * (bpm / 240.0)).truncatingRemainder(dividingBy: 1.0) : 0.35

            GeometryReader { geo in
                Canvas { g, size in
                    let w = Double(size.width)
                    let h = Double(size.height)

                    // Multi-tonal atmospheric nebula backdrop
                    g.fill(
                        Path(CGRect(origin: .zero, size: size)),
                        with: .radialGradient(
                            Gradient(colors: [accent.opacity(0.14), theme.violet.opacity(0.08), .clear]),
                            center: CGPoint(x: w * 0.25, y: h * 0.30),
                            startRadius: 8,
                            endRadius: max(w, h) * 0.65
                        )
                    )
                    g.fill(
                        Path(CGRect(origin: .zero, size: size)),
                        with: .radialGradient(
                            Gradient(colors: [theme.cyan.opacity(0.11), DreamObservatoryTheme.sayrGold.opacity(0.05), .clear]),
                            center: CGPoint(x: w * 0.78, y: h * 0.72),
                            startRadius: 8,
                            endRadius: max(w, h) * 0.55
                        )
                    )

                    // Top/bottom purfling inlay rules
                    var purfling = Path()
                    purfling.move(to: CGPoint(x: 10, y: 22)); purfling.addLine(to: CGPoint(x: w - 10, y: 22))
                    purfling.move(to: CGPoint(x: 10, y: h - 10)); purfling.addLine(to: CGPoint(x: w - 10, y: h - 10))
                    g.stroke(purfling, with: .color(DreamObservatoryTheme.sayrGold.opacity(0.28)), lineWidth: 0.8)

                    // Copperplate frequency grid (7040 Hz, 440 Hz, 220 Hz, 55 Hz)
                    let freqLines: [(yNorm: Double, label: String, major: Bool)] = [
                        (0.16, "7040 Hz", false),
                        (0.38, "880 Hz", false),
                        (0.54, "440 Hz", true),
                        (0.70, "220 Hz", true),
                        (0.88, "55 Hz", false)
                    ]
                    for fl in freqLines {
                        let y = h * fl.yNorm
                        var line = Path()
                        line.move(to: CGPoint(x: 10, y: y)); line.addLine(to: CGPoint(x: w - 10, y: y))
                        g.stroke(
                            line,
                            with: .color(DreamObservatoryTheme.sayrGold.opacity(fl.major ? 0.24 : 0.10)),
                            style: fl.major ? StrokeStyle(lineWidth: 0.9) : StrokeStyle(lineWidth: 0.7, dash: [3, 5])
                        )
                        g.draw(
                            Text(fl.label)
                                .font(.system(size: 7.5, weight: .semibold, design: .monospaced))
                                .foregroundStyle(DreamObservatoryTheme.sayrGold.opacity(0.58)),
                            at: CGPoint(x: w - 28, y: y - 6)
                        )
                    }

                    // 4-Pass Calligraphic Ink Strokes (Bloom -> Gradient Ribbon -> Overtone Filament -> Specular Core + Finials)
                    for stroke in strokes where stroke.points.count >= 2 {
                        let colA = Self.mineralPigments[stroke.pigmentIndex % Self.mineralPigments.count]
                        let colB = Self.mineralPigments[(stroke.pigmentIndex + 2) % Self.mineralPigments.count]
                        let colC = Self.mineralPigments[(stroke.pigmentIndex + 4) % Self.mineralPigments.count]

                        var mainPath = Path()
                        var overtonePath = Path()
                        for (idx, ptNorm) in stroke.points.enumerated() {
                            let x = Double(ptNorm.x) * w
                            let y = Double(ptNorm.y) * h
                            let wave = sin(Double(idx) * 0.45 + t * 2.8) * (4.0 + macroY * 6.0)
                            if idx == 0 {
                                mainPath.move(to: CGPoint(x: x, y: y))
                                overtonePath.move(to: CGPoint(x: x, y: y - 8.0 + wave))
                            } else {
                                mainPath.addLine(to: CGPoint(x: x, y: y))
                                overtonePath.addLine(to: CGPoint(x: x, y: y - 8.0 + wave))
                            }
                        }

                        // Pass 1: Chromatic bloom
                        g.stroke(mainPath, with: .color(colA.opacity(0.24)), style: StrokeStyle(lineWidth: 12.0, lineCap: .round, lineJoin: .round))
                        // Pass 2: 3-color gradient ribbon
                        g.stroke(
                            mainPath,
                            with: .linearGradient(
                                Gradient(colors: [colA, colB, colC]),
                                startPoint: CGPoint(x: 0, y: h * 0.5),
                                endPoint: CGPoint(x: w, y: h * 0.5)
                            ),
                            style: StrokeStyle(lineWidth: 4.5, lineCap: .round, lineJoin: .round)
                        )
                        // Pass 3: Complementary waving harmonic overtone filament
                        g.stroke(overtonePath, with: .color(colC.opacity(0.55)), style: StrokeStyle(lineWidth: 1.1, dash: [4, 3]))
                        // Pass 4: Specular hairline core
                        g.stroke(mainPath, with: .color(.white.opacity(0.82)), style: StrokeStyle(lineWidth: 1.2, lineCap: .round, lineJoin: .round))

                        // Diamond finials at endpoints
                        if let first = stroke.points.first, let last = stroke.points.last {
                            for ep in [first, last] {
                                let ex = Double(ep.x) * w
                                let ey = Double(ep.y) * h
                                var dia = Path()
                                dia.move(to: CGPoint(x: ex, y: ey - 4.5))
                                dia.addLine(to: CGPoint(x: ex + 4.5, y: ey))
                                dia.addLine(to: CGPoint(x: ex, y: ey + 4.5))
                                dia.addLine(to: CGPoint(x: ex - 4.5, y: ey))
                                dia.closeSubpath()
                                g.fill(dia, with: .color(DreamObservatoryTheme.sayrGold))
                            }
                        }
                    }

                    // Sidechain 16-Band Spectral Filter Curtain
                    if sidechainFilterOn {
                        var sc = Path()
                        for i in 0..<24 {
                            let u = Double(i) / 23.0
                            let x = 10.0 + u * (w - 20.0)
                            let y = h * 0.52 + sin(u * 10.0 + t * 2.2 + macroX * 3.0) * (h * 0.18)
                            if i == 0 { sc.move(to: CGPoint(x: x, y: y)) } else { sc.addLine(to: CGPoint(x: x, y: y)) }
                        }
                        g.stroke(sc, with: .color(theme.cyan.opacity(0.52)), style: StrokeStyle(lineWidth: 1.2, dash: [5, 4]))
                    }

                    // Dual-tone Astrolabe Playhead Needle + trailing spectral veil
                    let playX = 10.0 + scanNorm * (w - 20.0)
                    let veilW = min(64.0, playX - 10.0)
                    if veilW > 2 {
                        g.fill(
                            Path(CGRect(x: playX - veilW, y: 22, width: veilW, height: h - 32)),
                            with: .linearGradient(
                                Gradient(colors: [.clear, theme.cyan.opacity(0.18)]),
                                startPoint: CGPoint(x: playX - veilW, y: h * 0.5),
                                endPoint: CGPoint(x: playX, y: h * 0.5)
                            )
                        )
                    }
                    var needle = Path()
                    needle.move(to: CGPoint(x: playX, y: 22)); needle.addLine(to: CGPoint(x: playX, y: h - 10))
                    g.stroke(needle, with: .color(DreamObservatoryTheme.sayrGold.opacity(0.92)), lineWidth: 1.6)
                    g.fill(Path(ellipseIn: CGRect(x: playX - 3.5, y: 18.5, width: 7, height: 7)), with: .color(theme.cyan))
                }
                .contentShape(Rectangle())
                .gesture(
                    DragGesture(minimumDistance: 0)
                        .onChanged { val in
                            let nx = max(0.03, min(0.97, val.location.x / max(1, geo.size.width)))
                            let ny = max(0.12, min(0.92, val.location.y / max(1, geo.size.height)))
                            let pt = CGPoint(x: nx, y: ny)
                            if val.translation == .zero {
                                onBeginStroke(pt)
                            } else {
                                onAppendPoint(pt)
                            }
                        }
                )
            }
            .background(theme.surface2.opacity(0.90))
            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).stroke(accent.opacity(0.35), lineWidth: 1))
            .overlay(alignment: .topLeading) {
                Text("PRANCHETA \(paletteName.uppercased()) · 32 PARCIAIS · \(sidechainFilterOn ? "SIDECHAIN 16B" : "ADITIVO") · DESENHE NO CANVAS")
                    .font(.system(size: 8.5, weight: .bold, design: .monospaced))
                    .foregroundStyle(accent)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
            }
        }
    }
}

// MARK: - Interactive XY Macro Pad (Cockpit Rack)

struct DreamXYMacroPadView: View {
    @Binding var x: Double
    @Binding var y: Double
    let theme: DreamObservatoryTheme

    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width
            let h = geo.size.height
            ZStack {
                Canvas { g, size in
                    for i in 1..<4 {
                        let gx = size.width * CGFloat(i) / 4.0
                        let gy = size.height * CGFloat(i) / 4.0
                        var p = Path()
                        p.move(to: CGPoint(x: gx, y: 0)); p.addLine(to: CGPoint(x: gx, y: size.height))
                        p.move(to: CGPoint(x: 0, y: gy)); p.addLine(to: CGPoint(x: size.width, y: gy))
                        g.stroke(p, with: .color(theme.text.opacity(0.08)), lineWidth: 0.8)
                    }
                    let px = CGFloat(x) * size.width
                    let py = CGFloat(1.0 - y) * size.height
                    var cross = Path()
                    cross.move(to: CGPoint(x: px, y: 0)); cross.addLine(to: CGPoint(x: px, y: size.height))
                    cross.move(to: CGPoint(x: 0, y: py)); cross.addLine(to: CGPoint(x: size.width, y: py))
                    g.stroke(cross, with: .color(theme.cyan.opacity(0.35)), lineWidth: 1)

                    g.fill(Path(ellipseIn: CGRect(x: px - 12, y: py - 12, width: 24, height: 24)), with: .color(theme.cyan.opacity(0.22)))
                    g.fill(Path(ellipseIn: CGRect(x: px - 5.5, y: py - 5.5, width: 11, height: 11)), with: .color(DreamObservatoryTheme.sayrGold))
                }
            }
            .background(theme.surface2)
            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 10, style: .continuous).stroke(theme.border, lineWidth: 1))
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { val in
                        x = max(0.0, min(1.0, Double(val.location.x / max(1, w))))
                        y = max(0.0, min(1.0, 1.0 - Double(val.location.y / max(1, h))))
                    }
            )
        }
    }
}

// MARK: - Interactive Binaural 3D HRTF Radar (Cockpit Rack)

struct DreamRadar3DView: View {
    @Binding var azimuthDeg: Double
    let elevationDeg: Double
    let autoOrbitHz: Double
    let enabled: Bool
    let theme: DreamObservatoryTheme

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 30.0)) { ctx in
            let t = ctx.date.timeIntervalSinceReferenceDate
            let effAz = enabled && autoOrbitHz > 0.005 ? (azimuthDeg + t * autoOrbitHz * 360.0) : azimuthDeg
            let rad = (effAz - 90.0) * Double.pi / 180.0

            GeometryReader { geo in
                Canvas { g, size in
                    let cx = size.width * 0.5
                    let cy = size.height * 0.5
                    let r = min(size.width, size.height) * 0.42

                    for f in [0.35, 0.68, 1.0] {
                        let rr = r * f
                        g.stroke(Path(ellipseIn: CGRect(x: cx - rr, y: cy - rr, width: rr * 2, height: rr * 2)), with: .color(theme.cyan.opacity(0.20)), lineWidth: 1)
                    }
                    let elevNorm = 1.0 - min(0.75, abs(elevationDeg) / 90.0)
                    let px = cx + CGFloat(cos(rad)) * r * CGFloat(elevNorm)
                    let py = cy + CGFloat(sin(rad)) * r * CGFloat(elevNorm)

                    var ray = Path()
                    ray.move(to: CGPoint(x: cx, y: cy))
                    ray.addLine(to: CGPoint(x: px, y: py))
                    g.stroke(ray, with: .color(theme.violet.opacity(0.65)), lineWidth: 1.5)

                    g.fill(Path(ellipseIn: CGRect(x: cx - 3.5, y: cy - 3.5, width: 7, height: 7)), with: .color(theme.text.opacity(0.6)))
                    g.fill(Path(ellipseIn: CGRect(x: px - 9, y: py - 9, width: 18, height: 18)), with: .color(theme.cyan.opacity(enabled ? 0.28 : 0.12)))
                    g.fill(Path(ellipseIn: CGRect(x: px - 5, y: py - 5, width: 10, height: 10)), with: .color(enabled ? theme.cyan : theme.muted))
                }
                .background(theme.surface2)
                .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 10, style: .continuous).stroke(theme.border, lineWidth: 1))
                .gesture(
                    DragGesture(minimumDistance: 0)
                        .onChanged { val in
                            let dx = Double(val.location.x - geo.size.width * 0.5)
                            let dy = Double(val.location.y - geo.size.height * 0.5)
                            var deg = atan2(dy, dx) * 180.0 / Double.pi + 90.0
                            if deg < 0 { deg += 360.0 }
                            azimuthDeg = deg
                        }
                )
            }
        }
    }
}

// MARK: - Master Dichroic Spectrum Strip (Cockpit Rack Bar)

struct DreamMasterSpectrumStrip: View {
    let energy: Double
    let theme: DreamObservatoryTheme

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 30.0)) { ctx in
            let t = ctx.date.timeIntervalSinceReferenceDate
            Canvas { g, size in
                let bars = 28
                let gap: CGFloat = 2
                let bw = max(2, (size.width - gap * CGFloat(bars + 1)) / CGFloat(bars))
                for i in 0..<bars {
                    let u = Double(i) / Double(bars - 1)
                    let v = (0.18 + 0.78 * max(0.15, energy)) * abs(sin(t * (2.2 + u * 3.1) + u * 6.0)) * (1.0 - u * 0.35)
                    let bh = max(2, CGFloat(v) * (size.height - 4))
                    let x = gap + CGFloat(i) * (bw + gap)
                    let col = u < 0.35 ? theme.cyan : (u < 0.70 ? theme.violet : theme.coral)
                    g.fill(Path(roundedRect: CGRect(x: x, y: size.height - bh - 2, width: bw, height: bh), cornerRadius: 1.5), with: .color(col.opacity(0.85)))
                }
            }
            .background(theme.surface2)
            .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 6, style: .continuous).stroke(theme.border, lineWidth: 0.8))
        }
    }
}
