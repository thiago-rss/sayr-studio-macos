import AppKit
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
    static let violet         = Color(red: 0.706, green: 0.486, blue: 1.000) // #B47CFF (spectral violet)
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

                // Subtle calligraphic astrolabe portal rings (non-skeuomorphic filigree)
                let cx = w * 0.82
                let cy = h * 0.18
                let baseR = min(w, h) * 0.42
                let rot = t * 0.035
                for (i, factor) in [0.46, 0.72, 0.96, 1.14].enumerated() {
                    let r = baseR * factor
                    let rect = CGRect(x: cx - r, y: cy - r, width: r * 2, height: r * 2)
                    g.stroke(
                        Path(ellipseIn: rect),
                        with: .color(preset.brass.opacity(i == 2 ? 0.065 : 0.04)),
                        style: i == 1 ? StrokeStyle(lineWidth: 0.65, dash: [4, 5]) : StrokeStyle(lineWidth: 0.65)
                    )
                }
                // Delicate 12-fold calligraphic compass rays
                for k in 0..<12 {
                    let a = rot + Double(k) * (Double.pi / 6.0)
                    var ray = Path()
                    ray.move(to: CGPoint(x: cx + cos(a) * baseR * 0.36, y: cy + sin(a) * baseR * 0.36))
                    ray.addLine(to: CGPoint(x: cx + cos(a) * baseR * 1.14, y: cy + sin(a) * baseR * 1.14))
                    g.stroke(ray, with: .color(preset.brass.opacity(k % 3 == 0 ? 0.045 : 0.022)), lineWidth: 0.55)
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
            let pulse = active ? (0.68 + 0.32 * sin(t * 2.4)) : 0.25
            ZStack {
                Circle()
                    .fill(color.opacity(active ? 0.26 * pulse : 0.0))
                    .frame(width: size * 2.1, height: size * 2.1)
                Circle()
                    .fill(active ? color.opacity(0.82 + 0.18 * pulse) : Color.white.opacity(0.20))
                    .frame(width: size, height: size)
            }
            .frame(width: size * 2.1, height: size * 2.1)
        }
    }
}

// MARK: - Live Status Pill (Manuscript Hairline Badge)

struct SayrLiveStatusPill: View {
    let label: String
    let color: Color
    var active: Bool = true

    var body: some View {
        let shape = SayrChamferedShape(chamfer: 4.5)
        HStack(spacing: 6) {
            SayrPulseLED(color: color, active: active, size: 5.0)
            Text(label)
                .font(SayrManuscriptType.numeral(8.8))
                .foregroundStyle(active ? color.opacity(0.95) : SayrVisualPalette.muted)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 4)
        .background(shape.fill(SayrVisualPalette.panel.opacity(0.82)))
        .overlay(shape.stroke((active ? color : SayrVisualPalette.ink).opacity(0.32), lineWidth: 0.8))
    }
}

// MARK: - Tezhip Illuminated Manuscript Header Bar

struct SayrStudioHeaderBar<Trailing: View>: View {
    let title: String
    let subtitle: String
    let badgeText: String
    var ledColor: Color = SayrVisualPalette.emerald
    var ledActive: Bool = true
    @ViewBuilder var trailing: () -> Trailing

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: 12, style: .continuous)
        let badgeShape = SayrChamferedShape(chamfer: 4.0)
        HStack(spacing: 12) {
            HStack(spacing: 11) {
                SayrPulseLED(color: ledColor, active: ledActive, size: 6.5)
                VStack(alignment: .leading, spacing: 2.5) {
                    HStack(spacing: 9) {
                        Text(title)
                            .font(SayrManuscriptType.display(14.5, italic: false))
                            .tracking(0.35)
                            .foregroundStyle(SayrVisualPalette.ink)
                        Text(badgeText)
                            .font(SayrManuscriptType.numeral(8.2))
                            .padding(.horizontal, 7)
                            .padding(.vertical, 2)
                            .background(badgeShape.fill(SayrVisualPalette.brass.opacity(0.13)))
                            .foregroundStyle(SayrVisualPalette.brass)
                            .overlay(badgeShape.stroke(SayrVisualPalette.brassLine, lineWidth: 0.75))
                    }
                    Text(subtitle)
                        .font(SayrManuscriptType.editorial(11.0, italic: true))
                        .foregroundStyle(SayrVisualPalette.muted)
                        .lineLimit(1)
                }
            }
            Spacer(minLength: 8)
            trailing()
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .background(
            LinearGradient(
                colors: [SayrVisualPalette.elevated.opacity(0.82), SayrVisualPalette.panel.opacity(0.76)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            ),
            in: shape
        )
        .overlay(alignment: .top) {
            SayrCrownPurflingBar(accent: SayrVisualPalette.brass, secondary: SayrVisualPalette.micro)
        }
        .overlay(
            shape.strokeBorder(SayrVisualPalette.brassLine.opacity(0.85), lineWidth: 0.9)
        )
        .overlay(
            shape.inset(by: 3.0).strokeBorder(Color.white.opacity(0.06), lineWidth: 0.6)
        )
        .shadow(color: Color.black.opacity(0.28), radius: 8, y: 2)
    }
}

// MARK: - Tezhip Illuminated Manuscript Elevated Card

