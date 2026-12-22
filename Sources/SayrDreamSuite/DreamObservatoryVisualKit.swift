import SwiftUI

// MARK: - Sayr Dream Suite · Observatório Óptico-Cinético Visual Kit
// Fiel aos tokens e gráficos da versão Web (app-sayr-dream-suite v4.1.0)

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

                // Subtle observatory reticle rings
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

// MARK: - 1. Sayr Tape: Órbitas Magnéticas Polimétricas (Iqa' Sync)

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
    let theme: DreamObservatoryTheme

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 30.0)) { ctx in
            let t = ctx.date.timeIntervalSinceReferenceDate
            let speedMul = pow(2.0, Double(varispeed24) / 24.0) * (bpm / 100.0)
            let accent = freeze ? theme.cyan : DreamObservatoryTheme.instTape

            Canvas { g, size in
                let w = size.width
                let h = size.height
                let count = 4
                let colW = w / CGFloat(count)
                let cy = h * 0.48
                let maxR = min(colW * 0.39, h * 0.35)

                // Magnetic tape ribbon passing through all 4 loops
                var ribbon = Path()
                for i in 0..<count {
                    let cx = colW * (CGFloat(i) + 0.5)
                    let sag = CGFloat(sin(t * 2.2 + Double(i)) * (2.0 + oxidation * 4.0))
                    let pt = CGPoint(x: cx, y: cy + maxR * 0.92 + sag)
                    if i == 0 { ribbon.move(to: pt) } else { ribbon.addLine(to: pt) }
                }
                g.stroke(ribbon, with: .color(accent.opacity(0.45)), lineWidth: 1.6)

                for i in 0..<count {
                    let cx = colW * (CGFloat(i) + 0.5)
                    let ratio = i < ratios.count ? ratios[i] : 1.0
                    let r = maxR * CGFloat(0.76 + 0.06 * Double(i))
                    let phase = freeze ? Double(i) * 0.8 : t * (clockRunning ? 1.35 : 0.38) * speedMul / max(0.25, ratio)

                    // Outer orbital track
                    let rect = CGRect(x: cx - r, y: cy - r, width: r * 2, height: r * 2)
                    g.fill(Path(ellipseIn: rect), with: .color(accent.opacity(0.06 + oxidation * 0.05)))
                    g.stroke(Path(ellipseIn: rect), with: .color(accent.opacity(0.42)), lineWidth: 1.3)

                    // Polyrhythmic arc sweep
                    var arc = Path()
                    let startA = Angle(radians: phase)
                    let endA = Angle(radians: phase + Double.pi * (0.45 + macroY * 0.9))
                    arc.addArc(center: CGPoint(x: cx, y: cy), radius: r, startAngle: startA, endAngle: endA, clockwise: false)
                    g.stroke(arc, with: .color(accent), lineWidth: 2.6)

                    // Three inner kinetic spokes
                    for k in 0..<3 {
                        let a = phase + Double(k) * (2.0 * Double.pi / 3.0)
                        var sp = Path()
                        sp.move(to: CGPoint(x: cx + cos(a) * r * 0.26, y: cy + sin(a) * r * 0.26))
                        sp.addLine(to: CGPoint(x: cx + cos(a) * r * 0.84, y: cy + sin(a) * r * 0.84))
                        g.stroke(sp, with: .color(accent.opacity(0.65)), lineWidth: 1.3)
                    }

                    // Playhead jewel
                    let headPt = CGPoint(x: cx + cos(phase) * r, y: cy + sin(phase) * r)
                    g.fill(Path(ellipseIn: CGRect(x: headPt.x - 4, y: headPt.y - 4, width: 8, height: 8)), with: .color(DreamObservatoryTheme.sayrGold))

                    // Center hub
                    let hubR = r * 0.22
                    g.fill(Path(ellipseIn: CGRect(x: cx - hubR, y: cy - hubR, width: hubR * 2, height: hubR * 2)), with: .color(theme.bg))
                    g.stroke(Path(ellipseIn: CGRect(x: cx - hubR, y: cy - hubR, width: hubR * 2, height: hubR * 2)), with: .color(theme.text.opacity(0.35)), lineWidth: 1)
                }

                // Bottom micro-waveform preview (crosstalk + oxidation)
                var wave = Path()
                let baseY = h * 0.86
                for px in stride(from: 8.0, to: Double(w - 8), by: 4.0) {
                    let u = px / Double(max(1, w))
                    let y = baseY + CGFloat(sin(u * 26.0 + t * 4.5) * cos(u * 9.0 - t * 2.1) * (5.0 + macroX * 9.0))
                    if px == 8.0 { wave.move(to: CGPoint(x: px, y: Double(y))) }
                    else { wave.addLine(to: CGPoint(x: px, y: Double(y))) }
                }
                g.stroke(wave, with: .color(accent.opacity(0.55)), lineWidth: 1.2)
            }
            .background(theme.surface2.opacity(0.86))
            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).stroke(accent.opacity(0.32), lineWidth: 1))
            .overlay(alignment: .topLeading) {
                Text("IQA' \(iqaName.uppercased()) · VARISPEED \(varispeed24 >= 0 ? "+\(varispeed24)" : "\(varispeed24)") qT")
                    .font(.system(size: 8.5, weight: .bold, design: .monospaced))
                    .foregroundStyle(accent)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
            }
        }
    }
}

