import SwiftUI

// MARK: - Sayr Audio Labs Unified Visual Kit ("Celestial Smoke & Mirrors" · Non-Skeuomorphic)
// Shared across Sayr Production Hub and all 8 AUv3 Plugins.

enum SayrVisualPalette {
    // Official Damasco Flagship Tokens (synced 1:1 with SayrTheme.swift)
    static let ground         = Color(red: 0.067, green: 0.055, blue: 0.043) // #110E0B
    static let panel          = Color(red: 0.098, green: 0.082, blue: 0.067) // #191511
    static let elevated       = Color(red: 0.129, green: 0.110, blue: 0.090) // #211C17
    static let control        = Color(red: 0.169, green: 0.141, blue: 0.118) // #2B241E
    static let card           = Color(red: 0.118, green: 0.100, blue: 0.082)
    static let ink            = Color(red: 0.949, green: 0.918, blue: 0.875) // #F2EADF
    static let muted          = Color(red: 0.749, green: 0.702, blue: 0.639) // #BFB3A3
    static let brass          = Color(red: 0.875, green: 0.722, blue: 0.424) // #DFB86C
    static let brassSoft      = Color(red: 0.875, green: 0.722, blue: 0.424).opacity(0.18)
    static let micro          = Color(red: 0.784, green: 0.639, blue: 0.871) // #C8A3DE (quarter-tone amethyst)
    static let cyan           = Color(red: 0.482, green: 0.722, blue: 0.871) // #7BB8DE (acoustic blue)
    static let emerald        = Color(red: 0.357, green: 0.788, blue: 0.580) // #5BC994
    static let amber          = Color(red: 0.890, green: 0.643, blue: 0.322) // #E3A452
    static let ruby           = Color(red: 0.878, green: 0.459, blue: 0.459) // #E07575
    static let ambientA       = Color(red: 0.165, green: 0.125, blue: 0.086) // #2A2016
    static let ambientB       = Color(red: 0.110, green: 0.090, blue: 0.110) // #1C171C
    static let line           = Color(red: 0.949, green: 0.918, blue: 0.875).opacity(0.12)
    static let specular       = Color.white.opacity(0.14)
    static let specularStrong = Color.white.opacity(0.24)
    static let brassLine      = Color(red: 0.875, green: 0.722, blue: 0.424).opacity(0.36)
}

// MARK: - Selectable Atmospheric Presets (Synced with SayrTheme.swift)

struct SayrAtmospherePreset: Identifiable, Hashable {
    let id: String
    let name: String
    let ground: Color
    let ambientA: Color
    let ambientB: Color
    let brass: Color
    let cyan: Color
    let micro: Color

    static let all: [SayrAtmospherePreset] = [
        SayrAtmospherePreset(
            id: "damascus", name: "Damasco",
            ground: Color(red: 0.067, green: 0.055, blue: 0.043),
            ambientA: Color(red: 0.165, green: 0.125, blue: 0.086),
            ambientB: Color(red: 0.110, green: 0.090, blue: 0.110),
            brass: Color(red: 0.875, green: 0.722, blue: 0.424),
            cyan: Color(red: 0.482, green: 0.722, blue: 0.871),
            micro: Color(red: 0.784, green: 0.639, blue: 0.871)
        ),
        SayrAtmospherePreset(
            id: "cairo", name: "Cairo",
            ground: Color(red: 0.043, green: 0.063, blue: 0.090),
            ambientA: Color(red: 0.086, green: 0.141, blue: 0.212),
            ambientB: Color(red: 0.118, green: 0.102, blue: 0.078),
            brass: Color(red: 0.890, green: 0.737, blue: 0.420),
            cyan: Color(red: 0.451, green: 0.749, blue: 0.890),
            micro: Color(red: 0.788, green: 0.639, blue: 0.871)
        ),
        SayrAtmospherePreset(
            id: "isfahan", name: "Isfahan",
            ground: Color(red: 0.047, green: 0.071, blue: 0.118),
            ambientA: Color(red: 0.086, green: 0.153, blue: 0.271),
            ambientB: Color(red: 0.063, green: 0.161, blue: 0.173),
            brass: Color(red: 0.890, green: 0.749, blue: 0.431),
            cyan: Color(red: 0.420, green: 0.788, blue: 0.769),
            micro: Color(red: 0.745, green: 0.651, blue: 0.902)
        ),
        SayrAtmospherePreset(
            id: "samarqand", name: "Samarqand",
            ground: Color(red: 0.039, green: 0.082, blue: 0.090),
            ambientA: Color(red: 0.071, green: 0.180, blue: 0.200),
            ambientB: Color(red: 0.129, green: 0.110, blue: 0.071),
            brass: Color(red: 0.890, green: 0.737, blue: 0.427),
            cyan: Color(red: 0.439, green: 0.812, blue: 0.878),
            micro: Color(red: 0.788, green: 0.651, blue: 0.878)
        ),
        SayrAtmospherePreset(
            id: "chiaroscuro", name: "Chiaroscuro",
            ground: Color(red: 0.031, green: 0.031, blue: 0.035),
            ambientA: Color(red: 0.102, green: 0.102, blue: 0.106),
            ambientB: Color(red: 0.071, green: 0.071, blue: 0.075),
            brass: Color(red: 0.898, green: 0.784, blue: 0.478),
            cyan: Color(red: 0.510, green: 0.749, blue: 0.910),
            micro: Color(red: 0.800, green: 0.682, blue: 0.902)
        )
    ]
}