struct SayrStudioCard<Content: View>: View {
    let title: String
    var accent: Color = SayrVisualPalette.brass
    var trailingText: String? = nil
    @ViewBuilder var content: () -> Content

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: 12, style: .continuous)
        VStack(alignment: .leading, spacing: 11) {
            HStack(spacing: 8) {
                Rectangle()
                    .fill(accent.opacity(0.9))
                    .frame(width: 5, height: 5)
                    .rotationEffect(.degrees(45))
                Text(title)
                    .font(SayrManuscriptType.editorial(12, italic: true))
                    .tracking(0.35)
                    .foregroundStyle(accent)
                Spacer()
                if let trailingText, !trailingText.isEmpty {
                    Text(trailingText)
                        .font(SayrManuscriptType.numeral(8.8))
                        .foregroundStyle(SayrVisualPalette.muted)
                }
            }
            content()
        }
        .padding(.horizontal, 15)
        .padding(.vertical, 13)
        .background(
            LinearGradient(
                colors: [SayrVisualPalette.elevated.opacity(0.74), SayrVisualPalette.panel.opacity(0.70)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            ),
            in: shape
        )
        .overlay(alignment: .top) {
            SayrCrownPurflingBar(accent: SayrVisualPalette.brass, secondary: accent)
        }
        .overlay(
            shape.strokeBorder(SayrVisualPalette.brassLine.opacity(0.72), lineWidth: 0.85)
        )
        .overlay(
            shape.inset(by: 3.0).strokeBorder(Color.white.opacity(0.055), lineWidth: 0.65)
        )
        .shadow(color: Color.black.opacity(0.26), radius: 6, y: 2)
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

// MARK: - Animated & Directly Clickable 24-TET Microtonal Astrolabe Mandala

struct SayrMicrotonalWheelCanvas: View {
    let intervals24: [Int]
    let maqamLabel: String
    let rootLabel: String
    var highlightStep24: Int? = nil
    var energy: Double = 0.25
    var onSelectStep24: ((Int) -> Void)? = nil

    var body: some View {
        GeometryReader { geo in
            TimelineView(.animation(minimumInterval: 1.0 / 30.0)) { ctx in
                let t = ctx.date.timeIntervalSinceReferenceDate
                Canvas { g, size in
                    let cx = size.width * 0.5
                    let cy = size.height * 0.5
                    let radius = min(size.width, size.height) * 0.41

                    // Warm obsidian-gold sanctuary glow
                    g.fill(
                        Path(ellipseIn: CGRect(x: cx - radius * 1.15, y: cy - radius * 1.15, width: radius * 2.30, height: radius * 2.30)),
                        with: .radialGradient(
                            Gradient(colors: [
                                SayrVisualPalette.brass.opacity(0.11 + 0.10 * min(1.0, energy)),
                                SayrVisualPalette.micro.opacity(0.05),
                                .clear
                            ]),
                            center: CGPoint(x: cx, y: cy),
                            startRadius: radius * 0.15,
                            endRadius: radius * 1.15
                        )
                    )

                    // Sculptural astrolabe portal rings
                    for (idx, factor) in [0.36, 0.62, 0.84, 1.02].enumerated() {
                        let r = radius * factor
                        let rect = CGRect(x: cx - r, y: cy - r, width: r * 2, height: r * 2)
                        g.stroke(
                            Path(ellipseIn: rect),
                            with: .color(idx == 3 ? SayrVisualPalette.brass.opacity(0.32) : SayrVisualPalette.ink.opacity(idx == 2 ? 0.14 : 0.07)),
                            style: idx == 1 ? StrokeStyle(lineWidth: 0.75, dash: [3, 4]) : StrokeStyle(lineWidth: idx == 3 ? 1.1 : 0.8)
                        )
                    }

                    // Breathing resonance halo
                    let pulse = 1.0 + 0.04 * sin(t * 2.2) * max(0.3, energy)
                    let haloR = radius * 0.84 * pulse
                    g.stroke(
                        Path(ellipseIn: CGRect(x: cx - haloR, y: cy - haloR, width: haloR * 2, height: haloR * 2)),
                        with: .color(SayrVisualPalette.brass.opacity(0.16 + 0.22 * min(1.0, energy))),
                        lineWidth: 2.0
                    )

                    // 48 finely engraved vernier ticks (24 quarter-tones + 24 eighth-tone hairlines)
                    let activeSet = Set(intervals24.map { (($0 % 24) + 24) % 24 })
                    for v in 0..<48 {
                        let angle = (Double(v) / 48.0) * 2.0 * Double.pi - Double.pi / 2.0
                        let isQuarter = (v % 2 == 0)
                        let q = v / 2
                        let isMajor = isQuarter && (q % 2 == 0)
                        let isActive = isQuarter && activeSet.contains(q)
                        let rIn = radius * (isActive ? 0.88 : (isMajor ? 0.92 : (isQuarter ? 0.95 : 0.975)))
                        let rOut = radius * (isActive ? 1.06 : 1.02)
                        var tick = Path()
                        tick.move(to: CGPoint(x: cx + cos(angle) * rIn, y: cy + sin(angle) * rIn))
                        tick.addLine(to: CGPoint(x: cx + cos(angle) * rOut, y: cy + sin(angle) * rOut))
                        g.stroke(
                            tick,
                            with: .color(isActive ? SayrVisualPalette.brass.opacity(0.85) : SayrVisualPalette.ink.opacity(isMajor ? 0.18 : 0.07)),
                            lineWidth: isActive ? 1.4 : (isMajor ? 1.0 : 0.65)
                        )
                    }

                    // Harmonic polygon + inner calligraphic star filaments
                    let sortedActive = Array(activeSet).sorted()
                    if sortedActive.count >= 3 {
                        var poly = Path()
                        var pts: [CGPoint] = []
                        for (idx, q) in sortedActive.enumerated() {
                            let angle = (Double(q) / 24.0) * 2.0 * Double.pi - Double.pi / 2.0
                            let pt = CGPoint(x: cx + cos(angle) * radius * 0.82, y: cy + sin(angle) * radius * 0.82)
                            pts.append(pt)
                            if idx == 0 { poly.move(to: pt) } else { poly.addLine(to: pt) }
                        }
                        poly.closeSubpath()
                        g.fill(poly, with: .color(SayrVisualPalette.brass.opacity(0.11 + 0.09 * min(1.0, energy))))
                        g.stroke(poly, with: .color(SayrVisualPalette.brass.opacity(0.68)), lineWidth: 1.35)

                        // Luminous harmonic filaments connecting root (0) to resonant degrees
                        if let rootPt = pts.first {
                            for i in 1..<pts.count {
                                var fil = Path()
                                fil.move(to: rootPt)
                                fil.addQuadCurve(to: pts[i], control: CGPoint(x: cx, y: cy))
                                let isQ = (sortedActive[i] % 2 != 0)
                                g.stroke(
                                    fil,
                                    with: .color((isQ ? SayrVisualPalette.micro : SayrVisualPalette.brass).opacity(0.16 + 0.12 * min(1.0, energy))),
                                    lineWidth: 0.75
                                )
                            }
                        }
                    }

                    // Interactive degree jewels (Brass = Qarar, Amethyst = 1/4 tone, Bosphorus Blue = Fixed)
                    for q in sortedActive {
                        let angle = (Double(q) / 24.0) * 2.0 * Double.pi - Double.pi / 2.0
                        let pt = CGPoint(x: cx + cos(angle) * radius * 0.82, y: cy + sin(angle) * radius * 0.82)
                        let isQuarter = (q % 2 != 0)
                        let isRoot = (q == 0)
                        let isHi = (highlightStep24 != nil && ((highlightStep24! % 24) + 24) % 24 == q)
                        let nodeColor: Color = isRoot ? SayrVisualPalette.brass : (isQuarter ? SayrVisualPalette.micro : SayrVisualPalette.cyan)
                        let nodeR: CGFloat = isHi ? 6.6 : (isRoot ? 5.4 : 4.2)

                        // Warm halo
                        let glowR = nodeR * (isHi ? 2.6 : 2.0)
                        g.fill(
                            Path(ellipseIn: CGRect(x: pt.x - glowR, y: pt.y - glowR, width: glowR * 2, height: glowR * 2)),
                            with: .color(nodeColor.opacity(isHi ? 0.44 : (isRoot || isQuarter ? 0.24 : 0.14)))
                        )
                        g.fill(
                            Path(ellipseIn: CGRect(x: pt.x - nodeR, y: pt.y - nodeR, width: nodeR * 2, height: nodeR * 2)),
                            with: .color(nodeColor)
                        )
                        // Specular ivory core
                        let coreR = nodeR * 0.38
                        g.fill(
                            Path(ellipseIn: CGRect(x: pt.x - coreR, y: pt.y - coreR, width: coreR * 2, height: coreR * 2)),
                            with: .color(SayrVisualPalette.ink.opacity(isHi ? 0.96 : 0.65))
                        )
                    }
                }
                .contentShape(Circle())
                .gesture(
                    DragGesture(minimumDistance: 0)
                        .onEnded { val in
                            guard let onSelectStep24 else { return }
                            let cx = geo.size.width * 0.5
                            let cy = geo.size.height * 0.5
                            let dx = Double(val.location.x - cx)
                            let dy = Double(val.location.y - cy)
                            var ang = atan2(dy, dx) + Double.pi / 2.0
                            if ang < 0 { ang += 2.0 * Double.pi }
                            let tappedQ = (ang / (2.0 * Double.pi)) * 24.0
                            let active = Array(Set(intervals24.map { (($0 % 24) + 24) % 24 })).sorted()
                            if let nearest = active.min(by: {
                                let d1 = min(abs(Double($0) - tappedQ), 24.0 - abs(Double($0) - tappedQ))
                                let d2 = min(abs(Double($1) - tappedQ), 24.0 - abs(Double($1) - tappedQ))
                                return d1 < d2
                            }) {
                                onSelectStep24(nearest)
                            }
                        }
                )
            }
            .overlay {
                VStack(spacing: 1.5) {
                    Text(maqamLabel)
                        .font(SayrManuscriptType.display(11.5, italic: false))
                        .foregroundStyle(SayrVisualPalette.brass)
                        .lineLimit(1)
                    Text(rootLabel)
                        .font(SayrManuscriptType.numeral(8.0))
                        .foregroundStyle(SayrVisualPalette.muted)
                    if onSelectStep24 != nil {
                        Text("toque nos graus")
                            .font(SayrManuscriptType.editorial(8.5, italic: true))
                            .foregroundStyle(SayrVisualPalette.micro.opacity(0.82))
                    }
                }
                .padding(.horizontal, 8)
                .allowsHitTesting(false)
            }
        }
    }
}

// MARK: - Animated Calligraphic Harmonic Oscilloscope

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

                // Warm sanctuary radial background
                g.fill(
                    Path(CGRect(origin: .zero, size: size)),
                    with: .radialGradient(
                        Gradient(colors: [
                            secondaryAccent.opacity(0.09 + 0.08 * min(1.0, level)),
                            Color(red: 0.045, green: 0.032, blue: 0.025)
                        ]),
                        center: CGPoint(x: w * 0.5, y: midY),
                        startRadius: 8,
                        endRadius: max(w, h) * 0.65
                    )
                )

                // Delicate horizon line with brass dashes
                var zero = Path()
                zero.move(to: CGPoint(x: 10, y: midY))
                zero.addLine(to: CGPoint(x: w - 10, y: midY))
                g.stroke(zero, with: .color(secondaryAccent.opacity(0.18)), style: StrokeStyle(lineWidth: 0.75, dash: [3, 4]))

                var wave = Path()
                var overtone = Path()
                var fillRibbon = Path()
                let pts = 84
                let amp = max(0.08, min(0.92, level)) * (h * 0.40)

                fillRibbon.move(to: CGPoint(x: 0, y: midY))
                for i in 0..<pts {
                    let u = Double(i) / Double(pts - 1)
                    let x = CGFloat(u) * w
                    let env = pow(sin(u * Double.pi), 0.85)
                    let yNorm: Double
                    if samples.count >= 16 && active {
                        let sIdx = min(samples.count - 1, Int(u * Double(samples.count - 1)))
                        yNorm = Double(samples[sIdx]) * 1.45 * env
                    } else {
                        let f1 = sin(u * 12.566 + t * 3.8)
                        let f2 = 0.44 * sin(u * 25.132 - t * 2.6)
                        let f3 = 0.22 * sin(u * 37.699 + t * 5.2)
                        yNorm = (f1 + f2 + f3) * 0.58 * env
                    }
                    let y = max(4, min(h - 4, midY - CGFloat(yNorm) * amp))
                    let yOver = max(4, min(h - 4, midY - CGFloat(yNorm * 0.55 + 0.16 * sin(u * 18.8 + t * 2.1) * env) * amp))
                    let pt = CGPoint(x: x, y: y)
                    let ptOver = CGPoint(x: x, y: yOver)
                    if i == 0 {
                        wave.move(to: pt)
                        overtone.move(to: ptOver)
                    } else {
                        wave.addLine(to: pt)
                        overtone.addLine(to: ptOver)
                    }
                    fillRibbon.addLine(to: pt)
                }
                fillRibbon.addLine(to: CGPoint(x: w, y: midY))
                fillRibbon.closeSubpath()

                // Soft mineral ribbon fill beneath wave
                g.fill(
                    fillRibbon,
                    with: .linearGradient(
                        Gradient(colors: [accent.opacity(0.18), secondaryAccent.opacity(0.04)]),
                        startPoint: CGPoint(x: w * 0.5, y: 0),
                        endPoint: CGPoint(x: w * 0.5, y: h)
                    )
                )
                // Phase-shifted calligraphic overtone filament
                g.stroke(overtone, with: .color(SayrVisualPalette.micro.opacity(0.32)), lineWidth: 1.1)
                // Warm mineral glow halo
                g.stroke(wave, with: .color(accent.opacity(0.24)), lineWidth: 6.0)
                // Primary mineral ink stroke
                g.stroke(
                    wave,
                    with: .linearGradient(
                        Gradient(colors: [secondaryAccent, accent, secondaryAccent]),
                        startPoint: CGPoint(x: 0, y: midY),
                        endPoint: CGPoint(x: w, y: midY)
                    ),
                    lineWidth: 2.0
                )
                // Specular ivory core
                g.stroke(wave, with: .color(SayrVisualPalette.ink.opacity(0.55)), lineWidth: 0.7)
            }
            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 10, style: .continuous).stroke(SayrVisualPalette.brassLine.opacity(0.7), lineWidth: 0.9))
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

