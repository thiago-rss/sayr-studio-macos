import SwiftUI

// MARK: - Sayr Studio Unified Visual Kit (Shared across Sayr Production Hub & all 8 AUv3 Plugins)

enum SayrVisualPalette {
    static let ground     = Color(red: 0.065, green: 0.068, blue: 0.082)
    static let elevated   = Color(red: 0.095, green: 0.098, blue: 0.118)
    static let panel      = Color(red: 0.118, green: 0.120, blue: 0.145)
    static let card       = Color(red: 0.135, green: 0.132, blue: 0.160)
    static let brass      = Color(red: 0.90, green: 0.73, blue: 0.40)
    static let brassSoft  = Color(red: 0.90, green: 0.73, blue: 0.40).opacity(0.20)
    static let cyan       = Color(red: 0.38, green: 0.80, blue: 0.94)
    static let emerald    = Color(red: 0.36, green: 0.85, blue: 0.62)
    static let amber      = Color(red: 0.96, green: 0.62, blue: 0.24)
    static let ruby       = Color(red: 0.92, green: 0.32, blue: 0.36)
    static let ink        = Color(red: 0.94, green: 0.93, blue: 0.90)
    static let muted      = Color.white.opacity(0.58)
    static let line       = Color.white.opacity(0.11)
    static let brassLine  = Color(red: 0.90, green: 0.73, blue: 0.40).opacity(0.32)
}

// MARK: - Pulsing Hardware Status LED

struct SayrPulseLED: View {
    let color: Color
    var active: Bool = true
    var size: CGFloat = 8

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 30.0, paused: !active)) { ctx in
            let t = ctx.date.timeIntervalSinceReferenceDate
            let pulse = active ? (0.65 + 0.35 * sin(t * 3.4)) : 0.25
            ZStack {
                Circle()
                    .fill(color.opacity(active ? 0.32 * pulse : 0.0))
                    .frame(width: size * 2.1, height: size * 2.1)
                Circle()
                    .fill(active ? color.opacity(0.75 + 0.25 * pulse) : Color.white.opacity(0.22))
                    .frame(width: size, height: size)
            }
            .frame(width: size * 2.1, height: size * 2.1)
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
            SayrPulseLED(color: color, active: active, size: 6)
            Text(label)
                .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                .foregroundStyle(active ? color : SayrVisualPalette.muted)
        }
        .padding(.horizontal, 9)
        .padding(.vertical, 4)
        .background(SayrVisualPalette.elevated, in: Capsule())
        .overlay(Capsule().stroke((active ? color : Color.white).opacity(0.35), lineWidth: 1))
    }
}

// MARK: - Studio Rack Header Bar

struct SayrStudioHeaderBar<Trailing: View>: View {
    let title: String
    let subtitle: String
    let badgeText: String
    var ledColor: Color = SayrVisualPalette.emerald
    var ledActive: Bool = true
    @ViewBuilder var trailing: () -> Trailing