// MARK: - 2. Sayr Kinetix: Planetário 24-TET (Física Multi-Partícula)

struct DreamKinetixPlanetariumCanvas: View {
    let modeName: String
    let audioDriven: Bool
    let macroX: Double
    let macroY: Double
    let bpm: Double
    let clockRunning: Bool
    let theme: DreamObservatoryTheme

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 30.0)) { ctx in
            let t = ctx.date.timeIntervalSinceReferenceDate
            let accent = DreamObservatoryTheme.instKinetix
            let speed = (clockRunning ? 1.0 : 0.42) * (bpm / 100.0) * (0.55 + macroY * 1.1)

            Canvas { g, size in
                let w = size.width
                let h = size.height
                let cx = w * 0.5
                let cy = h * 0.5
                let maxR = min(w, h) * 0.42

                // 24-TET celestial rings & radial ticks
                for factor in [0.35, 0.65, 0.95] {
                    let r = maxR * factor
                    g.stroke(
                        Path(ellipseIn: CGRect(x: cx - r, y: cy - r, width: r * 2, height: r * 2)),
                        with: .color(accent.opacity(0.14)),
                        lineWidth: 0.9
                    )
                }
                for q in 0..<24 {
                    let a = Double(q) / 24.0 * 2.0 * Double.pi
                    let r1 = maxR * (q % 2 == 0 ? 0.90 : 0.93)
                    let r2 = maxR * 0.99
                    var tick = Path()
                    tick.move(to: CGPoint(x: cx + cos(a) * r1, y: cy + sin(a) * r1))
                    tick.addLine(to: CGPoint(x: cx + cos(a) * r2, y: cy + sin(a) * r2))
                    g.stroke(tick, with: .color(DreamObservatoryTheme.sayrGold.opacity(q % 2 == 0 ? 0.42 : 0.18)), lineWidth: 1)
                }

                // 5 kinetic particles with luminous trails & harmonic chords
                var pts: [CGPoint] = []
                for p in 0..<5 {
                    let orbitR = maxR * CGFloat(0.28 + Double(p) * 0.145)
                    let freq = (0.45 + Double(p) * 0.27) * speed
                    let ecc = 0.65 + 0.35 * macroX
                    let a = t * freq + Double(p) * 1.35

                    // Trail
                    var trail = Path()
                    for s in 0..<18 {
                        let ts = a - Double(s) * 0.08
                        let tx = cx + cos(ts) * orbitR
                        let ty = cy + sin(ts) * orbitR * CGFloat(ecc)
                        if s == 0 { trail.move(to: CGPoint(x: tx, y: ty)) }
                        else { trail.addLine(to: CGPoint(x: tx, y: ty)) }
                    }
                    let pColor: Color = (p % 2 == 0) ? accent : (p == 1 ? theme.violet : DreamObservatoryTheme.sayrGold)
                    g.stroke(trail, with: .color(pColor.opacity(0.35)), lineWidth: 1.6)

                    let pt = CGPoint(x: cx + cos(a) * orbitR, y: cy + sin(a) * orbitR * CGFloat(ecc))
                    pts.append(pt)
                    g.fill(Path(ellipseIn: CGRect(x: pt.x - 8, y: pt.y - 8, width: 16, height: 16)), with: .color(pColor.opacity(0.22)))
                    g.fill(Path(ellipseIn: CGRect(x: pt.x - 3.8, y: pt.y - 3.8, width: 7.6, height: 7.6)), with: .color(pColor))
                }

                // Inter-particle gravity strings
                if pts.count >= 2 {
                    var web = Path()
                    for i in 0..<pts.count {
                        let next = pts[(i + 1) % pts.count]
                        web.move(to: pts[i])
                        web.addLine(to: next)
                    }
                    g.stroke(web, with: .color(accent.opacity(0.20)), lineWidth: 0.9)
                }

                // Central attractor
                let pulse = 5.0 + 2.5 * sin(t * 3.8)
                g.fill(Path(ellipseIn: CGRect(x: cx - pulse, y: cy - pulse, width: pulse * 2, height: pulse * 2)), with: .color(DreamObservatoryTheme.sayrGold))
            }
            .background(theme.surface2.opacity(0.86))
            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).stroke(accent.opacity(0.32), lineWidth: 1))
            .overlay(alignment: .topLeading) {
                Text("FÍSICA \(modeName.uppercased()) · \(audioDriven ? "AUDIO-DRIVEN ON" : "AUTÔNOMA") · MPE/CC74")
                    .font(.system(size: 8.5, weight: .bold, design: .monospaced))
                    .foregroundStyle(accent)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
            }
        }
    }
}

