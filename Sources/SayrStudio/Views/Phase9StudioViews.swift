import SwiftUI

// MARK: - Fase 9A, 9C & 9D: Estúdio Avançado (Audio Looper Iqa', Partitura 24-TET, Preset Vault, MIDI Learn & Micro-Realismo)
// Zero @State macros — todo estado vive em StudioState (@ObservedObject).

public struct SayrPhase9StudioSheetView: View {
    @ObservedObject var state: StudioState

    public init(state: StudioState) {
        self.state = state
    }

    private let tabs: [(Int, String)] = [
        (0, "Audio Looper"),
        (1, "Partitura 24-TET"),
        (2, "Preset Vault"),
        (3, "MIDI Learn"),
        (4, "Micro-Realismo & Mic")
    ]

    public var body: some View {
        let p = state.palette
        VStack(spacing: 0) {
            // Header
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("SAYR STUDIO · FASE 9 PRO")
                        .font(.system(size: 10, weight: .bold, design: .monospaced))
                        .tracking(1.4)
                        .foregroundStyle(p.brass)
                    Text("Audio Looper · Partitura 24-TET · Preset Vault · MIDI Learn · Pré-Amp")
                        .font(.system(size: 14, weight: .semibold, design: .serif))
                        .foregroundStyle(p.ink)
                }
                Spacer()
                Button("Fechar") {
                    state.showPhase9StudioSheet = false
                }
                .buttonStyle(.plain)
                .font(.system(size: 11, weight: .bold))
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(p.panel, in: Capsule())
                .foregroundStyle(p.ink)
                .overlay(Capsule().stroke(p.line, lineWidth: 1))
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 14)
            .background(p.panel.opacity(0.6))

            // Tab Strip
            HStack(spacing: 6) {
                ForEach(tabs, id: \.0) { idx, title in
                    let active = state.phase9StudioTab == idx
                    Button(title) {
                        state.phase9StudioTab = idx
                        if idx == 0 { state.refreshAudioLooperUI() }
                    }
                    .buttonStyle(.plain)
                    .font(.system(size: 11, weight: active ? .bold : .medium))
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(active ? p.brass : p.panel.opacity(0.65), in: RoundedRectangle(cornerRadius: 7))
                    .foregroundStyle(active ? p.ground : p.ink)
                    .overlay(RoundedRectangle(cornerRadius: 7).stroke(active ? p.brass : p.line, lineWidth: 1))
                }
                Spacer()
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 10)
            .background(p.ground)