// MARK: - Core AUv3 Bundle Emblem Loader

struct SayrCoreBundleEmblemView: View {
    let resourceName: String
    let fallbackSymbol: String
    var accent: Color = SayrVisualPalette.brass
    var size: CGFloat = 28

    var body: some View {
        Group {
            if let url = Bundle.main.url(forResource: resourceName, withExtension: "png"),
               let img = NSImage(contentsOf: url) {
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
                        .font(.system(size: size * 0.5, weight: .semibold))
                        .foregroundStyle(accent)
                }
                .frame(width: size, height: size)
            }
        }
        .overlay(
            RoundedRectangle(cornerRadius: size * 0.22, style: .continuous)
                .stroke(accent.opacity(0.45), lineWidth: 1)
        )
        .shadow(color: Color.black.opacity(0.35), radius: 4, y: 2)
    }
}

// MARK: - Core AUv3 #1: Interactive Physical String & Oud Rosette Stage (SayrAUv3)

struct SayrPhysicalStringStageCanvas: View {
    let intervals24: [Int]
    let energy: Double
    let rishaPosition: Double
    let droneOn: Bool
    let shimmerMix: Double
    let iqaSyncEnabled: Bool
    let beatPos: Double
    let timbreName: String
    let maqamName: String
    let rootName: String
    var onPluck: ((Int) -> Void)? = nil