    var body: some View {
        HStack(spacing: 12) {
            HStack(spacing: 9) {
                SayrPulseLED(color: ledColor, active: ledActive, size: 7)
                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: 8) {
                        Text(title)
                            .font(.system(size: 13, weight: .heavy, design: .monospaced))
                            .tracking(0.8)
                            .foregroundStyle(SayrVisualPalette.brass)
                        Text(badgeText)
                            .font(.system(size: 9, weight: .bold, design: .monospaced))
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(SayrVisualPalette.brassSoft, in: RoundedRectangle(cornerRadius: 4))
                            .foregroundStyle(SayrVisualPalette.brass)
                            .overlay(RoundedRectangle(cornerRadius: 4).stroke(SayrVisualPalette.brassLine, lineWidth: 0.8))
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
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .background(
            LinearGradient(
                colors: [SayrVisualPalette.elevated, SayrVisualPalette.ground],
                startPoint: .top,
                endPoint: .bottom
            )
        )
        .overlay(
            RoundedRectangle(cornerRadius: 10)
                .stroke(SayrVisualPalette.brassLine, lineWidth: 1)
        )
        .clipShape(RoundedRectangle(cornerRadius: 10))
    }
}

// MARK: - Studio Panel Card

struct SayrStudioCard<Content: View>: View {
    let title: String
    var accent: Color = SayrVisualPalette.brass
    var trailingText: String? = nil
    @ViewBuilder var content: () -> Content

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                RoundedRectangle(cornerRadius: 1.5)
                    .fill(accent)
                    .frame(width: 3, height: 11)
                Text(title)
                    .font(.system(size: 10, weight: .bold, design: .monospaced))
                    .tracking(0.7)
                    .foregroundStyle(accent)
                Spacer()
                if let trailingText, !trailingText.isEmpty {
                    Text(trailingText)
                        .font(.system(size: 9.5, weight: .semibold, design: .monospaced))
                        .foregroundStyle(SayrVisualPalette.muted)
                }
            }
            content()
        }
        .padding(12)
        .background(SayrVisualPalette.panel, in: RoundedRectangle(cornerRadius: 10))
        .overlay(RoundedRectangle(cornerRadius: 10).stroke(SayrVisualPalette.line, lineWidth: 1))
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
            HStack(spacing: 2) {
                ForEach(0..<segments, id: \.self) { idx in
                    let threshold = Double(idx + 1) / Double(segments)
                    let lit = level >= threshold * 0.92
                    let segColor: Color = {
                        if threshold > 0.88 { return SayrVisualPalette.ruby }
                        if threshold > 0.72 { return SayrVisualPalette.amber }
                        if threshold > 0.48 { return SayrVisualPalette.brass }
                        return SayrVisualPalette.emerald
                    }()
                    RoundedRectangle(cornerRadius: 1.5)
                        .fill(lit ? segColor : Color.white.opacity(0.08))
                        .frame(height: 8)
                }
            }
        }
    }
}