// MARK: - 3. Sayr Body: Relicário Modal 3D (16 Modos + FDN Householder)

struct DreamBodyReliquaryCanvas: View {
    let materialName: String
    let pitchLock: Bool
    let decaySec: Double
    let macroX: Double
    let macroY: Double
    let theme: DreamObservatoryTheme

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 30.0)) { ctx in
            let t = ctx.date.timeIntervalSinceReferenceDate
            let accent = DreamObservatoryTheme.instBody

            Canvas { g, size in
                let w = size.width
                let h = size.height
                let cx = w * 0.28
                let cy = h * 0.52
                let r = min(w * 0.22, h * 0.38)

                // Sculptural rotating 3D hexagonal modal chamber
                let rot = t * (0.35 + macroY * 0.5)
                var outerHex = Path()
                var innerHex = Path()
                var outerPts: [CGPoint] = []
                var innerPts: [CGPoint] = []
                for k in 0..<6 {
                    let a = rot + Double(k) * (Double.pi / 3.0)
                    let breathe = 1.0 + 0.05 * sin(t * 2.5 + Double(k))
                    let pOut = CGPoint(x: cx + cos(a) * r * breathe, y: cy + sin(a) * r * 0.86 * breathe)
                    let pIn = CGPoint(x: cx + cos(a + 0.35) * r * 0.52, y: cy + sin(a + 0.35) * r * 0.45)
                    outerPts.append(pOut)
                    innerPts.append(pIn)
                    if k == 0 { outerHex.move(to: pOut); innerHex.move(to: pIn) }
                    else { outerHex.addLine(to: pOut); innerHex.addLine(to: pIn) }
                }
                outerHex.closeSubpath()
                innerHex.closeSubpath()

                g.fill(outerHex, with: .color(accent.opacity(0.11)))
                g.stroke(outerHex, with: .color(accent.opacity(0.82)), lineWidth: 1.6)
                g.stroke(innerHex, with: .color(DreamObservatoryTheme.sayrGold.opacity(0.65)), lineWidth: 1.1)

                var struts = Path()
                for k in 0..<6 {
                    struts.move(to: outerPts[k])
                    struts.addLine(to: innerPts[k])
                }
                g.stroke(struts, with: .color(accent.opacity(0.32)), lineWidth: 0.9)

                // Right side: 16 resonant modal bars (FDN Householder 8ch)
                let startX = w * 0.52
                let barAreaW = w * 0.44
                let gap: CGFloat = 3.0
                let barW = max(3.0, (barAreaW - gap * 17.0) / 16.0)
                let bottomY = h * 0.84
                let maxBarH = h * 0.62

                for m in 0..<16 {
                    let env = 0.25 + 0.65 * abs(sin(t * (1.2 + Double(m) * 0.19) + macroX * 3.0))
                    let taper = 1.0 - Double(m) * 0.032
                    let bh = CGFloat(max(0.08, env * taper * min(1.0, decaySec / 4.0 + 0.35))) * maxBarH
                    let x = startX + CGFloat(m) * (barW + gap)
                    let rect = CGRect(x: x, y: bottomY - bh, width: barW, height: bh)
                    let col = (pitchLock && m % 3 == 0) ? DreamObservatoryTheme.sayrGold : accent
                    g.fill(
                        Path(roundedRect: rect, cornerRadius: 2),
                        with: .linearGradient(
                            Gradient(colors: [col, col.opacity(0.22)]),
                            startPoint: CGPoint(x: x, y: bottomY - bh),
                            endPoint: CGPoint(x: x, y: bottomY)
                        )
                    )
                }
            }
            .background(theme.surface2.opacity(0.86))
            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).stroke(accent.opacity(0.32), lineWidth: 1))
            .overlay(alignment: .topLeading) {
                Text("CORPO \(materialName.uppercased()) · \(pitchLock ? "PITCH LOCK ON" : "FREE MODES") · FDN 8CH")
                    .font(.system(size: 8.5, weight: .bold, design: .monospaced))
                    .foregroundStyle(accent)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
            }
        }
    }
}

