import SwiftUI
import AppKit

// MARK: - Sayr Dream Suite · Observatório "Matéria dos Sonhos" Visual Kit
// Port 1:1 dos 4 renderers Web (tape-canvas.js, kinetix-canvas.js, body-canvas.js, optic-canvas.js)
// Estética orgânica, luminosa e artesanal em obsidiana quente, ouro brunido, ametista mineral e azul Bósforo.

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

    // Pigmentos minerais / alquímicos oficiais da Matéria dos Sonhos (zero neon cyberpunk)
    static let sayrGold    = Color(red: 0.875, green: 0.722, blue: 0.424) // #DFB86C Ouro Brunido
    static let instTape    = Color(red: 0.875, green: 0.722, blue: 0.424) // #DFB86C Ouro / Âmbar Magnético
    static let instKinetix = Color(red: 0.482, green: 0.722, blue: 0.871) // #7BB8DE Azul Bósforo / Safira
    static let instBody    = Color(red: 0.784, green: 0.639, blue: 0.871) // #C8A3DE Ametista Mineral
    static let instOptic   = Color(red: 0.851, green: 0.545, blue: 0.373) // #D98B5F Cobre Âmbar / Tinta

    // Paleta oficial de 8 pigmentos minerais (idêntica ao tape-canvas.js / kinetix-canvas.js / optic-canvas.js)
    static let mineralSpectrum: [Color] = [
        Color(red: 0.875, green: 0.722, blue: 0.424), // 0: #DFB86C Ouro Brunido
        Color(red: 0.482, green: 0.722, blue: 0.871), // 1: #7BB8DE Azul Bósforo
        Color(red: 0.784, green: 0.639, blue: 0.871), // 2: #C8A3DE Ametista Real
        Color(red: 0.369, green: 0.639, blue: 0.580), // 3: #5EA394 Verdigris Sálvia
        Color(red: 0.851, green: 0.545, blue: 0.373), // 4: #D98B5F Cobre Terracota
        Color(red: 0.553, green: 0.651, blue: 0.839), // 5: #8DA6D6 Lápis-Lazúli
        Color(red: 0.788, green: 0.471, blue: 0.510), // 6: #C97882 Carmim Velado
        Color(red: 0.659, green: 0.722, blue: 0.471)  // 7: #A8B878 Celadon
    ]

    static let all: [DreamObservatoryTheme] = [
        DreamObservatoryTheme(
            id: "santuario_sonhos", name: "Santuário dos Sonhos", isLight: false,
            bg: Color(red: 0.051, green: 0.035, blue: 0.027),       // #0D0907 Obsidiana quente
            surface: Color(red: 0.086, green: 0.063, blue: 0.051),  // #16100D Ébano
            surface2: Color(red: 0.067, green: 0.047, blue: 0.039), // #110C0A Recuo
            text: Color(red: 0.953, green: 0.898, blue: 0.816),     // #F3E5D0 Pergaminho vivo
            muted: Color(red: 0.749, green: 0.702, blue: 0.639),    // #BFB3A3 Sépia suave
            accent: Color(red: 0.875, green: 0.722, blue: 0.424),   // #DFB86C Ouro Brunido
            cyan: Color(red: 0.482, green: 0.722, blue: 0.871),     // #7BB8DE Bósforo
            violet: Color(red: 0.784, green: 0.639, blue: 0.871),   // #C8A3DE Ametista
            coral: Color(red: 0.851, green: 0.545, blue: 0.373),    // #D98B5F Cobre
            border: Color(red: 0.875, green: 0.722, blue: 0.424).opacity(0.28)
        ),
        DreamObservatoryTheme(
            id: "obsidiana_mercurio", name: "Obsidiana & Mercúrio", isLight: false,
            bg: Color(red: 0.043, green: 0.047, blue: 0.055),
            surface: Color(red: 0.075, green: 0.082, blue: 0.094),
            surface2: Color(red: 0.059, green: 0.063, blue: 0.075),
            text: Color(red: 0.941, green: 0.933, blue: 0.914),
            muted: Color(red: 0.647, green: 0.663, blue: 0.686),
            accent: Color(red: 0.847, green: 0.812, blue: 0.733),
            cyan: Color(red: 0.451, green: 0.729, blue: 0.761),
            violet: Color(red: 0.698, green: 0.651, blue: 0.835),
            coral: Color(red: 0.820, green: 0.541, blue: 0.471),
            border: Color(red: 0.847, green: 0.812, blue: 0.733).opacity(0.26)
        ),
        DreamObservatoryTheme(
            id: "veludo_astral", name: "Veludo Astral", isLight: false,
            bg: Color(red: 0.055, green: 0.039, blue: 0.071),
            surface: Color(red: 0.094, green: 0.067, blue: 0.118),
            surface2: Color(red: 0.075, green: 0.051, blue: 0.094),
            text: Color(red: 0.953, green: 0.918, blue: 0.957),
            muted: Color(red: 0.722, green: 0.663, blue: 0.765),
            accent: Color(red: 0.784, green: 0.639, blue: 0.871),
            cyan: Color(red: 0.482, green: 0.722, blue: 0.871),
            violet: Color(red: 0.875, green: 0.722, blue: 0.424),
            coral: Color(red: 0.788, green: 0.471, blue: 0.510),
            border: Color(red: 0.784, green: 0.639, blue: 0.871).opacity(0.30)
        ),
        DreamObservatoryTheme(
            id: "ambar_vulcanico", name: "Âmbar Vulcânico", isLight: false,
            bg: Color(red: 0.063, green: 0.039, blue: 0.031),
            surface: Color(red: 0.106, green: 0.067, blue: 0.055),
            surface2: Color(red: 0.086, green: 0.051, blue: 0.043),
            text: Color(red: 0.969, green: 0.918, blue: 0.859),
            muted: Color(red: 0.745, green: 0.643, blue: 0.580),
            accent: Color(red: 0.851, green: 0.545, blue: 0.373),
            cyan: Color(red: 0.369, green: 0.639, blue: 0.580),
            violet: Color(red: 0.875, green: 0.722, blue: 0.424),
            coral: Color(red: 0.788, green: 0.471, blue: 0.510),
            border: Color(red: 0.851, green: 0.545, blue: 0.373).opacity(0.30)
        ),
        DreamObservatoryTheme(
            id: "pergaminho_solar", name: "Pergaminho Solar", isLight: true,
            bg: Color(red: 0.953, green: 0.933, blue: 0.894),
            surface: Color(red: 0.925, green: 0.898, blue: 0.847),
            surface2: Color(red: 0.973, green: 0.957, blue: 0.925),
            text: Color(red: 0.149, green: 0.114, blue: 0.078),
            muted: Color(red: 0.427, green: 0.361, blue: 0.286),
            accent: Color(red: 0.604, green: 0.396, blue: 0.082),
            cyan: Color(red: 0.078, green: 0.467, blue: 0.612),
            violet: Color(red: 0.451, green: 0.267, blue: 0.600),
            coral: Color(red: 0.722, green: 0.353, blue: 0.110),
            border: Color(red: 0.604, green: 0.396, blue: 0.082).opacity(0.28)
        ),
        DreamObservatoryTheme(
            id: "opala_nebulosa", name: "Opala Nebulosa", isLight: true,
            bg: Color(red: 0.941, green: 0.949, blue: 0.937),
            surface: Color(red: 0.906, green: 0.922, blue: 0.906),
            surface2: Color(red: 0.961, green: 0.969, blue: 0.961),
            text: Color(red: 0.106, green: 0.141, blue: 0.133),
            muted: Color(red: 0.333, green: 0.400, blue: 0.388),
            accent: Color(red: 0.094, green: 0.478, blue: 0.357),
            cyan: Color(red: 0.145, green: 0.369, blue: 0.690),
            violet: Color(red: 0.431, green: 0.275, blue: 0.541),
            coral: Color(red: 0.678, green: 0.204, blue: 0.345),
            border: Color(red: 0.094, green: 0.478, blue: 0.357).opacity(0.28)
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
                    .fill(accent.opacity(0.16))
                Image(systemName: fallbackSymbol)
                    .font(.system(size: size * 0.52, weight: .semibold))
                    .foregroundStyle(accent)
            }
            .frame(width: size, height: size)
        }
    }
}

