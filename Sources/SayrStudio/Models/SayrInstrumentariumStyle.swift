import AppKit
import SwiftUI

// MARK: - Native macOS Hardware Vibrancy & Frosted Glass (NSVisualEffectView)

/// Camada nativa de vidro fosco do compositor macOS (CoreAnimation / Metal backdrop blur).
/// Proporciona refração real atrás de cápsulas, popovers, barras e folhas Smoke & Mirrors.
public struct SayrNativeGlassBackdrop: NSViewRepresentable {
    public var material: NSVisualEffectView.Material
    public var blendingMode: NSVisualEffectView.BlendingMode
    public var isEmphasized: Bool
    public var isLight: Bool?

    public init(
        material: NSVisualEffectView.Material = .hudWindow,
        blendingMode: NSVisualEffectView.BlendingMode = .withinWindow,
        isEmphasized: Bool = false,
        isLight: Bool? = nil
    ) {
        self.material = material
        self.blendingMode = blendingMode
        self.isEmphasized = isEmphasized
        self.isLight = isLight
    }

    public func makeNSView(context: Context) -> NSVisualEffectView {
        let view = NSVisualEffectView()
        view.material = material
        view.blendingMode = blendingMode
        view.state = .active
        view.isEmphasized = isEmphasized
        view.appearance = isLight.map { NSAppearance(named: $0 ? .aqua : .darkAqua) } ?? nil
        view.wantsLayer = true
        return view
    }

    public func updateNSView(_ nsView: NSVisualEffectView, context: Context) {
        if nsView.material != material { nsView.material = material }
        if nsView.blendingMode != blendingMode { nsView.blendingMode = blendingMode }
        if nsView.isEmphasized != isEmphasized { nsView.isEmphasized = isEmphasized }
        if nsView.state != .active { nsView.state = .active }
        let targetAppearance = isLight.map { NSAppearance(named: $0 ? .aqua : .darkAqua) } ?? nil
        if nsView.appearance != targetAppearance { nsView.appearance = targetAppearance }
    }
}

/// Modificador nativo Smoke & Mirrors com blur real de hardware (`NSVisualEffectView`),
/// véu tonal do tema ativo, brilho especular superior e borda hairline.
public struct SayrSmokeGlassModifier: ViewModifier {
    let palette: SayrPalette
    let cornerRadius: CGFloat
    let material: NSVisualEffectView.Material
    let tintOpacity: Double
    let borderAccent: Color?
    let shadowRadius: CGFloat

    public func body(content: Content) -> some View {
        let p = palette
        let veilTop = p.isLight ? Color.white.opacity(min(0.88, tintOpacity + 0.14)) : p.panel.opacity(tintOpacity)
        let veilBot = p.isLight ? p.panel.opacity(tintOpacity) : p.ground.opacity(max(0.28, tintOpacity - 0.08))
        let hairline = borderAccent ?? p.ink.opacity(p.isLight ? 0.12 : 0.14)
        let specularTop = Color.white.opacity(p.isLight ? 0.55 : 0.16)

        content
            .background(
                ZStack {
                    SayrNativeGlassBackdrop(material: material, blendingMode: .withinWindow, isLight: p.isLight)
                    LinearGradient(colors: [veilTop, veilBot], startPoint: .top, endPoint: .bottom)
                }
                .clipShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
            )
            .overlay(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .stroke(
                        LinearGradient(
                            colors: [specularTop, hairline, hairline.opacity(0.65)],
                            startPoint: .top,
                            endPoint: .bottom
                        ),
                        lineWidth: 0.9
                    )
                    .allowsHitTesting(false)
            )
            .shadow(color: Color.black.opacity(p.isLight ? 0.09 : 0.38), radius: shadowRadius, y: shadowRadius * 0.45)
    }
}

// MARK: - Chamfered Octagon Shape (Exact CSS clip-path for Faceted Architecture)

public struct ChamferedOctagon: Shape {
    public var chamfer: CGFloat

    public init(chamfer: CGFloat = 12) {
        self.chamfer = chamfer
    }