// MARK: - Ethereal "Smoke & Mirrors" Animated Portal Backdrop (Alive in Standby)

struct SayrAmbientPortalBackdrop: View {
    var preset: SayrAtmospherePreset = SayrAtmospherePreset.all[0]

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 24.0)) { ctx in
            let t = ctx.date.timeIntervalSinceReferenceDate
            Canvas { g, size in
                let w = size.width
                let h = size.height
                g.fill(Path(CGRect(origin: .zero, size: size)), with: .color(preset.ground))

                // Soft breathing ethereal smoke veils
                let driftX = cos(t * 0.22) * w * 0.08
                let driftY = sin(t * 0.17) * h * 0.06
                let veilA = CGPoint(x: w * 0.22 + driftX, y: h * 0.18 + driftY)
                let veilB = CGPoint(x: w * 0.80 - driftX, y: h * 0.78 - driftY)

                g.fill(
                    Path(CGRect(origin: .zero, size: size)),
                    with: .radialGradient(
                        Gradient(colors: [preset.ambientA.opacity(0.65), preset.brass.opacity(0.08), .clear]),
                        center: veilA,
                        startRadius: 10,
                        endRadius: max(w, h) * 0.65
                    )
                )
                g.fill(
                    Path(CGRect(origin: .zero, size: size)),
                    with: .radialGradient(
                        Gradient(colors: [preset.ambientB.opacity(0.70), preset.micro.opacity(0.06), .clear]),
                        center: veilB,
                        startRadius: 10,
                        endRadius: max(w, h) * 0.60
                    )
                )

                // Subtle sculptural astrolabe portal rings (non-skeuomorphic geometry)
                let cx = w * 0.82
                let cy = h * 0.18
                let baseR = min(w, h) * 0.42
                let rot = t * 0.05
                for factor in [0.55, 0.82, 1.08] {
                    let r = baseR * factor
                    let rect = CGRect(x: cx - r, y: cy - r, width: r * 2, height: r * 2)
                    g.stroke(Path(ellipseIn: rect), with: .color(preset.brass.opacity(0.055)), lineWidth: 0.9)
                }
                // Slowly orbiting octagram rays
                for k in 0..<8 {
                    let a = rot + Double(k) * (Double.pi / 4.0)
                    var ray = Path()
                    ray.move(to: CGPoint(x: cx + cos(a) * baseR * 0.32, y: cy + sin(a) * baseR * 0.32))
                    ray.addLine(to: CGPoint(x: cx + cos(a) * baseR * 1.12, y: cy + sin(a) * baseR * 1.12))
                    g.stroke(ray, with: .color(preset.brass.opacity(0.035)), lineWidth: 0.75)
                }
            }
        }
        .ignoresSafeArea()
    }
}

// MARK: - Pulsing Status LED

struct SayrPulseLED: View {
    let color: Color
    var active: Bool = true
    var size: CGFloat = 8

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 30.0, paused: !active)) { ctx in
            let t = ctx.date.timeIntervalSinceReferenceDate
            let pulse = active ? (0.65 + 0.35 * sin(t * 3.0)) : 0.25
            ZStack {
                Circle()
                    .fill(color.opacity(active ? 0.30 * pulse : 0.0))
                    .frame(width: size * 2.2, height: size * 2.2)
                Circle()
                    .fill(active ? color.opacity(0.78 + 0.22 * pulse) : Color.white.opacity(0.20))
                    .frame(width: size, height: size)
            }
            .frame(width: size * 2.2, height: size * 2.2)
        }
    }
}