// MARK: - Shared Types for Interactive Web-Fidelity Canvases

/// Topologias exatas do Sayr Body Web (`app-sayr-body/index.html`)
enum DreamBodyGeometry: String, CaseIterable, Identifiable {
    case monolith = "Monólito"
    case plate    = "Möbius"
    case membrane = "Medusa"
    case tube     = "Vórtice"
    var id: String { rawValue }
}

struct DreamOpticStroke: Identifiable {
    let id = UUID()
    var points: [CGPoint] // Normalized 0...1 in X and Y
    var pigmentIndex: Int
}

// MARK: - Atmospheric "Matéria dos Sonhos" Backdrop (Luminous Silk & Warm Sanctuary)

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

                let driftX = cos(t * 0.16) * w * 0.06
                let driftY = sin(t * 0.12) * h * 0.05
                let veilOpacity = theme.isLight ? 0.11 : 0.16

                // Warm amber-gold & amethyst dream nebula washes
                g.fill(
                    Path(CGRect(origin: .zero, size: size)),
                    with: .radialGradient(
                        Gradient(colors: [activeAccent.opacity(veilOpacity), theme.violet.opacity(veilOpacity * 0.42), .clear]),
                        center: CGPoint(x: w * 0.22 + driftX, y: h * 0.20 + driftY),
                        startRadius: 16,
                        endRadius: max(w, h) * 0.66
                    )
                )
                g.fill(
                    Path(CGRect(origin: .zero, size: size)),
                    with: .radialGradient(
                        Gradient(colors: [theme.violet.opacity(veilOpacity * 0.68), theme.cyan.opacity(veilOpacity * 0.30), .clear]),
                        center: CGPoint(x: w * 0.80 - driftX, y: h * 0.78 - driftY),
                        startRadius: 16,
                        endRadius: max(w, h) * 0.60
                    )
                )

                // Subtle asymmetric engraved astrolabe horizon arcs (manuscript filigree)
                let cx = w * 0.5
                let cy = h * 0.5
                let rBase = min(w, h) * 0.46
                for (i, factor) in [0.58, 0.88, 1.16].enumerated() {
                    let r = rBase * factor
                    let a0 = t * (0.025 + Double(i) * 0.008) * (i % 2 == 0 ? 1 : -1) + Double(i) * 1.4
                    var arc = Path()
                    arc.addArc(center: CGPoint(x: cx, y: cy), radius: r, startAngle: .radians(a0), endAngle: .radians(a0 + 1.85), clockwise: false)
                    g.stroke(arc, with: .color(DreamObservatoryTheme.sayrGold.opacity(theme.isLight ? 0.09 : 0.048)), lineWidth: 0.8)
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

    private func orbitPoint(i: Int, angle a: Double, t: Double, cx: Double, cy: Double, baseR: Double, extraR: Double) -> CGPoint {
        let seed = Double(i) * 1.6180339
        let lobeA = Double(2 + (i % 3))
        let lobeB = Double(3 + ((i * 2) % 4))
        let drift = t * (0.24 + Double(i) * 0.06) * (i % 2 == 0 ? 1.0 : -1.0)
        let warpScale = 1.0 + oxidation * 0.45 + macroX * 0.30
        let warp = (0.115 * sin(lobeA * a + drift + seed)
            + 0.068 * cos(lobeB * a - drift * 0.72 + seed * 1.7)
            + 0.032 * sin((lobeA + lobeB) * a + t * 0.55 + Double(i))) * warpScale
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

    private func drawShard(in g: inout GraphicsContext, x: Double, y: Double, tangent: Double, size: Double, color: Color, ink: Color) {
        var p = Path()
        let ct = cos(tangent)
        let st = sin(tangent)
        func rot(_ lx: Double, _ ly: Double) -> CGPoint {
            CGPoint(x: x + lx * ct - ly * st, y: y + lx * st + ly * ct)
        }
        p.move(to: rot(size * 1.78, 0))
        p.addLine(to: rot(-size * 0.45, -size * 0.65))
        p.addLine(to: rot(-size * 1.15, 0))
        p.addLine(to: rot(-size * 0.45, size * 0.65))
        p.closeSubpath()
        g.fill(p, with: .color(color.opacity(0.32)))
        g.stroke(p, with: .color(color), lineWidth: 1.35)

        var core = Path()
        core.move(to: rot(size * 1.02, 0))
        core.addLine(to: rot(-size * 0.2, -size * 0.28))
        core.addLine(to: rot(-size * 0.6, 0))
        core.addLine(to: rot(-size * 0.2, size * 0.28))
        core.closeSubpath()
        g.fill(core, with: .color(ink.opacity(0.92)))
    }

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 30.0)) { ctx in
            let t = ctx.date.timeIntervalSinceReferenceDate
            let speedMul = pow(2.0, Double(varispeed24) / 24.0) * (bpm / 100.0)
            let accent = freeze ? theme.cyan : DreamObservatoryTheme.sayrGold

            GeometryReader { geo in
                Canvas { g, size in
                    let w = Double(size.width)
                    let h = Double(size.height)
                    let cx = w * 0.5
                    let cy = h * 0.52
                    let minDim = min(w, h)
                    let maxR = minDim * 0.42
                    let minR = minDim * 0.14

                    // Warm atmospheric dream-matter nebula wash
                    g.fill(
                        Path(CGRect(origin: .zero, size: size)),
                        with: .radialGradient(
                            Gradient(colors: [accent.opacity(0.15), theme.violet.opacity(0.08), .clear]),
                            center: CGPoint(x: cx, y: cy),
                            startRadius: 8,
                            endRadius: maxR * 1.42
                        )
                    )

                    // 5 asymmetric floating horizon arcs
                    for aIdx in 0..<5 {
                        let rArc = minR + (maxR - minR) * (0.20 + Double(aIdx) * 0.21)
                        let startA = t * (0.07 + Double(aIdx) * 0.022) * (aIdx % 2 == 0 ? 1 : -1) + Double(aIdx) * 1.3
                        let span = 0.52 + Double(aIdx % 3) * 0.36
                        var arc = Path()
                        arc.addArc(center: CGPoint(x: cx, y: cy), radius: rArc, startAngle: .radians(startA), endAngle: .radians(startA + span), clockwise: false)
                        g.stroke(arc, with: .color(DreamObservatoryTheme.sayrGold.opacity(0.18)), lineWidth: 0.85)
                    }

                    // 4 Non-Euclidean Organic Tape Orbits (exact 8-pigment mineral palette)
                    let count = 4
                    var headPoints: [CGPoint] = []
                    for i in 0..<count {
                        let frac = Double(i) / Double(max(1, count - 1))
                        let baseR = minR + (maxR - minR) * (0.20 + frac * 0.78)
                        let col = freeze ? theme.cyan : DreamObservatoryTheme.mineralSpectrum[i % DreamObservatoryTheme.mineralSpectrum.count]
                        let ratio = i < ratios.count ? ratios[i] : 1.0
                        let isFocused = (i == activeOrbitIndex)
                        let phase = (freeze ? Double(i) * 1.15 : t * (clockRunning ? 1.05 : 0.28) * speedMul / max(0.25, ratio)) + (isFocused ? scrubPhaseOffset : 0)

                        // Soft silk-matter body + echo contour
                        let steps = 76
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

                        g.stroke(outerPath, with: .color(col.opacity(isFocused ? 0.22 : 0.11)), lineWidth: isFocused ? 10.5 : 6.5)
                        g.stroke(echoPath, with: .color(col.opacity(0.20)), lineWidth: 0.75)
                        g.stroke(outerPath, with: .color(col.opacity(isFocused ? 0.86 : 0.50)), lineWidth: isFocused ? 1.55 : 1.0)

                        // Liquid-light comet wake along organic contour
                        let wakeLen = 0.78 + macroY * 0.92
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
                            let alpha = pow(1.0 - f0, 1.8) * (isFocused ? 0.90 : 0.62)
                            g.stroke(seg, with: .color(col.opacity(alpha)), lineWidth: CGFloat(3.4 * (1.0 - f0 * 0.65)))
                        }

                        // Primary tangential sculpted luminous shard head
                        let headPt = orbitPoint(i: i, angle: phase, t: t, cx: cx, cy: cy, baseR: baseR, extraR: 0)
                        let headNext = orbitPoint(i: i, angle: phase + 0.04, t: t, cx: cx, cy: cy, baseR: baseR, extraR: 0)
                        let tangent = atan2(Double(headNext.y - headPt.y), Double(headNext.x - headPt.x))
                        drawShard(in: &g, x: Double(headPt.x), y: Double(headPt.y), tangent: tangent, size: isFocused ? 7.2 : 5.6, color: col, ink: theme.text)
                        headPoints.append(headPt)

                        // Secondary Dual-Head Canon diamond
                        let canonPt = orbitPoint(i: i, angle: phase + Double.pi * 0.62, t: t, cx: cx, cy: cy, baseR: baseR, extraR: 0)
                        var dia = Path()
                        let ds: CGFloat = 3.4
                        dia.move(to: CGPoint(x: canonPt.x, y: canonPt.y - ds))
                        dia.addLine(to: CGPoint(x: canonPt.x + ds, y: canonPt.y))
                        dia.addLine(to: CGPoint(x: canonPt.x, y: canonPt.y + ds))
                        dia.addLine(to: CGPoint(x: canonPt.x - ds, y: canonPt.y))
                        dia.closeSubpath()
                        g.fill(dia, with: .color(DreamObservatoryTheme.sayrGold.opacity(0.86)))
                    }

                    // Curved Bézier crosstalk resonance filaments between heads
                    if headPoints.count >= 2 {
                        for i in 0..<headPoints.count {
                            let p1 = headPoints[i]
                            let p2 = headPoints[(i + 1) % headPoints.count]
                            var fil = Path()
                            fil.move(to: p1)
                            let ctrl = CGPoint(
                                x: cx + (Double(p1.x + p2.x) * 0.5 - cx) * 0.34,
                                y: cy + (Double(p1.y + p2.y) * 0.5 - cy) * 0.34
                            )
                            fil.addQuadCurve(to: p2, control: ctrl)
                            g.stroke(fil, with: .color(DreamObservatoryTheme.sayrGold.opacity(0.24 + macroX * 0.25)), lineWidth: 0.95)
                        }
                    }

                    // Breathing Dream-Core Hub: intertwined torus-knot ribbons (p=3,q=5 & p=2,q=3) + obsidian sanctuary disk
                    let coreR = minR * 0.70
                    for (pVal, qVal, knotCol) in [(3.0, 5.0, DreamObservatoryTheme.sayrGold), (2.0, 3.0, theme.violet)] {
                        var knot = Path()
                        let kSteps = 68
                        for s in 0...kSteps {
                            let u = (Double(s) / Double(kSteps)) * 2.0 * Double.pi
                            let rr = coreR * (0.68 + 0.32 * cos(qVal * u + t * 0.78))
                            let kx = cx + rr * cos(pVal * u + t * 0.42)
                            let ky = cy + rr * sin(pVal * u + t * 0.42) * 0.88
                            if s == 0 { knot.move(to: CGPoint(x: kx, y: ky)) }
                            else { knot.addLine(to: CGPoint(x: kx, y: ky)) }
                        }
                        knot.closeSubpath()
                        g.stroke(knot, with: .color(knotCol.opacity(0.68)), lineWidth: 1.2)
                    }
                    let obsR = coreR * 0.38
                    g.fill(Path(ellipseIn: CGRect(x: cx - obsR, y: cy - obsR, width: obsR * 2, height: obsR * 2)), with: .color(theme.bg))
                    g.stroke(Path(ellipseIn: CGRect(x: cx - obsR, y: cy - obsR, width: obsR * 2, height: obsR * 2)), with: .color(DreamObservatoryTheme.sayrGold.opacity(0.75)), lineWidth: 1.15)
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
            .background(theme.surface2.opacity(0.92))
            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).stroke(DreamObservatoryTheme.sayrGold.opacity(0.32), lineWidth: 0.9))
            .overlay(alignment: .topLeading) {
                Text("IQA' \(iqaName.uppercased()) · VARISPEED \(varispeed24 >= 0 ? "+\(varispeed24)" : "\(varispeed24)") qT · ÓRBITA \(activeOrbitIndex + 1)")
                    .font(.system(size: 8.5, weight: .semibold, design: .monospaced))
                    .foregroundStyle(accent)
                    .padding(.horizontal, 9)
                    .padding(.vertical, 5)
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
            let gold = DreamObservatoryTheme.sayrGold
            let amethyst = theme.violet
            let bosphorus = DreamObservatoryTheme.instKinetix
            let sage = DreamObservatoryTheme.mineralSpectrum[3]
            let speed = (clockRunning ? 1.0 : 0.34) * (bpm / 100.0) * (0.55 + macroY * 1.10)

            Canvas { g, size in
                let w = Double(size.width)
                let h = Double(size.height)
                let cx = w * 0.5
                let cy = h * 0.52
                let maxR = min(w, h) * 0.43

                // 1. Deep Abyssal Gravitational Well Halo (amethyst + gold + sage)
                g.fill(
                    Path(CGRect(origin: .zero, size: size)),
                    with: .radialGradient(
                        Gradient(colors: [amethyst.opacity(0.20), gold.opacity(0.11), sage.opacity(0.05), .clear]),
                        center: CGPoint(x: cx, y: cy),
                        startRadius: 6,
                        endRadius: maxR * 1.28
                    )
                )

                // 2. Broken Elliptic Horizon Arcs (replaces rigid Cartesian bullseyes)
                for k in 0..<6 {
                    let r = maxR * (0.36 + Double(k) * 0.11)
                    let a0 = t * (0.06 + Double(k) * 0.018) * (k % 2 == 0 ? 1 : -1) + Double(k) * 1.18
                    let span = 0.55 + Double(k % 3) * 0.38
                    var arc = Path()
                    arc.addArc(center: CGPoint(x: cx, y: cy), radius: r, startAngle: .radians(a0), endAngle: .radians(a0 + span), clockwise: false)
                    g.stroke(arc, with: .color((k % 3 == 0 ? gold : theme.text).opacity(k % 3 == 0 ? 0.34 : 0.12)), lineWidth: k % 3 == 0 ? 1.1 : 0.75)
                }

                // 3. Engraved Harmonic Trigger Portals (+0, +3, +7, +10)
                let portals: [(dx: Double, dy: Double, r: Double, label: String)] = [
                    (-0.56, -0.36, 0.14, "+0"),
                    ( 0.58, -0.30, 0.14, "+3"),
                    ( 0.50,  0.42, 0.14, "+7"),
                    (-0.52,  0.40, 0.14, "+10")
                ]
                for (pIdx, zp) in portals.enumerated() {
                    let zx = cx + zp.dx * maxR
                    let zy = cy + zp.dy * maxR
                    let zr = zp.r * maxR
                    let pulse = 0.5 + 0.5 * sin(t * 2.1 + Double(pIdx) * 1.5)
                    g.fill(Path(ellipseIn: CGRect(x: zx - zr, y: zy - zr, width: zr * 2, height: zr * 2)), with: .color(gold.opacity(0.04 + pulse * 0.08)))
                    g.stroke(Path(ellipseIn: CGRect(x: zx - zr, y: zy - zr, width: zr * 2, height: zr * 2)), with: .color(gold.opacity(0.28 + pulse * 0.25)), lineWidth: 1.0)
                    g.stroke(Path(ellipseIn: CGRect(x: zx - zr * 0.80, y: zy - zr * 0.80, width: zr * 1.6, height: zr * 1.6)), with: .color(theme.text.opacity(0.20)), style: StrokeStyle(lineWidth: 0.75, dash: [3, 4]))
                    g.draw(
                        Text(zp.label)
                            .font(.system(size: 8.0, weight: .semibold, design: .monospaced))
                            .foregroundStyle(theme.text.opacity(0.75)),
                        at: CGPoint(x: zx, y: zy)
                    )
                }

                // 4. 3 Asymmetric 4D-Projected Morphing Hyper-Torus Ribbons (p=3,q=7; p=2,q=5; p=5,q=8)
                let coreR = maxR * 0.24
                let ribbons: [(Double, Double, Double, Color, Double)] = [
                    (3, 7, 1.95, gold, 0.32),
                    (2, 5, 1.52, amethyst, -0.44),
                    (5, 8, 1.15, sage, 0.56)
                ]
                for (ri, rb) in ribbons.enumerated() {
                    var path = Path()
                    let segs = 90
                    let tilt = t * rb.4 * 0.45 + Double(ri) * 1.04
                    let ct = cos(tilt), st = sin(tilt)
                    for s in 0...segs {
                        let u = (Double(s) / Double(segs)) * 2.0 * Double.pi
                        let w4 = sin(rb.1 * u + t * rb.4 * 1.9 + Double(ri) * 2.0)
                        let depth = 0.62 + 0.38 * cos(rb.0 * u - t * rb.4 * 1.2)
                        let rr = coreR * rb.2 * (0.58 + 0.32 * w4 + 0.12 * sin((rb.0 + rb.1) * u + t))
                        let x3 = cos(u * 2.0 + t * rb.4) * rr
                        let y3 = sin(u * 3.0 - t * rb.4 * 0.8) * rr * depth
                        let px = cx + x3 * ct - y3 * st
                        let py = cy + x3 * st + y3 * ct
                        if s == 0 { path.move(to: CGPoint(x: px, y: py)) }
                        else { path.addLine(to: CGPoint(x: px, y: py)) }
                    }
                    path.closeSubpath()
                    g.stroke(path, with: .color(rb.3.opacity(0.48)), lineWidth: 1.15)
                }

                // 5. Fractured Gravitational Lensing Shards orbiting in counter-phase
                for sIdx in 0..<5 {
                    let ang = t * (0.38 + Double(sIdx) * 0.10) * (sIdx % 2 == 0 ? 1 : -1) + Double(sIdx) * 1.256
                    let rx = coreR * (1.25 + Double(sIdx) * 0.30)
                    let ry = coreR * (0.52 + Double(sIdx % 3) * 0.22)
                    let span = 0.35 + Double(sIdx % 2) * 0.22
                    let rot = ang * 0.35 + Double(sIdx) * 0.72
                    var shardArc = Path()
                    for k in 0...14 {
                        let a = ang + (Double(k) / 14.0) * span
                        let lx = cos(a) * rx
                        let ly = sin(a) * ry
                        let px = cx + lx * cos(rot) - ly * sin(rot)
                        let py = cy + lx * sin(rot) + ly * cos(rot)
                        if k == 0 { shardArc.move(to: CGPoint(x: px, y: py)) }
                        else { shardArc.addLine(to: CGPoint(x: px, y: py)) }
                    }
                    g.stroke(shardArc, with: .color((sIdx % 2 == 0 ? gold : amethyst).opacity(0.65)), style: StrokeStyle(lineWidth: 1.8 - Double(sIdx) * 0.2, lineCap: .round))
                }

                // 6. Simultaneous Physical Layers (Pendulums + Diamond Orbits + Colliding Particles)
                var bodyPts: [(CGPoint, Color)] = []

                // Layer A: Articulated Multi-Link Pendulum Chain
                let th1 = sin(t * 1.38 * speed) * (1.02 + macroX * 0.55) + Double.pi * 0.5
                let th2 = th1 + sin(t * 2.25 * speed + 0.7) * 1.22
                let p1 = CGPoint(x: cx + cos(th1) * maxR * 0.44, y: cy + sin(th1) * maxR * 0.44)
                let p2 = CGPoint(x: Double(p1.x) + cos(th2) * maxR * 0.36, y: Double(p1.y) + sin(th2) * maxR * 0.36)
                var arm = Path()
                arm.move(to: CGPoint(x: cx, y: cy)); arm.addLine(to: p1); arm.addLine(to: p2)
                g.stroke(arm, with: .color(theme.text.opacity(modeName == "Pêndulos" ? 0.65 : 0.32)), lineWidth: modeName == "Pêndulos" ? 1.8 : 1.0)
                g.fill(Path(ellipseIn: CGRect(x: p2.x - 5.5, y: p2.y - 5.5, width: 11, height: 11)), with: .color(gold))
                g.fill(Path(ellipseIn: CGRect(x: p2.x - 2.0, y: p2.y - 2.0, width: 4, height: 4)), with: .color(theme.text))
                bodyPts.append((p2, gold))

                // Layer B: Orbiting Celestial Bodies with Luminous Comet Trails
                for b in 0..<4 {
                    let orbitR = maxR * (0.36 + Double(b) * 0.145)
                    let freq = (0.52 + Double(b) * 0.22) * speed * (b % 2 == 0 ? 1 : -1)
                    let ecc = 0.74 + 0.22 * macroX
                    let a = t * freq + Double(b) * 1.57
                    let col = DreamObservatoryTheme.mineralSpectrum[(b + 1) % DreamObservatoryTheme.mineralSpectrum.count]

                    for k in 0..<18 {
                        let frac = 1.0 - Double(k) / 18.0
                        let a0 = a - Double(k) * 0.08 * (b % 2 == 0 ? 1 : -1)
                        let a1 = a - Double(k + 1) * 0.08 * (b % 2 == 0 ? 1 : -1)
                        var seg = Path()
                        seg.move(to: CGPoint(x: cx + cos(a0) * orbitR, y: cy + sin(a0) * orbitR * ecc))
                        seg.addLine(to: CGPoint(x: cx + cos(a1) * orbitR, y: cy + sin(a1) * orbitR * ecc))
                        g.stroke(seg, with: .color(col.opacity(frac * 0.56)), lineWidth: 1.0 + frac * 2.0)
                    }

                    let pt = CGPoint(x: cx + cos(a) * orbitR, y: cy + sin(a) * orbitR * ecc)
                    bodyPts.append((pt, col))

                    g.stroke(Path(ellipseIn: CGRect(x: pt.x - 9, y: pt.y - 9, width: 18, height: 18)), with: .color(col.opacity(0.32)), lineWidth: 1.1)
                    var dia = Path()
                    let ds: CGFloat = modeName == "Órbitas" ? 6.5 : 5.2
                    dia.move(to: CGPoint(x: pt.x, y: pt.y - ds))
                    dia.addLine(to: CGPoint(x: pt.x + ds * 0.72, y: pt.y))
                    dia.addLine(to: CGPoint(x: pt.x, y: pt.y + ds))
                    dia.addLine(to: CGPoint(x: pt.x - ds * 0.72, y: pt.y))
                    dia.closeSubpath()
                    g.fill(dia, with: .color(col))
                    g.fill(Path(ellipseIn: CGRect(x: pt.x - 2, y: pt.y - 2, width: 4, height: 4)), with: .color(theme.text))
                }

                // 7. Organic Curved Gravitational Plasma Tendrils
                for (idx, pair) in bodyPts.enumerated() {
                    var tendril = Path()
                    tendril.move(to: CGPoint(x: cx, y: cy))
                    let midX = (cx + Double(pair.0.x)) * 0.5 + sin(t * 1.9 + Double(idx) * 2.1) * 22.0
                    let midY = (cy + Double(pair.0.y)) * 0.5 + cos(t * 1.5 + Double(idx) * 1.7) * 22.0
                    tendril.addQuadCurve(to: pair.0, control: CGPoint(x: midX, y: midY))
                    g.stroke(tendril, with: .color(pair.1.opacity(0.26)), lineWidth: 0.95)
                }

                // 8. Event-Horizon Obsidian Void + Golden-Amethyst Accretion Rim + Inner Alien Iris
                let horizonR = maxR * 0.145
                g.fill(
                    Path(ellipseIn: CGRect(x: cx - horizonR * 1.35, y: cy - horizonR * 1.35, width: horizonR * 2.7, height: horizonR * 2.7)),
                    with: .radialGradient(
                        Gradient(colors: [Color(red: 0.025, green: 0.020, blue: 0.030), Color(red: 0.025, green: 0.020, blue: 0.030), gold, amethyst.opacity(0.55), .clear]),
                        center: CGPoint(x: cx, y: cy),
                        startRadius: horizonR * 0.45,
                        endRadius: horizonR * 1.35
                    )
                )
                var iris = Path()
                for i in 0...40 {
                    let a = Double(i) / 40.0 * 2.0 * Double.pi
                    let ir = horizonR * (0.48 + 0.18 * sin(3.0 * a + t * 1.8) + 0.10 * cos(5.0 * a - t * 2.3))
                    let pt = CGPoint(x: cx + cos(a) * ir, y: cy + sin(a) * ir * 0.74)
                    if i == 0 { iris.move(to: pt) } else { iris.addLine(to: pt) }
                }
                iris.closeSubpath()
                g.stroke(iris, with: .color(gold.opacity(0.75)), lineWidth: 1.05)

                // 9. Warped Radial Shockwave on Click/Excite
                if shockAge < 1.25 {
                    let prog = shockAge / 1.25
                    for k in 0..<2 {
                        let sr = maxR * (0.16 + prog * (0.98 + Double(k) * 0.24))
                        var shock = Path()
                        for s in 0...56 {
                            let ang = Double(s) / 56.0 * 2.0 * Double.pi
                            let rr = sr * (1.0 + 0.06 * sin(5.0 * ang + t * 5.5 + Double(k)))
                            let pt = CGPoint(x: cx + cos(ang) * rr, y: cy + sin(ang) * rr)
                            if s == 0 { shock.move(to: pt) } else { shock.addLine(to: pt) }
                        }
                        shock.closeSubpath()
                        g.stroke(shock, with: .color((k == 0 ? gold : amethyst).opacity((1.0 - prog) * (k == 0 ? 0.80 : 0.45))), lineWidth: CGFloat((k == 0 ? 2.2 : 1.3) * (1.0 - prog)))
                    }
                }
            }
            .contentShape(Rectangle())
            .onTapGesture {
                onShockwave()
            }
            .background(theme.surface2.opacity(0.92))
            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).stroke(bosphorus.opacity(0.32), lineWidth: 0.9))
            .overlay(alignment: .topLeading) {
                Text("SINGULARIDADE \(modeName.uppercased()) · \(audioDriven ? "AUDIO-DRIVEN ON" : "AUTÔNOMA") · CLIQUE P/ EXCITAR")
                    .font(.system(size: 8.5, weight: .semibold, design: .monospaced))
                    .foregroundStyle(bosphorus)
                    .padding(.horizontal, 9)
                    .padding(.vertical, 5)
            }
        }
    }
}