// MARK: - 4. Sayr Optic: Prancheta Prismática (32 Parciais + Sidechain Spectral Filter)

struct DreamOpticPrismCanvas: View {
    let paletteName: String
    let sidechainFilterOn: Bool
    let macroX: Double
    let macroY: Double
    let theme: DreamObservatoryTheme

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 30.0)) { ctx in
            let t = ctx.date.timeIntervalSinceReferenceDate
            let accent = DreamObservatoryTheme.instOptic

            Canvas { g, size in
                let w = size.width
                let h = size.height

                // Incoming white/gold beam -> central prism -> refracted spectral ribbons
                let pTop = CGPoint(x: w * 0.22, y: h * 0.24)
                let pLeft = CGPoint(x: w * 0.11, y: h * 0.78)
                let pRight = CGPoint(x: w * 0.33, y: h * 0.78)

                var beamIn = Path()
                beamIn.move(to: CGPoint(x: 0, y: h * 0.58))
                beamIn.addLine(to: CGPoint(x: w * 0.17, y: h * 0.50))
                g.stroke(beamIn, with: .color(DreamObservatoryTheme.sayrGold.opacity(0.75)), lineWidth: 2.2)

                var prism = Path()
                prism.move(to: pTop); prism.addLine(to: pRight); prism.addLine(to: pLeft); prism.closeSubpath()
                g.fill(prism, with: .color(accent.opacity(0.14)))
                g.stroke(prism, with: .color(accent.opacity(0.85)), lineWidth: 1.6)

                // 32 Additive partials + 16-band sidechain spectral curtain
                let startX = w * 0.38
                let areaW = w * 0.58
                let count = 24
                let gap: CGFloat = 2.5
                let barW = max(2.5, (areaW - gap * CGFloat(count)) / CGFloat(count))
                let bottomY = h * 0.86
                let maxH = h * 0.64

                for i in 0..<count {
                    let u = Double(i) / Double(count - 1)
                    let shimmer = 0.28 + 0.68 * abs(sin(t * (1.8 + u * 2.8) + u * 5.0 + macroX * 4.0))
                    let envelope = exp(-u * (1.1 - macroY * 0.55))
                    let bh = CGFloat(max(0.08, shimmer * envelope)) * maxH
                    let x = startX + CGFloat(i) * (barW + gap)

                    let col: Color = {
                        if u < 0.33 { return accent }
                        if u < 0.66 { return theme.violet }
                        return theme.cyan
                    }()

                    g.fill(
                        Path(roundedRect: CGRect(x: x, y: bottomY - bh, width: barW, height: bh), cornerRadius: 2),
                        with: .linearGradient(
                            Gradient(colors: [col, col.opacity(0.18)]),
                            startPoint: CGPoint(x: x, y: bottomY - bh),
                            endPoint: CGPoint(x: x, y: bottomY)
                        )
                    )
                }

                // Sidechain filter curve overlay
                if sidechainFilterOn {
                    var curve = Path()
                    for i in 0..<count {
                        let u = Double(i) / Double(count - 1)
                        let x = startX + CGFloat(u) * areaW
                        let y = h * 0.50 + CGFloat(sin(u * 11.0 + t * 2.0) * (h * 0.16))
                        if i == 0 { curve.move(to: CGPoint(x: x, y: y)) }
                        else { curve.addLine(to: CGPoint(x: x, y: y)) }
                    }
                    g.stroke(curve, with: .color(theme.cyan.opacity(0.85)), lineWidth: 1.5)
                }
            }
            .background(theme.surface2.opacity(0.86))
            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).stroke(accent.opacity(0.32), lineWidth: 1))
            .overlay(alignment: .topLeading) {
                Text("PRISMA \(paletteName.uppercased()) · 32 PARCIAIS · \(sidechainFilterOn ? "SIDECHAIN 16B ON" : "ADITIVO PURO")")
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
