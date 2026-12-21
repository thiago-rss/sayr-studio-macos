import SwiftUI
import UniformTypeIdentifiers

/// v42.0 Trilha B1: Rack Unificado de Estúdio — organiza todas as ferramentas avançadas
/// por domínio musical (Acústica, FX & Palco 2D, Looper & Partitura, Arranjador & Cenas,
/// DAW & Vault, Sistema & GPU) sem jargão interno de fases.
// Zero @State macros — todo estado vive em StudioState (@ObservedObject).
public struct SayrUnifiedStudioRackView: View {
    @ObservedObject var state: StudioState

    public init(state: StudioState) {
        self.state = state
    }

    private struct DomainTab: Identifiable {
        let id: Int
        let title: String
        let icon: String
    }

    private static let tabs: [DomainTab] = [
        DomainTab(id: 0, title: "Acústica & Expressão", icon: "waveform.path.ecg"),
        DomainTab(id: 1, title: "FX, Mod & Palco 2D", icon: "slider.horizontal.3"),
        DomainTab(id: 2, title: "Looper & Partitura", icon: "repeat.circle"),
        DomainTab(id: 3, title: "Arranjador & Cenas", icon: "rectangle.stack.badge.play"),
        DomainTab(id: 4, title: "DAW, MIDI & Vault", icon: "puzzlepiece.extension"),
        DomainTab(id: 5, title: "GPU 120 Hz & Sistema", icon: "cpu")
    ]