// MARK: - 3. Sayr Body: Relicário Cósmico 3D Exo/Endo + Aurora Espectral (1:1 body-canvas.js)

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
        let breath = 1.0 + 0.08 * sin(t * 1.9 + u * 3.0) + absAmt * 0.14 * cos(v * 5.0 - t * 1.5)
        switch geom {
        case .monolith:
            let theta = u * 2.0 * Double.pi
            let y = (v - 0.5) * 1.92
            let rad = (0.60 + 0.18 * cos(v * Double.pi * 2.0) + 0.10 * sin(theta * 3.0 + t)) * breath
            return (cos(theta) * rad, y, sin(theta) * rad)
        case .plate:
            // Lâmina de Möbius
            let theta = u * 2.0 * Double.pi
            let w = (v - 0.5) * 0.92
            let half = theta * 0.5
            let rad = (0.82 + w * cos(half)) * breath
            return (rad * cos(theta), w * sin(half) * 1.25, rad * sin(theta))
        case .membrane:
            // Medusa Etérea
            let theta = u * 2.0 * Double.pi
            let phi = v * Double.pi
            let r = (0.78 + 0.22 * sin(phi * 3.0 - t * 1.6) * cos(theta * 2.0 + t)) * breath
            return (r * sin(phi) * cos(theta), r * cos(phi) * 0.85, r * sin(phi) * sin(theta))
        case .tube:
            // Vórtice de Klein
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
            let amethyst = DreamObservatoryTheme.instBody
            let gold = DreamObservatoryTheme.sayrGold
            let bosphorus = theme.cyan

            GeometryReader { geo in
                Canvas { g, size in
                    let w = Double(size.width)
                    let h = Double(size.height)
                    let cx = w * 0.5
                    let cy = h * 0.44
                    let scale = min(w * 0.30, h * 0.34)
                    let rotY = t * (0.34 + macroY * 0.36) + userRotY
                    let rotX = 0.32 * sin(t * 0.22) + userRotX

                    // Soft obsidian-amethyst-gold sanctuary aura
                    g.fill(
                        Path(CGRect(origin: .zero, size: size)),
                        with: .radialGradient(
                            Gradient(colors: [amethyst.opacity(0.16), gold.opacity(0.08), .clear]),
                            center: CGPoint(x: cx, y: cy),
                            startRadius: 8,
                            endRadius: scale * 1.85
                        )
                    )

                    // Engraved Double Brass Astrolabe Ring + 48 Vernier Ticks
                    let astroR = scale * 1.38
                    g.stroke(Path(ellipseIn: CGRect(x: cx - astroR, y: cy - astroR, width: astroR * 2, height: astroR * 2)), with: .color(gold.opacity(0.32)), lineWidth: 1.0)
                    g.stroke(Path(ellipseIn: CGRect(x: cx - astroR * 0.94, y: cy - astroR * 0.94, width: astroR * 1.88, height: astroR * 1.88)), with: .color(amethyst.opacity(0.18)), lineWidth: 0.75)
                    for k in 0..<48 {
                        let a = Double(k) / 48.0 * 2.0 * Double.pi + t * 0.04
                        let r1 = astroR * (k % 4 == 0 ? 0.92 : 0.96)
                        let r2 = astroR * 1.02
                        var tick = Path()
                        tick.move(to: CGPoint(x: cx + cos(a) * r1, y: cy + sin(a) * r1))
                        tick.addLine(to: CGPoint(x: cx + cos(a) * r2, y: cy + sin(a) * r2))
                        g.stroke(tick, with: .color(gold.opacity(k % 4 == 0 ? 0.48 : 0.16)), lineWidth: 0.85)
                    }

                    // 2 Tilted Singularity Orbital Rings
                    for ringIdx in 0..<2 {
                        var ring = Path()
                        let tilt = ringIdx == 0 ? 0.55 : -0.62
                        let rr = scale * (1.20 + Double(ringIdx) * 0.12)
                        for s in 0...48 {
                            let a = Double(s) / 48.0 * 2.0 * Double.pi
                            let lx = cos(a) * rr
                            let ly = sin(a) * rr * 0.34
                            let px = cx + lx * cos(tilt) - ly * sin(tilt)
                            let py = cy + lx * sin(tilt) + ly * cos(tilt)
                            if s == 0 { ring.move(to: CGPoint(x: px, y: py)) } else { ring.addLine(to: CGPoint(x: px, y: py)) }
                        }
                        ring.closeSubpath()
                        g.stroke(ring, with: .color((ringIdx == 0 ? gold : amethyst).opacity(0.28)), lineWidth: 0.95)
                    }

                    // Articulated Abyssal Modal Tendrils (10 radial silk filaments)
                    for m in 0..<10 {
                        let baseA = Double(m) / 10.0 * 2.0 * Double.pi + t * 0.12
                        let sway = sin(t * 1.7 + Double(m) * 1.3) * 0.25
                        let endR = scale * (1.12 + 0.18 * sin(t * 2.2 + Double(m)))
                        let midR = scale * 0.72
                        var tendril = Path()
                        tendril.move(to: CGPoint(x: cx, y: cy))
                        tendril.addQuadCurve(
                            to: CGPoint(x: cx + cos(baseA + sway) * endR, y: cy + sin(baseA + sway) * endR),
                            control: CGPoint(x: cx + cos(baseA - sway * 1.4) * midR, y: cy + sin(baseA - sway * 1.4) * midR)
                        )
                        g.stroke(tendril, with: .color((m % 2 == 0 ? amethyst : bosphorus).opacity(0.22)), lineWidth: 0.85)
                    }

                    // Exo-shell 3D Lattice (18x8)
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
                            let depthAlpha = max(0.14, min(0.86, 0.54 - a.1 * 0.25))
                            var seg = Path()
                            seg.move(to: a.0); seg.addLine(to: b.0)
                            seg.move(to: a.0); seg.addLine(to: c.0)
                            let wireCol = (pitchLock && (iu + iv) % 4 == 0) ? gold : amethyst
                            g.stroke(seg, with: .color(wireCol.opacity(depthAlpha * 0.72)), lineWidth: 0.95)

                            if a.1 < -0.15 && (iu % 3 == 0 && iv % 2 == 0) {
                                g.fill(
                                    Path(ellipseIn: CGRect(x: a.0.x - 2.2, y: a.0.y - 2.2, width: 4.4, height: 4.4)),
                                    with: .color(gold.opacity(0.88))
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
                            let pA = project3D(sampleRelicSurface(geom: geometryKind, u: u0, v: v0, t: -t * 1.25, absAmt: 0.4), rotY: -rotY * 1.4, rotX: -rotX, cx: cx, cy: cy, scale: endoScale)
                            let pB = project3D(sampleRelicSurface(geom: geometryKind, u: u1, v: v0, t: -t * 1.25, absAmt: 0.4), rotY: -rotY * 1.4, rotX: -rotX, cx: cx, cy: cy, scale: endoScale)
                            var seg = Path()
                            seg.move(to: pA.0); seg.addLine(to: pB.0)
                            g.stroke(seg, with: .color(gold.opacity(0.58)), lineWidth: 0.85)
                        }
                    }

                    // Incandescent Singularity Core
                    let corePulse = 4.8 + 2.2 * sin(t * 3.2)
                    g.fill(Path(ellipseIn: CGRect(x: cx - corePulse * 2.4, y: cy - corePulse * 2.4, width: corePulse * 4.8, height: corePulse * 4.8)), with: .color(gold.opacity(0.28)))
                    g.fill(Path(ellipseIn: CGRect(x: cx - corePulse, y: cy - corePulse, width: corePulse * 2, height: corePulse * 2)), with: .color(theme.text.opacity(0.94)))

                    // Strike Shockwave Rings on Click
                    if strikeAge < 1.15 {
                        let prog = strikeAge / 1.15
                        let sr = scale * (0.2 + prog * 1.55)
                        g.stroke(
                            Path(ellipseIn: CGRect(x: cx - sr, y: cy - sr, width: sr * 2, height: sr * 2)),
                            with: .color(gold.opacity((1.0 - prog) * 0.88)),
                            lineWidth: CGFloat(2.6 * (1.0 - prog))
                        )
                    }

                    // Lower Abstract Spectral Aurora (Dry vs Wet+Modal mineral spectrum)
                    let auroraTop = h * 0.72
                    let auroraBottom = h * 0.96
                    let auroraH = auroraBottom - auroraTop
                    var wetCurve = Path()
                    for m in 0..<16 {
                        let u = Double(m) / 15.0
                        let x = w * (0.06 + u * 0.88)
                        let env = 0.22 + 0.74 * abs(sin(t * (1.2 + Double(m) * 0.16) + macroX * 3.5)) * min(1.0, decaySec / 3.5 + 0.3)
                        let bh = auroraH * env
                        let col = (pitchLock && m % 3 == 0) ? gold : (m % 2 == 0 ? amethyst : bosphorus)
                        g.fill(
                            Path(roundedRect: CGRect(x: x - 2.4, y: auroraBottom - bh, width: 4.8, height: bh), cornerRadius: 2),
                            with: .linearGradient(
                                Gradient(colors: [col.opacity(0.82), col.opacity(0.06)]),
                                startPoint: CGPoint(x: x, y: auroraBottom - bh),
                                endPoint: CGPoint(x: x, y: auroraBottom)
                            )
                        )
                        let pt = CGPoint(x: x, y: auroraBottom - bh)
                        if m == 0 { wetCurve.move(to: pt) } else { wetCurve.addLine(to: pt) }
                    }
                    g.stroke(wetCurve, with: .color(gold.opacity(0.70)), lineWidth: 1.2)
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
            .background(theme.surface2.opacity(0.92))
            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).stroke(amethyst.opacity(0.32), lineWidth: 0.9))
            .overlay(alignment: .topLeading) {
                Text("RELICÁRIO \(geometryKind.rawValue.uppercased()) · \(materialName.uppercased()) · \(pitchLock ? "PITCH LOCK" : "LIVRE") · ARRASTE 3D")
                    .font(.system(size: 8.5, weight: .semibold, design: .monospaced))
                    .foregroundStyle(amethyst)
                    .padding(.horizontal, 9)
                    .padding(.vertical, 5)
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

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 30.0)) { ctx in
            let t = ctx.date.timeIntervalSinceReferenceDate
            let accent = DreamObservatoryTheme.instOptic
            let gold = DreamObservatoryTheme.sayrGold
            let scanNorm = clockRunning ? (t * (bpm / 240.0)).truncatingRemainder(dividingBy: 1.0) : 0.35

            GeometryReader { geo in
                Canvas { g, size in
                    let w = Double(size.width)
                    let h = Double(size.height)

                    // Multi-tonal Sayr Studio atmospheric nebula backdrop
                    g.fill(
                        Path(CGRect(origin: .zero, size: size)),
                        with: .radialGradient(
                            Gradient(colors: [gold.opacity(0.13), theme.violet.opacity(0.07), .clear]),
                            center: CGPoint(x: w * 0.28, y: h * 0.34),
                            startRadius: 10,
                            endRadius: max(w, h) * 0.64
                        )
                    )
                    g.fill(
                        Path(CGRect(origin: .zero, size: size)),
                        with: .radialGradient(
                            Gradient(colors: [theme.cyan.opacity(0.10), DreamObservatoryTheme.mineralSpectrum[3].opacity(0.05), .clear]),
                            center: CGPoint(x: w * 0.76, y: h * 0.66),
                            startRadius: 10,
                            endRadius: max(w, h) * 0.56
                        )
                    )

                    // Subtle brass-to-amethyst purfling inlay rules
                    g.fill(
                        Path(CGRect(x: w * 0.05, y: 22, width: w * 0.90, height: 1.0)),
                        with: .linearGradient(
                            Gradient(colors: [.clear, gold.opacity(0.38), theme.violet.opacity(0.32), theme.cyan.opacity(0.34), .clear]),
                            startPoint: CGPoint(x: w * 0.05, y: 22),
                            endPoint: CGPoint(x: w * 0.95, y: 22)
                        )
                    )
                    g.fill(
                        Path(CGRect(x: w * 0.05, y: h - 10, width: w * 0.90, height: 1.0)),
                        with: .linearGradient(
                            Gradient(colors: [.clear, gold.opacity(0.38), theme.violet.opacity(0.32), theme.cyan.opacity(0.34), .clear]),
                            startPoint: CGPoint(x: w * 0.05, y: h - 10),
                            endPoint: CGPoint(x: w * 0.95, y: h - 10)
                        )
                    )

                    // Copperplate engraving pitch & harmonic grid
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
                            with: .color(gold.opacity(fl.major ? 0.22 : 0.09)),
                            style: fl.major ? StrokeStyle(lineWidth: 0.85) : StrokeStyle(lineWidth: 0.7, dash: [3, 5])
                        )
                        g.draw(
                            Text(fl.label)
                                .font(.system(size: 7.5, weight: .medium, design: .monospaced))
                                .foregroundStyle(theme.muted.opacity(0.70)),
                            at: CGPoint(x: w - 28, y: y - 6)
                        )
                    }

                    // 4-Pass Calligraphic Mineral Ink Strokes (Bloom -> Gradient Ribbon -> Overtone Filament -> Specular Core + Finials)
                    for (sIdx, stroke) in strokes.enumerated() where stroke.points.count >= 2 {
                        let spec = DreamObservatoryTheme.mineralSpectrum
                        let colA = spec[stroke.pigmentIndex % spec.count]
                        let colB = spec[(stroke.pigmentIndex + 2) % spec.count]
                        let colC = spec[(stroke.pigmentIndex + 5) % spec.count]

                        var mainPath = Path()
                        var overtonePath = Path()
                        for (idx, ptNorm) in stroke.points.enumerated() {
                            let frac = Double(idx) / Double(max(1, stroke.points.count - 1))
                            let taper = sin(frac * Double.pi)
                            let x = Double(ptNorm.x) * w
                            let breath = sin(t * 1.45 + frac * 5.2 + Double(sIdx) * 1.9) * (1.8 + macroX * 4.5) * (0.2 + 0.8 * taper)
                            let y = Double(ptNorm.y) * h + breath
                            let harmonicShift = sin(frac * 10.0 - t * 1.8 + Double(sIdx) * 1.4) * (3.8 + macroY * 4.5) * taper
                            if idx == 0 {
                                mainPath.move(to: CGPoint(x: x, y: y))
                                overtonePath.move(to: CGPoint(x: x, y: y - 4.8 * taper + harmonicShift))
                            } else {
                                mainPath.addLine(to: CGPoint(x: x, y: y))
                                overtonePath.addLine(to: CGPoint(x: x, y: y - 4.8 * taper + harmonicShift))
                            }
                        }

                        // Pass 1: Chromatic bloom
                        g.stroke(mainPath, with: .color(colA.opacity(0.22)), style: StrokeStyle(lineWidth: 11.5, lineCap: .round, lineJoin: .round))
                        // Pass 2: 3-pigment mineral gradient ribbon
                        g.stroke(
                            mainPath,
                            with: .linearGradient(
                                Gradient(colors: [colA, colB, colC]),
                                startPoint: CGPoint(x: 0, y: h * 0.5),
                                endPoint: CGPoint(x: w, y: h * 0.5)
                            ),
                            style: StrokeStyle(lineWidth: 4.2, lineCap: .round, lineJoin: .round)
                        )
                        // Pass 3: Complementary jewel overtone filament
                        g.stroke(overtonePath, with: .color(colB.opacity(0.55)), style: StrokeStyle(lineWidth: 1.05))
                        // Pass 4: Incandescent specular hairline core
                        g.stroke(mainPath, with: .color(theme.text.opacity(0.45)), style: StrokeStyle(lineWidth: 0.9, lineCap: .round, lineJoin: .round))

                        // Faceted jewel diamond finials at endpoints
                        if let first = stroke.points.first, let last = stroke.points.last {
                            for (eIdx, ep) in [first, last].enumerated() {
                                let ex = Double(ep.x) * w
                                let ey = Double(ep.y) * h
                                var dia = Path()
                                dia.move(to: CGPoint(x: ex, y: ey - 3.8))
                                dia.addLine(to: CGPoint(x: ex + 2.8, y: ey))
                                dia.addLine(to: CGPoint(x: ex, y: ey + 3.8))
                                dia.addLine(to: CGPoint(x: ex - 2.8, y: ey))
                                dia.closeSubpath()
                                g.fill(dia, with: .color(eIdx == 0 ? colA : colC))
                            }
                        }
                    }

                    // Sidechain 16-Band Spectral Filter Curtain
                    if sidechainFilterOn {
                        var sc = Path()
                        for i in 0..<24 {
                            let u = Double(i) / 23.0
                            let x = 10.0 + u * (w - 20.0)
                            let y = h * 0.52 + sin(u * 10.0 + t * 2.0 + macroX * 3.0) * (h * 0.17)
                            if i == 0 { sc.move(to: CGPoint(x: x, y: y)) } else { sc.addLine(to: CGPoint(x: x, y: y)) }
                        }
                        g.stroke(sc, with: .color(theme.cyan.opacity(0.48)), style: StrokeStyle(lineWidth: 1.15, dash: [5, 4]))
                    }

                    // Dual-Tone Astrolabe Playhead Needle & Soft Spectral Veil
                    let playX = 10.0 + scanNorm * (w - 20.0)
                    let veilW = min(56.0, playX - 10.0)
                    if veilW > 2 {
                        g.fill(
                            Path(CGRect(x: playX - veilW, y: 22, width: veilW, height: h - 32)),
                            with: .linearGradient(
                                Gradient(colors: [.clear, theme.violet.opacity(0.12), gold.opacity(0.18)]),
                                startPoint: CGPoint(x: playX - veilW, y: h * 0.5),
                                endPoint: CGPoint(x: playX, y: h * 0.5)
                            )
                        )
                    }
                    var needle = Path()
                    needle.move(to: CGPoint(x: playX, y: 22)); needle.addLine(to: CGPoint(x: playX, y: h - 10))
                    g.stroke(
                        needle,
                        with: .linearGradient(Gradient(colors: [gold, theme.cyan, theme.violet]), startPoint: CGPoint(x: playX, y: 22), endPoint: CGPoint(x: playX, y: h - 10)),
                        lineWidth: 1.35
                    )
                    // Top & bottom diamond playhead finials
                    for (py, pCol) in [(22.0, gold), (h - 10.0, theme.violet)] {
                        var pd = Path()
                        pd.move(to: CGPoint(x: playX, y: py - 4.0))
                        pd.addLine(to: CGPoint(x: playX + 3.0, y: py))
                        pd.addLine(to: CGPoint(x: playX, y: py + 4.0))
                        pd.addLine(to: CGPoint(x: playX - 3.0, y: py))
                        pd.closeSubpath()
                        g.fill(pd, with: .color(pCol))
                    }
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
            .background(theme.surface2.opacity(0.92))
            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).stroke(accent.opacity(0.32), lineWidth: 0.9))
            .overlay(alignment: .topLeading) {
                Text("PRANCHETA \(paletteName.uppercased()) · 32 PARCIAIS · \(sidechainFilterOn ? "SIDECHAIN 16B" : "ADITIVO") · DESENHE NO CANVAS")
                    .font(.system(size: 8.5, weight: .semibold, design: .monospaced))
                    .foregroundStyle(accent)
                    .padding(.horizontal, 9)
                    .padding(.vertical, 5)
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
                        g.stroke(p, with: .color(theme.text.opacity(0.08)), lineWidth: 0.75)
                    }
                    let px = CGFloat(x) * size.width
                    let py = CGFloat(1.0 - y) * size.height
                    var cross = Path()
                    cross.move(to: CGPoint(x: px, y: 0)); cross.addLine(to: CGPoint(x: px, y: size.height))
                    cross.move(to: CGPoint(x: 0, y: py)); cross.addLine(to: CGPoint(x: size.width, y: py))
                    g.stroke(cross, with: .color(DreamObservatoryTheme.sayrGold.opacity(0.36)), lineWidth: 0.9)

                    g.fill(Path(ellipseIn: CGRect(x: px - 12, y: py - 12, width: 24, height: 24)), with: .color(theme.violet.opacity(0.24)))
                    g.fill(Path(ellipseIn: CGRect(x: px - 5.2, y: py - 5.2, width: 10.4, height: 10.4)), with: .color(DreamObservatoryTheme.sayrGold))
                }
            }
            .background(theme.surface2)
            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 10, style: .continuous).stroke(theme.border, lineWidth: 0.9))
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
                        g.stroke(Path(ellipseIn: CGRect(x: cx - rr, y: cy - rr, width: rr * 2, height: rr * 2)), with: .color(DreamObservatoryTheme.sayrGold.opacity(0.22)), lineWidth: 0.9)
                    }
                    let elevNorm = 1.0 - min(0.75, abs(elevationDeg) / 90.0)
                    let px = cx + CGFloat(cos(rad)) * r * CGFloat(elevNorm)
                    let py = cy + CGFloat(sin(rad)) * r * CGFloat(elevNorm)

                    var ray = Path()
                    ray.move(to: CGPoint(x: cx, y: cy))
                    ray.addLine(to: CGPoint(x: px, y: py))
                    g.stroke(ray, with: .color(theme.violet.opacity(0.65)), lineWidth: 1.4)

                    g.fill(Path(ellipseIn: CGRect(x: cx - 3.5, y: cy - 3.5, width: 7, height: 7)), with: .color(theme.text.opacity(0.6)))
                    g.fill(Path(ellipseIn: CGRect(x: px - 9, y: py - 9, width: 18, height: 18)), with: .color(DreamObservatoryTheme.sayrGold.opacity(enabled ? 0.28 : 0.12)))
                    g.fill(Path(ellipseIn: CGRect(x: px - 5, y: py - 5, width: 10, height: 10)), with: .color(enabled ? DreamObservatoryTheme.sayrGold : theme.muted))
                }
                .background(theme.surface2)
                .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 10, style: .continuous).stroke(theme.border, lineWidth: 0.9))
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

// MARK: - Master Mineral Spectrum Strip (Cockpit Rack Bar)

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
                    let v = (0.18 + 0.78 * max(0.15, energy)) * abs(sin(t * (2.0 + u * 2.8) + u * 6.0)) * (1.0 - u * 0.35)
                    let bh = max(2, CGFloat(v) * (size.height - 4))
                    let x = gap + CGFloat(i) * (bw + gap)
                    let col = u < 0.35 ? DreamObservatoryTheme.sayrGold : (u < 0.70 ? theme.violet : theme.cyan)
                    g.fill(Path(roundedRect: CGRect(x: x, y: size.height - bh - 2, width: bw, height: bh), cornerRadius: 1.5), with: .color(col.opacity(0.84)))
                }
            }
            .background(theme.surface2)
            .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 6, style: .continuous).stroke(theme.border, lineWidth: 0.8))
        }
    }
}