// MARK: - Animated 24-TET Microtonal Mandala / Wheel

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

                // Background subtle concentric rings
                for factor in [0.42, 0.72, 1.0] {
                    let r = radius * factor
                    let rect = CGRect(x: cx - r, y: cy - r, width: r * 2, height: r * 2)
                    g.stroke(Path(ellipseIn: rect), with: .color(Color.white.opacity(factor == 1.0 ? 0.16 : 0.07)), lineWidth: 1)
                }

                // Breathing resonance halo
                let pulse = 1.0 + 0.04 * sin(t * 2.6) * max(0.25, energy)
                let haloR = radius * 0.86 * pulse
                let haloRect = CGRect(x: cx - haloR, y: cy - haloR, width: haloR * 2, height: haloR * 2)
                g.stroke(
                    Path(ellipseIn: haloRect),
                    with: .color(SayrVisualPalette.brass.opacity(0.14 + 0.18 * min(1.0, energy))),
                    lineWidth: 2
                )

                // 24 quarter-tone ticks
                let activeSet = Set(intervals24.map { (($0 % 24) + 24) % 24 })
                for q in 0..<24 {
                    let angle = (Double(q) / 24.0) * 2.0 * Double.pi - Double.pi / 2.0
                    let isMajorTick = (q % 2 == 0)
                    let rIn = radius * (isMajorTick ? 0.90 : 0.94)
                    let rOut = radius * 1.04
                    var tick = Path()
                    tick.move(to: CGPoint(x: cx + cos(angle) * rIn, y: cy + sin(angle) * rIn))
                    tick.addLine(to: CGPoint(x: cx + cos(angle) * rOut, y: cy + sin(angle) * rOut))
                    g.stroke(
                        tick,
                        with: .color(activeSet.contains(q) ? SayrVisualPalette.brass.opacity(0.75) : Color.white.opacity(isMajorTick ? 0.18 : 0.08)),
                        lineWidth: isMajorTick ? 1.2 : 0.8
                    )
                }

                // Harmonic polygon connecting active Maqam degrees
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
                    g.stroke(poly, with: .color(SayrVisualPalette.brass.opacity(0.62)), lineWidth: 1.4)
                }

                // Degree nodes
                for q in sortedActive {
                    let angle = (Double(q) / 24.0) * 2.0 * Double.pi - Double.pi / 2.0
                    let pt = CGPoint(x: cx + cos(angle) * radius * 0.82, y: cy + sin(angle) * radius * 0.82)
                    let isQuarter = (q % 2 != 0)
                    let isRoot = (q == 0)
                    let isHi = (highlightStep24 != nil && ((highlightStep24! % 24) + 24) % 24 == q)
                    let nodeColor: Color = isRoot ? SayrVisualPalette.brass : (isQuarter ? SayrVisualPalette.cyan : SayrVisualPalette.ink)
                    let nodeR: CGFloat = isHi ? 6.0 : (isRoot ? 5.2 : 3.8)
                    if isRoot || isHi {
                        let glowR = nodeR * 2.0
                        g.fill(
                            Path(ellipseIn: CGRect(x: pt.x - glowR, y: pt.y - glowR, width: glowR * 2, height: glowR * 2)),
                            with: .color(nodeColor.opacity(0.28))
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
                    Text(maqamLabel.uppercased())
                        .font(.system(size: 9.5, weight: .heavy, design: .monospaced))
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

                // Studio oscilloscope grid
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
                g.stroke(grid, with: .color(Color.white.opacity(0.06)), lineWidth: 0.75)

                // Center zero line
                var zero = Path()
                zero.move(to: CGPoint(x: 0, y: midY))
                zero.addLine(to: CGPoint(x: w, y: midY))
                g.stroke(zero, with: .color(Color.white.opacity(0.14)), lineWidth: 0.9)

                // Waveform path (uses real audio samples if provided, otherwise organic DSP harmonic synthesis)
                var wave = Path()
                var glow = Path()
                let pts = 72
                let amp = max(0.06, min(0.92, level)) * (h * 0.40)
                for i in 0..<pts {
                    let u = Double(i) / Double(pts - 1)
                    let x = CGFloat(u) * w
                    let env = sin(u * Double.pi)
                    let yNorm: Double
                    if samples.count >= 16 && active {
                        let sIdx = min(samples.count - 1, Int(u * Double(samples.count - 1)))
                        yNorm = Double(samples[sIdx]) * 1.35
                    } else {
                        let f1 = sin(u * 12.566 + t * 5.2)
                        let f2 = 0.42 * sin(u * 25.132 - t * 3.4)
                        let f3 = 0.22 * sin(u * 37.699 + t * 7.1)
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

                g.stroke(glow, with: .color(accent.opacity(0.28)), lineWidth: 5.0)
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
            .background(Color.black.opacity(0.36))
            .clipShape(RoundedRectangle(cornerRadius: 8))
            .overlay(RoundedRectangle(cornerRadius: 8).stroke(SayrVisualPalette.line, lineWidth: 1))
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

                // Horizontal dB grid lines
                var grid = Path()
                for row in 1..<4 {
                    let y = h * CGFloat(row) / 4.0
                    grid.move(to: CGPoint(x: 0, y: y))
                    grid.addLine(to: CGPoint(x: w, y: y))
                }
                g.stroke(grid, with: .color(Color.white.opacity(0.06)), lineWidth: 0.75)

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
                        Path(roundedRect: rect, cornerRadius: 2),
                        with: .linearGradient(
                            Gradient(colors: [baseColor, baseColor.opacity(0.32)]),
                            startPoint: CGPoint(x: x, y: y),
                            endPoint: CGPoint(x: x, y: h)
                        )
                    )
                    // Bright peak cap
                    let cap = CGRect(x: x, y: max(2, y - 2.5), width: barW, height: 2)
                    g.fill(Path(roundedRect: cap, cornerRadius: 1), with: .color(SayrVisualPalette.ink.opacity(0.88)))
                }
            }
            .background(Color.black.opacity(0.36))
            .clipShape(RoundedRectangle(cornerRadius: 8))
            .overlay(
                RoundedRectangle(cornerRadius: 8)
                    .stroke(freezeGlow ? SayrVisualPalette.cyan.opacity(0.55) : SayrVisualPalette.line, lineWidth: 1)
            )
        }
    }
}

