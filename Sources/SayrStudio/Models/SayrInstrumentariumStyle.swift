import SwiftUI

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

// MARK: - 16 Cultural Geometric Motif Atmosphere (1:1 sayrInstrumentarium.css body::before)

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
                colors: [palette.ambientA.opacity(palette.isLight ? 0.65 : 0.85), Color.clear],
                center: UnitPoint(x: 0.16, y: 0.12),
                startRadius: 10,
                endRadius: 560
            )
            .ignoresSafeArea()

            RadialGradient(
                colors: [palette.ambientB.opacity(palette.isLight ? 0.55 : 0.78), Color.clear],
                center: UnitPoint(x: 0.86, y: 0.84),
                startRadius: 10,
                endRadius: 520
            )
            .ignoresSafeArea()

            if droneActive {
                RadialGradient(
                    colors: [palette.brass.opacity(palette.isLight ? 0.10 : 0.14), Color.clear],
                    center: .center,
                    startRadius: 20,
                    endRadius: 480
                )
                .ignoresSafeArea()
            }

            // Procedural geometric motif layer (matches CSS [data-motif])
            Canvas { ctx, size in
                let opacity: Double = palette.isLight ? 0.085 : 0.072
                let brassStroke = palette.brass.opacity(opacity)
                let compareStroke = palette.accentBlue.opacity(opacity * 0.92)
                let microStroke = palette.micro.opacity(opacity * 0.95)

                switch palette.motifFamily {
                case .astrolabe:
                    // Astrolabe concentric degree rings + conic radial lines at (82%, 14%)
                    let cx = size.width * 0.82
                    let cy = size.height * 0.14
                    let maxR = hypot(size.width, size.height)
                    var r: CGFloat = 46
                    while r < maxR {
                        let rect = CGRect(x: cx - r, y: cy - r, width: r * 2, height: r * 2)
                        ctx.stroke(Path(ellipseIn: rect), with: .color(brassStroke), lineWidth: 1.0)
                        r += 46
                    }
                    // Degree rays every 30 degrees (compare) and cardinal 90 degrees (brass)
                    for deg in stride(from: 0.0, to: 360.0, by: 30.0) {
                        let rad = deg * .pi / 180.0
                        var ray = Path()
                        ray.move(to: CGPoint(x: cx, y: cy))
                        ray.addLine(to: CGPoint(x: cx + cos(rad) * maxR, y: cy + sin(rad) * maxR))
                        let isCardinal = Int(deg) % 90 == 0
                        ctx.stroke(ray, with: .color(isCardinal ? brassStroke : compareStroke), lineWidth: isCardinal ? 1.1 : 0.8)
                    }

                case .diamondLattice:
                    // Girih, Zellige & Sadaf 45-degree geometric diamond lattice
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
                    // Shamsa & Tulip illuminated sunburst halo at (18%, 12%) + concentric micro rings
                    let cx = size.width * 0.18
                    let cy = size.height * 0.12
                    let haloR = max(size.width, size.height) * 0.38
                    ctx.fill(
                        Path(ellipseIn: CGRect(x: cx - haloR, y: cy - haloR, width: haloR * 2, height: haloR * 2)),
                        with: .radialGradient(
                            Gradient(colors: [palette.brass.opacity(opacity * 1.4), Color.clear]),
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
                    // Subtle 16-petal Shamsa star at center
                    for i in 0..<16 {
                        let ang = Double(i) * (.pi / 8.0)
                        var petal = Path()
                        petal.move(to: CGPoint(x: cx, y: cy))
                        petal.addLine(to: CGPoint(x: cx + cos(ang) * 140, y: cy + sin(ang) * 140))
                        ctx.stroke(petal, with: .color(brassStroke), lineWidth: 0.8)
                    }

                case .orthogonalGrid:
                    // Kufic orthogonal drafting grid & Ablaq architectural ribs (56pt grid)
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
                    Color.white.opacity(palette.isLight ? 0.14 : 0.07),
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
                    Color.white.opacity(palette.isLight ? 0.12 : 0.05),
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

// MARK: - Top Purfling Inlay Crown Line (::before on Stages & Cards)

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

// MARK: - Topbar Gilded Gradient Rule (::after on Topbars)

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

// MARK: - Engraved Brand Rosette / Astrolabe Medallion (Hover Rotate + Float Animation)

private final class MedallionAnimState: ObservableObject {
    @Published var isHovered: Bool = false
    @Published var floatPhase: Bool = false
}

public struct SayrBrandMedallionView: View {
    public let palette: SayrPalette
    public var size: CGFloat = 28
    public var animateFloat: Bool = false

    @StateObject private var anim = MedallionAnimState()

    public init(palette: SayrPalette, size: CGFloat = 28, animateFloat: Bool = false) {
        self.palette = palette
        self.size = size
        self.animateFloat = animateFloat
    }

    public var body: some View {
        Canvas { ctx, sz in
            let cx = sz.width * 0.5
            let cy = sz.height * 0.5
            let r = min(sz.width, sz.height) * 0.44

            // Outer brass ring
            ctx.stroke(
                Path(ellipseIn: CGRect(x: cx - r, y: cy - r, width: r * 2, height: r * 2)),
                with: .color(palette.brass),
                lineWidth: max(1.0, size * 0.05)
            )
            // Inner delicate ring
            let r2 = r * 0.72
            ctx.stroke(
                Path(ellipseIn: CGRect(x: cx - r2, y: cy - r2, width: r2 * 2, height: r2 * 2)),
                with: .color(palette.brass.opacity(0.55)),
                lineWidth: max(0.7, size * 0.03)
            )

            // 8-point Rub el Hizb / Shamsiyya octagram (two rotated squares)
            for rot in [0.0, Double.pi / 4.0] {
                var sq = Path()
                for i in 0..<4 {
                    let a = rot + Double(i) * (Double.pi / 2.0)
                    let pt = CGPoint(x: cx + cos(a) * r * 0.86, y: cy + sin(a) * r * 0.86)
                    if i == 0 { sq.move(to: pt) } else { sq.addLine(to: pt) }
                }
                sq.closeSubpath()
                ctx.stroke(sq, with: .color(palette.brass.opacity(0.92)), lineWidth: max(0.9, size * 0.04))
            }

            // Center pearl / micro accent dot
            let cr = r * 0.22
            ctx.fill(
                Path(ellipseIn: CGRect(x: cx - cr, y: cy - cr, width: cr * 2, height: cr * 2)),
                with: .color(palette.micro.opacity(0.9))
            )
        }
        .frame(width: size, height: size)
        .shadow(color: palette.brass.opacity(anim.isHovered ? 0.55 : 0.30), radius: anim.isHovered ? 10 : 6)
        .rotationEffect(.degrees(anim.isHovered ? 22.5 : (animateFloat && anim.floatPhase ? 1.8 : 0.0)))
        .scaleEffect(anim.isHovered ? 1.06 : 1.0)
        .offset(y: animateFloat && anim.floatPhase ? -4.0 : 0.0)
        .animation(.spring(response: 0.45, dampingFraction: 0.75), value: anim.isHovered)
        .onHover { hovering in anim.isHovered = hovering }
        .onAppear {
            if animateFloat {
                withAnimation(.easeInOut(duration: 8.0).repeatForever(autoreverses: true)) {
                    anim.floatPhase = true
                }
            }
        }
    }
}

// MARK: - View Modifiers for Architectural Fidelity (All 4 Architectures × 7 Materials)

public struct SayrStageWellModifier: ViewModifier {
    let palette: SayrPalette
    let arch: SayrArchitecture

    public func body(content: Content) -> some View {
        let r = arch.stageRadius
        content
            .background(
                ZStack {
                    RoundedRectangle(cornerRadius: r)
                        .fill(palette.panel.opacity(palette.isLight ? 0.82 : 0.78))
                    RadialGradient(
                        colors: [palette.brass.opacity(palette.isLight ? 0.09 : 0.11), Color.clear],
                        center: UnitPoint(x: 0.5, y: 0.0),
                        startRadius: 8,
                        endRadius: 340
                    )
                    .clipShape(RoundedRectangle(cornerRadius: r))
                    SayrMaterialSheenOverlay(palette: palette)
                        .clipShape(RoundedRectangle(cornerRadius: r))
                }
            )
            .overlay(alignment: .top) {
                SayrPurflingLine(palette: palette, height: 2, opacity: 0.78)
                    .padding(.horizontal, 48)
            }
            .overlay {
                Group {
                    switch arch {
                    case .fluid:
                        RoundedRectangle(cornerRadius: r)
                            .stroke(palette.brass.opacity(0.32), lineWidth: 1)
                    case .faceted:
                        ZStack {
                            RoundedRectangle(cornerRadius: r)
                                .stroke(palette.brass.opacity(0.46), lineWidth: 1.2)
                            RoundedRectangle(cornerRadius: max(2, r - 3))
                                .stroke(palette.brass.opacity(0.20), lineWidth: 1)
                                .padding(4)
                        }
                    case .editorial:
                        ZStack {
                            RoundedRectangle(cornerRadius: r)
                                .stroke(palette.brass.opacity(0.36), lineWidth: 1)
                            RoundedRectangle(cornerRadius: max(4, r - 3))
                                .stroke(palette.brass.opacity(0.22), lineWidth: 0.8)
                                .padding(3.5)
                        }
                    case .monolith:
                        ZStack(alignment: .leading) {
                            RoundedRectangle(cornerRadius: r)
                                .stroke(palette.line, lineWidth: 1)
                            Rectangle()
                                .fill(palette.brass)
                                .frame(width: 3)
                                .clipShape(RoundedRectangle(cornerRadius: 2))
                        }
                    }
                }
                .allowsHitTesting(false)
            }
            .shadow(color: palette.stageShadow, radius: 22, y: 10)
    }
}

public struct SayrCardSurfaceModifier: ViewModifier {
    let palette: SayrPalette
    let arch: SayrArchitecture
    let highlighted: Bool
    let showPurfling: Bool

    public func body(content: Content) -> some View {
        let r = arch.cardRadius
        let baseFill = LinearGradient(
            colors: [palette.elevated.opacity(0.95), palette.panel.opacity(0.92)],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )

        Group {
            if arch == .faceted {
                content
                    .background(
                        ZStack {
                            ChamferedOctagon(chamfer: arch.chamferSize).fill(baseFill)
                            SayrMaterialSheenOverlay(palette: palette)
                                .clipShape(ChamferedOctagon(chamfer: arch.chamferSize))
                        }
                    )
                    .overlay(
                        ChamferedOctagon(chamfer: arch.chamferSize)
                            .stroke(highlighted ? palette.brass : palette.brass.opacity(0.34), lineWidth: highlighted ? 1.6 : 1.0)
                    )
                    .clipShape(ChamferedOctagon(chamfer: arch.chamferSize))
            } else {
                content
                    .background(
                        ZStack {
                            RoundedRectangle(cornerRadius: r).fill(baseFill)
                            SayrMaterialSheenOverlay(palette: palette)
                                .clipShape(RoundedRectangle(cornerRadius: r))
                        }
                    )
                    .overlay(alignment: .top) {
                        if showPurfling {
                            SayrPurflingLine(palette: palette, height: arch == .editorial ? 2 : 1.5, opacity: highlighted ? 0.95 : 0.55)
                                .padding(.horizontal, arch == .editorial ? 0 : 18)
                        }
                    }
                    .overlay {
                        if arch == .monolith {
                            ZStack(alignment: .leading) {
                                RoundedRectangle(cornerRadius: r)
                                    .stroke(highlighted ? palette.brass : palette.line, lineWidth: highlighted ? 1.4 : 1)
                                Rectangle()
                                    .fill(palette.brass)
                                    .frame(width: 3)
                            }
                            .clipShape(RoundedRectangle(cornerRadius: r))
                            .allowsHitTesting(false)
                        } else if arch == .editorial {
                            ZStack {
                                RoundedRectangle(cornerRadius: r)
                                    .stroke(highlighted ? palette.brass : palette.brass.opacity(0.30), lineWidth: highlighted ? 1.5 : 1)
                                RoundedRectangle(cornerRadius: max(3, r - 3))
                                    .stroke(palette.brass.opacity(0.18), lineWidth: 0.7)
                                    .padding(3)
                            }
                            .allowsHitTesting(false)
                        } else {
                            RoundedRectangle(cornerRadius: r)
                                .stroke(highlighted ? palette.brass : palette.brass.opacity(0.24), lineWidth: highlighted ? 1.5 : 1)
                                .allowsHitTesting(false)
                        }
                    }
            }
        }
        .shadow(color: palette.stageShadow.opacity(0.55), radius: 12, y: 5)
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
                    .fill(palette.ground.opacity(0.85))
                    .frame(width: 58, height: 6)
                    .overlay(Capsule().stroke(palette.line, lineWidth: 0.6))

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