    var body: some View {
        GeometryReader { geo in
            TimelineView(.animation(minimumInterval: 1.0 / 30.0)) { ctx in
                let t = ctx.date.timeIntervalSinceReferenceDate
                Canvas { g, size in
                    let w = size.width
                    let h = size.height
                    let cx = w * 0.50
                    let cy = h * 0.52
                    let rosetteR = min(w * 0.20, h * 0.44)

                    // Deep cedar & obsidian soundboard radial gradient
                    g.fill(
                        Path(CGRect(origin: .zero, size: size)),
                        with: .radialGradient(
                            Gradient(colors: [
                                Color(red: 0.14, green: 0.10, blue: 0.07),
                                Color(red: 0.05, green: 0.04, blue: 0.035)
                            ]),
                            center: CGPoint(x: cx, y: cy),
                            startRadius: 8,
                            endRadius: max(w, h) * 0.62
                        )
                    )

                    // Subtle wood grain lines
                    for row in 0..<18 {
                        let y = CGFloat(row) * (h / 18.0)
                        var grain = Path()
                        grain.move(to: CGPoint(x: 0, y: y))
                        grain.addLine(to: CGPoint(x: w, y: y))
                        g.stroke(grain, with: .color(SayrVisualPalette.brass.opacity(0.035)), lineWidth: 0.7)
                    }

                    // Carved geometric brass Oud Rosette (Shamsiyya)
                    let breath = 1.0 + 0.03 * sin(t * 2.2) * max(0.3, energy)
                    let rOut = rosetteR * breath
                    g.fill(
                        Path(ellipseIn: CGRect(x: cx - rOut, y: cy - rOut, width: rOut * 2, height: rOut * 2)),
                        with: .color(Color.black.opacity(0.62))
                    )
                    for factor in [1.0, 0.84, 0.56, 0.28] {
                        let r = rOut * factor
                        g.stroke(
                            Path(ellipseIn: CGRect(x: cx - r, y: cy - r, width: r * 2, height: r * 2)),
                            with: .color(SayrVisualPalette.brass.opacity(factor == 1.0 ? 0.55 : 0.28)),
                            lineWidth: factor == 1.0 ? 1.6 : 0.9
                        )
                    }
                    // 12-fold geometric star filigree
                    let rot = t * (droneOn ? 0.18 : 0.06)
                    for k in 0..<12 {
                        let a1 = rot + Double(k) * (Double.pi / 6.0)
                        let a2 = rot + Double(k + 5) * (Double.pi / 6.0)
                        var chord = Path()
                        chord.move(to: CGPoint(x: cx + cos(a1) * rOut * 0.82, y: cy + sin(a1) * rOut * 0.82))
                        chord.addLine(to: CGPoint(x: cx + cos(a2) * rOut * 0.82, y: cy + sin(a2) * rOut * 0.82))
                        g.stroke(chord, with: .color(SayrVisualPalette.brass.opacity(0.22 + 0.22 * energy)), lineWidth: 0.85)
                    }

                    // Shimmer modal aurora when shimmerMix > 0
                    if shimmerMix > 0.02 {
                        let auraR = rOut * (1.25 + 0.15 * sin(t * 3.1))
                        g.fill(
                            Path(ellipseIn: CGRect(x: cx - auraR, y: cy - auraR, width: auraR * 2, height: auraR * 2)),
                            with: .radialGradient(
                                Gradient(colors: [SayrVisualPalette.micro.opacity(0.28 * shimmerMix), .clear]),
                                center: CGPoint(x: cx, y: cy),
                                startRadius: rOut * 0.3,
                                endRadius: auraR
                            )
                        )
                    }

                    // Iqa' beat pulse ring when host-synced
                    if iqaSyncEnabled {
                        let frac = beatPos - floor(beatPos)
                        let pulseR = rOut * (0.9 + CGFloat(frac) * 0.8)
                        g.stroke(
                            Path(ellipseIn: CGRect(x: cx - pulseR, y: cy - pulseR, width: pulseR * 2, height: pulseR * 2)),
                            with: .color(SayrVisualPalette.emerald.opacity(max(0.0, 0.55 * (1.0 - frac)))),
                            lineWidth: 1.5
                        )
                    }

                    // Bridge (Faras) on right & Nut on left
                    let leftX: CGFloat = 20
                    let rightX: CGFloat = w - 20
                    let bridgeRect = CGRect(x: rightX - 6, y: h * 0.14, width: 8, height: h * 0.72)
                    g.fill(Path(roundedRect: bridgeRect, cornerRadius: 3), with: .color(SayrVisualPalette.brass.opacity(0.45)))
                    let nutRect = CGRect(x: leftX - 2, y: h * 0.14, width: 4, height: h * 0.72)
                    g.fill(Path(roundedRect: nutRect, cornerRadius: 2), with: .color(SayrVisualPalette.ink.opacity(0.35)))

                    // Risha (plectrum) strike position indicator line
                    let rishaX = leftX + CGFloat(max(0.05, min(0.95, rishaPosition))) * (rightX - leftX)
                    var rishaLine = Path()
                    rishaLine.move(to: CGPoint(x: rishaX, y: h * 0.12))
                    rishaLine.addLine(to: CGPoint(x: rishaX, y: h * 0.88))
                    g.stroke(
                        rishaLine,
                        with: .color(SayrVisualPalette.cyan.opacity(0.28)),
                        style: StrokeStyle(lineWidth: 1, dash: [3, 3])
                    )

                    // 6 Physical Karplus-Strong Strings (mapped to active Maqam degrees)
                    let stringCount = 6
                    let usable = intervals24.isEmpty ? [0, 4, 7, 10, 14, 18] : intervals24
                    let topY = h * 0.20
                    let botY = h * 0.84
                    let spanY = botY - topY

                    for s in 0..<stringCount {
                        let uS = CGFloat(s) / CGFloat(stringCount - 1)
                        let baseY = topY + uS * spanY
                        let q = usable[s % usable.count]
                        let isQuarter = (q % 2 != 0)
                        let isAnchor = (q == 0 || q == 14 || q == 24)
                        let strColor: Color = isAnchor ? SayrVisualPalette.brass : (isQuarter ? SayrVisualPalette.micro : SayrVisualPalette.cyan)

                        let baseAmp = (droneOn && (s == 0 || s == 4)) ? max(0.38, energy) : max(0.12, energy)
                        let ampPx = CGFloat(baseAmp) * (3.2 + CGFloat(s) * 0.45)
                        let freq = 10.0 + Double(s) * 2.7
                        let phase = t * freq + Double(s) * 1.1

                        var strPath = Path()
                        var glowPath = Path()
                        let segs = 48
                        for i in 0...segs {
                            let u = Double(i) / Double(segs)
                            let x = leftX + CGFloat(u) * (rightX - leftX)
                            let env = sin(u * Double.pi)
                            let harmonic2 = 0.35 * sin(u * 2.0 * Double.pi) * cos(phase * 1.7)
                            let disp = (sin(phase) * env + harmonic2 * rishaPosition) * Double(ampPx)
                            let pt = CGPoint(x: x, y: baseY + CGFloat(disp))
                            if i == 0 {
                                strPath.move(to: pt)
                                glowPath.move(to: pt)
                            } else {
                                strPath.addLine(to: pt)
                                glowPath.addLine(to: pt)
                            }
                        }
                        g.stroke(glowPath, with: .color(strColor.opacity(0.24)), lineWidth: 4.0)
                        g.stroke(strPath, with: .color(strColor.opacity(0.86)), lineWidth: 1.1 + CGFloat(s) * 0.16)
                    }
                }
                .contentShape(Rectangle())
                .gesture(
                    DragGesture(minimumDistance: 0)
                        .onEnded { val in
                            guard let onPluck else { return }
                            let usable = intervals24.isEmpty ? [0, 4, 7, 10, 14, 18] : intervals24
                            let normY = max(0.0, min(0.999, Double(val.location.y / max(1, geo.size.height))))
                            let idx = Int(normY * 6.0)
                            onPluck(usable[idx % usable.count])
                        }
                )
            }
            .overlay(alignment: .topLeading) {
                HStack(spacing: 6) {
                    Text(timbreName.uppercased())
                        .font(.system(size: 8.5, weight: .bold, design: .monospaced))
                        .foregroundStyle(SayrVisualPalette.brass)
                    Text("·")
                        .foregroundStyle(SayrVisualPalette.muted)
                    Text("\(maqamName) (\(rootName))")
                        .font(.system(size: 8.5, weight: .semibold, design: .monospaced))
                        .foregroundStyle(SayrVisualPalette.ink.opacity(0.85))
                }
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .background(Color.black.opacity(0.45), in: Capsule())
                .padding(8)
            }
            .overlay(alignment: .bottomTrailing) {
                Text("CLIQUE NAS CORDAS PARA TOCAR O MAQAM")
                    .font(.system(size: 8, weight: .bold, design: .monospaced))
                    .foregroundStyle(SayrVisualPalette.muted.opacity(0.85))
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(Color.black.opacity(0.45), in: Capsule())
                    .padding(7)
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).stroke(SayrVisualPalette.brassLine, lineWidth: 1))
    }
}

