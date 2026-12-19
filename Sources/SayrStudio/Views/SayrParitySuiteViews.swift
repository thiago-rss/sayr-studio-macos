import SwiftUI

// MARK: - Pillar 1: FretLab Pedagogy Panel (CAGED / 3NPS / Clarity / Line Mode / Voicings / Modal Diff / Tension)

private final class FretLabPedagogyUI: ObservableObject {
    @Published var tab: Int = 0 // 0=Dedilhado, 1=Voicings, 2=Diff & Tensão
}

public struct FretLabPedagogyPanelView: View {
    @ObservedObject var state: StudioState
    @StateObject private var ui = FretLabPedagogyUI()

    public init(state: StudioState) {
        self.state = state
    }

    public var body: some View {
        let p = state.palette
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                Label("Pedagogia FretLab", systemImage: "guitars.fill")
                    .font(.system(size: 11.5, weight: .bold))
                    .foregroundStyle(p.brass)

                Picker("", selection: $ui.tab) {
                    Text("CAGED / 3NPS / Linha").tag(0)
                    Text("Voicings").tag(1)
                    Text("Diff & Tensão").tag(2)
                }
                .pickerStyle(.segmented)
                .frame(maxWidth: 360)

                Spacer()

                Button {
                    state.fretPedagogyPanelOpen = false
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundStyle(p.muted)
                }
                .buttonStyle(.plain)
            }