// MARK: - Live Status Pill

struct SayrLiveStatusPill: View {
    let label: String
    let color: Color
    var active: Bool = true

    var body: some View {
        HStack(spacing: 5) {
            SayrPulseLED(color: color, active: active, size: 5.5)
            Text(label)
                .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                .foregroundStyle(active ? color : SayrVisualPalette.muted)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 4)
        .background(SayrVisualPalette.elevated.opacity(0.85), in: Capsule())
        .overlay(Capsule().stroke((active ? color : SayrVisualPalette.ink).opacity(0.32), lineWidth: 1))
    }
}

// MARK: - Celestial Glass Header Bar

struct SayrStudioHeaderBar<Trailing: View>: View {
    let title: String
    let subtitle: String
    let badgeText: String
    var ledColor: Color = SayrVisualPalette.emerald
    var ledActive: Bool = true
    @ViewBuilder var trailing: () -> Trailing

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: 14, style: .continuous)
        HStack(spacing: 12) {
            HStack(spacing: 10) {
                SayrPulseLED(color: ledColor, active: ledActive, size: 7)
                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: 8) {
                        Text(title)
                            .font(.system(size: 13.5, weight: .bold, design: .serif))
                            .tracking(0.6)
                            .foregroundStyle(SayrVisualPalette.brass)
                        Text(badgeText)
                            .font(.system(size: 8.5, weight: .bold, design: .monospaced))
                            .padding(.horizontal, 7)
                            .padding(.vertical, 2)
                            .background(SayrVisualPalette.brassSoft, in: Capsule())
                            .foregroundStyle(SayrVisualPalette.brass)
                            .overlay(Capsule().stroke(SayrVisualPalette.brassLine, lineWidth: 0.8))
                    }
                    Text(subtitle)
                        .font(.system(size: 10, weight: .medium))
                        .foregroundStyle(SayrVisualPalette.muted)
                        .lineLimit(1)
                }
            }
            Spacer(minLength: 8)
            trailing()
        }
        .padding(.horizontal, 15)
        .padding(.vertical, 11)
        .background(
            LinearGradient(
                colors: [SayrVisualPalette.elevated.opacity(0.86), SayrVisualPalette.panel.opacity(0.72)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            ),
            in: shape
        )
        .overlay(
            shape.strokeBorder(
                LinearGradient(
                    colors: [SayrVisualPalette.brassLine, SayrVisualPalette.line],
                    startPoint: .top,
                    endPoint: .bottom
                ),
                lineWidth: 1
            )
        )
        .shadow(color: Color.black.opacity(0.32), radius: 8, y: 3)
    }
}

// MARK: - Celestial Smoke & Mirrors Elevated Glass Card

struct SayrStudioCard<Content: View>: View {
    let title: String
    var accent: Color = SayrVisualPalette.brass
    var trailingText: String? = nil
    @ViewBuilder var content: () -> Content

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: 14, style: .continuous)
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                Circle()
                    .fill(accent)
                    .frame(width: 5, height: 5)
                Text(title)
                    .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                    .tracking(0.8)
                    .foregroundStyle(accent)
                Spacer()
                if let trailingText, !trailingText.isEmpty {
                    Text(trailingText)
                        .font(.system(size: 9, weight: .semibold, design: .monospaced))
                        .foregroundStyle(SayrVisualPalette.muted)
                }
            }
            content()
        }
        .padding(13)
        .background(
            LinearGradient(
                colors: [SayrVisualPalette.elevated.opacity(0.78), SayrVisualPalette.panel.opacity(0.66)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            ),
            in: shape
        )
        .overlay(
            shape.strokeBorder(
                LinearGradient(
                    colors: [SayrVisualPalette.specularStrong.opacity(0.45), SayrVisualPalette.line],
                    startPoint: .top,
                    endPoint: .bottom
                ),
                lineWidth: 1
            )
        )
        .shadow(color: Color.black.opacity(0.28), radius: 6, y: 2)
    }
}

// MARK: - Segmented LED Peak / VU Meter

struct SayrSegmentedVUMeter: View {
    let level: Double // 0...1
    var segments: Int = 18
    var label: String = "OUT"
    var valueText: String? = nil

