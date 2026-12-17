import SwiftUI

struct IqaPortalView: View {
    @ObservedObject var state: StudioState

    var body: some View {
        let p = state.palette
        let arch = state.architecture
        let iqa = (state.iqaSequencerAB && state.iqaActiveSlotB) ? state.secondaryIqa : state.currentIqa
        let beats = state.activeIqaBeats

        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("MÓDULO V · RODA RÍTMICA 360° (DARBUKA & RIQQ · MIXER & SEQUENCIADOR A→B)")
                        .font(.system(size: 10, weight: .bold))
                        .tracking(1.4)
                        .foregroundStyle(p.brass)
                    HStack(spacing: 8) {
                        Text("Sayr Iqa' Studio · \(iqa.name) (\(iqa.meterLabel))")
                            .font(.system(size: 18.5, weight: .semibold, design: arch.headingDesign))
                            .tracking(arch.titleTracking)
                            .foregroundStyle(p.ink)
                        if state.iqaSequencerAB {
                            Text(state.iqaActiveSlotB ? "PADRÃO B" : "PADRÃO A")
                                .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                                .padding(.horizontal, 7)
                                .padding(.vertical, 2.5)
                                .background(Capsule().fill(state.iqaActiveSlotB ? p.micro : p.brass))
                                .foregroundStyle(state.iqaActiveSlotB ? Color(hex: 0xFFFDF8) : p.ground)
                        }
                    }
                }
                Spacer()
                Picker("Iqa' A", selection: Binding(
                    get: { state.iqaId },
                    set: { state.selectIqa($0) }
                )) {
                    ForEach(MicrotonalTheory.iqaPatterns) { pat in
                        Text("A: \(pat.name) (\(pat.meterLabel))").tag(pat.id)
                    }
                }
                .labelsHidden()
                .frame(width: 175)

                // Asl (Básico) vs Muzakhraf (Ornamentado)
                Button {
                    state.toggleIqaOrnamented()
                } label: {
                    Text(state.iqaOrnamented ? "Muzakhraf" : "Asl")
                        .font(.system(size: 10.5, weight: .bold))
                        .padding(.horizontal, 9)
                        .padding(.vertical, 5)
                        .background(RoundedRectangle(cornerRadius: 7).fill(state.iqaOrnamented ? p.micro : p.elevated))
                        .overlay(RoundedRectangle(cornerRadius: 7).stroke(state.iqaOrnamented ? p.micro : p.lineStrong, lineWidth: 1))
                        .foregroundStyle(state.iqaOrnamented ? Color(hex: 0xFFFDF8) : p.ink)
                }
                .buttonStyle(.plain)
                .help("Alternar entre esqueleto Asl (básico) e variação Muzakhraf (ornamentada)")

                Button("Restaurar") {
                    state.resetIqaPattern()
                }
                .buttonStyle(.bordered)
                .controlSize(.small)