// MARK: - Core AUv3 #2: 12-TET -> 24-TET/53-TET Microtonal Lattice Bridge (SayrRetunerAUv3)

struct SayrMicrotonalLatticeCanvas: View {
    let intervals24: [Int]
    let rootLabel: String
    let maqamLabel: String
    let temperamentLabel: String
    let mpeEnabled: Bool
    let bendRangeSemitones: Double
    let bypass: Bool

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 30.0)) { ctx in
            let t = ctx.date.timeIntervalSinceReferenceDate
            Canvas { g, size in
                let w = size.width
                let h = size.height
                g.fill(
                    Path(CGRect(origin: .zero, size: size)),
                    with: .linearGradient(
                        Gradient(colors: [Color(red: 0.05, green: 0.05, blue: 0.07), Color(red: 0.08, green: 0.06, blue: 0.05)]),
                        startPoint: .zero,
                        endPoint: CGPoint(x: w, y: h)
                    )
                )

                let padX: CGFloat = 26
                let railTopY = h * 0.24
                let railBotY = h * 0.78
                let usableW = max(20, w - padX * 2)

                var topRail = Path()
                topRail.move(to: CGPoint(x: padX, y: railTopY))
                topRail.addLine(to: CGPoint(x: w - padX, y: railTopY))
                g.stroke(topRail, with: .color(SayrVisualPalette.ink.opacity(0.18)), lineWidth: 1.2)

                var botRail = Path()
                botRail.move(to: CGPoint(x: padX, y: railBotY))
                botRail.addLine(to: CGPoint(x: w - padX, y: railBotY))
                g.stroke(botRail, with: .color(SayrVisualPalette.brass.opacity(0.32)), lineWidth: 1.5)

                for q in 0...24 {
                    let x = padX + (CGFloat(q) / 24.0) * usableW
                    let isSemi = (q % 2 == 0)
                    var tick = Path()
                    tick.move(to: CGPoint(x: x, y: railBotY - (isSemi ? 5 : 3)))
                    tick.addLine(to: CGPoint(x: x, y: railBotY + (isSemi ? 5 : 3)))
                    g.stroke(tick, with: .color(SayrVisualPalette.ink.opacity(isSemi ? 0.22 : 0.10)), lineWidth: 0.9)
                }

                let active = intervals24.isEmpty ? [0, 4, 7, 10, 14, 18, 21, 24] : intervals24
                for semi in 0...12 {
                    let inQ = semi * 2
                    let xIn = padX + (CGFloat(semi) / 12.0) * usableW
                    let pIn = CGPoint(x: xIn, y: railTopY)

                    var nearestQ = inQ
                    if !bypass {
                        var bestDist = 999
                        for q in active {
                            let d = abs(q - inQ)
                            if d < bestDist {
                                bestDist = d
                                nearestQ = q
                            }
                        }
                    }
                    let xOut = padX + (CGFloat(nearestQ) / 24.0) * usableW
                    let pOut = CGPoint(x: xOut, y: railBotY)
                    let deltaQ = nearestQ - inQ
                    let isQuarter = (nearestQ % 2 != 0)
                    let isAnchor = (nearestQ == 0 || nearestQ == 14 || nearestQ == 24)
                    let curveColor: Color = bypass
                        ? SayrVisualPalette.muted.opacity(0.30)
                        : (isQuarter ? SayrVisualPalette.micro : (isAnchor ? SayrVisualPalette.brass : SayrVisualPalette.cyan))

                    var bez = Path()
                    bez.move(to: pIn)
                    bez.addCurve(
                        to: pOut,
                        control1: CGPoint(x: xIn, y: railTopY + (railBotY - railTopY) * 0.48),
                        control2: CGPoint(x: xOut, y: railTopY + (railBotY - railTopY) * 0.52)
                    )
                    g.stroke(bez, with: .color(curveColor.opacity(deltaQ == 0 ? 0.34 : 0.78)), lineWidth: isQuarter ? 1.8 : 1.1)

                    if mpeEnabled && !bypass && (isQuarter || isAnchor) {
                        let u = (t * 0.55 + Double(semi) * 0.19).truncatingRemainder(dividingBy: 1.0)
                        let inv = 1.0 - u
                        let c1 = CGPoint(x: xIn, y: railTopY + (railBotY - railTopY) * 0.48)
                        let c2 = CGPoint(x: xOut, y: railTopY + (railBotY - railTopY) * 0.52)
                        let px = inv*inv*inv * Double(pIn.x) + 3*inv*inv*u * Double(c1.x) + 3*inv*u*u * Double(c2.x) + u*u*u * Double(pOut.x)
                        let py = inv*inv*inv * Double(pIn.y) + 3*inv*inv*u * Double(c1.y) + 3*inv*u*u * Double(c2.y) + u*u*u * Double(pOut.y)
                        g.fill(
                            Path(ellipseIn: CGRect(x: px - 3, y: py - 3, width: 6, height: 6)),
                            with: .color(curveColor.opacity(0.95))
                        )
                    }

                    g.fill(
                        Path(ellipseIn: CGRect(x: pIn.x - 3, y: pIn.y - 3, width: 6, height: 6)),
                        with: .color(SayrVisualPalette.ink.opacity(0.60))
                    )

                    let outR: CGFloat = isQuarter ? 4.6 : (isAnchor ? 4.4 : 3.2)
                    if isQuarter && !bypass {
                        g.fill(
                            Path(ellipseIn: CGRect(x: pOut.x - 8, y: pOut.y - 8, width: 16, height: 16)),
                            with: .color(SayrVisualPalette.micro.opacity(0.24))
                        )
                    }
                    g.fill(
                        Path(ellipseIn: CGRect(x: pOut.x - outR, y: pOut.y - outR, width: outR * 2, height: outR * 2)),
                        with: .color(curveColor)
                    )
                }
            }
            .overlay(alignment: .topLeading) {
                HStack(spacing: 6) {
                    Text("MIDI IN · 12-TET")
                        .font(.system(size: 8, weight: .bold, design: .monospaced))
                        .foregroundStyle(SayrVisualPalette.muted)
                    Text("→")
                        .foregroundStyle(SayrVisualPalette.brass)
                    Text("\(maqamLabel.uppercased()) · \(rootLabel) · \(temperamentLabel)")
                        .font(.system(size: 8.5, weight: .bold, design: .monospaced))
                        .foregroundStyle(SayrVisualPalette.brass)
                }
                .padding(.horizontal, 8)
                .padding(.vertical, 3)
                .background(Color.black.opacity(0.45), in: Capsule())
                .padding(7)
            }
            .overlay(alignment: .bottomLeading) {
                Text(bypass ? "BYPASS ATIVO (12-TET DIRETO)" : String(format: "MPE 14-BIT ±%.0f st · AMETISTA = 1/4 DE TOM (-50c / +50c)", bendRangeSemitones))
                    .font(.system(size: 8, weight: .semibold, design: .monospaced))
                    .foregroundStyle(bypass ? SayrVisualPalette.amber : SayrVisualPalette.micro)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(Color.black.opacity(0.45), in: Capsule())
                    .padding(7)
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).stroke(SayrVisualPalette.line, lineWidth: 1))
    }
}