            Divider().overlay(p.line)

            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    switch state.phase9StudioTab {
                    case 0: audioLooperTab(p: p)
                    case 1: microtonalScoreTab(p: p)
                    case 2: presetVaultTab(p: p)
                    case 3: midiLearnTab(p: p)
                    default: microRealismAndPreampTab(p: p)
                    }
                }
                .padding(20)
            }
            .background(p.ground)
        }
        .frame(minWidth: 740, minHeight: 540)
        .background(p.ground)
        .onAppear {
            state.refreshAudioLooperUI()
        }
    }

    // MARK: - Tab 0: Audio Looper Real Sincronizado ao Iqa'

    private func audioLooperTab(p: SayrPalette) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("AUDIO LOOPER SINCRONIZADO AO IQA'")
                        .font(.system(size: 10.5, weight: .bold, design: .monospaced))
                        .foregroundStyle(p.brass)
                    Text("Ciclo ativo: \(state.currentIqa.name) · \(state.bpm) BPM · \(state.audioLooperCycles) ciclos · Estado: \(state.audioLooperState.rawValue)")
                        .font(.system(size: 11.5, weight: .medium))
                        .foregroundStyle(p.muted)
                }
                Spacer()
                HStack(spacing: 4) {
                    ForEach([1, 2, 4], id: \.self) { cyc in
                        let active = state.audioLooperCycles == cyc
                        Button("\(cyc)x") {
                            state.audioLooperCycles = cyc
                        }
                        .buttonStyle(.plain)
                        .font(.system(size: 10.5, weight: .bold, design: .monospaced))
                        .padding(.horizontal, 9)
                        .padding(.vertical, 4)
                        .background(active ? p.brass : p.panel, in: RoundedRectangle(cornerRadius: 6))
                        .foregroundStyle(active ? p.ground : p.ink)
                    }
                }
            }

            // Waveform Bars
            HStack(alignment: .center, spacing: 3) {
                let bars = state.audioLooperBars.isEmpty ? Array(repeating: Float(0.06), count: 48) : state.audioLooperBars
                ForEach(Array(bars.enumerated()), id: \.offset) { idx, amp in
                    let h = max(4.0, CGFloat(amp) * 72.0)
                    let played = Double(idx) / Double(max(1, bars.count)) <= state.audioLooperProgress
                    RoundedRectangle(cornerRadius: 2)
                        .fill(played ? p.brass : p.accentBlue.opacity(0.45))
                        .frame(maxWidth: .infinity)
                        .frame(height: h)
                }
            }
            .frame(height: 84)
            .padding(10)
            .background(p.panel.opacity(0.65), in: RoundedRectangle(cornerRadius: 10))
            .overlay(RoundedRectangle(cornerRadius: 10).stroke(p.line, lineWidth: 1))

            // Transport Buttons
            HStack(spacing: 8) {
                actionPill(title: "Gravar Loop", accent: p.statusDanger, filled: state.audioLooperState == .recording, p: p) {
                    state.audioLooperStartRec()
                }
                actionPill(title: "Overdub", accent: p.brass, filled: state.audioLooperState == .overdubbing, p: p) {
                    state.audioLooperOverdub()
                }
                actionPill(title: state.audioLooperState == .playing ? "Pausar" : "Reproduzir", accent: p.statusOk, filled: state.audioLooperState == .playing, p: p) {
                    state.audioLooperTogglePlay()
                }
                actionPill(title: "Parar", accent: p.muted, filled: false, p: p) {
                    state.audioLooperStop()
                }
                actionPill(title: "Limpar", accent: p.muted, filled: false, p: p) {
                    state.audioLooperClear()
                }
                Spacer()
                actionPill(title: "Exportar WAV 24-bit", accent: p.accentBlue, filled: false, p: p) {
                    state.exportAudioLooperWav24Panel()
                }
            }

            HStack(spacing: 10) {
                Text("Ganho do Loop")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(p.ink)
                    .frame(width: 110, alignment: .leading)
                Slider(value: Binding(
                    get: { state.audioLooperGain },
                    set: {
                        state.audioLooperGain = $0
                        state.audio.audioLooperEngine.setPlaybackGain($0)
                    }
                ), in: 0...1.4)
                .tint(p.brass)
                Text("\(Int((state.audioLooperGain * 100).rounded()))%")
                    .font(.system(size: 10.5, weight: .bold, design: .monospaced))
                    .foregroundStyle(p.muted)
                    .frame(width: 44, alignment: .trailing)
            }
        }
    }

    // MARK: - Tab 1: Partitura & Tablatura Microtonal 24-TET ao Vivo

    private func microtonalScoreTab(p: SayrPalette) -> some View {
        let notes = state.liveMicrotonalScoreNotes()
        return VStack(alignment: .leading, spacing: 12) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("PARTITURA & TABLATURA MICROTONAL 24-TET")
                        .font(.system(size: 10.5, weight: .bold, design: .monospaced))
                        .foregroundStyle(p.brass)
                    Text("Acidentes microtonais: d (meio-bemol / Koron -50¢) e ‡ (meio-sustenido / Sori +50¢) sincronizados à tablatura de 6 cordas.")
                        .font(.system(size: 11))
                        .foregroundStyle(p.muted)
                }
                Spacer()
                actionPill(title: "Ouvir Frase", accent: p.brass, filled: true, p: p) {
                    state.playMotif()
                }
                actionPill(title: "Exportar MusicXML", accent: p.accentBlue, filled: false, p: p) {
                    state.exportMotifMusicXmlPanel()
                }
            }

            // 5-line Vector Staff
            Canvas { ctx, size in
                let lineSpacing: CGFloat = 12
                let topY: CGFloat = 34
                for i in 0..<5 {
                    let y = topY + CGFloat(i) * lineSpacing
                    var path = Path()
                    path.move(to: CGPoint(x: 16, y: y))
                    path.addLine(to: CGPoint(x: size.width - 16, y: y))
                    ctx.stroke(path, with: .color(p.ink.opacity(0.35)), lineWidth: 1)
                }
                // Staff reference: E4 (step 2) is bottom line (topY + 4*lineSpacing)
                let bottomLineY = topY + 4 * lineSpacing
                let stepPx = lineSpacing * 0.5
                let count = max(1, notes.count)
                let usableW = max(80, size.width - 64)
                let dx = usableW / CGFloat(count)

                for (idx, n) in notes.enumerated() {
                    let cx = 36 + CGFloat(idx) * dx + dx * 0.35
                    let dySteps = CGFloat(n.staffStep - 2)
                    let cy = max(14, min(size.height - 14, bottomLineY - dySteps * stepPx))

                    // Ledger line for C4 (step 0)
                    if n.staffStep <= 0 {
                        var ledger = Path()
                        ledger.move(to: CGPoint(x: cx - 9, y: bottomLineY + lineSpacing))
                        ledger.addLine(to: CGPoint(x: cx + 9, y: bottomLineY + lineSpacing))
                        ctx.stroke(ledger, with: .color(p.ink.opacity(0.5)), lineWidth: 1)
                    }

                    let isMicro = (n.accidental == .halfFlat || n.accidental == .halfSharp)
                    let noteRect = CGRect(x: cx - 5.5, y: cy - 4, width: 11, height: 8)
                    ctx.fill(Path(ellipseIn: noteRect), with: .color(isMicro ? p.brass : p.ink))

                    // Stem
                    var stem = Path()
                    stem.move(to: CGPoint(x: cx + 5, y: cy))
                    stem.addLine(to: CGPoint(x: cx + 5, y: cy - 26))
                    ctx.stroke(stem, with: .color(isMicro ? p.brass : p.ink.opacity(0.85)), lineWidth: 1.2)

                    if !n.accidental.rawValue.isEmpty {
                        let accText = Text(n.accidental.rawValue)
                            .font(.system(size: 12, weight: .bold, design: .monospaced))
                            .foregroundStyle(isMicro ? p.brass : p.accentBlue)
                        ctx.draw(accText, at: CGPoint(x: cx - 12, y: cy))
                    }
                }
            }
            .frame(height: 120)
            .background(p.panel.opacity(0.65), in: RoundedRectangle(cornerRadius: 10))
            .overlay(RoundedRectangle(cornerRadius: 10).stroke(p.line, lineWidth: 1))

            // 6-String Oud Tablature Grid
            VStack(alignment: .leading, spacing: 4) {
                Text("TABLATURA OUD 24-TET (6 CORDAS · C4 / G3 / D3 / A2 / F2 / C2)")
                    .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                    .foregroundStyle(p.muted)
                let stringLabels = ["C4", "G3", "D3", "A2", "F2", "C2"]
                ForEach(0..<6, id: \.self) { sIdx in
                    HStack(spacing: 4) {
                        Text(stringLabels[sIdx])
                            .font(.system(size: 10, weight: .bold, design: .monospaced))
                            .foregroundStyle(p.brass)
                            .frame(width: 26, alignment: .leading)
                        ForEach(notes) { n in
                            let hit = (n.stringIndex == sIdx)
                            Text(hit ? n.fretPositionLabel : "—")
                                .font(.system(size: 10, weight: hit ? .bold : .regular, design: .monospaced))
                                .foregroundStyle(hit ? p.ink : p.muted.opacity(0.45))
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 2)
                                .background(hit ? p.brass.opacity(0.18) : Color.clear, in: RoundedRectangle(cornerRadius: 4))
                        }
                    }
                }
            }
            .padding(12)
            .background(p.panel.opacity(0.55), in: RoundedRectangle(cornerRadius: 10))
            .overlay(RoundedRectangle(cornerRadius: 10).stroke(p.line, lineWidth: 1))
        }
    }

    // MARK: - Tab 2: Preset Vault Unificado (.sayrpreset)

    private func presetVaultTab(p: SayrPalette) -> some View {
        let items = state.filteredPresetVaultItems()
        let tags = state.presetVaultStore.allTags()
        return VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 8) {
                TextField("Buscar por timbre, Maqam ou tag...", text: $state.presetVaultQuery)
                    .textFieldStyle(.roundedBorder)
                TextField("Nome do novo preset...", text: $state.presetVaultNewName)
                    .textFieldStyle(.roundedBorder)
                    .frame(width: 190)
                actionPill(title: "Salvar Atual", accent: p.brass, filled: true, p: p) {
                    state.saveCurrentToUnifiedPresetVault()
                }
                actionPill(title: "Importar", accent: p.accentBlue, filled: false, p: p) {
                    state.importUnifiedPresetPanel()
                }
            }

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 6) {
                    ForEach(tags, id: \.self) { tag in
                        let active = state.presetVaultSelectedTag == tag
                        Button(tag) {
                            state.presetVaultSelectedTag = tag
                        }
                        .buttonStyle(.plain)
                        .font(.system(size: 10, weight: active ? .bold : .medium))
                        .padding(.horizontal, 10)
                        .padding(.vertical, 4)
                        .background(active ? p.brass : p.panel, in: Capsule())
                        .foregroundStyle(active ? p.ground : p.ink)
                        .overlay(Capsule().stroke(active ? p.brass : p.line, lineWidth: 1))
                    }
                }
            }

            ForEach(items) { preset in
                HStack(spacing: 10) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(preset.name)
                            .font(.system(size: 12, weight: .bold))
                            .foregroundStyle(p.ink)
                        Text("\(preset.timbreRawValue) · Maqam \(preset.maqamId.capitalized) · \(preset.micPreamp.profile.label) · \(preset.tags.joined(separator: " · "))")
                            .font(.system(size: 10, design: .monospaced))
                            .foregroundStyle(p.muted)
                            .lineLimit(1)
                    }
                    Spacer()
                    actionPill(title: "Aplicar", accent: p.brass, filled: true, p: p) {
                        state.applyUnifiedPreset(preset)
                    }
                    actionPill(title: "Exportar", accent: p.accentBlue, filled: false, p: p) {
                        state.exportUnifiedPresetPanel(preset)
                    }
                    if !preset.id.hasPrefix("factory-") {
                        actionPill(title: "Remover", accent: p.statusDanger, filled: false, p: p) {
                            state.deleteUnifiedPreset(id: preset.id)
                        }
                    }
                }
                .padding(10)
                .background(p.panel.opacity(0.6), in: RoundedRectangle(cornerRadius: 8))
                .overlay(RoundedRectangle(cornerRadius: 8).stroke(p.line, lineWidth: 1))
            }
        }
    }

    // MARK: - Tab 3: MIDI Learn Universal

    private func midiLearnTab(p: SayrPalette) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("MIDI LEARN UNIVERSAL (CC 0–127)")
                        .font(.system(size: 10.5, weight: .bold, design: .monospaced))
                        .foregroundStyle(p.brass)
                    Text("Clique em Aprender e mova qualquer potenciômetro, fader ou pedal MIDI (USB ou BLE-MIDI).")
                        .font(.system(size: 11))
                        .foregroundStyle(p.muted)
                }
                Spacer()
                actionPill(title: "Limpar Tudo", accent: p.statusDanger, filled: false, p: p) {
                    state.clearAllMidiLearnMappings()
                }
            }

            ForEach(MidiLearnTarget.allCases) { target in
                let mapped = state.midiLearnMappings.first(where: { $0.target == target })
                let armed = state.midiLearnArmedTarget == target
                HStack(spacing: 10) {
                    Text(target.rawValue)
                        .font(.system(size: 11.5, weight: .semibold))
                        .foregroundStyle(p.ink)
                    Spacer()
                    Text(armed ? "AGUARDANDO CC..." : (mapped != nil ? "CC \(mapped!.cc)" : "Não mapeado"))
                        .font(.system(size: 10.5, weight: .bold, design: .monospaced))
                        .foregroundStyle(armed ? p.statusDanger : (mapped != nil ? p.brass : p.muted))
                        .frame(width: 130, alignment: .trailing)

                    actionPill(title: armed ? "Cancelar" : "Aprender", accent: armed ? p.statusDanger : p.brass, filled: armed, p: p) {
                        state.armMidiLearn(target: armed ? nil : target)
                    }
                    if mapped != nil {
                        actionPill(title: "Limpar", accent: p.muted, filled: false, p: p) {
                            state.removeMidiLearnMapping(target: target)
                        }
                    }
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .background(p.panel.opacity(0.6), in: RoundedRectangle(cornerRadius: 8))
                .overlay(RoundedRectangle(cornerRadius: 8).stroke(armed ? p.statusDanger : p.line, lineWidth: 1))
            }
        }
    }

    // MARK: - Tab 4: Micro-Realismo Acústico, Modelagem de Mic/Pré-Amp & Monitor Ao Vivo

    private func microRealismAndPreampTab(p: SayrPalette) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            // Micro-Realism
            VStack(alignment: .leading, spacing: 8) {
                Text("MICRO-REALISMO ACÚSTICO (C++20)")
                    .font(.system(size: 10.5, weight: .bold, design: .monospaced))
                    .foregroundStyle(p.brass)
                sliderRow(title: "Intensidade Global", value: Binding(
                    get: { state.microRealism.amount },
                    set: { state.microRealism.amount = $0; state.syncMicroRealismAndPreamp() }
                ), p: p)
                sliderRow(title: "Atrito de Dedo / Traste", value: Binding(
                    get: { state.microRealism.fretNoise },
                    set: { state.microRealism.fretNoise = $0; state.syncMicroRealismAndPreamp() }
                ), p: p)
                sliderRow(title: "Abafador / Tecla (Note-Off)", value: Binding(
                    get: { state.microRealism.keyRelease },
                    set: { state.microRealism.keyRelease = $0; state.syncMicroRealismAndPreamp() }
                ), p: p)
                sliderRow(title: "Sopro / Chiff (Ney & Sopro)", value: Binding(
                    get: { state.microRealism.breathNoise },
                    set: { state.microRealism.breathNoise = $0; state.syncMicroRealismAndPreamp() }
                ), p: p)
            }
            .padding(12)
            .background(p.panel.opacity(0.55), in: RoundedRectangle(cornerRadius: 10))
            .overlay(RoundedRectangle(cornerRadius: 10).stroke(p.line, lineWidth: 1))

            // Mic & Preamp Modeling
            VStack(alignment: .leading, spacing: 8) {
                Text("MODELAGEM DE MICROFONE & PRÉ-AMP")
                    .font(.system(size: 10.5, weight: .bold, design: .monospaced))
                    .foregroundStyle(p.brass)
                HStack(spacing: 6) {
                    ForEach(SayrMicPreampProfile.allCases) { prof in
                        let active = state.micPreamp.profile == prof
                        Button(prof.label) {
                            state.micPreamp.profile = prof
                            state.syncMicroRealismAndPreamp()
                        }
                        .buttonStyle(.plain)
                        .font(.system(size: 10, weight: active ? .bold : .medium))
                        .padding(.horizontal, 9)
                        .padding(.vertical, 5)
                        .background(active ? p.brass : p.panel, in: RoundedRectangle(cornerRadius: 6))
                        .foregroundStyle(active ? p.ground : p.ink)
                        .overlay(RoundedRectangle(cornerRadius: 6).stroke(active ? p.brass : p.line, lineWidth: 1))
                    }
                }
                Text(state.micPreamp.profile.subtitle)
                    .font(.system(size: 10.5))
                    .foregroundStyle(p.muted)
                sliderRow(title: "Drive do Pré-Amp", value: Binding(
                    get: { state.micPreamp.drive },
                    set: { state.micPreamp.drive = $0; state.syncMicroRealismAndPreamp() }
                ), p: p)
                sliderRow(title: "Coloração / Presença", value: Binding(
                    get: { state.micPreamp.color },
                    set: { state.micPreamp.color = $0; state.syncMicroRealismAndPreamp() }
                ), p: p)
            }
            .padding(12)
            .background(p.panel.opacity(0.55), in: RoundedRectangle(cornerRadius: 10))
            .overlay(RoundedRectangle(cornerRadius: 10).stroke(p.line, lineWidth: 1))

            // Live Mic/Line Monitoring with FX
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text("MONITORAMENTO AO VIVO COM FX (OUD / MIC / LINHA)")
                        .font(.system(size: 10.5, weight: .bold, design: .monospaced))
                        .foregroundStyle(p.brass)
                    Spacer()
                    Toggle("Ativar Monitor", isOn: Binding(
                        get: { state.liveMonitor.enabled },
                        set: { state.liveMonitor.enabled = $0; state.syncLiveMicMonitoring() }
                    ))
                    .toggleStyle(.switch)
                    .controlSize(.small)
                }
                sliderRow(title: "Ganho de Entrada", value: Binding(
                    get: { state.liveMonitor.inputGain },
                    set: { state.liveMonitor.inputGain = $0; state.syncLiveMicMonitoring() }
                ), p: p)
                Toggle("Proteção Anti-Microfonia (Soft Limiter)", isOn: Binding(
                    get: { state.liveMonitor.feedbackGuard },
                    set: { state.liveMonitor.feedbackGuard = $0; state.syncLiveMicMonitoring() }
                ))
                .font(.system(size: 11))
            }
            .padding(12)
            .background(p.panel.opacity(0.55), in: RoundedRectangle(cornerRadius: 10))
            .overlay(RoundedRectangle(cornerRadius: 10).stroke(p.line, lineWidth: 1))
        }
    }

    private func sliderRow(title: String, value: Binding<Double>, p: SayrPalette) -> some View {
        HStack(spacing: 10) {
            Text(title)
                .font(.system(size: 11, weight: .medium))
                .foregroundStyle(p.ink)
                .frame(width: 175, alignment: .leading)
            Slider(value: value, in: 0...1)
                .tint(p.brass)
            Text("\(Int((value.wrappedValue * 100).rounded()))%")
                .font(.system(size: 10, weight: .bold, design: .monospaced))
                .foregroundStyle(p.muted)
                .frame(width: 38, alignment: .trailing)
        }
    }

    private func actionPill(title: String, accent: Color, filled: Bool, p: SayrPalette, action: @escaping () -> Void) -> some View {
        Button(title, action: action)
            .buttonStyle(.plain)
            .font(.system(size: 10.5, weight: .bold))
            .padding(.horizontal, 11)
            .padding(.vertical, 6)
            .background(filled ? accent : accent.opacity(0.14), in: RoundedRectangle(cornerRadius: 7))
            .foregroundStyle(filled ? p.ground : accent)
            .overlay(RoundedRectangle(cornerRadius: 7).stroke(accent.opacity(0.55), lineWidth: 1))
    }
}