    public func path(in rect: CGRect) -> Path {
        let c = min(chamfer, min(rect.width, rect.height) * 0.25)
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

// MARK: - 16 Cultural Geometric Motif Atmosphere (GPU Metal-Accelerated via drawingGroup)

public struct SayrMotifAtmosphereView: View {
    public let palette: SayrPalette
    public let droneActive: Bool

    public init(palette: SayrPalette, droneActive: Bool) {
        self.palette = palette
        self.droneActive = droneActive
    }

    public var body: some View {
        ZStack {
            // Base ground + theme-specific ambientA / ambientB atmospheric washes
            palette.ground.ignoresSafeArea()

            RadialGradient(
                colors: [palette.ambientA.opacity(palette.isLight ? 0.68 : 0.88), Color.clear],
                center: UnitPoint(x: 0.16, y: 0.12),
                startRadius: 10,
                endRadius: 580
            )
            .ignoresSafeArea()

            RadialGradient(
                colors: [palette.ambientB.opacity(palette.isLight ? 0.56 : 0.80), Color.clear],
                center: UnitPoint(x: 0.86, y: 0.84),
                startRadius: 10,
                endRadius: 540
            )
            .ignoresSafeArea()

            if droneActive {
                RadialGradient(
                    colors: [palette.brass.opacity(palette.isLight ? 0.12 : 0.16), Color.clear],
                    center: .center,
                    startRadius: 20,
                    endRadius: 520
                )
                .ignoresSafeArea()
            }

            // Procedural geometric motif layer rasterized on Metal GPU
            Canvas { ctx, size in
                let opacity: Double = palette.isLight ? 0.088 : 0.076
                let brassStroke = palette.brass.opacity(opacity)
                let compareStroke = palette.accentBlue.opacity(opacity * 0.92)
                let microStroke = palette.micro.opacity(opacity * 0.95)

                switch palette.motifFamily {
                case .astrolabe:
                    let cx = size.width * 0.82
                    let cy = size.height * 0.14
                    let maxR = hypot(size.width, size.height)
                    var r: CGFloat = 46
                    while r < maxR {
                        let rect = CGRect(x: cx - r, y: cy - r, width: r * 2, height: r * 2)
                        ctx.stroke(Path(ellipseIn: rect), with: .color(brassStroke), lineWidth: 1.0)
                        r += 46
                    }
                    for deg in stride(from: 0.0, to: 360.0, by: 30.0) {
                        let rad = deg * .pi / 180.0
                        var ray = Path()
                        ray.move(to: CGPoint(x: cx, y: cy))
                        ray.addLine(to: CGPoint(x: cx + cos(rad) * maxR, y: cy + sin(rad) * maxR))
                        let isCardinal = Int(deg) % 90 == 0
                        ctx.stroke(ray, with: .color(isCardinal ? brassStroke : compareStroke), lineWidth: isCardinal ? 1.1 : 0.8)
                    }

                case .diamondLattice:
                    let step: CGFloat = 68
                    let span = size.width + size.height
                    var offset: CGFloat = -size.height
                    while offset < span {
                        var p1 = Path()
                        p1.move(to: CGPoint(x: offset, y: 0))
                        p1.addLine(to: CGPoint(x: offset + size.height, y: size.height))
                        ctx.stroke(p1, with: .color(brassStroke), lineWidth: 0.9)

                        var p2 = Path()
                        p2.move(to: CGPoint(x: offset, y: size.height))
                        p2.addLine(to: CGPoint(x: offset + size.height, y: 0))
                        ctx.stroke(p2, with: .color(compareStroke), lineWidth: 0.85)

                        offset += step
                    }

                case .sunburstShamsa:
                    let cx = size.width * 0.18
                    let cy = size.height * 0.12
                    let haloR = max(size.width, size.height) * 0.38
                    ctx.fill(
                        Path(ellipseIn: CGRect(x: cx - haloR, y: cy - haloR, width: haloR * 2, height: haloR * 2)),
                        with: .radialGradient(
                            Gradient(colors: [palette.brass.opacity(opacity * 1.45), Color.clear]),
                            center: CGPoint(x: cx, y: cy),
                            startRadius: 0,
                            endRadius: haloR
                        )
                    )
                    let maxR = hypot(size.width, size.height)
                    var r: CGFloat = 58
                    while r < maxR {
                        let rect = CGRect(x: cx - r, y: cy - r, width: r * 2, height: r * 2)
                        ctx.stroke(Path(ellipseIn: rect), with: .color(microStroke), lineWidth: 0.95)
                        r += 58
                    }
                    for i in 0..<16 {
                        let ang = Double(i) * (.pi / 8.0)
                        var petal = Path()
                        petal.move(to: CGPoint(x: cx, y: cy))
                        petal.addLine(to: CGPoint(x: cx + cos(ang) * 140, y: cy + sin(ang) * 140))
                        ctx.stroke(petal, with: .color(brassStroke), lineWidth: 0.8)
                    }

                case .orthogonalGrid:
                    let cell: CGFloat = 56
                    var x: CGFloat = 0
                    while x <= size.width {
                        var vLine = Path()
                        vLine.move(to: CGPoint(x: x, y: 0))
                        vLine.addLine(to: CGPoint(x: x, y: size.height))
                        ctx.stroke(vLine, with: .color(brassStroke), lineWidth: 0.85)
                        x += cell
                    }
                    var y: CGFloat = 0
                    while y <= size.height {
                        var hLine = Path()
                        hLine.move(to: CGPoint(x: 0, y: y))
                        hLine.addLine(to: CGPoint(x: size.width, y: y))
                        ctx.stroke(hLine, with: .color(compareStroke), lineWidth: 0.85)
                        y += cell
                    }
                }
            }
            .drawingGroup()
            .ignoresSafeArea()
        }
        .allowsHitTesting(false)
    }
}

// MARK: - Material Sheen Overlay (7 Luthier Materials from sayrInstrumentarium.css)

public struct SayrMaterialSheenOverlay: View {
    public let palette: SayrPalette

    public var body: some View {
        switch palette.material {
        case .wood:
            LinearGradient(
                colors: [
                    palette.brass.opacity(0.05),
                    Color.clear,
                    palette.brass.opacity(0.035),
                    Color.clear,
                    palette.brass.opacity(0.04)
                ],
                startPoint: .leading,
                endPoint: .trailing
            )
            .allowsHitTesting(false)
        case .lacquer:
            LinearGradient(
                colors: [
                    Color.white.opacity(palette.isLight ? 0.16 : 0.08),
                    Color.clear,
                    palette.brass.opacity(0.05)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .allowsHitTesting(false)
        case .ceramic:
            LinearGradient(
                colors: [
                    palette.accentBlue.opacity(0.07),
                    Color.clear,
                    palette.brass.opacity(0.06)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .allowsHitTesting(false)
        case .stone, .obsidian:
            LinearGradient(
                colors: [
                    Color.white.opacity(palette.isLight ? 0.14 : 0.06),
                    Color.clear,
                    palette.brass.opacity(0.04)
                ],
                startPoint: .top,
                endPoint: .bottom
            )
            .allowsHitTesting(false)
        case .vellum, .linen:
            LinearGradient(
                colors: [
                    palette.brass.opacity(0.05),
                    Color.clear,
                    palette.micro.opacity(0.04)
                ],
                startPoint: .top,
                endPoint: .bottom
            )
            .allowsHitTesting(false)
        }
    }
}

// MARK: - Top Purfling Inlay Crown Line

public struct SayrPurflingLine: View {
    public let palette: SayrPalette
    public var height: CGFloat = 2
    public var opacity: Double = 0.78

    public var body: some View {
        LinearGradient(
            colors: [
                Color.clear,
                palette.brass.opacity(opacity),
                palette.micro.opacity(opacity * 0.78),
                palette.brass.opacity(opacity),
                Color.clear
            ],
            startPoint: .leading,
            endPoint: .trailing
        )
        .frame(height: height)
        .allowsHitTesting(false)
    }
}

// MARK: - Topbar Gilded Gradient Rule

public struct SayrTopbarGildedRule: View {
    public let palette: SayrPalette

    public var body: some View {
        LinearGradient(
            colors: [
                Color.clear,
                palette.brass.opacity(0.75),
                palette.micro.opacity(0.58),
                palette.accentBlue.opacity(0.68),
                Color.clear
            ],
            startPoint: .leading,
            endPoint: .trailing
        )
        .frame(height: 1)
        .padding(.horizontal, 40)
        .allowsHitTesting(false)
    }
}

// MARK: - Unified Flat Brand Mark (assets/icon.svg geometry) & Animated Octagonal Phase Rosette

private func sayrRegularOctagonPath(center: CGPoint, radius: CGFloat, rotationRadians: Double = .pi / 8.0) -> Path {
    var path = Path()
    for i in 0..<8 {
        let angle = rotationRadians + Double(i) * (.pi / 4.0)
        let pt = CGPoint(
            x: center.x + CGFloat(cos(angle)) * radius,
            y: center.y + CGFloat(sin(angle)) * radius
        )
        if i == 0 { path.move(to: pt) } else { path.addLine(to: pt) }
    }
    path.closeSubpath()
    return path
}

private func sayrWaveCurvePath(center: CGPoint, halfWidth: CGFloat, amplitude: CGFloat, yOffset: CGFloat = 0) -> Path {
    var path = Path()
    let cy = center.y + yOffset
    let x0 = center.x - halfWidth
    let x3 = center.x + halfWidth
    let c1 = CGPoint(x: center.x - halfWidth * 0.36, y: cy - amplitude)
    let c2 = CGPoint(x: center.x + halfWidth * 0.36, y: cy + amplitude)
    path.move(to: CGPoint(x: x0, y: cy + amplitude * 0.24))
    path.addCurve(to: CGPoint(x: x3, y: cy - amplitude * 0.24), control1: c1, control2: c2)
    return path
}

private final class MedallionHoverState: ObservableObject {
    @Published var isHovered: Bool = false
}

/// Marca flat unificada Sayr (octógono flat-top + curva contínua em S, idêntica a assets/icon.svg).
/// Usada no cabeçalho, barra lateral, galeria de temas e exportações (100% flat, sem brilho/sombra metálica).
public struct SayrBrandMedallionView: View {
    public let palette: SayrPalette
    public var size: CGFloat = 28
    public var animateFloat: Bool = false

    @StateObject private var hover = MedallionHoverState()

    public init(palette: SayrPalette, size: CGFloat = 28, animateFloat: Bool = false) {
        self.palette = palette
        self.size = size
        self.animateFloat = animateFloat
    }

    public var body: some View {
        Canvas { ctx, sz in
            let center = CGPoint(x: sz.width * 0.5, y: sz.height * 0.5)
            let r = min(sz.width, sz.height) * 0.44
            let strokeW = max(1.3, size * 0.068)

            let oct = sayrRegularOctagonPath(center: center, radius: r, rotationRadians: .pi / 8.0)
            ctx.stroke(
                oct,
                with: .color(palette.brass),
                style: StrokeStyle(lineWidth: strokeW, lineCap: .round, lineJoin: .round)
            )

            let wave = sayrWaveCurvePath(
                center: center,
                halfWidth: r * 0.54,
                amplitude: r * 0.46
            )
            ctx.stroke(
                wave,
                with: .color(palette.brass),
                style: StrokeStyle(lineWidth: max(1.3, strokeW * 1.04), lineCap: .round, lineJoin: .round)
            )
        }
        .frame(width: size, height: size)
        .scaleEffect(hover.isHovered ? 1.05 : 1.0)
        .animation(.easeOut(duration: 0.18), value: hover.isHovered)
        .onHover { hovering in hover.isHovered = hovering }
    }
}

/// Roseta Octogonal de Fases (Opção A) — 100% flat, com animação polirrítmica pseudo-aleatória
/// baseada em períodos primos mutuamente incomensuráveis (2.9s–13.7s), micro-variações por vértice,
/// contrafase entre octógonos e pulsação independente dos 6 nós orbitais.
public struct SayrPhaseRosetteView: View {
    public let palette: SayrPalette
    public var size: CGFloat = 120
    public var animated: Bool = true

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    public init(palette: SayrPalette, size: CGFloat = 120, animated: Bool = true) {
        self.palette = palette
        self.size = size
        self.animated = animated
    }

    private func organicOctagonPath(
        center: CGPoint,
        radius: CGFloat,
        rotationRadians: Double,
        time t: Double,
        vertexJitter: CGFloat,
        seed: Double
    ) -> Path {
        var path = Path()
        for i in 0..<8 {
            let fi = Double(i)
            let angle = rotationRadians + fi * (.pi / 4.0)
            let p1 = 3.7 + fi * 0.61
            let p2 = 6.3 + fi * 0.43
            let wobble = sin(2.0 * .pi * t / p1 + seed + fi * 1.37) * 0.65
                + cos(2.0 * .pi * t / p2 + seed * 1.7 + fi * 2.11) * 0.35
            let r = radius * (1.0 + vertexJitter * CGFloat(wobble))
            let pt = CGPoint(
                x: center.x + CGFloat(cos(angle)) * r,
                y: center.y + CGFloat(sin(angle)) * r
            )
            if i == 0 { path.move(to: pt) } else { path.addLine(to: pt) }
        }
        path.closeSubpath()
        return path
    }

    public var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 30.0, paused: !animated)) { timeline in
            let rawT = animated ? timeline.date.timeIntervalSinceReferenceDate : 0.0
            let t = reduceMotion ? rawT * 0.35 : rawT

            Canvas { ctx, sz in
                let center = CGPoint(x: sz.width * 0.5, y: sz.height * 0.5)
                let unit = min(sz.width, sz.height) * 0.5
                let baseStroke = max(1.1, size * 0.013)
                let twoPi = Double.pi * 2.0

                // 1. Octógono externo — rotação orgânica em períodos primos (8.9s / 13.7s) + micro-respiração por vértice
                let outerDeg = sin(twoPi * t / 8.9) * 5.8 + cos(twoPi * t / 13.7 + 0.6) * 2.9
                let outerAngle = (.pi / 8.0) + outerDeg * (.pi / 180.0)
                let outerScale = CGFloat(1.0 + 0.032 * sin(twoPi * t / 7.3 + 0.4))
                let outerOpacity = 0.78 + 0.22 * (0.5 + 0.5 * sin(twoPi * t / 6.7 + 0.7))
                let outerR = unit * 0.87 * outerScale
                ctx.stroke(
                    organicOctagonPath(
                        center: center,
                        radius: outerR,
                        rotationRadians: outerAngle,
                        time: t,
                        vertexJitter: 0.032,
                        seed: 0.5
                    ),
                    with: .color(palette.brass.opacity(outerOpacity)),
                    style: StrokeStyle(lineWidth: baseStroke * 1.18, lineJoin: .round)
                )

                // 2. Octógono intermediário (defasagem 22.5°) — contrafase claramente perceptível (7.1s / 11.3s)
                let midDeg = sin(twoPi * t / 7.1 + 1.2) * -10.5 + cos(twoPi * t / 11.3) * 4.8
                let midAngle = midDeg * (.pi / 180.0)
                let midScale = CGFloat(1.0 + 0.055 * cos(twoPi * t / 5.3 + 0.9))
                let midOpacity = 0.46 + 0.48 * (0.5 + 0.5 * cos(twoPi * t / 8.3 + 1.5))
                let midR = unit * 0.69 * midScale
                ctx.stroke(
                    organicOctagonPath(
                        center: center,
                        radius: midR,
                        rotationRadians: midAngle,
                        time: t,
                        vertexJitter: 0.040,
                        seed: 2.1
                    ),
                    with: .color(palette.brass.opacity(midOpacity)),
                    style: StrokeStyle(lineWidth: baseStroke * 0.95, lineJoin: .round)
                )

                // 3. 8 raios construtivos com shimmer e extensão independentes por raio
                let spokesBaseDeg = sin(twoPi * t / 9.7 + 2.1) * 4.5
                let spokesBaseAngle = (.pi / 8.0) + spokesBaseDeg * (.pi / 180.0)
                for i in 0..<8 {
                    let fi = Double(i)
                    let spokePeriod = 3.7 + fi * 0.73
                    let pulse = 0.5 + 0.5 * sin(twoPi * t / spokePeriod + fi * 1.618)
                    let a = spokesBaseAngle + fi * (.pi / 4.0)
                    let r0 = unit * CGFloat(0.41 + 0.04 * (1.0 - pulse))
                    let r1 = unit * CGFloat(0.80 + 0.09 * pulse)
                    var ray = Path()
                    ray.move(to: CGPoint(x: center.x + CGFloat(cos(a)) * r0, y: center.y + CGFloat(sin(a)) * r0))
                    ray.addLine(to: CGPoint(x: center.x + CGFloat(cos(a)) * r1, y: center.y + CGFloat(sin(a)) * r1))
                    ctx.stroke(
                        ray,
                        with: .color(palette.brass.opacity(0.16 + 0.40 * pulse)),
                        style: StrokeStyle(lineWidth: max(0.8, baseStroke * 0.68), lineCap: .round)
                    )
                }

                // 4. Octógono nuclear — rotação própria e pulso suave (6.1s / 11.3s)
                let innerDeg = sin(twoPi * t / 6.1 + 0.9) * -8.0 + sin(twoPi * t / 11.3) * 3.5
                let innerAngle = (.pi / 8.0) + innerDeg * (.pi / 180.0)
                let innerScale = CGFloat(1.0 + 0.048 * sin(twoPi * t / 5.9 + 2.0))
                let innerR = unit * 0.43 * innerScale
                ctx.stroke(
                    sayrRegularOctagonPath(center: center, radius: innerR, rotationRadians: innerAngle),
                    with: .color(palette.brass.opacity(0.92)),
                    style: StrokeStyle(lineWidth: baseStroke * 1.05, lineJoin: .round)
                )

                // 5. Curva contínua Sayr em S no núcleo — respiração acústica assimétrica (3.7s / 6.1s)
                let waveY = CGFloat(sin(twoPi * t / 4.3 + 0.5) * Double(unit) * 0.055)
                let peakL = CGFloat(1.0 + 0.18 * sin(twoPi * t / 3.7))
                let peakR = CGFloat(1.0 + 0.18 * cos(twoPi * t / 5.3 + 0.8))
                let halfW = unit * 0.255
                let baseAmp = unit * 0.215
                var wave = Path()
                let cy = center.y + waveY
                wave.move(to: CGPoint(x: center.x - halfW, y: cy + baseAmp * 0.24 * peakL))
                wave.addCurve(
                    to: CGPoint(x: center.x + halfW, y: cy - baseAmp * 0.24 * peakR),
                    control1: CGPoint(x: center.x - halfW * 0.36, y: cy - baseAmp * peakL),
                    control2: CGPoint(x: center.x + halfW * 0.36, y: cy + baseAmp * peakR)
                )
                ctx.stroke(
                    wave,
                    with: .color(palette.brass),
                    style: StrokeStyle(lineWidth: max(1.6, baseStroke * 1.55), lineCap: .round, lineJoin: .round)
                )

                // 6. 6 nós orbitais dos estúdios com deriva angular, respiração radial e pulsação independente
                let nodePeriods: [Double] = [2.9, 3.7, 4.7, 5.9, 7.3, 8.9]
                let nodeDriftPeriods: [Double] = [7.1, 8.3, 9.7, 6.7, 10.9, 7.9]
                let nodePhases: [Double] = [0.8, 2.1, 3.7, 1.4, 4.9, 2.8]
                let baseNodeR = max(2.4, unit * 0.052)

                for i in 0..<6 {
                    let baseAng = (-Double.pi / 2.0) + Double(i) * (Double.pi / 3.0)
                    let angDrift = sin(twoPi * t / nodeDriftPeriods[i] + nodePhases[i]) * 0.14
                    let ang = baseAng + angDrift
                    let pulse = 0.5 + 0.5 * sin(twoPi * t / nodePeriods[i] + nodePhases[i] * 1.3)
                    let radialOrbit = outerR * CGFloat(0.95 + 0.08 * pulse)
                    let nr = baseNodeR * CGFloat(0.62 + 0.88 * pulse)
                    let nOpacity = 0.34 + 0.66 * pulse
                    let nx = center.x + CGFloat(cos(ang)) * radialOrbit
                    let ny = center.y + CGFloat(sin(ang)) * radialOrbit
                    let dotColor = (i % 2 == 0) ? palette.brass : palette.micro
                    let rect = CGRect(x: nx - nr, y: ny - nr, width: nr * 2, height: nr * 2)
                    ctx.fill(Path(ellipseIn: rect), with: .color(dotColor.opacity(nOpacity)))
                }
            }
            .frame(width: size, height: size)
        }
        .accessibilityHidden(true)
    }
}

// MARK: - View Modifiers for Architectural Fidelity (Palco Aberto Zero-Caixa × Native macOS Glass)

public struct SayrStageWellModifier: ViewModifier {
    let palette: SayrPalette
    let arch: SayrArchitecture

    public func body(content: Content) -> some View {
        content
            .background(
                RadialGradient(
                    colors: [
                        palette.stageSpot.opacity(palette.isLight ? 0.38 : 0.52),
                        palette.brass.opacity(palette.isLight ? 0.04 : 0.06),
                        Color.clear
                    ],
                    center: .center,
                    startRadius: 12,
                    endRadius: 400
                )
                .allowsHitTesting(false)
            )
    }
}

/// Superfície de vidro fosco nativo macOS (NSVisualEffectView + refração especular + 4 arquiteturas)
public struct SayrCardSurfaceModifier: ViewModifier {
    let palette: SayrPalette
    let arch: SayrArchitecture
    let highlighted: Bool
    let showPurfling: Bool

    public func body(content: Content) -> some View {
        let r = arch.cardRadius
        let glassFill = LinearGradient(
            colors: [
                palette.isLight ? Color.white.opacity(0.62) : palette.elevated.opacity(0.50),
                palette.panel.opacity(palette.isLight ? 0.54 : 0.42)
            ],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
        let rimTop = Color.white.opacity(palette.isLight ? 0.55 : 0.16)
        let rimBot = highlighted ? palette.brass.opacity(0.62) : palette.ink.opacity(palette.isLight ? 0.10 : 0.12)

        Group {
            if arch == .faceted {
                content
                    .background(
                        ZStack {
                            SayrNativeGlassBackdrop(material: .hudWindow, blendingMode: .withinWindow, isLight: palette.isLight)
                            ChamferedOctagon(chamfer: arch.chamferSize).fill(glassFill)
                            SayrMaterialSheenOverlay(palette: palette)
                        }
                        .clipShape(ChamferedOctagon(chamfer: arch.chamferSize))
                    )
                    .overlay(
                        ChamferedOctagon(chamfer: arch.chamferSize)
                            .stroke(
                                LinearGradient(colors: [rimTop, rimBot], startPoint: .top, endPoint: .bottom),
                                lineWidth: highlighted ? 1.2 : 0.8
                            )
                    )
                    .clipShape(ChamferedOctagon(chamfer: arch.chamferSize))
            } else {
                content
                    .background(
                        ZStack {
                            SayrNativeGlassBackdrop(material: .hudWindow, blendingMode: .withinWindow, isLight: palette.isLight)
                            RoundedRectangle(cornerRadius: r, style: .continuous).fill(glassFill)
                            SayrMaterialSheenOverlay(palette: palette)
                        }
                        .clipShape(RoundedRectangle(cornerRadius: r, style: .continuous))
                    )
                    .overlay(alignment: .top) {
                        if showPurfling && highlighted {
                            SayrPurflingLine(palette: palette, height: 1.2, opacity: 0.65)
                                .padding(.horizontal, 24)
                        }
                    }
                    .overlay {
                        if arch == .monolith {
                            ZStack(alignment: .leading) {
                                RoundedRectangle(cornerRadius: r, style: .continuous)
                                    .stroke(highlighted ? palette.brass.opacity(0.65) : palette.line.opacity(0.45), lineWidth: 0.8)
                                Rectangle()
                                    .fill(palette.brass.opacity(0.82))
                                    .frame(width: 2)
                            }
                            .clipShape(RoundedRectangle(cornerRadius: r, style: .continuous))
                            .allowsHitTesting(false)
                        } else {
                            RoundedRectangle(cornerRadius: r, style: .continuous)
                                .stroke(
                                    LinearGradient(colors: [rimTop, rimBot], startPoint: .top, endPoint: .bottom),
                                    lineWidth: highlighted ? 1.15 : 0.8
                                )
                                .allowsHitTesting(false)
                        }
                    }
            }
        }
        .shadow(color: Color.black.opacity(palette.isLight ? 0.08 : 0.30), radius: highlighted ? 16 : 10, y: highlighted ? 7 : 4)
    }
}

public extension View {
    func sayrStageWell(palette: SayrPalette, arch: SayrArchitecture) -> some View {
        modifier(SayrStageWellModifier(palette: palette, arch: arch))
    }

    func sayrCardSurface(
        palette: SayrPalette,
        arch: SayrArchitecture,
        highlighted: Bool = false,
        showPurfling: Bool = true
    ) -> some View {
        modifier(SayrCardSurfaceModifier(palette: palette, arch: arch, highlighted: highlighted, showPurfling: showPurfling))
    }

    func sayrSmokeGlass(
        palette: SayrPalette,
        cornerRadius: CGFloat = 22,
        material: NSVisualEffectView.Material = .hudWindow,
        tintOpacity: Double = 0.56,
        borderAccent: Color? = nil,
        shadowRadius: CGFloat = 20
    ) -> some View {
        modifier(
            SayrSmokeGlassModifier(
                palette: palette,
                cornerRadius: cornerRadius,
                material: material,
                tintOpacity: tintOpacity,
                borderAccent: borderAccent,
                shadowRadius: shadowRadius
            )
        )
    }
}

// MARK: - Live dBFS Peak / RMS Level Meter (Footer Telemetry)

public struct SayrLiveLevelMeterView: View {
    public let peak: Float
    public let rms: Float
    public let palette: SayrPalette

    public var body: some View {
        let clampedPeak = max(0.0, min(1.0, Double(peak)))
        let clampedRms = max(0.0, min(1.0, Double(rms)))
        let db = clampedPeak > 0.0002 ? max(-60.0, 20.0 * log10(clampedPeak)) : -60.0

        HStack(spacing: 5) {
            ZStack(alignment: .leading) {
                Capsule()
                    .fill(palette.ground.opacity(0.75))
                    .frame(width: 58, height: 6)
                    .overlay(Capsule().stroke(palette.ink.opacity(0.14), lineWidth: 0.6))

                Capsule()
                    .fill(
                        LinearGradient(
                            colors: [palette.statusOk, palette.brass, palette.statusDanger],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    )
                    .frame(width: max(2, 58 * clampedRms), height: 6)

                if clampedPeak > 0.02 {
                    Rectangle()
                        .fill(clampedPeak > 0.90 ? palette.statusDanger : palette.ink)
                        .frame(width: 2, height: 6)
                        .offset(x: min(56, 58 * clampedPeak))
                }
            }
            Text(db <= -59.5 ? "-∞ dB" : String(format: "%+.0f dB", db))
                .font(.system(size: 9.5, weight: .semibold, design: .monospaced))
                .foregroundStyle(clampedPeak > 0.90 ? palette.statusDanger : palette.muted)
                .frame(width: 42, alignment: .trailing)
        }
    }
}

// MARK: - Live Metal GPU Oscilloscope (128-Sample Master Waveform)

public struct SayrLiveOscilloscopeView: View {
    public let samples: [Float]
    public let peak: Float
    public let palette: SayrPalette

    public init(samples: [Float], peak: Float, palette: SayrPalette) {
        self.samples = samples
        self.peak = peak
        self.palette = palette
    }

    public var body: some View {
        Canvas { ctx, size in
            let w = size.width
            let h = size.height
            let midY = h * 0.5

            // Subtle reference grid
            var centerLine = Path()
            centerLine.move(to: CGPoint(x: 0, y: midY))
            centerLine.addLine(to: CGPoint(x: w, y: midY))
            ctx.stroke(centerLine, with: .color(palette.ink.opacity(0.10)), style: StrokeStyle(lineWidth: 0.7, dash: [3, 4]))

            for frac in [0.25, 0.75] {
                var guide = Path()
                guide.move(to: CGPoint(x: 0, y: h * frac))
                guide.addLine(to: CGPoint(x: w, y: h * frac))
                ctx.stroke(guide, with: .color(palette.ink.opacity(0.05)), lineWidth: 0.6)
            }

            let count = samples.count
            guard count >= 2 else { return }

            var wavePath = Path()
            var fillPath = Path()
            fillPath.move(to: CGPoint(x: 0, y: midY))

            for i in 0..<count {
                let x = (CGFloat(i) / CGFloat(count - 1)) * w
                let s = max(-1.0, min(1.0, CGFloat(samples[i]) * 1.35))
                let y = midY - s * (h * 0.42)
                let pt = CGPoint(x: x, y: y)
                if i == 0 {
                    wavePath.move(to: pt)
                } else {
                    wavePath.addLine(to: pt)
                }
                fillPath.addLine(to: pt)
            }
            fillPath.addLine(to: CGPoint(x: w, y: midY))
            fillPath.closeSubpath()

            let active = peak > 0.004
            let grad = Gradient(colors: [
                palette.brass.opacity(active ? 0.24 : 0.08),
                palette.micro.opacity(active ? 0.08 : 0.02),
                Color.clear
            ])
            ctx.fill(
                fillPath,
                with: .linearGradient(grad, startPoint: CGPoint(x: 0, y: 0), endPoint: CGPoint(x: 0, y: h))
            )

            // Outer soft glow pass
            if active {
                ctx.stroke(
                    wavePath,
                    with: .color(palette.brass.opacity(0.32)),
                    style: StrokeStyle(lineWidth: 4.0, lineCap: .round, lineJoin: .round)
                )
            }

            // Crisp core trace
            ctx.stroke(
                wavePath,
                with: .linearGradient(
                    Gradient(colors: [palette.accentBlue, palette.brass, palette.micro]),
                    startPoint: CGPoint(x: 0, y: midY),
                    endPoint: CGPoint(x: w, y: midY)
                ),
                style: StrokeStyle(lineWidth: active ? 1.7 : 1.0, lineCap: .round, lineJoin: .round)
            )
        }
        .drawingGroup()
        .background(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(palette.ground.opacity(palette.isLight ? 0.55 : 0.62))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .stroke(palette.ink.opacity(0.11), lineWidth: 0.8)
        )
    }
}

// MARK: - Live Metal GPU 3-Band EQ Response Curve Visualizer

public struct SayrEQCurveView: View {
    public let lowDb: Double
    public let midDb: Double
    public let highDb: Double
    public let palette: SayrPalette

    public init(lowDb: Double, midDb: Double, highDb: Double, palette: SayrPalette) {
        self.lowDb = lowDb
        self.midDb = midDb
        self.highDb = highDb
        self.palette = palette
    }

    private func responseDb(atHz freq: Double) -> Double {
        let logF = log10(max(20.0, freq))
        let lowLog = log10(140.0)
        let lowWeight = 1.0 / (1.0 + exp((logF - lowLog) * 5.2))
        let midLog = log10(1100.0)
        let midDist = (logF - midLog) / 0.34
        let midWeight = exp(-0.5 * midDist * midDist)
        let highLog = log10(4800.0)
        let highWeight = 1.0 / (1.0 + exp(-(logF - highLog) * 5.2))
        return lowDb * lowWeight + midDb * midWeight + highDb * highWeight
    }

    public var body: some View {
        Canvas { ctx, size in
            let w = size.width
            let h = size.height
            let midY = h * 0.5
            let minLog = log10(30.0)
            let maxLog = log10(16000.0)

            // 0 dB center line
            var zeroLine = Path()
            zeroLine.move(to: CGPoint(x: 0, y: midY))
            zeroLine.addLine(to: CGPoint(x: w, y: midY))
            ctx.stroke(zeroLine, with: .color(palette.ink.opacity(0.14)), style: StrokeStyle(lineWidth: 0.8, dash: [3, 4]))

            // Vertical frequency markers: 140 Hz, 1.1 kHz, 4.8 kHz
            for freq in [140.0, 1100.0, 4800.0] {
                let norm = (log10(freq) - minLog) / (maxLog - minLog)
                let x = CGFloat(norm) * w
                var v = Path()
                v.move(to: CGPoint(x: x, y: 4))
                v.addLine(to: CGPoint(x: x, y: h - 4))
                ctx.stroke(v, with: .color(palette.ink.opacity(0.08)), lineWidth: 0.7)
            }

            let steps = 72
            var curve = Path()
            var area = Path()
            area.move(to: CGPoint(x: 0, y: midY))

            for i in 0...steps {
                let t = Double(i) / Double(steps)
                let freq = pow(10.0, minLog + t * (maxLog - minLog))
                let db = max(-14.0, min(14.0, responseDb(atHz: freq)))
                let x = CGFloat(t) * w
                let y = midY - CGFloat(db / 14.0) * (h * 0.42)
                let pt = CGPoint(x: x, y: y)
                if i == 0 { curve.move(to: pt) } else { curve.addLine(to: pt) }
                area.addLine(to: pt)
            }
            area.addLine(to: CGPoint(x: w, y: midY))
            area.closeSubpath()

            ctx.fill(
                area,
                with: .linearGradient(
                    Gradient(colors: [palette.accentBlue.opacity(0.24), palette.brass.opacity(0.18), palette.micro.opacity(0.22)]),
                    startPoint: CGPoint(x: 0, y: midY),
                    endPoint: CGPoint(x: w, y: midY)
                )
            )
            ctx.stroke(
                curve,
                with: .linearGradient(
                    Gradient(colors: [palette.accentBlue, palette.brass, palette.micro]),
                    startPoint: CGPoint(x: 0, y: midY),
                    endPoint: CGPoint(x: w, y: midY)
                ),
                style: StrokeStyle(lineWidth: 1.8, lineCap: .round, lineJoin: .round)
            )

            // Band control dots
            let bands: [(Double, Color)] = [(140.0, palette.accentBlue), (1100.0, palette.brass), (4800.0, palette.micro)]
            for (freq, col) in bands {
                let norm = (log10(freq) - minLog) / (maxLog - minLog)
                let db = max(-14.0, min(14.0, responseDb(atHz: freq)))
                let cx = CGFloat(norm) * w
                let cy = midY - CGFloat(db / 14.0) * (h * 0.42)
                let dotRect = CGRect(x: cx - 3.5, y: cy - 3.5, width: 7, height: 7)
                ctx.fill(Path(ellipseIn: dotRect), with: .color(col))
                ctx.stroke(Path(ellipseIn: dotRect), with: .color(palette.ground), lineWidth: 1.0)
            }
        }
        .drawingGroup()
        .background(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(palette.ground.opacity(palette.isLight ? 0.55 : 0.62))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .stroke(palette.ink.opacity(0.11), lineWidth: 0.8)
        )
    }
}