            if ui.tab == 0 {
                fingeringAndLineSection(p)
            } else if ui.tab == 1 {
                voicingsSection(p)
            } else {
                diffAndTensionSection(p)
            }
        }
        .padding(12)
        .background(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(p.panel.opacity(0.95))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .stroke(p.brass.opacity(0.35), lineWidth: 1)
        )
    }

    private func fingeringAndLineSection(_ p: SayrPalette) -> some View {
        let boxes = state.currentFretBoxes
        return VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 10) {
                Text("Sistema:")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(p.muted)
                ForEach(FretFingeringSystem.allCases) { sys in
                    Button {
                        state.fretFingeringSystem = sys
                        state.fretSelectedBoxIndex = 0
                    } label: {
                        Text(sys.rawValue)
                            .font(.system(size: 10.5, weight: .semibold))
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                            .background(Capsule().fill(state.fretFingeringSystem == sys ? p.brass : p.elevated))
                            .foregroundStyle(state.fretFingeringSystem == sys ? p.ground : p.ink)
                    }
                    .buttonStyle(.plain)
                }

                Divider().frame(height: 16)

                Text("Clareza:")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(p.muted)
                Picker("", selection: $state.fretClarityMode) {
                    ForEach(FretClarityMode.allCases) { mode in
                        Text(mode.rawValue).tag(mode)
                    }
                }
                .labelsHidden()
                .frame(width: 145)
            }

            if !boxes.isEmpty {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 6) {
                        ForEach(Array(boxes.enumerated()), id: \.element.id) { idx, box in
                            Button {
                                state.fretSelectedBoxIndex = idx
                            } label: {
                                Text("\(box.shapeName) (T\(box.startFret)–\(box.endFret))")
                                    .font(.system(size: 10.5, weight: .semibold, design: .monospaced))
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 4)
                                    .background(RoundedRectangle(cornerRadius: 6).fill(state.fretSelectedBoxIndex == idx ? p.accentBlue : p.elevated))
                                    .foregroundStyle(state.fretSelectedBoxIndex == idx ? .white : p.ink)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
            }

            HStack(spacing: 10) {
                Toggle("Modo Linha Horizontal (1–2 cordas)", isOn: $state.fretLineModeEnabled)
                    .toggleStyle(.switch)
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(p.ink)

                if state.fretLineModeEnabled {
                    Picker("Corda", selection: $state.fretLineStringIndex) {
                        ForEach(0..<max(1, state.currentGuitarTuning.openQuarterTones.count), id: \.self) { idx in
                            Text("Corda \(idx + 1) (\(MicrotonalTheory.noteLabel(forQuarterTone: state.currentGuitarTuning.openQuarterTones[idx])))").tag(idx)
                        }
                    }
                    .frame(width: 150)

                    Toggle("+ Adjacente", isOn: $state.fretLineIncludeAdjacent)
                        .font(.system(size: 11))
                        .foregroundStyle(p.muted)

                    Button {
                        state.auditionFretLinePath()
                    } label: {
                        Label("Ouvir Linha", systemImage: "play.fill")
                            .font(.system(size: 10.5, weight: .semibold))
                            .padding(.horizontal, 9)
                            .padding(.vertical, 4)
                            .background(Capsule().fill(p.brass))
                            .foregroundStyle(p.ground)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    private func voicingsSection(_ p: SayrPalette) -> some View {
        let voicings = state.currentGuitarVoicings
        return VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 8) {
                ForEach(GuitarVoicingStyle.allCases) { st in
                    Button {
                        state.fretVoicingStyle = st
                        state.fretSelectedVoicingIndex = 0
                    } label: {
                        Text(st.rawValue)
                            .font(.system(size: 10.5, weight: .semibold))
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                            .background(Capsule().fill(state.fretVoicingStyle == st ? p.brass : p.elevated))
                            .foregroundStyle(state.fretVoicingStyle == st ? p.ground : p.ink)
                    }
                    .buttonStyle(.plain)
                }
                Spacer()
                if state.fretSelectedVoicingIndex >= 0 {
                    Button("Limpar Destaque") {
                        state.fretSelectedVoicingIndex = -1
                    }
                    .font(.system(size: 10.5))
                    .buttonStyle(.plain)
                    .foregroundStyle(p.muted)
                }
            }

            if voicings.isEmpty {
                Text("Nenhum voicing encontrado para este estilo na afinação atual.")
                    .font(.system(size: 11))
                    .foregroundStyle(p.muted)
            } else {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(Array(voicings.prefix(10).enumerated()), id: \.element.id) { idx, v in
                            Button {
                                state.fretSelectedVoicingIndex = idx
                                state.auditionGuitarVoicing(v)
                            } label: {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(v.tabSignature)
                                        .font(.system(size: 11, weight: .bold, design: .monospaced))
                                    Text("Casa \(v.baseFret) · span \(v.spanFrets)")
                                        .font(.system(size: 9.5))
                                        .foregroundStyle(state.fretSelectedVoicingIndex == idx ? p.ground.opacity(0.8) : p.muted)
                                }
                                .padding(.horizontal, 10)
                                .padding(.vertical, 6)
                                .background(RoundedRectangle(cornerRadius: 8).fill(state.fretSelectedVoicingIndex == idx ? p.brass : p.elevated))
                                .foregroundStyle(state.fretSelectedVoicingIndex == idx ? p.ground : p.ink)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
            }
        }
    }

    private func diffAndTensionSection(_ p: SayrPalette) -> some View {
        let diff = state.currentModalDiffReport
        let tension = state.currentTensionReport
        return HStack(alignment: .top, spacing: 14) {
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text("Comparador Modal (Diff)")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(p.brass)
                    Picker("Comparar com", selection: $state.fretModalDiffTargetId) {
                        ForEach(state.allMaqamat) { m in
                            Text(m.name).tag(m.id)
                        }
                    }
                    .labelsHidden()
                    .frame(width: 140)
                }
                Text(diff.summary)
                    .font(.system(size: 10.5))
                    .foregroundStyle(p.ink)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            Divider().frame(height: 64)

            VStack(alignment: .leading, spacing: 5) {
                Text(String(format: "Mapa de Tensão (Média %.0f%% · Pico %@)", tension.averageTension * 100, tension.peakTensionLabel))
                    .font(.system(size: 11, weight: .bold))
                    .foregroundStyle(p.brass)
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 5) {
                        ForEach(tension.profiles) { prof in
                            VStack(spacing: 2) {
                                Text(prof.intervalLabel)
                                    .font(.system(size: 10, weight: .bold, design: .monospaced))
                                Text("\(Int(prof.tensionScore * 100))%")
                                    .font(.system(size: 9, design: .monospaced))
                                    .foregroundStyle(prof.tensionScore >= 0.7 ? p.statusDanger : (prof.tensionScore >= 0.4 ? p.brass : p.statusOk))
                            }
                            .padding(.horizontal, 6)
                            .padding(.vertical, 4)
                            .background(RoundedRectangle(cornerRadius: 6).fill(p.elevated))
                        }
                    }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}

// MARK: - Pillar 3: Melograph Poly-CQT + TakeLab A/B Panel

public struct MelographTakeLabAndPolyCQTView: View {
    @ObservedObject var state: StudioState

    public init(state: StudioState) {
        self.state = state
    }

    public var body: some View {
        let p = state.palette
        VStack(alignment: .leading, spacing: 10) {
            // Poly-CQT Card
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Label("Poly-CQT 24-TET (vDSP)", systemImage: "waveform.badge.magnifyingglass")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(p.brass)
                    Spacer()
                    Button("Analisar Acorde") {
                        state.runPolyCQTSnapshot()
                    }
                    .font(.system(size: 10, weight: .semibold))
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(Capsule().fill(p.brass))
                    .foregroundStyle(p.ground)
                    .buttonStyle(.plain)
                }

                if let frame = state.polyCqtFrame {
                    HStack {
                        Text(frame.detectedChordSymbol)
                            .font(.system(size: 14, weight: .bold, design: .serif))
                            .foregroundStyle(p.ink)
                        Text(frame.detectedChordName)
                            .font(.system(size: 10.5))
                            .foregroundStyle(p.muted)
                        Spacer()
                        Text("\(Int(frame.confidence * 100))%")
                            .font(.system(size: 10, weight: .bold, design: .monospaced))
                            .foregroundStyle(p.statusOk)
                    }
                    HStack(spacing: 4) {
                        ForEach(frame.peaks) { pk in
                            Text("\(pk.noteLabel) (\(String(format: "%.0fHz", pk.frequencyHz)))")
                                .font(.system(size: 9.5, design: .monospaced))
                                .padding(.horizontal, 5)
                                .padding(.vertical, 2)
                                .background(RoundedRectangle(cornerRadius: 4).fill(p.ground))
                                .foregroundStyle(p.ink)
                        }
                    }
                } else {
                    Text("Detecta múltiplos parciais simultâneos em 120 bins 24-TET e identifica o acorde resultante.")
                        .font(.system(size: 10))
                        .foregroundStyle(p.muted)
                }
            }
            .padding(9)
            .background(RoundedRectangle(cornerRadius: 9).fill(p.elevated.opacity(0.85)))

            // TakeLab A/B Card
            VStack(alignment: .leading, spacing: 6) {
                HStack(spacing: 6) {
                    Label("TakeLab A/B (\(state.takeLabTakes.count))", systemImage: "arrow.left.arrow.right.square")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(p.brass)
                    Spacer()
                    Button {
                        state.toggleMicTakeRecording()
                    } label: {
                        Label(
                            state.isMicTakeRecording ? "Parar Rec Mic" : "Gravar Áudio Mic",
                            systemImage: state.isMicTakeRecording ? "stop.circle.fill" : "record.circle"
                        )
                        .font(.system(size: 10, weight: .semibold))
                        .padding(.horizontal, 7)
                        .padding(.vertical, 3)
                        .background(Capsule().fill(state.isMicTakeRecording ? p.statusWarn : p.statusOk.opacity(0.22)))
                        .overlay(Capsule().stroke(state.isMicTakeRecording ? p.statusWarn : p.statusOk.opacity(0.6), lineWidth: 0.8))
                        .foregroundStyle(state.isMicTakeRecording ? .white : p.ink)
                    }
                    .buttonStyle(.plain)

                    Button("Capturar Take") {
                        state.captureCurrentTakeToTakeLab()
                    }
                    .font(.system(size: 10, weight: .semibold))
                    .padding(.horizontal, 7)
                    .padding(.vertical, 3)
                    .background(Capsule().fill(p.accentBlue))
                    .foregroundStyle(.white)
                    .buttonStyle(.plain)

                    if !state.takeLabTakes.isEmpty {
                        Button {
                            state.exportTakeLabFieldReportPanel()
                        } label: {
                            Image(systemName: "doc.text")
                                .font(.system(size: 11))
                        }
                        .buttonStyle(.plain)
                        .foregroundStyle(p.brass)
                        .help("Exportar Relatório de Campo (.md)")
                    }
                }

                if state.takeLabTakes.count >= 2 {
                    HStack(spacing: 6) {
                        Picker("A", selection: Binding(
                            get: { state.takeLabCompareAId ?? state.takeLabTakes[0].id },
                            set: { state.takeLabCompareAId = $0; state.recomputeTakeLabComparison() }
                        )) {
                            ForEach(state.takeLabTakes) { tk in
                                Text(tk.name).tag(tk.id)
                            }
                        }
                        .labelsHidden()
                        Picker("B", selection: Binding(
                            get: { state.takeLabCompareBId ?? state.takeLabTakes[min(1, state.takeLabTakes.count - 1)].id },
                            set: { state.takeLabCompareBId = $0; state.recomputeTakeLabComparison() }
                        )) {
                            ForEach(state.takeLabTakes) { tk in
                                Text(tk.name).tag(tk.id)
                            }
                        }
                        .labelsHidden()
                    }
                }

                if let cmp = state.takeLabComparison {
                    Text(cmp.verdict)
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundStyle(p.statusOk)
                        .fixedSize(horizontal: false, vertical: true)
                } else if let first = state.takeLabTakes.first {
                    Text(String(format: "%@ · RMS %.1f¢ · Aderência %.0f%% · Estab. %d/100",
                                first.name, first.metrics.rmsCentsError, first.metrics.maqamAdherencePercent, first.metrics.stabilityScore))
                        .font(.system(size: 10, design: .monospaced))
                        .foregroundStyle(p.ink)
                } else {
                    Text("Grave áudio do microfone ou capture dois takes para comparar precisão RMS em cents, ouvir A/B e exportar WAV.")
                        .font(.system(size: 10))
                        .foregroundStyle(p.muted)
                }

                let audioTakes = state.takeLabTakes.filter { $0.audioFilePath != nil }
                if !audioTakes.isEmpty {
                    VStack(alignment: .leading, spacing: 4) {
                        ForEach(audioTakes.prefix(4)) { tk in
                            HStack(spacing: 6) {
                                Button {
                                    state.playOrStopTakeLabAudio(tk)
                                } label: {
                                    Image(systemName: state.playingTakeLabId == tk.id ? "stop.fill" : "play.fill")
                                        .font(.system(size: 9.5, weight: .bold))
                                        .frame(width: 20, height: 20)
                                        .background(Circle().fill(state.playingTakeLabId == tk.id ? p.statusWarn : p.brass.opacity(0.22)))
                                        .foregroundStyle(state.playingTakeLabId == tk.id ? .white : p.brass)
                                }
                                .buttonStyle(.plain)
                                .help(state.playingTakeLabId == tk.id ? "Parar reprodução" : "Ouvir gravação 24-bit WAV")

                                Text(tk.name)
                                    .font(.system(size: 10, weight: .medium))
                                    .foregroundStyle(p.ink)
                                    .lineLimit(1)
                                Spacer()
                                Button {
                                    state.exportTakeLabAudioWavPanel(tk)
                                } label: {
                                    Image(systemName: "square.and.arrow.up")
                                        .font(.system(size: 10))
                                        .foregroundStyle(p.brass)
                                }
                                .buttonStyle(.plain)
                                .help("Exportar WAV 24-bit deste take")
                            }
                        }
                    }
                    .padding(.top, 4)
                }
            }
            .padding(9)
            .background(RoundedRectangle(cornerRadius: 9).fill(p.elevated.opacity(0.85)))
        }
    }
}

// MARK: - Pillar 2: Stage Workflow Sheet (Vamp, Setlist, Hands-Free Pedal, Custom Tuning Builder)

private final class StageWorkflowUI: ObservableObject {
    @Published var selectedTab: Int = 0
    @Published var newSetlistTitle: String = ""
    @Published var newSetlistNotes: String = ""
    @Published var customTuningName: String = ""
    @Published var customTuningTarget: String = "oud"
    @Published var customSpecs: [CustomStringSpec] = [
        CustomStringSpec(openQ: 120),
        CustomStringSpec(openQ: 110),
        CustomStringSpec(openQ: 100),
        CustomStringSpec(openQ: 90),
        CustomStringSpec(openQ: 82),
        CustomStringSpec(openQ: 72)
    ]
}

public struct StageVampSetlistSheetView: View {
    @ObservedObject var state: StudioState
    @StateObject private var ui = StageWorkflowUI()

    public init(state: StudioState) {
        self.state = state
    }

    public var body: some View {
        let p = state.palette
        ZStack {
            Color.black.opacity(0.52).ignoresSafeArea()
                .onTapGesture { state.stageWorkflowSheetOpen = false }

            VStack(alignment: .leading, spacing: 14) {
                HStack {
                    Label("Palco & Fluxo de Estudo", systemImage: "music.mic")
                        .font(.system(size: 16, weight: .bold, design: .serif))
                        .foregroundStyle(p.ink)
                    Spacer()
                    Button { state.stageWorkflowSheetOpen = false } label: {
                        Image(systemName: "xmark.circle.fill")
                            .font(.system(size: 18))
                            .foregroundStyle(p.muted)
                    }
                    .buttonStyle(.plain)
                }

                Picker("", selection: $ui.selectedTab) {
                    Text("Vamp Player").tag(0)
                    Text("Setlist (\(state.setlistStore.items.count))").tag(1)
                    Text("Pedal Hands-Free").tag(2)
                    Text("Afinações Custom").tag(3)
                }
                .pickerStyle(.segmented)

                ScrollView {
                    switch ui.selectedTab {
                    case 0: vampTab(p)
                    case 1: setlistTab(p)
                    case 2: pedalTab(p)
                    default: customTuningTab(p)
                    }
                }
            }
            .padding(20)
            .frame(minWidth: 560, idealWidth: 720, maxWidth: 920, minHeight: 440, idealHeight: 540, maxHeight: 700)
            .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(p.panel))
            .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(p.brass.opacity(0.45), lineWidth: 1.2))
            .shadow(color: .black.opacity(0.45), radius: 24, y: 12)
        }
    }

    private func vampTab(_ p: SayrPalette) -> some View {
        let preset = state.currentVampPreset
        return VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Progressão Vamp:")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(p.muted)
                Picker("", selection: $state.vampPresetId) {
                    ForEach(VampCatalog.presets) { vp in
                        Text("\(vp.title) (\(vp.style))").tag(vp.id)
                    }
                }
                .labelsHidden()
                Spacer()
                Button {
                    state.toggleVampPlayback()
                } label: {
                    Label(state.vampPlaying ? "Parar Vamp" : "Tocar Vamp (\(state.bpm) BPM)", systemImage: state.vampPlaying ? "stop.fill" : "play.fill")
                        .font(.system(size: 12, weight: .bold))
                        .padding(.horizontal, 14)
                        .padding(.vertical, 7)
                        .background(Capsule().fill(state.vampPlaying ? p.statusDanger : p.brass))
                        .foregroundStyle(state.vampPlaying ? .white : p.ground)
                }
                .buttonStyle(.plain)
            }

            HStack(spacing: 8) {
                ForEach(Array(preset.events.enumerated()), id: \.element.id) { idx, ev in
                    let isActive = state.vampPlaying && state.vampActiveEventIndex == idx
                    VStack(spacing: 4) {
                        Text(ev.label)
                            .font(.system(size: 13, weight: .bold, design: .serif))
                        Text("\(Int(ev.beats)) tempos")
                            .font(.system(size: 10, design: .monospaced))
                            .foregroundStyle(isActive ? p.ground.opacity(0.8) : p.muted)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
                    .background(RoundedRectangle(cornerRadius: 10).fill(isActive ? p.brass : p.elevated))
                    .foregroundStyle(isActive ? p.ground : p.ink)
                }
            }
        }
    }

    private func setlistTab(_ p: SayrPalette) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                TextField("Título da peça ou cena no Setlist", text: $ui.newSetlistTitle)
                    .textFieldStyle(.roundedBorder)
                TextField("Notas de palco (opcional)", text: $ui.newSetlistNotes)
                    .textFieldStyle(.roundedBorder)
                Button("Salvar Atual") {
                    state.addCurrentStateToSetlist(title: ui.newSetlistTitle, stageNotes: ui.newSetlistNotes)
                    ui.newSetlistTitle = ""
                    ui.newSetlistNotes = ""
                }
                .buttonStyle(.borderedProminent)
            }

            ForEach(Array(state.setlistStore.items.enumerated()), id: \.element.id) { idx, item in
                let isCurrent = idx == state.setlistStore.activeIndex
                HStack {
                    Text("#\(idx + 1)")
                        .font(.system(size: 11, weight: .bold, design: .monospaced))
                        .foregroundStyle(p.brass)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(item.title)
                            .font(.system(size: 12.5, weight: .semibold))
                            .foregroundStyle(p.ink)
                        Text("\(item.maqamId.capitalized) · \(item.iqaId.capitalized) · \(item.bpm) BPM\(item.stageNotes.isEmpty ? "" : " — \(item.stageNotes)")")
                            .font(.system(size: 10.5))
                            .foregroundStyle(p.muted)
                    }
                    Spacer()
                    Button(isCurrent ? "Ativo" : "Carregar") {
                        state.applySetlistItem(at: idx)
                    }
                    .buttonStyle(.bordered)
                    Button {
                        state.removeSetlistItem(at: idx)
                    } label: {
                        Image(systemName: "trash")
                            .foregroundStyle(p.statusDanger)
                    }
                    .buttonStyle(.plain)
                }
                .padding(10)
                .background(RoundedRectangle(cornerRadius: 9).fill(isCurrent ? p.brass.opacity(0.16) : p.elevated))
            }
        }
    }

    private func pedalTab(_ p: SayrPalette) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Toggle("Ativar Controle Hands-Free por Pedal MIDI CC / Teclas PageDown–PageUp–F5–F6", isOn: $state.handsFreeConfig.isEnabled)
                .onChange(of: state.handsFreeConfig.isEnabled) { _, _ in
                    state.persistParitySuitePrefs()
                }

            ForEach(state.handsFreeConfig.mappings) { m in
                HStack {
                    Text(m.label)
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(p.ink)
                    Spacer()
                    if let cc = m.midiCC {
                        Text("MIDI CC \(cc)")
                            .font(.system(size: 10.5, design: .monospaced))
                            .padding(.horizontal, 7)
                            .padding(.vertical, 3)
                            .background(Capsule().fill(p.ground))
                    }
                    Text("Tecla \(m.keyEquivalent)")
                        .font(.system(size: 10.5, design: .monospaced))
                        .padding(.horizontal, 7)
                        .padding(.vertical, 3)
                        .background(Capsule().fill(p.ground))
                    Button("Testar") {
                        state.triggerHandsFreeAction(m.action)
                    }
                    .buttonStyle(.bordered)
                }
                .padding(8)
                .background(RoundedRectangle(cornerRadius: 8).fill(p.elevated))
            }
        }
    }

    private func customTuningTab(_ p: SayrPalette) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                TextField("Nome da Afinação (ex: Oud Iraquiano F–F)", text: $ui.customTuningName)
                    .textFieldStyle(.roundedBorder)
                Picker("Alvo", selection: $ui.customTuningTarget) {
                    Text("Oud").tag("oud")
                    Text("FretLab").tag("fretlab")
                }
                .frame(width: 140)
                Button("Salvar & Aplicar") {
                    state.saveCustomTuning(name: ui.customTuningName, targetInstrument: ui.customTuningTarget, strings: ui.customSpecs)
                    ui.customTuningName = ""
                }
                .buttonStyle(.borderedProminent)
            }

            ForEach(Array(ui.customSpecs.enumerated()), id: \.element.id) { idx, spec in
                HStack(spacing: 10) {
                    Text("Corda \(idx + 1)")
                        .font(.system(size: 11, weight: .bold, design: .monospaced))
                        .frame(width: 62, alignment: .leading)
                    Stepper("\(MicrotonalTheory.noteLabel(forQuarterTone: spec.openQ)) (Q\(spec.openQ))", value: $ui.customSpecs[idx].openQ, in: 60...156)
                        .frame(width: 190)
                    Slider(value: $ui.customSpecs[idx].fineCents, in: -50...50, step: 1)
                    Text(String(format: "%+.0f¢", spec.fineCents))
                        .font(.system(size: 10.5, design: .monospaced))
                        .frame(width: 44, alignment: .trailing)
                }
                .padding(6)
                .background(RoundedRectangle(cornerRadius: 7).fill(p.elevated))
            }

            if !state.customTunings.isEmpty {
                Text("Afinações Salvas:")
                    .font(.system(size: 11.5, weight: .bold))
                    .foregroundStyle(p.brass)
                ForEach(state.customTunings) { rec in
                    HStack {
                        Text("\(rec.name) (\(rec.targetInstrument.uppercased()))")
                            .font(.system(size: 12))
                        Spacer()
                        Button("Aplicar") {
                            if rec.targetInstrument == "oud" { state.oudTuningId = rec.id } else { state.guitarTuningId = rec.id }
                            state.whisper("Afinação aplicada: \(rec.name)")
                        }
                        .buttonStyle(.bordered)
                        Button {
                            state.deleteCustomTuning(rec.id)
                        } label: {
                            Image(systemName: "trash").foregroundStyle(p.statusDanger)
                        }
                        .buttonStyle(.plain)
                    }
                    .padding(7)
                    .background(RoundedRectangle(cornerRadius: 7).fill(p.elevated))
                }
            }
        }
    }
}