    var body: some View {
        VStack(alignment: .trailing, spacing: 4) {
            HStack(spacing: 6) {
                Text(label)
                    .font(.system(size: 8.5, weight: .bold, design: .monospaced))
                    .foregroundStyle(SayrVisualPalette.muted)
                Text(valueText ?? String(format: "%.0f%%", min(100, max(0, level * 100))))
                    .font(.system(size: 9, weight: .bold, design: .monospaced))
                    .foregroundStyle(level > 0.85 ? SayrVisualPalette.amber : SayrVisualPalette.ink)
            }
            HStack(spacing: 2.5) {
                ForEach(0..<segments, id: \.self) { idx in
                    let threshold = Double(idx + 1) / Double(segments)
                    let lit = level >= threshold * 0.92
                    let segColor: Color = {
                        if threshold > 0.88 { return SayrVisualPalette.ruby }
                        if threshold > 0.72 { return SayrVisualPalette.amber }
                        if threshold > 0.48 { return SayrVisualPalette.brass }
                        return SayrVisualPalette.emerald
                    }()
                    Capsule()
                        .fill(lit ? segColor : Color.white.opacity(0.08))
                        .frame(height: 7)
                }
            }
        }
    }
}

// MARK: - Animated 24-TET Microtonal Mandala / Astrolabe Wheel

struct SayrMicrotonalWheelCanvas: View {
    let intervals24: [Int]
    let maqamLabel: String
    let rootLabel: String
    var highlightStep24: Int? = nil
    var energy: Double = 0.25

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 30.0)) { ctx in
            let t = ctx.date.timeIntervalSinceReferenceDate
            Canvas { g, size in
                let cx = size.width * 0.5
                let cy = size.height * 0.5
                let radius = min(size.width, size.height) * 0.40

                // Sculptural portal rings
                for factor in [0.42, 0.72, 1.0] {
                    let r = radius * factor
                    let rect = CGRect(x: cx - r, y: cy - r, width: r * 2, height: r * 2)
                    g.stroke(Path(ellipseIn: rect), with: .color(SayrVisualPalette.ink.opacity(factor == 1.0 ? 0.16 : 0.07)), lineWidth: 1)
                }

                // Breathing resonance halo
                let pulse = 1.0 + 0.045 * sin(t * 2.4) * max(0.25, energy)
                let haloR = radius * 0.86 * pulse
                let haloRect = CGRect(x: cx - haloR, y: cy - haloR, width: haloR * 2, height: haloR * 2)
                g.stroke(
                    Path(ellipseIn: haloRect),
                    with: .color(SayrVisualPalette.brass.opacity(0.16 + 0.20 * min(1.0, energy))),
                    lineWidth: 2
                )

                let activeSet = Set(intervals24.map { (($0 % 24) + 24) % 24 })
                for q in 0..<24 {
                    let angle = (Double(q) / 24.0) * 2.0 * Double.pi - Double.pi / 2.0
                    let isMajorTick = (q % 2 == 0)
                    let rIn = radius * (isMajorTick ? 0.90 : 0.94)
                    let rOut = radius * 1.05
                    var tick = Path()
                    tick.move(to: CGPoint(x: cx + cos(angle) * rIn, y: cy + sin(angle) * rIn))
                    tick.addLine(to: CGPoint(x: cx + cos(angle) * rOut, y: cy + sin(angle) * rOut))
                    g.stroke(
                        tick,
                        with: .color(activeSet.contains(q) ? SayrVisualPalette.brass.opacity(0.75) : SayrVisualPalette.ink.opacity(isMajorTick ? 0.18 : 0.08)),
                        lineWidth: isMajorTick ? 1.2 : 0.8
                    )
                }

                // Harmonic polygon
                let sortedActive = Array(activeSet).sorted()
                if sortedActive.count >= 3 {
                    var poly = Path()
                    for (idx, q) in sortedActive.enumerated() {
                        let angle = (Double(q) / 24.0) * 2.0 * Double.pi - Double.pi / 2.0
                        let pt = CGPoint(x: cx + cos(angle) * radius * 0.82, y: cy + sin(angle) * radius * 0.82)
                        if idx == 0 { poly.move(to: pt) } else { poly.addLine(to: pt) }
                    }
                    poly.closeSubpath()
                    g.fill(poly, with: .color(SayrVisualPalette.brass.opacity(0.11 + 0.08 * min(1.0, energy))))
                    g.stroke(poly, with: .color(SayrVisualPalette.brass.opacity(0.65)), lineWidth: 1.4)
                }

                // Degree jewels (Brass = Root, Amethyst Micro = Quarter-tone, Ivory = Fixed)
                for q in sortedActive {
                    let angle = (Double(q) / 24.0) * 2.0 * Double.pi - Double.pi / 2.0
                    let pt = CGPoint(x: cx + cos(angle) * radius * 0.82, y: cy + sin(angle) * radius * 0.82)
                    let isQuarter = (q % 2 != 0)
                    let isRoot = (q == 0)
                    let isHi = (highlightStep24 != nil && ((highlightStep24! % 24) + 24) % 24 == q)
                    let nodeColor: Color = isRoot ? SayrVisualPalette.brass : (isQuarter ? SayrVisualPalette.micro : SayrVisualPalette.cyan)
                    let nodeR: CGFloat = isHi ? 6.2 : (isRoot ? 5.2 : 3.9)
                    if isRoot || isHi || isQuarter {
                        let glowR = nodeR * 2.0
                        g.fill(
                            Path(ellipseIn: CGRect(x: pt.x - glowR, y: pt.y - glowR, width: glowR * 2, height: glowR * 2)),
                            with: .color(nodeColor.opacity(isHi ? 0.36 : 0.22))
                        )
                    }
                    g.fill(
                        Path(ellipseIn: CGRect(x: pt.x - nodeR, y: pt.y - nodeR, width: nodeR * 2, height: nodeR * 2)),
                        with: .color(nodeColor)
                    )
                }
            }
            .overlay {
                VStack(spacing: 1) {
                    Text(maqamLabel)
                        .font(.system(size: 10, weight: .bold, design: .serif))
                        .foregroundStyle(SayrVisualPalette.brass)
                        .lineLimit(1)
                    Text(rootLabel)
                        .font(.system(size: 8.5, weight: .semibold, design: .monospaced))
                        .foregroundStyle(SayrVisualPalette.muted)
                }
                .padding(.horizontal, 6)
            }
        }
    }
}