// MARK: - Animated 4-Reel Magnetic Tape Deck Visualizer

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

            // Tape path connecting the 4 reels
            var tape = Path()
            for idx in 0..<count {
                let cx = stepX * (CGFloat(idx) + 0.5)
                let pt = CGPoint(x: cx, y: cy + r * 0.85)
                if idx == 0 { tape.move(to: pt) } else { tape.addLine(to: pt) }
            }
            g.stroke(tape, with: .color((freeze ? SayrVisualPalette.cyan : SayrVisualPalette.brass).opacity(0.45)), lineWidth: 1.6)

            for idx in 0..<count {
                let cx = stepX * (CGFloat(idx) + 0.5)
                let phase = idx < phases.count ? Double(phases[idx]) : 0.0
                let angle = phase * 2.0 * Double.pi
                let accent = freeze ? SayrVisualPalette.cyan : SayrVisualPalette.brass

                // Outer metallic flange
                let outer = CGRect(x: cx - r, y: cy - r, width: r * 2, height: r * 2)
                g.fill(Path(ellipseIn: outer), with: .color(Color.white.opacity(0.05)))
                g.stroke(Path(ellipseIn: outer), with: .color(accent.opacity(0.55)), lineWidth: 1.5)

                // 3 rotating spokes
                for spoke in 0..<3 {
                    let a = angle + Double(spoke) * (2.0 * Double.pi / 3.0)
                    var sp = Path()
                    sp.move(to: CGPoint(x: cx + cos(a) * r * 0.28, y: cy + sin(a) * r * 0.28))
                    sp.addLine(to: CGPoint(x: cx + cos(a) * r * 0.86, y: cy + sin(a) * r * 0.86))
                    g.stroke(sp, with: .color(accent.opacity(0.85)), lineWidth: 1.8)
                }

                // Hub center
                let hubR = r * 0.26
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
        .background(Color.black.opacity(0.36))
        .clipShape(RoundedRectangle(cornerRadius: 8))
        .overlay(RoundedRectangle(cornerRadius: 8).stroke(SayrVisualPalette.line, lineWidth: 1))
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
                    .font(.system(size: 21, weight: .heavy, design: .monospaced))
                    .foregroundStyle(SayrVisualPalette.brass)
                Text(subtitle)
                    .font(.system(size: 9.5, weight: .semibold, design: .monospaced))
                    .foregroundStyle(SayrVisualPalette.muted)
                    .lineLimit(1)
            }
            .frame(width: 145, alignment: .leading)

            Canvas { g, size in
                let w = size.width
                let h = size.height
                let cy = h * 0.58

                // Graduated cent scale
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
                        with: .color(isCenter ? SayrVisualPalette.emerald : Color.white.opacity(0.22)),
                        lineWidth: isCenter ? 2.0 : 1.0
                    )
                }

                // Track line
                var track = Path()
                track.move(to: CGPoint(x: 8, y: cy))
                track.addLine(to: CGPoint(x: w - 8, y: cy))
                g.stroke(track, with: .color(Color.white.opacity(0.16)), lineWidth: 1.2)

                // Active needle
                let clamped = max(-50.0, min(50.0, cents))
                let norm = (clamped + 50.0) / 100.0
                let nx = 8 + CGFloat(norm) * (w - 16)
                let inTune = abs(clamped) < 8.0
                let needleColor = active ? (inTune ? SayrVisualPalette.emerald : SayrVisualPalette.cyan) : Color.white.opacity(0.25)

                if active {
                    g.fill(
                        Path(ellipseIn: CGRect(x: nx - 6, y: cy - 6, width: 12, height: 12)),
                        with: .color(needleColor.opacity(0.28))
                    )
                }
                g.fill(
                    Path(ellipseIn: CGRect(x: nx - 3.5, y: cy - 3.5, width: 7, height: 7)),
                    with: .color(needleColor)
                )
            }
            .frame(height: 32)
            .background(Color.black.opacity(0.32), in: RoundedRectangle(cornerRadius: 6))
            .overlay(RoundedRectangle(cornerRadius: 6).stroke(SayrVisualPalette.line, lineWidth: 0.8))
        }
    }
}