                Button {
                    state.exportIqaMidiPanel()
                } label: {
                    Label("MIDI", systemImage: "square.and.arrow.up")
                        .font(.system(size: 10.5, weight: .semibold))
                        .padding(.horizontal, 9)
                        .padding(.vertical, 5)
                        .background(RoundedRectangle(cornerRadius: 7).fill(p.elevated))
                        .overlay(RoundedRectangle(cornerRadius: 7).stroke(p.brass.opacity(0.5), lineWidth: 1))
                        .foregroundStyle(p.ink)
                }
                .buttonStyle(.plain)
            }

            // Polyrhythm, Swing & A->B Sequencer Control Bar
            HStack(spacing: 10) {
                Text("RIQQ")
                    .font(.system(size: 9.5, weight: .bold))
                    .tracking(1.2)
                    .foregroundStyle(p.muted)

                let polyOptions: [(id: Int, label: String)] = [
                    (0, "Off"),
                    (1, "Colcheias"),
                    (2, "Contratempo"),
                    (3, "3:2")
                ]
                HStack(spacing: 3) {
                    ForEach(polyOptions, id: \.id) { opt in
                        let active = state.iqaPolyrhythmLayer == opt.id
                        Button {
                            state.iqaPolyrhythmLayer = opt.id
                            state.persistPrefs()
                        } label: {
                            Text(opt.label)
                                .font(.system(size: 10, weight: active ? .bold : .medium))
                                .padding(.horizontal, 7)
                                .padding(.vertical, 4)
                                .background(RoundedRectangle(cornerRadius: 6).fill(active ? p.micro : p.elevated))
                                .overlay(RoundedRectangle(cornerRadius: 6).stroke(active ? p.micro : p.line, lineWidth: 1))
                                .foregroundStyle(active ? Color(hex: 0xFFFDF8) : p.ink)
                        }
                        .buttonStyle(.plain)
                    }
                }

                Divider().frame(height: 16).overlay(p.line)

                HStack(spacing: 5) {
                    Text("Balanço")
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundStyle(p.muted)
                    Slider(value: $state.iqaSwingAmount, in: 0...0.30)
                        .frame(width: 78)
                        .tint(p.brass)
                    Text(String(format: "%.0f%%", state.iqaSwingAmount * 100))
                        .font(.system(size: 9.5, weight: .semibold, design: .monospaced))
                        .foregroundStyle(p.ink)
                        .frame(width: 30, alignment: .trailing)
                }

                Divider().frame(height: 16).overlay(p.line)

                // A->B Pattern Sequencer
                Button {
                    state.iqaSequencerAB.toggle()
                    if !state.iqaSequencerAB { state.iqaActiveSlotB = false }
                } label: {
                    Label("Seq A→B", systemImage: "repeat")
                        .font(.system(size: 10, weight: .bold))
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(RoundedRectangle(cornerRadius: 6).fill(state.iqaSequencerAB ? p.brass : p.elevated))
                        .overlay(RoundedRectangle(cornerRadius: 6).stroke(state.iqaSequencerAB ? p.brass : p.line, lineWidth: 1))
                        .foregroundStyle(state.iqaSequencerAB ? p.ground : p.ink)
                }
                .buttonStyle(.plain)

                if state.iqaSequencerAB {
                    Picker("Iqa' B", selection: $state.iqaSecondaryId) {
                        ForEach(MicrotonalTheory.iqaPatterns) { pat in
                            Text("B: \(pat.name)").tag(pat.id)
                        }
                    }
                    .labelsHidden()
                    .frame(width: 130)
                }

                Spacer()
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 7)
            .sayrCardSurface(palette: p, arch: arch, highlighted: false, showPurfling: false)

            // Center Stage: 360° Rhythmic Wheel + Per-Piece Percussion Mixer
            HStack(spacing: 12) {
                GeometryReader { geo in
                    let size = max(195, min(geo.size.width, geo.size.height) * 0.92)
                    HStack {
                        Spacer()
                        ZStack {
                            Circle()
                                .fill(RadialGradient(colors: [p.stageSpot, Color.clear], center: .center, startRadius: 10, endRadius: size * 0.62))
                                .frame(width: size * 1.15, height: size * 1.15)
                                .allowsHitTesting(false)

                            TimelineView(.animation(minimumInterval: 1.0 / 60.0)) { timeline in
                                let now = timeline.date.timeIntervalSinceReferenceDate
                                Canvas { ctx, sz in
                                    let center = CGPoint(x: sz.width / 2, y: sz.height / 2)
                                    let outerR = min(sz.width, sz.height) * 0.44
                                    let beadR = outerR * 0.84
                                    let skinR = outerR * 0.66
                                    let count = max(1, beats.count)
                                    let activeIdx = state.transportRunning ? (state.currentIqaStep % count) : -1
                                    let activeKind = activeIdx >= 0 ? beats[activeIdx] : .rest

                                    // 1. Outer Bezel
                                    let bezel = Path(ellipseIn: CGRect(x: center.x - outerR, y: center.y - outerR, width: outerR * 2, height: outerR * 2))
                                    ctx.fill(bezel, with: .radialGradient(
                                        Gradient(colors: [p.luthier.ebonyLight, p.luthier.ebonyDark]),
                                        center: center,
                                        startRadius: skinR,
                                        endRadius: outerR
                                    ))
                                    ctx.stroke(bezel, with: .color(p.luthier.rosetteRing.opacity(0.85)), lineWidth: 2.4)
                                    ctx.stroke(
                                        Path(ellipseIn: CGRect(x: center.x - outerR + 4, y: center.y - outerR + 4, width: (outerR - 4) * 2, height: (outerR - 4) * 2)),
                                        with: .color(p.luthier.sadaf.opacity(0.42)),
                                        lineWidth: 0.9
                                    )

                                    for idx in 0..<count {
                                        let angle = -Double.pi / 2.0 + (Double(idx) / Double(count)) * 2.0 * Double.pi
                                        var spoke = Path()
                                        spoke.move(to: CGPoint(x: center.x + cos(angle) * skinR, y: center.y + sin(angle) * skinR))
                                        spoke.addLine(to: CGPoint(x: center.x + cos(angle) * outerR, y: center.y + sin(angle) * outerR))
                                        ctx.stroke(spoke, with: .color(p.luthier.rosetteRing.opacity(0.22)), lineWidth: 1)

                                        let hasRiqq = (state.iqaPolyrhythmLayer == 1)
                                            || (state.iqaPolyrhythmLayer == 2 && idx % 2 == 1)
                                            || (state.iqaPolyrhythmLayer == 3 && idx % 3 == 0)
                                        if hasRiqq {
                                            let riqqPt = CGPoint(x: center.x + cos(angle) * (skinR * 0.88), y: center.y + sin(angle) * (skinR * 0.88))
                                            let rDot = Path(ellipseIn: CGRect(x: riqqPt.x - 3.5, y: riqqPt.y - 3.5, width: 7, height: 7))
                                            ctx.fill(rDot, with: .color(p.brass.opacity(activeIdx == idx ? 1.0 : 0.55)))
                                        }
                                    }

                                    // 2. Drumhead Membrane
                                    let dtHit = now - state.lastDrumHitAt
                                    let hasWave = dtHit >= 0 && dtHit < 0.72
                                    let hitColor = beatColor(state.lastDrumHitKind, palette: p)

                                    let skin = Path(ellipseIn: CGRect(x: center.x - skinR, y: center.y - skinR, width: skinR * 2, height: skinR * 2))
                                    ctx.fill(skin, with: .radialGradient(
                                        Gradient(colors: [p.luthier.soundboard.opacity(p.isLight ? 0.42 : 0.28), p.luthier.ebonyDark.opacity(0.95)]),
                                        center: center,
                                        startRadius: 6,
                                        endRadius: skinR
                                    ))
                                    ctx.stroke(skin, with: .color(p.luthier.rosetteRing.opacity(0.68)), lineWidth: 1.6)

                                    if hasWave {
                                        let t = CGFloat(dtHit / 0.72)
                                        let r1 = skinR * (0.12 + 0.88 * t)
                                        let r2 = skinR * max(0.05, 0.85 * (t - 0.16))
                                        ctx.stroke(
                                            Path(ellipseIn: CGRect(x: center.x - r1, y: center.y - r1, width: r1 * 2, height: r1 * 2)),
                                            with: .color(hitColor.opacity(Double(1.0 - t) * 0.85)),
                                            lineWidth: state.lastDrumHitKind == .dum ? 3.2 : 2.0
                                        )
                                        if t > 0.16 {
                                            ctx.stroke(
                                                Path(ellipseIn: CGRect(x: center.x - r2, y: center.y - r2, width: r2 * 2, height: r2 * 2)),
                                                with: .color(p.luthier.sadaf.opacity(Double(1.0 - t) * 0.55)),
                                                lineWidth: 1.2
                                            )
                                        }
                                    }

                                    for frac in [0.42, 0.72] {
                                        let rr = skinR * frac
                                        ctx.stroke(
                                            Path(ellipseIn: CGRect(x: center.x - rr, y: center.y - rr, width: rr * 2, height: rr * 2)),
                                            with: .color(p.luthier.rosetteRing.opacity(activeKind == .dum ? 0.36 : 0.16)),
                                            style: StrokeStyle(lineWidth: 1, dash: [4, 4])
                                        )
                                    }

                                    // 3. Sweeping Playhead
                                    if activeIdx >= 0 {
                                        let angle = -Double.pi / 2.0 + (Double(activeIdx) / Double(count)) * 2.0 * Double.pi
                                        var ray = Path()
                                        ray.move(to: center)
                                        ray.addLine(to: CGPoint(x: center.x + cos(angle) * beadR, y: center.y + sin(angle) * beadR))
                                        ctx.stroke(ray, with: .color(p.brass), lineWidth: 2.6)
                                    }

                                    // 4. Interactive Dum/Tak/Ka Beads
                                    for (idx, kind) in beats.enumerated() {
                                        let angle = -Double.pi / 2.0 + (Double(idx) / Double(count)) * 2.0 * Double.pi
                                        let pt = CGPoint(x: center.x + cos(angle) * beadR, y: center.y + sin(angle) * beadR)
                                        let isActive = activeIdx == idx
                                        let r: CGFloat = isActive ? 20 : (kind == .dum ? 16 : (kind == .tak ? 13.5 : (kind == .ka ? 11.5 : 7.5)))
                                        let fill = beatColor(kind, palette: p)

                                        if isActive {
                                            let glow = Path(ellipseIn: CGRect(x: pt.x - r - 6, y: pt.y - r - 6, width: (r + 6) * 2, height: (r + 6) * 2))
                                            ctx.fill(glow, with: .color(fill.opacity(0.36)))
                                        }

                                        let bead = Path(ellipseIn: CGRect(x: pt.x - r, y: pt.y - r, width: r * 2, height: r * 2))
                                        ctx.fill(bead, with: .color(fill.opacity(kind == .rest ? 0.65 : 1.0)))
                                        ctx.stroke(bead, with: .color(isActive ? Color.white : p.luthier.sadaf.opacity(0.62)), lineWidth: isActive ? 2.4 : 1.2)

                                        if kind != .rest {
                                            ctx.draw(
                                                Text(kind.rawValue)
                                                    .font(.system(size: isActive ? 13 : 11, weight: .bold))
                                                    .foregroundStyle(Color(hex: 0xFFFDF8)),
                                                at: pt
                                            )
                                        }
                                    }

                                    // Center Tempo Readout
                                    ctx.draw(
                                        Text("\(state.bpm)")
                                            .font(.system(size: 30, weight: .bold, design: arch.headingDesign))
                                            .foregroundStyle(p.luthier.rosetteRing),
                                        at: CGPoint(x: center.x, y: center.y - 8)
                                    )
                                    ctx.draw(
                                        Text("BPM · \(iqa.meterLabel)")
                                            .font(.system(size: 10, weight: .bold, design: .monospaced))
                                            .foregroundStyle(p.luthier.sadaf.opacity(0.85)),
                                        at: CGPoint(x: center.x, y: center.y + 16)
                                    )
                                }
                                .frame(width: size, height: size)
                                .shadow(color: p.stageShadow, radius: 20, y: 10)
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
                            }
                        }
                        Spacer()
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                }
                .sayrStageWell(palette: p, arch: arch)

                // Onda B: Per-Piece Percussion Mixer
                VStack(alignment: .leading, spacing: 10) {
                    Text("MIXER POR PEÇA")
                        .font(.system(size: 9.5, weight: .bold))
                        .tracking(1.3)
                        .foregroundStyle(p.brass)

                    drumSlider(label: "Dum", value: $state.dumGain, color: p.luthier.rootGem, palette: p)
                    drumSlider(label: "Tak", value: $state.takGain, color: p.luthier.microGem, palette: p)
                    drumSlider(label: "Ka", value: $state.kaGain, color: p.accentBlue, palette: p)
                    drumSlider(label: "Riqq", value: $state.riqqGain, color: p.brass, palette: p)

                    Spacer(minLength: 0)

                    Text("Teclas 1–4 disparam Dum, Tak, Ka e Riqq ao vivo")
                        .font(.system(size: 9.5))
                        .foregroundStyle(p.muted)
                }
                .padding(12)
                .frame(width: 192)
                .sayrCardSurface(palette: p, arch: arch, highlighted: false, showPurfling: true)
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
                                .foregroundStyle(kind == .rest ? p.muted : Color(hex: 0xFFFDF8))
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 6)
                        .background(RoundedRectangle(cornerRadius: arch.cardRadius * 0.6).fill(beatColor(kind, palette: p).opacity(kind == .rest ? 0.5 : 1.0)))
                        .overlay(RoundedRectangle(cornerRadius: arch.cardRadius * 0.6).stroke(isNow ? p.ink : p.line, lineWidth: isNow ? 2 : 1))
                    }
                    .buttonStyle(.plain)
                }
            }

            HStack(spacing: 10) {
                auditionPad(title: "Dum (1)", kind: .dum, color: p.luthier.rootGem, arch: arch)
                auditionPad(title: "Tak (2)", kind: .tak, color: p.luthier.microGem, arch: arch)
                auditionPad(title: "Ka (3)", kind: .ka, color: p.accentBlue, arch: arch)
                Button {
                    state.audio.triggerRiqq(velocity: 0.85)
                } label: {
                    Text("Riqq (4)")
                        .font(.system(size: 12, weight: .bold))
                        .padding(.horizontal, 14)
                        .padding(.vertical, 7)
                        .background(RoundedRectangle(cornerRadius: arch.controlRadius == 999 ? 20 : arch.controlRadius).fill(p.brass))
                        .foregroundStyle(p.ground)
                }
                .buttonStyle(.plain)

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

    private func drumSlider(label: String, value: Binding<Double>, color: Color, palette p: SayrPalette) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack {
                Text(label)
                    .font(.system(size: 10.5, weight: .bold))
                    .foregroundStyle(p.ink)
                Spacer()
                Text(String(format: "%.0f%%", value.wrappedValue * 100))
                    .font(.system(size: 9.5, design: .monospaced))
                    .foregroundStyle(p.muted)
            }
            Slider(value: value, in: 0...1.5)
                .tint(color)
                .onChange(of: value.wrappedValue) { _, _ in
                    state.syncDrumMix()
                }
        }
    }

    private func beatColor(_ kind: IqaBeatKind, palette p: SayrPalette) -> Color {
        switch kind {
        case .dum: return p.luthier.rootGem
        case .tak: return p.luthier.microGem
        case .ka: return p.accentBlue
        case .rest: return p.elevated
        }
    }

    private func auditionPad(title: String, kind: IqaBeatKind, color: Color, arch: SayrArchitecture) -> some View {
        Button {
            state.lastDrumHitAt = Date().timeIntervalSinceReferenceDate
            state.lastDrumHitKind = kind
            state.audio.triggerDrum(kind)
        } label: {
            Text(title)
                .font(.system(size: 12, weight: .bold))
                .padding(.horizontal, 14)
                .padding(.vertical, 7)
                .background(RoundedRectangle(cornerRadius: arch.controlRadius == 999 ? 20 : arch.controlRadius).fill(color))
                .foregroundStyle(Color(hex: 0xFFFDF8))
        }
        .buttonStyle(.plain)
    }
}
