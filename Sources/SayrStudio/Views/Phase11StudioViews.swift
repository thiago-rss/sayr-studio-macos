import SwiftUI
import UniformTypeIdentifiers

/// Phase 11A–11D: Expressive DSP & True Stereo 4ch IR, Arranger & Scene Snapshots + Bundle Export,
/// DAW Drag-and-Drop & Shared App Group AUv3 Sync, and 120 Hz ProMotion Metal Melograph.
// Zero @State macros — todo estado vive em StudioState (@ObservedObject).
public struct SayrPhase11StudioSheetView: View {
    @ObservedObject var state: StudioState

    public init(state: StudioState) {
        self.state = state
    }

    public var body: some View {
        let p = state.palette
        VStack(spacing: 0) {
            // Header
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("SAYR STUDIO · FASE 11 PRO (v\(state.appVersionString))")
                        .font(.system(size: 13, weight: .heavy, design: .monospaced))
                        .foregroundStyle(p.brass)
                    Text("IR True Stereo 4ch · Legato/Zahfa/Rash · Arranjador & Cenas · DAW Drag & App Group · Metal 120Hz")
                        .font(.system(size: 10.5))
                        .foregroundStyle(p.muted)
                }
                Spacer()
                Button("Fechar") {
                    state.showPhase11StudioSheet = false
                }
                .buttonStyle(.plain)
                .font(.system(size: 11, weight: .bold))
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(p.panel, in: RoundedRectangle(cornerRadius: 6))
                .overlay(RoundedRectangle(cornerRadius: 6).stroke(p.line, lineWidth: 1))
                .foregroundStyle(p.ink)
            }
            .padding(14)
            .background(p.elevated)

            Divider().overlay(p.line)