// MARK: - Animated Oscilloscope / Harmonic Scope

struct SayrOscilloscopeCanvas: View {
    let level: Double // 0...1
    var samples: [Float] = []
    var accent: Color = SayrVisualPalette.cyan
    var secondaryAccent: Color = SayrVisualPalette.brass
    var active: Bool = true

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 30.0)) { ctx in
            let t = ctx.date.timeIntervalSinceReferenceDate
            Canvas { g, size in
                let w = size.width
                let h = size.height
                let midY = h * 0.5

                // Subtle acoustic grid
                var grid = Path()
                for row in 1..<4 {
                    let y = h * CGFloat(row) / 4.0
                    grid.move(to: CGPoint(x: 0, y: y))
                    grid.addLine(to: CGPoint(x: w, y: y))
                }
                for col in 1..<8 {
                    let x = w * CGFloat(col) / 8.0
                    grid.move(to: CGPoint(x: x, y: 0))
                    grid.addLine(to: CGPoint(x: x, y: h))
                }
                g.stroke(grid, with: .color(SayrVisualPalette.ink.opacity(0.06)), lineWidth: 0.75)

                var zero = Path()
                zero.move(to: CGPoint(x: 0, y: midY))
                zero.addLine(to: CGPoint(x: w, y: midY))
                g.stroke(zero, with: .color(SayrVisualPalette.ink.opacity(0.14)), lineWidth: 0.9)

                var wave = Path()
                var glow = Path()
                let pts = 72
                let amp = max(0.07, min(0.92, level)) * (h * 0.40)
                for i in 0..<pts {
                    let u = Double(i) / Double(pts - 1)
                    let x = CGFloat(u) * w
                    let env = sin(u * Double.pi)
                    let yNorm: Double
                    if samples.count >= 16 && active {
                        let sIdx = min(samples.count - 1, Int(u * Double(samples.count - 1)))
                        yNorm = Double(samples[sIdx]) * 1.35
                    } else {
                        let f1 = sin(u * 12.566 + t * 4.6)
                        let f2 = 0.42 * sin(u * 25.132 - t * 3.1)
                        let f3 = 0.22 * sin(u * 37.699 + t * 6.4)
                        yNorm = (f1 + f2 + f3) * 0.58 * env
                    }
                    let y = midY - CGFloat(yNorm) * amp
                    let pt = CGPoint(x: x, y: max(4, min(h - 4, y)))
                    if i == 0 {
                        wave.move(to: pt)
                        glow.move(to: pt)
                    } else {
                        wave.addLine(to: pt)
                        glow.addLine(to: pt)
                    }
                }

                g.stroke(glow, with: .color(accent.opacity(0.26)), lineWidth: 5.2)
                g.stroke(
                    wave,
                    with: .linearGradient(
                        Gradient(colors: [secondaryAccent, accent, secondaryAccent]),
                        startPoint: CGPoint(x: 0, y: midY),
                        endPoint: CGPoint(x: w, y: midY)
                    ),
                    lineWidth: 1.8
                )
            }
            .background(Color.black.opacity(0.32))
            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 10, style: .continuous).stroke(SayrVisualPalette.line, lineWidth: 1))
        }
    }
}