// MARK: - Core AUv3 #3: Acoustic Chamber, 3D Rosette & Sympathetic Strings (SayrResonatorAUv3)

struct SayrAcousticChamberCanvas: View {
    let irPreset: Int
    let irMix: Double
    let sympathetic: Double
    let freezeEnabled: Bool
    let freezeMix: Double
    let roomAmbience: Double
    let dryWetMix: Double
    let energies: [Float]
    let presetLabel: String
    let maqamLabel: String

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 30.0)) { ctx in
            let t = ctx.date.timeIntervalSinceReferenceDate
            Canvas { g, size in
                let w = size.width
                let h = size.height
                let cx = w * 0.5
                let cy = h * 0.52
                let baseR = min(w * 0.24, h * 0.42)
                let chamberAccent = freezeEnabled ? SayrVisualPalette.cyan : SayrVisualPalette.brass

                g.fill(
                    Path(CGRect(origin: .zero, size: size)),
                    with: .radialGradient(
                        Gradient(colors: [
                            chamberAccent.opacity(0.14 + roomAmbience * 0.18),
                            Color(red: 0.05, green: 0.045, blue: 0.04)
                        ]),
                        center: CGPoint(x: cx, y: cy),
                        startRadius: 10,
                        endRadius: max(w, h) * 0.65
                    )
                )

                for k in 0..<4 {
                    let phase = (t * 0.32 + Double(k) * 0.25).truncatingRemainder(dividingBy: 1.0)
                    let r = baseR * (0.75 + CGFloat(phase) * (0.85 + CGFloat(roomAmbience) * 0.7))
                    let alpha = max(0.0, (1.0 - phase) * (0.15 + roomAmbience * 0.35) * max(0.25, dryWetMix))
                    g.stroke(
                        Path(ellipseIn: CGRect(x: cx - r, y: cy - r, width: r * 2, height: r * 2)),
                        with: .color(chamberAccent.opacity(alpha)),
                        lineWidth: 1.1
                    )
                }

                for side in [-1.0, 1.0] {
                    for idx in 0..<6 {
                        let frac = Double(idx) / 5.0
                        let x = cx + CGFloat(side) * (baseR * 1.15 + CGFloat(idx) * (w * 0.045))
                        let topY = h * (0.14 + CGFloat(frac) * 0.08)
                        let botY = h * (0.86 - CGFloat(frac) * 0.08)
                        let vib = CGFloat(sympathetic) * 3.8 * sin(t * (7.0 + Double(idx) * 1.3) + side)
                        var sp = Path()
                        sp.move(to: CGPoint(x: x, y: topY))
                        sp.addQuadCurve(
                            to: CGPoint(x: x, y: botY),
                            control: CGPoint(x: x + vib, y: (topY + botY) * 0.5)
                        )
                        let sColor = (idx % 2 == 1) ? SayrVisualPalette.micro : chamberAccent
                        g.stroke(sp, with: .color(sColor.opacity(0.18 + sympathetic * 0.68)), lineWidth: 1.0 + CGFloat(sympathetic) * 0.8)
                    }
                }

                let spokes = 6 + (irPreset % 5) * 2
                let avgEnergy = energies.isEmpty ? 0.35 : Double(energies.reduce(0, +)) / Double(energies.count)
                let pulseR = baseR * CGFloat(0.92 + avgEnergy * 0.18 * (0.4 + irMix * 0.6))

                g.fill(
                    Path(ellipseIn: CGRect(x: cx - pulseR, y: cy - pulseR, width: pulseR * 2, height: pulseR * 2)),
                    with: .color(Color.black.opacity(0.58))
                )
                g.stroke(
                    Path(ellipseIn: CGRect(x: cx - pulseR, y: cy - pulseR, width: pulseR * 2, height: pulseR * 2)),
                    with: .color(chamberAccent.opacity(0.45 + irMix * 0.45)),
                    lineWidth: 1.8
                )

                let rot = t * (freezeEnabled ? 0.04 : 0.22)
                for k in 0..<spokes {
                    let a = rot + Double(k) * (2.0 * Double.pi / Double(spokes))
                    let eVal = k < energies.count ? Double(energies[k]) : avgEnergy
                    let rInner = pulseR * 0.24
                    let rOuter = pulseR * CGFloat(0.55 + eVal * 0.42)
                    var ray = Path()
                    ray.move(to: CGPoint(x: cx + cos(a) * rInner, y: cy + sin(a) * rInner))
                    ray.addLine(to: CGPoint(x: cx + cos(a) * rOuter, y: cy + sin(a) * rOuter))
                    g.stroke(ray, with: .color(chamberAccent.opacity(0.32 + eVal * 0.58)), lineWidth: 1.2)
                }

                if freezeEnabled {
                    for p in 0..<18 {
                        let a = Double(p) * (2.0 * Double.pi / 18.0) + t * 0.35
                        let dist = pulseR * CGFloat(0.65 + 0.55 * sin(Double(p) * 1.7 + t * 0.8))
                        let pt = CGPoint(x: cx + cos(a) * dist, y: cy + sin(a) * dist)
                        let pr: CGFloat = 2.0 + CGFloat(freezeMix) * 2.2
                        g.fill(
                            Path(ellipseIn: CGRect(x: pt.x - pr, y: pt.y - pr, width: pr * 2, height: pr * 2)),
                            with: .color(SayrVisualPalette.cyan.opacity(0.55 + freezeMix * 0.40))
                        )
                    }
                }
            }
            .overlay(alignment: .topLeading) {
                HStack(spacing: 6) {
                    Text("CÂMARA IR · \(presetLabel.uppercased())")
                        .font(.system(size: 8.5, weight: .bold, design: .monospaced))
                        .foregroundStyle(freezeEnabled ? SayrVisualPalette.cyan : SayrVisualPalette.brass)
                    Text("· \(maqamLabel)")
                        .font(.system(size: 8.5, weight: .semibold, design: .monospaced))
                        .foregroundStyle(SayrVisualPalette.muted)
                }
                .padding(.horizontal, 8)
                .padding(.vertical, 3)
                .background(Color.black.opacity(0.48), in: Capsule())
                .padding(7)
            }
            .overlay(alignment: .bottomTrailing) {
                Text(String(format: "SIMPÁTICAS %.0f%% · SALA %.0f%% · WET %.0f%%", sympathetic * 100, roomAmbience * 100, dryWetMix * 100))
                    .font(.system(size: 8, weight: .bold, design: .monospaced))
                    .foregroundStyle(SayrVisualPalette.ink.opacity(0.75))
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(Color.black.opacity(0.48), in: Capsule())
                    .padding(7)
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .stroke(freezeEnabled ? SayrVisualPalette.cyan.opacity(0.55) : SayrVisualPalette.brassLine, lineWidth: 1)
        )
    }
}