            // Tab selector
            HStack(spacing: 6) {
                tabButton(idx: 0, title: "11A · Expressividade & IR 4ch", p: p)
                tabButton(idx: 1, title: "11B · Arranjador & Cenas", p: p)
                tabButton(idx: 2, title: "11C · DAW Drag & App Group", p: p)
                tabButton(idx: 3, title: "11D · Metal 120Hz & Release", p: p)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
            .background(p.ground)

            Divider().overlay(p.line)

            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    switch state.phase11StudioTab {
                    case 0: expressiveAndIRTab(p: p)
                    case 1: arrangerAndScenesTab(p: p)
                    case 2: dawDragAndAppGroupTab(p: p)
                    default: proMotionAndReleaseTab(p: p)
                    }
                }
                .padding(16)
            }
            .background(p.ground)
        }
        .frame(minWidth: 780, minHeight: 560)
        .background(p.ground)
    }

    private func tabButton(idx: Int, title: String, p: SayrPalette) -> some View {
        let active = state.phase11StudioTab == idx
        return Button(title) {
            state.phase11StudioTab = idx
        }
        .buttonStyle(.plain)
        .font(.system(size: 10.5, weight: active ? .bold : .semibold))
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(active ? p.brass : p.panel, in: RoundedRectangle(cornerRadius: 6))
        .foregroundStyle(active ? p.ground : p.ink)
        .overlay(RoundedRectangle(cornerRadius: 6).stroke(active ? p.brass : p.line, lineWidth: 1))
    }

    // MARK: - 11A: Expressive Articulation & True Stereo 4ch Convolution

    private func expressiveAndIRTab(p: SayrPalette) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            // Expressive Articulation Card
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    Text("ARTICULAÇÃO EXPRESSIVA C++20 (LOCK-FREE)")
                        .font(.system(size: 11, weight: .bold, design: .monospaced))
                        .foregroundStyle(p.brass)
                    Spacer()
                    Toggle("Modo Legato / Hammer-On / Pull-Off", isOn: Binding(
                        get: { state.expressiveArticulation.legatoMode },
                        set: { state.expressiveArticulation.legatoMode = $0; state.syncExpressiveArticulation() }
                    ))
                    .toggleStyle(.switch)
                    .controlSize(.small)
                    .foregroundStyle(p.ink)
                }

                sliderRow(
                    label: "Zahfa Glide (ms)",
                    value: Binding(
                        get: { state.expressiveArticulation.zahfaGlideMs },
                        set: { state.expressiveArticulation.zahfaGlideMs = $0; state.syncExpressiveArticulation() }
                    ),
                    range: 0...400,
                    valueText: "\(Int(state.expressiveArticulation.zahfaGlideMs.rounded())) ms",
                    p: p
                )

                sliderRow(
                    label: "Tremolo Rash · Taxa (Hz)",
                    value: Binding(
                        get: { state.expressiveArticulation.rashTremoloRateHz },
                        set: { state.expressiveArticulation.rashTremoloRateHz = $0; state.syncExpressiveArticulation() }
                    ),
                    range: 4...22,
                    valueText: String(format: "%.1f Hz", state.expressiveArticulation.rashTremoloRateHz),
                    p: p
                )

                sliderRow(
                    label: "Tremolo Rash · Profundidade",
                    value: Binding(
                        get: { state.expressiveArticulation.rashTremoloDepth },
                        set: { state.expressiveArticulation.rashTremoloDepth = $0; state.syncExpressiveArticulation() }
                    ),
                    range: 0...1,
                    valueText: "\(Int((state.expressiveArticulation.rashTremoloDepth * 100).rounded()))%",
                    p: p
                )

                HStack(spacing: 8) {
                    Button("Testar Frase Legato / Zahfa") {
                        let baseQ = 120 + state.rootQ
                        let hz1 = MicrotonalTheory.frequencyHz(forQuarterTone: Double(baseQ), a4Hz: state.a4Hz)
                        let hz2 = MicrotonalTheory.frequencyHz(forQuarterTone: Double(baseQ + 7), a4Hz: state.a4Hz)
                        state.audio.playPluck(frequencyHz: hz1, velocity: 0.85)
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.24) {
                            state.audio.playLegatoNote(
                                frequencyHz: hz2,
                                velocity: 0.80
                            )
                        }
                    }
                    .buttonStyle(.plain)
                    .font(.system(size: 10.5, weight: .bold))
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(p.brass, in: RoundedRectangle(cornerRadius: 6))
                    .foregroundStyle(p.ground)

                    Text("Re-sintetiza a corda ativa sem reiniciar o envelope; compatível com MPE Aftertouch.")
                        .font(.system(size: 10))
                        .foregroundStyle(p.muted)
                }
            }
            .padding(12)
            .background(p.panel, in: RoundedRectangle(cornerRadius: 10))
            .overlay(RoundedRectangle(cornerRadius: 10).stroke(p.line, lineWidth: 1))

            // True Stereo 4ch Convolution Card
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    Text("CONVOLUÇÃO TRUE STEREO 4 CANAIS (LL / LR / RL / RR · vDSP)")
                        .font(.system(size: 11, weight: .bold, design: .monospaced))
                        .foregroundStyle(p.brass)
                    Spacer()
                    Text("\(state.expressiveArticulation.trueStereoIRName) · \(state.expressiveArticulation.trueStereoIRChannels)ch · \(state.expressiveArticulation.trueStereoIRTaps)t")
                        .font(.system(size: 10, weight: .semibold, design: .monospaced))
                        .foregroundStyle(p.accentBlue)
                }

                HStack(spacing: 8) {
                    presetIRButton(title: "Damasco Cedar Hall 4ch", index: 0, p: p)
                    presetIRButton(title: "Istambul Marble Dome 4ch", index: 1, p: p)
                    presetIRButton(title: "Cairo Intimate Salon 4ch", index: 2, p: p)
                    Button("Importar .WAV / .AIFF...") {
                        state.importTrueStereoIRPanel()
                    }
                    .buttonStyle(.plain)
                    .font(.system(size: 10.5, weight: .bold))
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(p.accentBlue.opacity(0.18), in: RoundedRectangle(cornerRadius: 6))
                    .foregroundStyle(p.accentBlue)
                    .overlay(RoundedRectangle(cornerRadius: 6).stroke(p.accentBlue.opacity(0.5), lineWidth: 1))
                }

                // Drag & Drop Zone for .wav/.aiff/.caf IR files
                VStack(spacing: 4) {
                    Text("Arraste e solte um arquivo Impulse Response (.wav, .aiff ou .caf — 1ch, 2ch ou 4ch) aqui")
                        .font(.system(size: 10.5, weight: .semibold))
                        .foregroundStyle(state.phase11IsDropTargetedIR ? p.brass : p.ink)
                    Text("Troca dupla sem clique (raised-cosine fade-in de 256 amostras) diretamente no motor C++20.")
                        .font(.system(size: 9.5))
                        .foregroundStyle(p.muted)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 14)
                .background((state.phase11IsDropTargetedIR ? p.brass.opacity(0.14) : p.ground.opacity(0.65)), in: RoundedRectangle(cornerRadius: 8))
                .overlay(
                    RoundedRectangle(cornerRadius: 8)
                        .strokeBorder(style: StrokeStyle(lineWidth: 1.2, dash: [5, 4]))
                        .foregroundStyle(state.phase11IsDropTargetedIR ? p.brass : p.line)
                )
                .onDrop(of: [.fileURL], isTargeted: $state.phase11IsDropTargetedIR) { providers in
                    guard let first = providers.first else { return false }
                    first.loadItem(forTypeIdentifier: UTType.fileURL.identifier, options: nil) { item, _ in
                        guard let data = item as? Data,
                              let url = URL(dataRepresentation: data, relativeTo: nil) else { return }
                        Task { @MainActor in
                            state.loadTrueStereoIRFile(url: url)
                        }
                    }
                    return true
                }
            }
            .padding(12)
            .background(p.panel, in: RoundedRectangle(cornerRadius: 10))
            .overlay(RoundedRectangle(cornerRadius: 10).stroke(p.line, lineWidth: 1))
        }
    }

    private func presetIRButton(title: String, index: Int, p: SayrPalette) -> some View {
        Button(title) {
            state.loadTrueStereoIRPreset(index)
        }
        .buttonStyle(.plain)
        .font(.system(size: 10, weight: .semibold))
        .padding(.horizontal, 9)
        .padding(.vertical, 6)
        .background(p.ground.opacity(0.7), in: RoundedRectangle(cornerRadius: 6))
        .foregroundStyle(p.ink)
        .overlay(RoundedRectangle(cornerRadius: 6).stroke(p.line, lineWidth: 1))
    }

    // MARK: - 11B: Arranger Timeline, Click-Free Scene Snapshots & Studio Bundle Export

    private func arrangerAndScenesTab(p: SayrPalette) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            // Arranger Timeline
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("ARRANJADOR TIMELINE (LOOPER + DRUMLAB + TAKHT)")
                            .font(.system(size: 11, weight: .bold, design: .monospaced))
                            .foregroundStyle(p.brass)
                        Text(String(format: "%@ · %d seções · %d tempos (~%.1fs @ %d BPM)",
                                    state.arrangerTimeline.title,
                                    state.arrangerTimeline.sections.count,
                                    state.arrangerTimeline.totalBeats,
                                    state.arrangerTimeline.estimatedDurationSec(bpm: state.bpm),
                                    state.bpm))
                            .font(.system(size: 10, design: .monospaced))
                            .foregroundStyle(p.muted)
                    }
                    Spacer()
                    ForEach(SayrArrangerTemplate.allCases) { tpl in
                        Button(tpl.rawValue) {
                            state.applyArrangerTemplate(tpl)
                        }
                        .buttonStyle(.plain)
                        .font(.system(size: 9.5, weight: .semibold))
                        .padding(.horizontal, 8)
                        .padding(.vertical, 5)
                        .background(p.ground, in: RoundedRectangle(cornerRadius: 6))
                        .overlay(RoundedRectangle(cornerRadius: 6).stroke(p.line, lineWidth: 1))
                        .foregroundStyle(p.ink)
                    }
                }

                VStack(spacing: 6) {
                    ForEach(Array(state.arrangerTimeline.sections.enumerated()), id: \.element.id) { idx, sec in
                        let active = state.arrangerTimeline.activeSectionIndex == idx
                        HStack(spacing: 8) {
                            Text("\(idx + 1)")
                                .font(.system(size: 10, weight: .bold, design: .monospaced))
                                .frame(width: 22, height: 22)
                                .background(active ? p.brass : p.ground, in: Circle())
                                .foregroundStyle(active ? p.ground : p.muted)

                            VStack(alignment: .leading, spacing: 1) {
                                Text(sec.name)
                                    .font(.system(size: 11, weight: .bold))
                                    .foregroundStyle(p.ink)
                                Text("\(sec.kind.rawValue) · Maqam: \(sec.maqamId) · Iqa': \(sec.iqaId) · \(sec.cycles)x\(sec.beatsPerCycle)")
                                    .font(.system(size: 9.5, design: .monospaced))
                                    .foregroundStyle(p.muted)
                            }
                            Spacer()
                            Button("Ativar") {
                                state.activateArrangerSection(at: idx)
                            }
                            .buttonStyle(.plain)
                            .font(.system(size: 9.5, weight: .bold))
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                            .background(active ? p.brass.opacity(0.22) : p.ground, in: RoundedRectangle(cornerRadius: 5))
                            .foregroundStyle(active ? p.brass : p.ink)

                            Button {
                                state.removeArrangerSection(id: sec.id)
                            } label: {
                                Image(systemName: "trash")
                                    .font(.system(size: 10))
                                    .foregroundStyle(p.muted)
                            }
                            .buttonStyle(.plain)
                        }
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background(active ? p.brass.opacity(0.10) : p.ground.opacity(0.55), in: RoundedRectangle(cornerRadius: 7))
                        .overlay(RoundedRectangle(cornerRadius: 7).stroke(active ? p.brass.opacity(0.5) : p.line, lineWidth: 1))
                    }
                }

                HStack(spacing: 8) {
                    Button("+ Adicionar Seção Atual") {
                        state.addArrangerSection(kind: .khana)
                    }
                    .buttonStyle(.plain)
                    .font(.system(size: 10.5, weight: .bold))
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(p.ground, in: RoundedRectangle(cornerRadius: 6))
                    .overlay(RoundedRectangle(cornerRadius: 6).stroke(p.line, lineWidth: 1))
                    .foregroundStyle(p.ink)

                    Spacer()

                    Button("Exportar Bundle Completo (Stems WAV 24-bit + MIDI + MusicXML)...") {
                        state.exportStudioBundlePanel()
                    }
                    .buttonStyle(.plain)
                    .font(.system(size: 10.5, weight: .bold))
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(p.brass, in: RoundedRectangle(cornerRadius: 6))
                    .foregroundStyle(p.ground)
                }
            }
            .padding(12)
            .background(p.panel, in: RoundedRectangle(cornerRadius: 10))
            .overlay(RoundedRectangle(cornerRadius: 10).stroke(p.line, lineWidth: 1))

            // Click-Free Scene Snapshots
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    Text("CENAS DE MIXAGEM SEM CLIQUE (CROSSFADE RAISED-COSINE)")
                        .font(.system(size: 11, weight: .bold, design: .monospaced))
                        .foregroundStyle(p.brass)
                    Spacer()
                    TextField("Nome da nova cena...", text: $state.phase11NewSceneName)
                        .textFieldStyle(.roundedBorder)
                        .frame(width: 180)
                    Button("Salvar Cena") {
                        state.saveCurrentAsSceneSnapshot(name: state.phase11NewSceneName)
                        state.phase11NewSceneName = ""
                    }
                    .buttonStyle(.plain)
                    .font(.system(size: 10, weight: .bold))
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(p.accentBlue.opacity(0.20), in: RoundedRectangle(cornerRadius: 6))
                    .foregroundStyle(p.accentBlue)
                    .overlay(RoundedRectangle(cornerRadius: 6).stroke(p.accentBlue.opacity(0.5), lineWidth: 1))
                }

                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 8) {
                    ForEach(state.sceneMixSnapshots) { snap in
                        let active = state.activeSceneSnapshotId == snap.id
                        Button {
                            state.recallSceneSnapshot(snap)
                        } label: {
                            HStack {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(snap.name)
                                        .font(.system(size: 11, weight: .bold))
                                        .foregroundStyle(active ? p.brass : p.ink)
                                    Text(String(format: "%@ · Crossfade %.0fms · Sala %.0f%%",
                                                snap.category, snap.crossfadeMs, snap.roomAmbience * 100))
                                        .font(.system(size: 9.5, design: .monospaced))
                                        .foregroundStyle(p.muted)
                                }
                                Spacer()
                                Image(systemName: active ? "checkmark.circle.fill" : "play.circle")
                                    .foregroundStyle(active ? p.brass : p.muted)
                            }
                            .padding(10)
                            .background(active ? p.brass.opacity(0.14) : p.ground.opacity(0.65), in: RoundedRectangle(cornerRadius: 8))
                            .overlay(RoundedRectangle(cornerRadius: 8).stroke(active ? p.brass : p.line, lineWidth: 1))
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            .padding(12)
            .background(p.panel, in: RoundedRectangle(cornerRadius: 10))
            .overlay(RoundedRectangle(cornerRadius: 10).stroke(p.line, lineWidth: 1))
        }
    }

    // MARK: - 11C: DAW Drag-and-Drop & App Group AUv3 Sync

    private func dawDragAndAppGroupTab(p: SayrPalette) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            // DAW Drag Tiles
            VStack(alignment: .leading, spacing: 10) {
                Text("ARRASTAR DIRETO PARA DAW (LOGIC PRO · ABLETON LIVE · REAPER · GARAGEBAND)")
                    .font(.system(size: 11, weight: .bold, design: .monospaced))
                    .foregroundStyle(p.brass)

                HStack(spacing: 12) {
                    dawDragTile(
                        title: "Arrastar MIDI 24-TET (.mid)",
                        subtitle: "Inclui Pitch Bend 14-bit para quartos de tom do arranjo ativo",
                        icon: "pianokeys",
                        accent: p.brass,
                        p: p
                    ) {
                        if let url = state.prepareDAWDragMIDIURL() {
                            return SayrDAWDragExportHelper.itemProvider(for: url)
                        }
                        return NSItemProvider()
                    }

                    dawDragTile(
                        title: "Arrastar Áudio 24-bit (.wav)",
                        subtitle: state.audioLooperHasAudio
                            ? "Exporta o loop gravado no Audio Looper sincronizado ao Iqa'"
                            : "Renderiza preview estéreo 24-bit do maqam e andamento atuais",
                        icon: "waveform",
                        accent: p.accentBlue,
                        p: p
                    ) {
                        if let url = state.prepareDAWDragWAVURL() {
                            return SayrDAWDragExportHelper.itemProvider(for: url)
                        }
                        return NSItemProvider()
                    }
                }
            }
            .padding(12)
            .background(p.panel, in: RoundedRectangle(cornerRadius: 10))
            .overlay(RoundedRectangle(cornerRadius: 10).stroke(p.line, lineWidth: 1))

            // App Group Sync Card
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("APP GROUP SHARED VAULT (STANDALONE <-> 3 EXTENSÕES AUv3)")
                            .font(.system(size: 11, weight: .bold, design: .monospaced))
                            .foregroundStyle(p.brass)
                        Text("Container: \(SayrAppGroupVaultSync.appGroupIdentifier)")
                            .font(.system(size: 9.5, design: .monospaced))
                            .foregroundStyle(p.muted)
                    }
                    Spacer()
                    Button("Salvar Escala Atual (.scl)") {
                        state.saveCurrentScaleToSharedVault()
                    }
                    .buttonStyle(.plain)
                    .font(.system(size: 10, weight: .bold))
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(p.ground, in: RoundedRectangle(cornerRadius: 6))
                    .overlay(RoundedRectangle(cornerRadius: 6).stroke(p.line, lineWidth: 1))
                    .foregroundStyle(p.ink)

                    Button("Sincronizar Agora") {
                        state.syncSharedAppGroupVault()
                    }
                    .buttonStyle(.plain)
                    .font(.system(size: 10, weight: .bold))
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(p.brass, in: RoundedRectangle(cornerRadius: 6))
                    .foregroundStyle(p.ground)
                }

                if let st = state.appGroupSyncStatus {
                    HStack(spacing: 12) {
                        Text(st.isNativeAppGroup ? "Modo: App Group Nativo" : "Modo: SharedVault Local (ad-hoc)")
                            .font(.system(size: 10, weight: .bold, design: .monospaced))
                            .foregroundStyle(p.statusOk)
                        Text("Presets: \(st.syncedPresetCount)")
                            .font(.system(size: 10, design: .monospaced))
                            .foregroundStyle(p.ink)
                        Text("Escalas .scl: \(st.syncedScalaCount)")
                            .font(.system(size: 10, design: .monospaced))
                            .foregroundStyle(p.ink)
                    }
                }

                if !state.sharedScalaScales.isEmpty {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Escalas Scala (.scl) compartilhadas com SayrAUv3 / SayrRetunerAUv3 / SayrResonatorAUv3:")
                            .font(.system(size: 9.5, weight: .semibold))
                            .foregroundStyle(p.muted)
                        ForEach(state.sharedScalaScales.prefix(5)) { entry in
                            HStack {
                                Text(entry.name)
                                    .font(.system(size: 10, weight: .semibold, design: .monospaced))
                                    .foregroundStyle(p.ink)
                                Spacer()
                                Text(".scl")
                                    .font(.system(size: 9.5, design: .monospaced))
                                    .foregroundStyle(p.brass)
                            }
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                            .background(p.ground.opacity(0.6), in: RoundedRectangle(cornerRadius: 5))
                        }
                    }
                }
            }
            .padding(12)
            .background(p.panel, in: RoundedRectangle(cornerRadius: 10))
            .overlay(RoundedRectangle(cornerRadius: 10).stroke(p.line, lineWidth: 1))
        }
    }

    private func dawDragTile(
        title: String,
        subtitle: String,
        icon: String,
        accent: Color,
        p: SayrPalette,
        provider: @escaping () -> NSItemProvider
    ) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 8) {
                Image(systemName: icon)
                    .font(.system(size: 16, weight: .bold))
                    .foregroundStyle(accent)
                Text(title)
                    .font(.system(size: 11.5, weight: .bold))
                    .foregroundStyle(p.ink)
                Spacer()
                Image(systemName: "hand.draw")
                    .font(.system(size: 11))
                    .foregroundStyle(p.muted)
            }
            Text(subtitle)
                .font(.system(size: 10))
                .foregroundStyle(p.muted)
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(accent.opacity(0.10), in: RoundedRectangle(cornerRadius: 8))
        .overlay(RoundedRectangle(cornerRadius: 8).stroke(accent.opacity(0.45), lineWidth: 1))
        .onDrag(provider)
    }

    // MARK: - 11D: 120 Hz ProMotion Metal Melograph & Release Pipeline

    private func proMotionAndReleaseTab(p: SayrPalette) -> some View {
        let lastSample = state.pitchHistory.last
        let normY: Double = {
            guard let s = lastSample else { return -1.0 }
            let qMod = (s.quarterTone.truncatingRemainder(dividingBy: 24.0) + 24.0).truncatingRemainder(dividingBy: 24.0)
            return max(0.05, min(0.95, qMod / 24.0))
        }()
        let lockGlow: Double = {
            guard let s = lastSample else { return 0.0 }
            return max(0.0, min(1.0, 1.0 - abs(s.centsDeviation) / 15.0))
        }()

        return VStack(alignment: .leading, spacing: 14) {
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("MELOGRAPH GPU PROMOTION (120 HZ METAL SHADER)")
                            .font(.system(size: 11, weight: .bold, design: .monospaced))
                            .foregroundStyle(p.brass)
                        Text(SayrMetalRuntime.shared.isProMotionMelographAvailable
                             ? "Pipeline melographProMotionFragment ativo em Metal GPU"
                             : "Fallback CPU ativo (dispositivo Metal indisponível)")
                            .font(.system(size: 9.5, design: .monospaced))
                            .foregroundStyle(p.muted)
                    }
                    Spacer()
                    Toggle("ProMotion 120 Hz", isOn: $state.proMotion120HzEnabled)
                        .toggleStyle(.switch)
                        .controlSize(.small)
                        .foregroundStyle(p.ink)
                }

                if SayrMetalRuntime.shared.isProMotionMelographAvailable {
                    SayrProMotionMelographMetalView(
                        history: state.melographSpectrumHistory.isEmpty ? state.dspSpectrumHistory : state.melographSpectrumHistory,
                        pitchNormY: normY,
                        centLockGlow: lockGlow,
                        energy: Double(state.dspRmsLevel) * 2.5,
                        preferredFPS: state.proMotion120HzEnabled ? 120 : 60,
                        palette: p
                    )
                    .frame(height: 180)
                    .clipShape(RoundedRectangle(cornerRadius: 8))
                    .overlay(RoundedRectangle(cornerRadius: 8).stroke(p.brass.opacity(0.4), lineWidth: 1))
                } else {
                    Text("GPU Metal não detectada neste ambiente.")
                        .font(.system(size: 11))
                        .foregroundStyle(p.muted)
                        .frame(maxWidth: .infinity, minHeight: 120)
                        .background(p.ground, in: RoundedRectangle(cornerRadius: 8))
                }
            }
            .padding(12)
            .background(p.panel, in: RoundedRectangle(cornerRadius: 10))
            .overlay(RoundedRectangle(cornerRadius: 10).stroke(p.line, lineWidth: 1))

            VStack(alignment: .leading, spacing: 6) {
                Text("DISTRIBUIÇÃO & CERTIFICAÇÃO MACOS (scripts/notarize-and-certify.sh)")
                    .font(.system(size: 11, weight: .bold, design: .monospaced))
                    .foregroundStyle(p.brass)
                Text("• Versão dinâmica via VERSION (v\(state.appVersionString)) e entitlements App Group sincronizados.")
                    .font(.system(size: 10.5))
                    .foregroundStyle(p.ink)
                Text("• Assinatura Developer ID + Hardened Runtime para App + 3 AUv3 (SayrAUv3, SayrRetunerAUv3, SayrResonatorAUv3).")
                    .font(.system(size: 10.5))
                    .foregroundStyle(p.ink)
                Text("• Suporte a --universal (arm64 + x86_64), empacotamento .dmg, xcrun notarytool, stapler e auval completo.")
                    .font(.system(size: 10.5))
                    .foregroundStyle(p.ink)
            }
            .padding(12)
            .background(p.panel, in: RoundedRectangle(cornerRadius: 10))
            .overlay(RoundedRectangle(cornerRadius: 10).stroke(p.line, lineWidth: 1))
        }
    }

    private func sliderRow(label: String, value: Binding<Double>, range: ClosedRange<Double>, valueText: String, p: SayrPalette) -> some View {
        HStack(spacing: 10) {
            Text(label)
                .font(.system(size: 10.5, weight: .medium))
                .foregroundStyle(p.ink)
                .frame(width: 175, alignment: .leading)
            Slider(value: value, in: range)
                .tint(p.brass)
            Text(valueText)
                .font(.system(size: 10, weight: .bold, design: .monospaced))
                .foregroundStyle(p.muted)
                .frame(width: 60, alignment: .trailing)
        }
    }
}