// MARK: - Pillars 6 & 7: Classroom, Pack Vault, Extended Repertoire (27 Pieces), Manual & Workbook PDF

private final class ClassroomVaultUI: ObservableObject {
    @Published var tab: Int = 0
    @Published var assignTitle: String = ""
    @Published var assignTeacher: String = ""
    @Published var assignStudent: String = ""
    @Published var assignInstructions: String = ""
    @Published var importCodeInput: String = ""
    @Published var vaultTitle: String = ""
    @Published var vaultKind: SayrVaultPackKind = .study
    @Published var vaultNotes: String = ""
    @Published var repFilter: String = "Todos"
    @Published var glossaryQuery: String = ""
}

public struct ClassroomVaultManualSheetView: View {
    @ObservedObject var state: StudioState
    @StateObject private var ui = ClassroomVaultUI()

    public init(state: StudioState) {
        self.state = state
    }

    public var body: some View {
        let p = state.palette
        ZStack {
            Color.black.opacity(0.52).ignoresSafeArea()
                .onTapGesture { state.classroomVaultSheetOpen = false }

            VStack(alignment: .leading, spacing: 14) {
                HStack {
                    Label("Sala de Aula · Pack Vault · Repertório · Manual", systemImage: "books.vertical.fill")
                        .font(.system(size: 15.5, weight: .bold, design: .serif))
                        .foregroundStyle(p.ink)
                    Spacer()
                    Button {
                        state.copyShareableURLToClipboard()
                    } label: {
                        Label("Copiar sayr://", systemImage: "link")
                            .font(.system(size: 11, weight: .semibold))
                    }
                    .buttonStyle(.bordered)

                    Button {
                        state.exportWorkbookPDFPanel()
                    } label: {
                        Label("Workbook PDF (2p)", systemImage: "doc.richtext")
                            .font(.system(size: 11, weight: .semibold))
                    }
                    .buttonStyle(.borderedProminent)

                    Button { state.classroomVaultSheetOpen = false } label: {
                        Image(systemName: "xmark.circle.fill")
                            .font(.system(size: 18))
                            .foregroundStyle(p.muted)
                    }
                    .buttonStyle(.plain)
                }

                Picker("", selection: $ui.tab) {
                    Text("Repertório (27)").tag(0)
                    Text("Sala de Aula").tag(1)
                    Text("Pack Vault").tag(2)
                    Text("Manual & Glossário").tag(3)
                }
                .pickerStyle(.segmented)

                ScrollView {
                    switch ui.tab {
                    case 0: repertoireTab(p)
                    case 1: classroomTab(p)
                    case 2: vaultTab(p)
                    default: manualTab(p)
                    }
                }
            }
            .padding(20)
            .frame(minWidth: 600, idealWidth: 780, maxWidth: 980, minHeight: 460, idealHeight: 580, maxHeight: 740)
            .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(p.panel))
            .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(p.brass.opacity(0.45), lineWidth: 1.2))
            .shadow(color: .black.opacity(0.45), radius: 24, y: 12)
        }
    }

    private func repertoireTab(_ p: SayrPalette) -> some View {
        let categories = ["Todos", "Dulab", "Clássico", "Jazz & Fusão"]
        let items = ui.repFilter == "Todos"
            ? ExtendedRepertoireCatalog.allEntries
            : ExtendedRepertoireCatalog.allEntries.filter { $0.category == ui.repFilter }
        return VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 6) {
                ForEach(categories, id: \.self) { cat in
                    Button(cat) { ui.repFilter = cat }
                        .font(.system(size: 11, weight: .semibold))
                        .padding(.horizontal, 10)
                        .padding(.vertical, 4)
                        .background(Capsule().fill(ui.repFilter == cat ? p.brass : p.elevated))
                        .foregroundStyle(ui.repFilter == cat ? p.ground : p.ink)
                        .buttonStyle(.plain)
                }
                Spacer()
                Text("\(items.count) peças")
                    .font(.system(size: 11, design: .monospaced))
                    .foregroundStyle(p.muted)
            }

            ForEach(items) { entry in
                HStack(alignment: .top, spacing: 10) {
                    VStack(alignment: .leading, spacing: 3) {
                        HStack(spacing: 6) {
                            Text(entry.titlePt)
                                .font(.system(size: 13, weight: .bold, design: .serif))
                                .foregroundStyle(p.ink)
                            Text(entry.category)
                                .font(.system(size: 9.5, weight: .bold))
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2)
                                .background(Capsule().fill(p.brass.opacity(0.22)))
                                .foregroundStyle(p.brass)
                        }
                        Text("\(entry.summaryPt) · Maqam \(entry.maqamId.capitalized) · \(entry.iqaId.capitalized) · \(entry.bpm) BPM")
                            .font(.system(size: 10.5))
                            .foregroundStyle(p.muted)
                        if !entry.chordsOverview.isEmpty {
                            Text("Harmonia: \(entry.chordsOverview)")
                                .font(.system(size: 10, design: .monospaced))
                                .foregroundStyle(p.accentBlue)
                        }
                    }
                    Spacer()
                    Button {
                        state.playExtendedRepertoire(entry)
                    } label: {
                        Label("Tocar", systemImage: "play.fill")
                            .font(.system(size: 11, weight: .semibold))
                            .padding(.horizontal, 10)
                            .padding(.vertical, 5)
                            .background(Capsule().fill(p.brass))
                            .foregroundStyle(p.ground)
                    }
                    .buttonStyle(.plain)
                }
                .padding(10)
                .background(RoundedRectangle(cornerRadius: 9).fill(p.elevated))
            }
        }
    }

    private func classroomTab(_ p: SayrPalette) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Criar Tarefa .sayrassign a partir da Sessão Atual")
                .font(.system(size: 12, weight: .bold))
                .foregroundStyle(p.brass)

            HStack {
                TextField("Título da Tarefa", text: $ui.assignTitle).textFieldStyle(.roundedBorder)
                TextField("Professor", text: $ui.assignTeacher).textFieldStyle(.roundedBorder)
                TextField("Estudante", text: $ui.assignStudent).textFieldStyle(.roundedBorder)
            }
            TextField("Instruções de prática e meta de entonação", text: $ui.assignInstructions).textFieldStyle(.roundedBorder)
            HStack {
                Button("Gerar & Copiar Código sayrassign://") {
                    _ = state.createAssignmentFromCurrentState(title: ui.assignTitle, teacher: ui.assignTeacher, student: ui.assignStudent, instructions: ui.assignInstructions)
                    state.copyAssignmentShareCode()
                }
                .buttonStyle(.borderedProminent)
            }

            Divider()

            Text("Importar Código de Tarefa (sayrassign://v1/...)")
                .font(.system(size: 12, weight: .bold))
                .foregroundStyle(p.brass)
            HStack {
                TextField("Cole o código sayrassign://v1/...", text: $ui.importCodeInput).textFieldStyle(.roundedBorder)
                Button("Carregar Tarefa") {
                    if state.importAssignmentCode(ui.importCodeInput) { ui.importCodeInput = "" }
                }
                .buttonStyle(.bordered)
            }

            if let assign = state.activeAssignment {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Tarefa Ativa: \(assign.title)")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundStyle(p.ink)
                    Text("Prof. \(assign.teacherName) → \(assign.studentName) · Meta: \(assign.targetStabilityPercent)% de estabilidade · \(assign.targetBpm) BPM")
                        .font(.system(size: 11))
                        .foregroundStyle(p.muted)
                    Text(assign.instructions)
                        .font(.system(size: 11))
                    HStack {
                        Button("Registrar Estabilidade Atual (\(state.melographOverallStability)%)") {
                            state.submitCurrentPerformanceToAssignment()
                        }
                        .buttonStyle(.borderedProminent)
                        if let sub = assign.submittedStabilityPercent {
                            Text(assign.isCompleted ? "Aprovado (\(sub)%)" : "Registrado: \(sub)%")
                                .font(.system(size: 11, weight: .bold))
                                .foregroundStyle(assign.isCompleted ? p.statusOk : p.brass)
                        }
                    }
                }
                .padding(10)
                .background(RoundedRectangle(cornerRadius: 9).fill(p.elevated))
            }
        }
    }

    private func vaultTab(_ p: SayrPalette) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                TextField("Nome do pacote no Vault", text: $ui.vaultTitle).textFieldStyle(.roundedBorder)
                Picker("", selection: $ui.vaultKind) {
                    ForEach(SayrVaultPackKind.allCases) { k in
                        Text(k.rawValue).tag(k)
                    }
                }
                .frame(width: 150)
                Button("Salvar no Vault") {
                    state.saveCurrentToVault(title: ui.vaultTitle, kind: ui.vaultKind, notes: ui.vaultNotes)
                    ui.vaultTitle = ""
                    ui.vaultNotes = ""
                }
                .buttonStyle(.borderedProminent)
            }
            TextField("Anotações do pacote", text: $ui.vaultNotes).textFieldStyle(.roundedBorder)

            ForEach(state.vaultPacks) { pack in
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("\(pack.title) · [\(pack.kind.rawValue)]")
                            .font(.system(size: 12.5, weight: .bold))
                            .foregroundStyle(p.ink)
                        Text("\(pack.author) · \(pack.maqamId.capitalized) · \(pack.iqaId.capitalized) · \(pack.bpm) BPM — \(pack.notes)")
                            .font(.system(size: 10.5))
                            .foregroundStyle(p.muted)
                    }
                    Spacer()
                    Button("Aplicar") {
                        state.applyVaultPack(pack)
                    }
                    .buttonStyle(.bordered)
                }
                .padding(9)
                .background(RoundedRectangle(cornerRadius: 9).fill(p.elevated))
            }
        }
    }

    private func manualTab(_ p: SayrPalette) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                TextField("Buscar no glossário (ex: Jins, Ghammaz, Sayr, Iqa', CAGED)...", text: $ui.glossaryQuery)
                    .textFieldStyle(.roundedBorder)
            }
            if !ui.glossaryQuery.trimmingCharacters(in: .whitespaces).isEmpty {
                if let def = SayrManualCatalog.lookupTerm(ui.glossaryQuery) {
                    Text(def)
                        .font(.system(size: 11.5, weight: .medium))
                        .padding(10)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(RoundedRectangle(cornerRadius: 8).fill(p.brass.opacity(0.16)))
                }
            }

            ForEach(SayrManualCatalog.sections) { sec in
                VStack(alignment: .leading, spacing: 4) {
                    HStack {
                        Text(sec.title)
                            .font(.system(size: 13, weight: .bold, design: .serif))
                            .foregroundStyle(p.ink)
                        Spacer()
                        Text(sec.category)
                            .font(.system(size: 10, weight: .semibold))
                            .foregroundStyle(p.brass)
                    }
                    Text(sec.body)
                        .font(.system(size: 11))
                        .foregroundStyle(p.muted)
                    if !sec.shortcuts.isEmpty {
                        HStack(spacing: 6) {
                            ForEach(sec.shortcuts, id: \.self) { sc in
                                Text(sc)
                                    .font(.system(size: 9.5, design: .monospaced))
                                    .padding(.horizontal, 6)
                                    .padding(.vertical, 2)
                                    .background(RoundedRectangle(cornerRadius: 4).fill(p.ground))
                            }
                        }
                    }
                }
                .padding(10)
                .background(RoundedRectangle(cornerRadius: 9).fill(p.elevated))
            }
        }
    }
}