    public var body: some View {
        let p = state.palette
        VStack(spacing: 0) {
            // Header
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("STUDIO RACK · SAYR STUDIO v\(state.appVersionString)")
                        .font(.system(size: 13, weight: .heavy, design: .monospaced))
                        .foregroundStyle(p.brass)
                    Text("Acústica 4ch · Expressividade · FX & Palco 2D · Looper · Arranjador ao Vivo · DAW & Shared Vault")
                        .font(.system(size: 10.5))
                        .foregroundStyle(p.muted)
                }
                Spacer()
                Button("Modo Palco") {
                    state.showUnifiedStudioRack = false
                    state.showLiveStageDeck = true
                }
                .buttonStyle(.plain)
                .font(.system(size: 10.5, weight: .bold))
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .background(p.accentBlue.opacity(0.18), in: RoundedRectangle(cornerRadius: 6))
                .foregroundStyle(p.accentBlue)
                .overlay(RoundedRectangle(cornerRadius: 6).stroke(p.accentBlue.opacity(0.45), lineWidth: 1))

                Button("Fechar") {
                    state.showUnifiedStudioRack = false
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

            // Domain Tab Bar
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 6) {
                    ForEach(Self.tabs) { tab in
                        let active = state.unifiedStudioRackTab == tab.id
                        Button {
                            state.unifiedStudioRackTab = tab.id
                        } label: {
                            HStack(spacing: 6) {
                                Image(systemName: tab.icon)
                                    .font(.system(size: 10.5, weight: .bold))
                                Text(tab.title)
                                    .font(.system(size: 10.5, weight: active ? .bold : .semibold))
                            }
                            .padding(.horizontal, 11)
                            .padding(.vertical, 6.5)
                            .background(active ? p.brass : p.panel, in: RoundedRectangle(cornerRadius: 6))
                            .foregroundStyle(active ? p.ground : p.ink)
                            .overlay(RoundedRectangle(cornerRadius: 6).stroke(active ? p.brass : p.line, lineWidth: 1))
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 9)
            }
            .background(p.ground)

            Divider().overlay(p.line)

            // Domain Content
            Group {
                switch state.unifiedStudioRackTab {
                case 0:
                    ScrollView {
                        VStack(alignment: .leading, spacing: 14) {
                            acousticsAndExpressionDomain(p: p)
                        }
                        .padding(16)
                    }
                case 1:
                    SayrPhase8LabSheetView(state: state)
                case 2:
                    VStack(spacing: 0) {
                        HStack(spacing: 8) {
                            subPill("Audio Looper Iqa'", active: state.phase9StudioTab == 0, p: p) { state.phase9StudioTab = 0 }
                            subPill("Partitura & Tablatura 24-TET", active: state.phase9StudioTab == 2, p: p) { state.phase9StudioTab = 2 }
                            Spacer()
                        }
                        .padding(.horizontal, 16)
                        .padding(.top, 10)
                        SayrPhase9StudioSheetView(state: state)
                    }
                case 3:
                    ScrollView {
                        VStack(alignment: .leading, spacing: 14) {
                            liveArrangerAndScenesDomain(p: p)
                        }
                        .padding(16)
                    }
                case 4:
                    VStack(spacing: 0) {
                        HStack(spacing: 8) {
                            subPill("DAW Drag & App Group Vault", active: state.phase11StudioTab == 2 && state.phase9StudioTab == 3, p: p) {
                                state.phase11StudioTab = 2
                                state.phase9StudioTab = 3
                            }
                            subPill("MIDI Learn Universal", active: state.phase9StudioTab == 1, p: p) {
                                state.phase9StudioTab = 1
                            }
                            subPill("Preset Vault (.sayrpreset)", active: state.phase9StudioTab == 3 && state.phase11StudioTab != 2, p: p) {
                                state.phase11StudioTab = 0
                                state.phase9StudioTab = 3
                            }
                            Spacer()
                        }
                        .padding(.horizontal, 16)
                        .padding(.top, 10)
                        if state.phase11StudioTab == 2 && state.phase9StudioTab == 3 {
                            SayrPhase11StudioSheetView(state: state)
                        } else {
                            SayrPhase9StudioSheetView(state: state)
                        }
                    }
                default:
                    ScrollView {
                        VStack(alignment: .leading, spacing: 14) {
                            gpuAndSystemDomain(p: p)
                        }
                        .padding(16)
                    }
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(p.ground)
        }
        .frame(minWidth: 820, minHeight: 590)
        .background(p.ground)
    }

    private func subPill(_ title: String, active: Bool, p: SayrPalette, action: @escaping () -> Void) -> some View {
        Button(title, action: action)
            .buttonStyle(.plain)
            .font(.system(size: 10, weight: active ? .bold : .semibold))
            .padding(.horizontal, 10)
            .padding(.vertical, 5)
            .background(active ? p.accentBlue.opacity(0.22) : p.panel, in: Capsule())
            .foregroundStyle(active ? p.accentBlue : p.muted)
            .overlay(Capsule().stroke(active ? p.accentBlue : p.line, lineWidth: 1))
    }

    // MARK: - Domain 0: Acústica, Pré-Amp, Micro-Realismo, Legato/Zahfa/Rash & IR True Stereo 4ch

    private func acousticsAndExpressionDomain(p: SayrPalette) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            // Expressive Articulation (Legato / Zahfa / Rash)
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    Text("ARTICULAÇÃO EXPRESSIVA AO VIVO (LEGATO · ZAHFA · RASH)")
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

                rackSlider(
                    label: "Zahfa Glide (ms)",
                    value: Binding(
                        get: { state.expressiveArticulation.zahfaGlideMs },
                        set: { state.expressiveArticulation.zahfaGlideMs = $0; state.syncExpressiveArticulation() }
                    ),
                    range: 0...400,
                    valueText: "\(Int(state.expressiveArticulation.zahfaGlideMs.rounded())) ms",
                    p: p
                )
                rackSlider(
                    label: "Tremolo Rash · Taxa (Hz)",
                    value: Binding(
                        get: { state.expressiveArticulation.rashTremoloRateHz },
                        set: { state.expressiveArticulation.rashTremoloRateHz = $0; state.syncExpressiveArticulation() }
                    ),
                    range: 4...22,
                    valueText: String(format: "%.1f Hz", state.expressiveArticulation.rashTremoloRateHz),
                    p: p
                )
                rackSlider(
                    label: "Tremolo Rash · Profundidade",
                    value: Binding(
                        get: { state.expressiveArticulation.rashTremoloDepth },
                        set: { state.expressiveArticulation.rashTremoloDepth = $0; state.syncExpressiveArticulation() }
                    ),
                    range: 0...1,
                    valueText: "\(Int((state.expressiveArticulation.rashTremoloDepth * 100).rounded()))%",
                    p: p
                )
                Text("Notas sobrepostas no teclado MIDI/MPE ou na interface disparam Legato contínuo; Aftertouch modula o Tremolo Rash ao vivo.")
                    .font(.system(size: 10))
                    .foregroundStyle(p.muted)
            }
            .padding(12)
            .background(p.panel, in: RoundedRectangle(cornerRadius: 10))
            .overlay(RoundedRectangle(cornerRadius: 10).stroke(p.line, lineWidth: 1))

            // True Stereo 4ch Convolution
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    Text("CONVOLUÇÃO TRUE STEREO 4 CANAIS (LL / LR / RL / RR)")
                        .font(.system(size: 11, weight: .bold, design: .monospaced))
                        .foregroundStyle(p.brass)
                    Spacer()
                    Text("\(state.expressiveArticulation.trueStereoIRName) · \(state.expressiveArticulation.trueStereoIRChannels)ch · \(state.expressiveArticulation.trueStereoIRTaps)t")
                        .font(.system(size: 10, weight: .semibold, design: .monospaced))
                        .foregroundStyle(p.accentBlue)
                }