// MARK: - Core AUv3 #4: Double-Course Oud Signal & De-Piezo Telemetry Stage (SayrOudRigAUv3)

struct SayrOudRigSignalCanvas: View {
    let detectedHz: Double
    let inputPeak: Double
    let outputPeak: Double
    let dePiezoAmount: Double
    let dePiezoReductionDb: Double
    let beatingSuppressed: Bool
    let jawariAmount: Double
    let harmMix: Double
    let mpeEnabled: Bool
    let activeMpeNote: Int

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 30.0)) { ctx in
            let t = ctx.date.timeIntervalSinceReferenceDate
            Canvas { g, size in
                let w = size.width
                let h = size.height
                let midY = h * 0.54

                g.fill(
                    Path(CGRect(origin: .zero, size: size)),
                    with: .linearGradient(
                        Gradient(colors: [Color(red: 0.055, green: 0.048, blue: 0.045), Color(red: 0.04, green: 0.05, blue: 0.065)]),
                        startPoint: .zero,
                        endPoint: CGPoint(x: w, y: h)
                    )
                )

                var grid = Path()
                for col in 1..<8 {
                    let x = w * CGFloat(col) / 8.0
                    grid.move(to: CGPoint(x: x, y: 0))
                    grid.addLine(to: CGPoint(x: x, y: h))
                }
                g.stroke(grid, with: .color(SayrVisualPalette.ink.opacity(0.05)), lineWidth: 0.75)

                var eqPath = Path()
                let notchDepth = CGFloat(max(0.06, min(1.0, dePiezoAmount * 0.65 + dePiezoReductionDb / 18.0))) * (h * 0.34)
                for i in 0...60 {
                    let u = Double(i) / 60.0
                    let x = CGFloat(u) * w
                    let bell = exp(-pow((u - 0.62) / 0.11, 2.0))
                    let y = h * 0.28 + CGFloat(bell) * notchDepth
                    if i == 0 { eqPath.move(to: CGPoint(x: x, y: y)) } else { eqPath.addLine(to: CGPoint(x: x, y: y)) }
                }
                g.stroke(eqPath, with: .color(SayrVisualPalette.amber.opacity(0.65)), lineWidth: 1.5)

                let activeSignal = max(0.14, min(1.0, max(inputPeak, outputPeak))) * (detectedHz > 45 ? 1.0 : 0.45)
                let beatDrift = beatingSuppressed ? 0.0 : sin(t * 5.2) * 0.35
                let courseColorA = beatingSuppressed ? SayrVisualPalette.cyan : SayrVisualPalette.brass
                let courseColorB = beatingSuppressed ? SayrVisualPalette.emerald : SayrVisualPalette.micro

                for (idx, offset) in [-8.0, 8.0].enumerated() {
                    var wave = Path()
                    var glow = Path()
                    let pts = 72
                    let amp = CGFloat(activeSignal) * (h * 0.22)
                    let freqMul = (idx == 0) ? 1.0 : (1.0 + beatDrift * 0.08)
                    for i in 0..<pts {
                        let u = Double(i) / Double(pts - 1)
                        let x = CGFloat(u) * w
                        let env = sin(u * Double.pi)
                        let jawari = jawariAmount * 0.32 * sin(u * 38.0 + t * 11.0)
                        let val = (sin(u * 14.0 * freqMul + t * 5.8 + Double(idx) * 0.6) + jawari) * env
                        let y = midY + CGFloat(offset) - CGFloat(val) * amp
                        let pt = CGPoint(x: x, y: max(8, min(h - 8, y)))
                        if i == 0 { wave.move(to: pt); glow.move(to: pt) } else { wave.addLine(to: pt); glow.addLine(to: pt) }
                    }
                    let c = (idx == 0) ? courseColorA : courseColorB
                    g.stroke(glow, with: .color(c.opacity(0.24)), lineWidth: 4.5)
                    g.stroke(wave, with: .color(c.opacity(0.90)), lineWidth: 1.6)
                }

                if harmMix > 0.02 {
                    var hWave = Path()
                    for i in 0..<64 {
                        let u = Double(i) / 63.0
                        let x = CGFloat(u) * w
                        let env = sin(u * Double.pi)
                        let y = midY - CGFloat(sin(u * 21.0 - t * 4.2) * env * harmMix) * (h * 0.26)
                        if i == 0 { hWave.move(to: CGPoint(x: x, y: y)) } else { hWave.addLine(to: CGPoint(x: x, y: y)) }
                    }
                    g.stroke(hWave, with: .color(SayrVisualPalette.micro.opacity(0.55 * harmMix)), lineWidth: 1.4)
                }

                if mpeEnabled {
                    let pulse = 0.55 + 0.45 * sin(t * 6.0)
                    let px = w - 22
                    let py = h * 0.24
                    let r: CGFloat = activeMpeNote >= 0 ? 5.5 : 3.5
                    g.fill(
                        Path(ellipseIn: CGRect(x: px - r * 2, y: py - r * 2, width: r * 4, height: r * 4)),
                        with: .color(SayrVisualPalette.emerald.opacity(0.28 * pulse))
                    )
                    g.fill(
                        Path(ellipseIn: CGRect(x: px - r, y: py - r, width: r * 2, height: r * 2)),
                        with: .color(activeMpeNote >= 0 ? SayrVisualPalette.emerald : SayrVisualPalette.cyan.opacity(0.65))
                    )
                }
            }
            .overlay(alignment: .topLeading) {
                HStack(spacing: 6) {
                    Text(beatingSuppressed ? "CORDAS DUPLAS · ANTI-BATIMENTO LOCK" : "CORDAS DUPLAS · TRACKER AO VIVO")
                        .font(.system(size: 8.5, weight: .bold, design: .monospaced))
                        .foregroundStyle(beatingSuppressed ? SayrVisualPalette.cyan : SayrVisualPalette.brass)
                    Text(String(format: "· DE-PIEZO -%.1f dB", dePiezoReductionDb))
                        .font(.system(size: 8.5, weight: .semibold, design: .monospaced))
                        .foregroundStyle(SayrVisualPalette.amber)
                }
                .padding(.horizontal, 8)
                .padding(.vertical, 3)
                .background(Color.black.opacity(0.48), in: Capsule())
                .padding(7)
            }
            .overlay(alignment: .bottomLeading) {
                Text(mpeEnabled ? (activeMpeNote >= 0 ? "MPE OUT · NOTA #\(activeMpeNote) ATIVA" : "MPE OUT · EM ESPERA") : "MPE OUT DESATIVADO")
                    .font(.system(size: 8, weight: .bold, design: .monospaced))
                    .foregroundStyle(mpeEnabled ? SayrVisualPalette.emerald : SayrVisualPalette.muted)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(Color.black.opacity(0.48), in: Capsule())
                    .padding(7)
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .stroke(beatingSuppressed ? SayrVisualPalette.cyan.opacity(0.55) : SayrVisualPalette.brassLine, lineWidth: 1)
        )
    }
}