// MARK: - Animated 16-Band Modal / Spectral Analyzer

struct SayrModalSpectrumCanvas: View {
    let energies: [Float]
    var highlightCyan: Bool = false
    var freezeGlow: Bool = false

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 30.0)) { ctx in
            let t = ctx.date.timeIntervalSinceReferenceDate
            Canvas { g, size in
                let w = size.width
                let h = size.height
                let count = max(8, energies.count)

                var grid = Path()
                for row in 1..<4 {
                    let y = h * CGFloat(row) / 4.0
                    grid.move(to: CGPoint(x: 0, y: y))
                    grid.addLine(to: CGPoint(x: w, y: y))
                }
                g.stroke(grid, with: .color(SayrVisualPalette.ink.opacity(0.06)), lineWidth: 0.75)

                let gap: CGFloat = 3.5
                let barW = max(3, (w - gap * CGFloat(count + 1)) / CGFloat(count))
                let baseColor = highlightCyan ? SayrVisualPalette.cyan : SayrVisualPalette.brass

                for idx in 0..<count {
                    let raw = idx < energies.count ? Double(energies[idx]) : 0.05
                    let shimmer = freezeGlow ? (0.08 * sin(t * 4.0 + Double(idx) * 0.5)) : 0.0
                    let norm = max(0.05, min(1.0, raw + shimmer))
                    let barH = CGFloat(norm) * (h - 10)
                    let x = gap + CGFloat(idx) * (barW + gap)
                    let y = h - barH - 4

                    let rect = CGRect(x: x, y: y, width: barW, height: barH)
                    g.fill(
                        Path(roundedRect: rect, cornerRadius: 2.5),
                        with: .linearGradient(
                            Gradient(colors: [baseColor, baseColor.opacity(0.28)]),
                            startPoint: CGPoint(x: x, y: y),
                            endPoint: CGPoint(x: x, y: h)
                        )
                    )
                    let cap = CGRect(x: x, y: max(2, y - 2.5), width: barW, height: 2)
                    g.fill(Path(roundedRect: cap, cornerRadius: 1), with: .color(SayrVisualPalette.ink.opacity(0.88)))
                }
            }
            .background(Color.black.opacity(0.32))
            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .stroke(freezeGlow ? SayrVisualPalette.cyan.opacity(0.55) : SayrVisualPalette.line, lineWidth: 1)
            )
        }
    }
}

// MARK: - Sculptural 4-Loop Orbital Ribbon Visualizer (Non-Skeuomorphic Tape Deck)

struct SayrMagneticReelsCanvas: View {
    let phases: [Float]
    let freeze: Bool
    let speed: Float