                HStack(spacing: 8) {
                    irButton("Damasco Cedar Hall 4ch", index: 0, p: p)
                    irButton("Istambul Marble Dome 4ch", index: 1, p: p)
                    irButton("Cairo Intimate Salon 4ch", index: 2, p: p)
                    Button("Importar .WAV / .AIFF...") {
                        state.importTrueStereoIRPanel()
                    }
                    .buttonStyle(.plain)
                    .font(.system(size: 10, weight: .bold))
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(p.accentBlue.opacity(0.18), in: RoundedRectangle(cornerRadius: 6))
                    .foregroundStyle(p.accentBlue)
                    .overlay(RoundedRectangle(cornerRadius: 6).stroke(p.accentBlue.opacity(0.5), lineWidth: 1))
                }
            }
            .padding(12)
            .background(p.panel, in: RoundedRectangle(cornerRadius: 10))
            .overlay(RoundedRectangle(cornerRadius: 10).stroke(p.line, lineWidth: 1))

            // Micro-Realism & Mic/Preamp
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    Text("MICRO-REALISMO ACÚSTICO & PRÉ-AMP / MICROFONE")
                        .font(.system(size: 11, weight: .bold, design: .monospaced))
                        .foregroundStyle(p.brass)
                    Spacer()
                    Picker("Perfil", selection: Binding(
                        get: { state.micPreamp.profile },
                        set: { state.micPreamp.profile = $0; state.syncMicroRealismAndPreamp() }
                    )) {
                        ForEach(SayrMicPreampProfile.allCases) { prof in
                            Text(prof.label).tag(prof)
                        }
                    }
                    .labelsHidden()
                    .frame(width: 170)
                }

                rackSlider(
                    label: "Micro-Realismo (Traste / Unha / Sopro)",
                    value: Binding(
                        get: { state.microRealism.amount },
                        set: { state.microRealism.amount = $0; state.syncMicroRealismAndPreamp() }
                    ),
                    range: 0...1,
                    valueText: "\(Int((state.microRealism.amount * 100).rounded()))%",
                    p: p
                )
                rackSlider(
                    label: "Drive do Pré-Amp",
                    value: Binding(
                        get: { state.micPreamp.drive },
                        set: { state.micPreamp.drive = $0; state.syncMicroRealismAndPreamp() }
                    ),
                    range: 0...1,
                    valueText: "\(Int((state.micPreamp.drive * 100).rounded()))%",
                    p: p
                )
                rackSlider(
                    label: "Cor / Timbre do Microfone",
                    value: Binding(
                        get: { state.micPreamp.color },
                        set: { state.micPreamp.color = $0; state.syncMicroRealismAndPreamp() }
                    ),
                    range: 0...1,
                    valueText: "\(Int((state.micPreamp.color * 100).rounded()))%",
                    p: p
                )
            }
            .padding(12)
            .background(p.panel, in: RoundedRectangle(cornerRadius: 10))
            .overlay(RoundedRectangle(cornerRadius: 10).stroke(p.line, lineWidth: 1))
        }
    }

    // MARK: - Domain 3: Arranjador Timeline ao Vivo & Cenas Sem Clique

    private func liveArrangerAndScenesDomain(p: SayrPalette) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            VStack(alignment: .leading, spacing: 10) {
                HStack(spacing: 8) {
                    Button {
                        state.toggleArrangerPlayback()
                    } label: {
                        HStack(spacing: 6) {
                            Image(systemName: state.arrangerTimeline.isPlaying ? "stop.fill" : "play.fill")
                                .font(.system(size: 10, weight: .bold))
                            Text(state.arrangerTimeline.isPlaying ? "Parar Arranjador" : "Tocar Arranjador ao Vivo")
                                .font(.system(size: 10.5, weight: .bold))
                        }
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6.5)
                        .background(state.arrangerTimeline.isPlaying ? p.statusOk : p.brass, in: RoundedRectangle(cornerRadius: 6))
                        .foregroundStyle(p.ground)
                    }
                    .buttonStyle(.plain)

                    VStack(alignment: .leading, spacing: 1) {
                        Text(state.arrangerTimeline.title)
                            .font(.system(size: 11.5, weight: .bold))
                            .foregroundStyle(p.ink)
                        Text(String(format: "%d seções · %d tempos (~%.1fs @ %d BPM) · Ciclo %d",
                                    state.arrangerTimeline.sections.count,
                                    state.arrangerTimeline.totalBeats,
                                    state.arrangerTimeline.estimatedDurationSec(bpm: state.bpm),
                                    state.bpm,
                                    state.arrangerSectionCycleCounter + 1))
                            .font(.system(size: 9.5, design: .monospaced))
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
                                state.activateArrangerSection(at: idx, triggerSceneRecall: true)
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

                HStack {
                    Button("+ Adicionar Seção Atual") {
                        state.addArrangerSection(kind: .khana)
                    }
                    .buttonStyle(.plain)
                    .font(.system(size: 10, weight: .bold))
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

    // MARK: - Domain 5: Metal GPU 120 Hz ProMotion & Sistema

    private func gpuAndSystemDomain(p: SayrPalette) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("MELOGRAPH GPU PROMOTION (120 HZ METAL SHADER)")
                            .font(.system(size: 11, weight: .bold, design: .monospaced))
                            .foregroundStyle(p.brass)
                        Text(SayrMetalRuntime.shared.isProMotionMelographAvailable
                             ? "Ativo no portal principal do Melograph (melographProMotionFragment)"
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
                        pitchNormY: 0.5,
                        centLockGlow: 0.65,
                        energy: Double(max(state.micInputRms, state.telemetry.rmsLevel)) * 2.5,
                        preferredFPS: state.proMotion120HzEnabled ? 120 : 60,
                        palette: p
                    )
                    .frame(height: 150)
                    .clipShape(RoundedRectangle(cornerRadius: 8))
                    .overlay(RoundedRectangle(cornerRadius: 8).stroke(p.brass.opacity(0.4), lineWidth: 1))
                }
            }
            .padding(12)
            .background(p.panel, in: RoundedRectangle(cornerRadius: 10))
            .overlay(RoundedRectangle(cornerRadius: 10).stroke(p.line, lineWidth: 1))

            VStack(alignment: .leading, spacing: 6) {
                Text("ARQUITETURA NATIVA MACOS & DISTRIBUIÇÃO (v\(state.appVersionString))")
                    .font(.system(size: 11, weight: .bold, design: .monospaced))
                    .foregroundStyle(p.brass)
                Text("• Motor C++20 lock-free compartilhado entre Sayr Studio.app e 3 extensões AUv3 (SayrAUv3, SayrRetunerAUv3, SayrResonatorAUv3).")
                    .font(.system(size: 10.5))
                    .foregroundStyle(p.ink)
                Text("• Paridade AUv3: True Stereo 4ch IR, Expressividade (Legato/Zahfa/Rash) e leitura do App Group Shared Vault.")
                    .font(.system(size: 10.5))
                    .foregroundStyle(p.ink)
                Text("• Pipeline de certificação pronta: scripts/notarize-and-certify.sh (--universal arm64+x86_64, .dmg, notarytool, auval).")
                    .font(.system(size: 10.5))
                    .foregroundStyle(p.ink)
            }
            .padding(12)
            .background(p.panel, in: RoundedRectangle(cornerRadius: 10))
            .overlay(RoundedRectangle(cornerRadius: 10).stroke(p.line, lineWidth: 1))
        }
    }

    private func irButton(_ title: String, index: Int, p: SayrPalette) -> some View {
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

    private func rackSlider(label: String, value: Binding<Double>, range: ClosedRange<Double>, valueText: String, p: SayrPalette) -> some View {
        HStack(spacing: 10) {
            Text(label)
                .font(.system(size: 10.5, weight: .medium))
                .foregroundStyle(p.ink)
                .frame(width: 210, alignment: .leading)
            Slider(value: value, in: range)
                .tint(p.brass)
            Text(valueText)
                .font(.system(size: 10, weight: .bold, design: .monospaced))
                .foregroundStyle(p.muted)
                .frame(width: 60, alignment: .trailing)
        }
    }
}
