import SwiftUI

struct IqaPortalView: View {
    @ObservedObject var state: StudioState

    var body: some View {
        let p = state.palette
        let iqa = state.currentIqa
        let beats = state.activeIqaBeats

        VStack(alignment: .leading, spacing: 12) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("PORTAL V · RODA RÍTMICA ESCULTURAL 360° (DARBUKA / RIQ)")
                        .font(.system(size: 10, weight: .bold))
                        .tracking(1.5)
                        .foregroundStyle(p.brass)
                    Text("Sayr Iqa' Studio · \(iqa.name) (\(iqa.meterLabel))")
                        .font(.system(size: 18, weight: .bold, design: .serif))
                        .foregroundStyle(p.ink)
                }
                Spacer()
                Picker("Iqa'", selection: Binding(
                    get: { state.iqaId },
                    set: { state.selectIqa($0) }
                )) {
                    ForEach(MicrotonalTheory.iqaPatterns) { pat in
                        Text("\(pat.name) (\(pat.meterLabel))").tag(pat.id)
                    }
                }
                .labelsHidden()
                .frame(width: 190)

                Button("Restaurar") {
                    state.resetIqaPattern()
                }
                .buttonStyle(.bordered)
                .controlSize(.small)
            }

            GeometryReader { geo in
                let size = max(220, min(geo.size.width, geo.size.height) * 0.94)
                HStack {
                    Spacer()
                    Canvas { ctx, sz in
                        let center = CGPoint(x: sz.width / 2, y: sz.height / 2)
                        let outerR = min(sz.width, sz.height) * 0.44
                        let beadR = outerR * 0.84
                        let skinR = outerR * 0.66
                        let count = max(1, beats.count)
                        let activeIdx = state.transportRunning ? (state.currentIqaStep % count) : -1
                        let activeKind = activeIdx >= 0 ? beats[activeIdx] : .rest

                        // 1. Hammered Brass / Mother-of-Pearl Outer Bezel (Riq / Darbuka Rim)
                        let bezel = Path(ellipseIn: CGRect(x: center.x - outerR, y: center.y - outerR, width: outerR * 2, height: outerR * 2))
                        ctx.fill(bezel, with: .radialGradient(
                            Gradient(colors: [p.elevated, Color(red: 0.10, green: 0.08, blue: 0.06)]),
                            center: center,
                            startRadius: skinR,
                            endRadius: outerR
                        ))
                        ctx.stroke(bezel, with: .color(p.brass.opacity(0.72)), lineWidth: 2.2)

                        // Radial sector spokes
                        for idx in 0..<count {
                            let angle = -Double.pi / 2.0 + (Double(idx) / Double(count)) * 2.0 * Double.pi
                            var spoke = Path()
                            spoke.move(to: CGPoint(x: center.x + cos(angle) * skinR, y: center.y + sin(angle) * skinR))
                            spoke.addLine(to: CGPoint(x: center.x + cos(angle) * outerR, y: center.y + sin(angle) * outerR))
                            ctx.stroke(spoke, with: .color(p.brass.opacity(0.16)), lineWidth: 1)
                        }

                        // 2. Illuminated Drumhead Skin (Pulses on Dum / Tak)
                        let skin = Path(ellipseIn: CGRect(x: center.x - skinR, y: center.y - skinR, width: skinR * 2, height: skinR * 2))
                        let skinPulseColor: Color = activeKind == .dum
                            ? p.brass.opacity(0.32)
                            : (activeKind == .tak ? p.micro.opacity(0.28) : Color(red: 0.24, green: 0.19, blue: 0.14).opacity(0.45))
                        ctx.fill(skin, with: .radialGradient(
                            Gradient(colors: [skinPulseColor, p.ground.opacity(0.95)]),
                            center: center,
                            startRadius: 4,
                            endRadius: skinR
                        ))
                        ctx.stroke(skin, with: .color(p.brass.opacity(0.55)), lineWidth: 1.5)

                        // Concentric acoustic membrane ripples
                        for frac in [0.42, 0.72] {
                            let rr = skinR * frac
                            ctx.stroke(
                                Path(ellipseIn: CGRect(x: center.x - rr, y: center.y - rr, width: rr * 2, height: rr * 2)),
                                with: .color(p.brass.opacity(activeKind == .dum ? 0.35 : 0.14)),
                                style: StrokeStyle(lineWidth: 1, dash: [4, 4])
                            )
                        }

                        // 3. Sweeping Brass Playhead Needle
                        if activeIdx >= 0 {
                            let angle = -Double.pi / 2.0 + (Double(activeIdx) / Double(count)) * 2.0 * Double.pi
                            var ray = Path()
                            ray.move(to: center)
                            ray.addLine(to: CGPoint(x: center.x + cos(angle) * beadR, y: center.y + sin(angle) * beadR))
                            ctx.stroke(ray, with: .color(p.brass), lineWidth: 2.6)
                        }

                        // 4. Sculpted Interactive Dum/Tak/Ka Beads around 360°
                        for (idx, kind) in beats.enumerated() {
                            let angle = -Double.pi / 2.0 + (Double(idx) / Double(count)) * 2.0 * Double.pi
                            let pt = CGPoint(x: center.x + cos(angle) * beadR, y: center.y + sin(angle) * beadR)
                            let isActive = activeIdx == idx
                            let r: CGFloat = isActive ? 20 : (kind == .dum ? 16 : (kind == .tak ? 13.5 : (kind == .ka ? 11.5 : 7.5)))
                            let fill = beatColor(kind, palette: p)

                            if isActive {
                                let glow = Path(ellipseIn: CGRect(x: pt.x - r - 5, y: pt.y - r - 5, width: (r + 5) * 2, height: (r + 5) * 2))
                                ctx.fill(glow, with: .color(fill.opacity(0.32)))
                            }

                            let bead = Path(ellipseIn: CGRect(x: pt.x - r, y: pt.y - r, width: r * 2, height: r * 2))
                            ctx.fill(bead, with: .color(fill.opacity(kind == .rest ? 0.65 : 1.0)))
                            ctx.stroke(bead, with: .color(isActive ? Color.white : p.ink.opacity(0.55)), lineWidth: isActive ? 2.5 : 1.2)

                            if kind != .rest {
                                ctx.draw(
                                    Text(kind.rawValue)
                                        .font(.system(size: isActive ? 13 : 11, weight: .bold))
                                        .foregroundStyle(p.ground),
                                    at: pt
                                )
                            }
                        }

                        // Center Tempo Medallion
                        ctx.draw(
                            Text("\(state.bpm)")
                                .font(.system(size: 30, weight: .bold, design: .serif))
                                .foregroundStyle(p.brass),
                            at: CGPoint(x: center.x, y: center.y - 8)
                        )
                        ctx.draw(
                            Text("BPM · \(iqa.meterLabel)")
                                .font(.system(size: 10, weight: .bold, design: .monospaced))
                                .foregroundStyle(p.muted),
                            at: CGPoint(x: center.x, y: center.y + 16)
                        )
                    }
                    .frame(width: size, height: size)
                    .contentShape(Circle())
                    .gesture(
                        DragGesture(minimumDistance: 0)
                            .onEnded { val in
                                let center = CGPoint(x: size / 2, y: size / 2)
                                let dx = val.location.x - center.x
                                let dy = val.location.y - center.y
                                let dist = hypot(dx, dy)
                                guard dist > size * 0.22 else { return }
                                var angle = atan2(dy, dx) + Double.pi / 2.0
                                if angle < 0 { angle += 2.0 * Double.pi }
                                let idx = Int(round((angle / (2.0 * Double.pi)) * Double(beats.count))) % max(1, beats.count)
                                state.cycleIqaBeat(at: idx)
                            }
                    )
                    Spacer()
                }
            }

            // Interactive Step Strip
            HStack(spacing: 5) {
                ForEach(Array(beats.enumerated()), id: \.offset) { idx, kind in
                    let isNow = state.transportRunning && (state.currentIqaStep % max(1, beats.count) == idx)
                    Button {
                        state.cycleIqaBeat(at: idx)
                    } label: {
                        VStack(spacing: 2) {
                            Text("\(idx + 1)")
                                .font(.system(size: 8.5, design: .monospaced))
                                .foregroundStyle(p.muted)
                            Text(kind.rawValue)
                                .font(.system(size: 12, weight: .bold))
                                .foregroundStyle(kind == .rest ? p.muted : p.ground)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 6)
                        .background(RoundedRectangle(cornerRadius: 8).fill(beatColor(kind, palette: p).opacity(kind == .rest ? 0.5 : 1.0)))
                        .overlay(RoundedRectangle(cornerRadius: 8).stroke(isNow ? Color.white : p.line, lineWidth: isNow ? 2 : 1))
                    }
                    .buttonStyle(.plain)
                }
            }

            HStack(spacing: 10) {
                auditionPad(title: "Dum", kind: .dum, color: p.brass, ground: p.ground)
                auditionPad(title: "Tak", kind: .tak, color: p.micro, ground: p.ground)
                auditionPad(title: "Ka", kind: .ka, color: p.accentBlue, ground: p.ground)
                Spacer()
                Button(state.transportRunning ? "Pausar Ciclo" : "Iniciar Ciclo Sync") {
                    state.toggleTransport()
                }
                .buttonStyle(.borderedProminent)
                .tint(p.brass)
                .foregroundStyle(p.ground)
            }
        }
        .padding(16)
    }

    private func beatColor(_ kind: IqaBeatKind, palette p: SayrPalette) -> Color {
        switch kind {
        case .dum: return p.brass
        case .tak: return p.micro
        case .ka: return p.accentBlue
        case .rest: return p.elevated
        }
    }

    private func auditionPad(title: String, kind: IqaBeatKind, color: Color, ground: Color) -> some View {
        Button {
            state.audio.triggerDrum(kind)
        } label: {
            Text(title)
                .font(.system(size: 12, weight: .bold))
                .padding(.horizontal, 16)
                .padding(.vertical, 7)
                .background(RoundedRectangle(cornerRadius: 9).fill(color))
                .foregroundStyle(ground)
        }
        .buttonStyle(.plain)
    }
}