    var body: some View {
        Canvas { g, size in
            let w = size.width
            let h = size.height
            let count = 4
            let stepX = w / CGFloat(count)
            let r = min(stepX * 0.34, h * 0.36)
            let cy = h * 0.52
            let accent = freeze ? SayrVisualPalette.cyan : SayrVisualPalette.brass

            var ribbon = Path()
            for idx in 0..<count {
                let cx = stepX * (CGFloat(idx) + 0.5)
                let pt = CGPoint(x: cx, y: cy + r * 0.85)
                if idx == 0 { ribbon.move(to: pt) } else { ribbon.addLine(to: pt) }
            }
            g.stroke(ribbon, with: .color(accent.opacity(0.42)), lineWidth: 1.5)

            for idx in 0..<count {
                let cx = stepX * (CGFloat(idx) + 0.5)
                let phase = idx < phases.count ? Double(phases[idx]) : 0.0
                let angle = phase * 2.0 * Double.pi

                let outer = CGRect(x: cx - r, y: cy - r, width: r * 2, height: r * 2)
                g.fill(Path(ellipseIn: outer), with: .color(accent.opacity(0.06)))
                g.stroke(Path(ellipseIn: outer), with: .color(accent.opacity(0.55)), lineWidth: 1.4)

                // Sculptural orbital arcs
                for spoke in 0..<3 {
                    let a = angle + Double(spoke) * (2.0 * Double.pi / 3.0)
                    var sp = Path()
                    sp.move(to: CGPoint(x: cx + cos(a) * r * 0.28, y: cy + sin(a) * r * 0.28))
                    sp.addLine(to: CGPoint(x: cx + cos(a) * r * 0.86, y: cy + sin(a) * r * 0.86))
                    g.stroke(sp, with: .color(accent.opacity(0.85)), lineWidth: 1.7)
                }

                let hubR = r * 0.24
                g.fill(
                    Path(ellipseIn: CGRect(x: cx - hubR, y: cy - hubR, width: hubR * 2, height: hubR * 2)),
                    with: .color(SayrVisualPalette.ground)
                )
                g.stroke(
                    Path(ellipseIn: CGRect(x: cx - hubR, y: cy - hubR, width: hubR * 2, height: hubR * 2)),
                    with: .color(SayrVisualPalette.ink.opacity(0.5)),
                    lineWidth: 1
                )
            }
        }
        .background(Color.black.opacity(0.32))
        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 10, style: .continuous).stroke(SayrVisualPalette.line, lineWidth: 1))
    }
}

// MARK: - Microtonal Pitch Needle Gauge (-50c ... +50c)

struct SayrPitchNeedleGauge: View {
    let cents: Double // -50...+50
    let active: Bool
    var noteLabel: String = "--"
    var subtitle: String = ""

    var body: some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Text(active ? noteLabel : "--")
                    .font(.system(size: 21, weight: .bold, design: .serif))
                    .foregroundStyle(SayrVisualPalette.brass)
                Text(subtitle)
                    .font(.system(size: 9.5, weight: .semibold, design: .monospaced))
                    .foregroundStyle(SayrVisualPalette.muted)
                    .lineLimit(1)
            }
            .frame(width: 150, alignment: .leading)

            Canvas { g, size in
                let w = size.width
                let h = size.height
                let cy = h * 0.56

                let tickCount = 11
                for i in 0..<tickCount {
                    let u = CGFloat(i) / CGFloat(tickCount - 1)
                    let x = 8 + u * (w - 16)
                    let isCenter = (i == tickCount / 2)
                    var tick = Path()
                    tick.move(to: CGPoint(x: x, y: cy - (isCenter ? 10 : 6)))
                    tick.addLine(to: CGPoint(x: x, y: cy + (isCenter ? 10 : 6)))
                    g.stroke(
                        tick,
                        with: .color(isCenter ? SayrVisualPalette.emerald : SayrVisualPalette.ink.opacity(0.22)),
                        lineWidth: isCenter ? 2.0 : 1.0
                    )
                }

                var track = Path()
                track.move(to: CGPoint(x: 8, y: cy))
                track.addLine(to: CGPoint(x: w - 8, y: cy))
                g.stroke(track, with: .color(SayrVisualPalette.ink.opacity(0.16)), lineWidth: 1.2)

                let clamped = max(-50.0, min(50.0, cents))
                let norm = (clamped + 50.0) / 100.0
                let nx = 8 + CGFloat(norm) * (w - 16)
                let inTune = abs(clamped) < 8.0
                let needleColor = active ? (inTune ? SayrVisualPalette.emerald : SayrVisualPalette.micro) : SayrVisualPalette.ink.opacity(0.25)

                if active {
                    g.fill(
                        Path(ellipseIn: CGRect(x: nx - 6.5, y: cy - 6.5, width: 13, height: 13)),
                        with: .color(needleColor.opacity(0.28))
                    )
                }
                g.fill(
                    Path(ellipseIn: CGRect(x: nx - 3.5, y: cy - 3.5, width: 7, height: 7)),
                    with: .color(needleColor)
                )
            }
            .frame(height: 32)
            .background(Color.black.opacity(0.32), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 8, style: .continuous).stroke(SayrVisualPalette.line, lineWidth: 0.8))
        }
    }
}