// MARK: - Pillar 4: Native Connectivity Sheet (OSC UDP + CoreBluetooth BLE-MIDI)

private final class ConnectivityBridgeUI: ObservableObject {
    @Published var listenPortStr: String = "9001"
    @Published var remotePortStr: String = "9000"
}

public struct ConnectivityBridgeSheetView: View {
    @ObservedObject var state: StudioState
    @ObservedObject var osc: SayrOSCBridge
    @ObservedObject var ble: SayrBLEMidiManager
    @StateObject private var ui = ConnectivityBridgeUI()

    public init(state: StudioState) {
        self.state = state
        self.osc = state.oscBridge
        self.ble = state.bleMidi
    }

    public var body: some View {
        let p = state.palette
        ZStack {
            Color.black.opacity(0.52).ignoresSafeArea()
                .onTapGesture { state.connectivitySheetOpen = false }

            VStack(alignment: .leading, spacing: 14) {
                HStack {
                    Label("Ponte OSC (UDP) & Bluetooth BLE-MIDI", systemImage: "antenna.radiowaves.left.and.right")
                        .font(.system(size: 16, weight: .bold, design: .serif))
                        .foregroundStyle(p.ink)
                    Spacer()
                    Button { state.connectivitySheetOpen = false } label: {
                        Image(systemName: "xmark.circle.fill")
                            .font(.system(size: 18))
                            .foregroundStyle(p.muted)
                    }
                    .buttonStyle(.plain)
                }

                HStack(alignment: .top, spacing: 14) {
                    // OSC Column
                    VStack(alignment: .leading, spacing: 10) {
                        Label("Open Sound Control (UDP)", systemImage: "network")
                            .font(.system(size: 12.5, weight: .bold))
                            .foregroundStyle(p.brass)

                        Text(osc.statusText)
                            .font(.system(size: 11, design: .monospaced))
                            .foregroundStyle(osc.isListening ? p.statusOk : p.muted)

                        HStack {
                            Text("Host:").font(.system(size: 11))
                            TextField("127.0.0.1", text: $osc.remoteHost).textFieldStyle(.roundedBorder)
                        }
                        HStack {
                            Text("Escuta:").font(.system(size: 11))
                            TextField("9001", text: $ui.listenPortStr).textFieldStyle(.roundedBorder).frame(width: 72)
                            Text("Destino:").font(.system(size: 11))
                            TextField("9000", text: $ui.remotePortStr).textFieldStyle(.roundedBorder).frame(width: 72)
                        }

                        HStack {
                            Button(osc.isListening ? "Parar OSC" : "Iniciar OSC") {
                                if osc.isListening {
                                    osc.stop()
                                } else {
                                    if let lp = UInt16(ui.listenPortStr) { osc.listenPort = lp }
                                    if let rp = UInt16(ui.remotePortStr) { osc.remotePort = rp }
                                    osc.start()
                                }
                            }
                            .buttonStyle(.borderedProminent)

                            Button("Enviar Estado") {
                                state.broadcastStateOverOSC()
                            }
                            .buttonStyle(.bordered)
                        }

                        ScrollView {
                            VStack(alignment: .leading, spacing: 4) {
                                ForEach(osc.recentMessages.prefix(12)) { msg in
                                    Text("[\(msg.direction)] \(msg.address) \(msg.arguments.joined(separator: " "))")
                                        .font(.system(size: 10, design: .monospaced))
                                        .foregroundStyle(p.ink)
                                }
                            }
                        }
                        .frame(height: 150)
                        .padding(6)
                        .background(RoundedRectangle(cornerRadius: 8).fill(p.ground))
                    }
                    .padding(12)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(RoundedRectangle(cornerRadius: 10).fill(p.elevated))

                    // BLE-MIDI Column
                    VStack(alignment: .leading, spacing: 10) {
                        Label("CoreBluetooth BLE-MIDI", systemImage: "dot.radiowaves.left.and.right")
                            .font(.system(size: 12.5, weight: .bold))
                            .foregroundStyle(p.brass)

                        Text(ble.bluetoothStateText)
                            .font(.system(size: 11, design: .monospaced))
                            .foregroundStyle(ble.connectedDeviceName != nil ? p.statusOk : p.muted)

                        HStack {
                            Button(ble.isScanning ? "Parar Busca" : "Buscar Controladores BLE") {
                                if ble.isScanning { ble.stopScan() } else { ble.startScan() }
                            }
                            .buttonStyle(.borderedProminent)

                            if ble.connectedDeviceName != nil {
                                Button("Desconectar") {
                                    ble.disconnect()
                                }
                                .buttonStyle(.bordered)
                            }
                        }

                        ScrollView {
                            VStack(alignment: .leading, spacing: 6) {
                                if ble.discoveredDevices.isEmpty {
                                    Text("Nenhum periférico BLE-MIDI (UUID 03B80E5A...) encontrado ainda.")
                                        .font(.system(size: 10.5))
                                        .foregroundStyle(p.muted)
                                } else {
                                    ForEach(ble.discoveredDevices) { dev in
                                        HStack {
                                            VStack(alignment: .leading, spacing: 2) {
                                                Text(dev.name)
                                                    .font(.system(size: 11.5, weight: .semibold))
                                                Text("RSSI \(dev.rssi) dBm")
                                                    .font(.system(size: 9.5, design: .monospaced))
                                                    .foregroundStyle(p.muted)
                                            }
                                            Spacer()
                                            Button(dev.isConnected ? "Conectado" : "Conectar") {
                                                ble.connect(deviceId: dev.id)
                                            }
                                            .buttonStyle(.bordered)
                                        }
                                        .padding(6)
                                        .background(RoundedRectangle(cornerRadius: 7).fill(p.ground))
                                    }
                                }
                            }
                        }
                        .frame(height: 210)
                    }
                    .padding(12)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(RoundedRectangle(cornerRadius: 10).fill(p.elevated))
                }
            }
            .padding(20)
            .frame(minWidth: 580, idealWidth: 760, maxWidth: 960, minHeight: 400, idealHeight: 470, maxHeight: 640)
            .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(p.panel))
            .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(p.brass.opacity(0.45), lineWidth: 1.2))
            .shadow(color: .black.opacity(0.45), radius: 24, y: 12)
        }
    }
}
