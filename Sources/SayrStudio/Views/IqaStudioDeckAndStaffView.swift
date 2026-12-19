import SwiftUI
import AppKit
import UniformTypeIdentifiers

extension IqaPortalView {
    // MARK: - Studio Deck Recolhível (5 Compartimentos Limpos)

    func studioDeckSection(palette p: SayrPalette, arch: SayrArchitecture) -> some View {
        VStack(spacing: 10) {
            // Pílula Flutuante Contextual (Espelho visual do Dock de Oud & FretLab)
            HStack(spacing: 6) {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 5) {
                        ForEach(IqaDeckTab.allCases) { tab in
                            let active = ui.deckTab == tab && ui.deckOpen
                            Button {
                                withAnimation(.spring(response: 0.24, dampingFraction: 0.86)) {
                                    if ui.deckTab == tab && ui.deckOpen {
                                        ui.deckOpen = false
                                    } else {
                                        ui.deckTab = tab
                                        ui.deckOpen = true
                                    }
                                }
                            } label: {
                                HStack(spacing: 5) {
                                    Image(systemName: tab.icon)
                                        .font(.system(size: 10.5, weight: .semibold))
                                    Text(tab.label)
                                        .font(.system(size: 11, weight: active ? .bold : .medium))
                                }
                                .padding(.horizontal, 10)
                                .padding(.vertical, 6)
                                .background(Capsule().fill(active ? p.brass.opacity(0.22) : Color.clear))
                                .overlay(Capsule().stroke(active ? p.brass.opacity(0.55) : Color.clear, lineWidth: 0.9))
                                .foregroundStyle(active ? p.brass : p.ink)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }

                Divider().frame(height: 16).overlay(p.line.opacity(0.45))

                Button {
                    withAnimation(.spring(response: 0.24, dampingFraction: 0.86)) { ui.deckOpen.toggle() }
                } label: {
                    HStack(spacing: 4) {
                        Text("\(state.currentIqa.name) · \(state.bpm)")
                            .font(.system(size: 10.5, weight: .semibold, design: .monospaced))
                            .lineLimit(1)
                        Image(systemName: ui.deckOpen ? "chevron.down" : "chevron.up")
                            .font(.system(size: 9.5, weight: .bold))
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(Capsule().fill(p.elevated.opacity(0.75)))
                    .foregroundStyle(p.muted)
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .sayrSmokeGlass(palette: p, cornerRadius: 999, material: .hudWindow, tintOpacity: p.isLight ? 0.62 : 0.48, shadowRadius: 14)

            if ui.deckOpen {
                Group {
                    switch ui.deckTab {
                    case .catalog:
                        SayrRhythmCatalogBrowser(state: state, showABControls: true, maxListHeight: 220)
                            .padding(14)
                    case .arranger:
                        arrangerDeckPane(palette: p)
                    case .mixer:
                        mixerAndFeelDeckPane(palette: p)
                    case .proExtensions:
                        SayrIqaProExtensionsPanel(state: state)
                            .padding(14)
                    case .practice:
                        IqaPracticeAndLessonsDeckView(state: state)
                            .padding(14)
                    case .custom:
                        IqaCustomBuilderAndSetlistDeckView(state: state)
                            .padding(14)
                    case .looper:
                        MultitrackLooperDeckView(state: state, looper: state.looper)
                            .padding(14)
                    case .export:
                        exportDeckPane(palette: p)
                    }
                }
                .sayrSmokeGlass(palette: p, cornerRadius: arch.cardRadius, material: .hudWindow, tintOpacity: p.isLight ? 0.60 : 0.46, shadowRadius: 12)
                .transition(.opacity.combined(with: .move(edge: .bottom)))
            }
        }
    }

    func arrangerDeckPane(palette p: SayrPalette) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 12) {
                Toggle("Cadeia Estrutural A→B→C→Break", isOn: $state.iqaChainEnabled)
                    .toggleStyle(.switch)
                    .controlSize(.small)
                    .font(.system(size: 11.5, weight: .semibold))
                    .foregroundStyle(p.ink)

                Spacer()

                Picker("Count-in", selection: $state.iqaCountInBars) {
                    Text("Count-in: Off").tag(0)
                    Text("1 Compasso").tag(1)
                    Text("2 Compassos").tag(2)
                }
                .pickerStyle(.menu)
                .frame(width: 140)

                Picker("Ornamento", selection: $state.iqaSubdivisionOrnament) {
                    ForEach(IqaSubdivisionOrnament.allCases) { o in
                        Text(o.label).tag(o)
                    }
                }
                .pickerStyle(.menu)
                .frame(width: 140)
            }

            HStack(spacing: 8) {
                ForEach(Array(state.iqaChainSlots.enumerated()), id: \.element.id) { idx, slot in
                    let isAct = state.iqaChainEnabled && state.transportRunning && (state.iqaChainSlotIndex % max(1, state.iqaChainSlots.count)) == idx
                    VStack(spacing: 6) {
                        HStack {
                            Text(slot.section.badge)
                                .font(.system(size: 12, weight: .bold, design: .serif))
                                .foregroundStyle(isAct ? p.ground : p.brass)
                            Spacer()
                            Text("×\(slot.repeats)")
                                .font(.system(size: 10.5, weight: .bold, design: .monospaced))
                                .foregroundStyle(isAct ? p.ground : p.ink)
                        }
                        HStack(spacing: 6) {
                            Button("-") {
                                state.iqaChainSlots[idx].repeats = max(1, state.iqaChainSlots[idx].repeats - 1)
                            }
                            .buttonStyle(.bordered)
                            .controlSize(.mini)
                            Button("+") {
                                state.iqaChainSlots[idx].repeats = min(8, state.iqaChainSlots[idx].repeats + 1)
                            }
                            .buttonStyle(.bordered)
                            .controlSize(.mini)
                        }
                    }
                    .padding(10)
                    .frame(maxWidth: .infinity)
                    .background(RoundedRectangle(cornerRadius: 10).fill(isAct ? p.brass : p.elevated.opacity(0.75)))
                    .overlay(RoundedRectangle(cornerRadius: 10).stroke(isAct ? p.brass : p.line.opacity(0.45), lineWidth: 1))
                }
            }

            // v37 Loop de Prática Inteligente: Auto-Aceleração Progressiva de BPM + Velocidade de Estudo
            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 12) {
                    Toggle("Auto-Aceleração de BPM", isOn: $state.iqaBpmRampEnabled)
                        .toggleStyle(.switch)
                        .controlSize(.small)
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(p.ink)

                    if state.iqaBpmRampEnabled {
                        HStack(spacing: 4) {
                            Text("+BPM").font(.system(size: 9.5, weight: .bold)).foregroundStyle(p.muted)
                            ForEach([2, 4, 6, 8], id: \.self) { st in
                                SayrPopoverChip("+\(st)", isActive: state.iqaBpmRampStep == st, palette: p) {
                                    state.iqaBpmRampStep = st
                                }
                            }
                        }
                        HStack(spacing: 4) {
                            Text("a cada").font(.system(size: 9.5, weight: .bold)).foregroundStyle(p.muted)
                            ForEach([1, 2, 4], id: \.self) { cyc in
                                SayrPopoverChip("\(cyc)c", isActive: state.iqaBpmRampEveryCycles == cyc, palette: p, accent: p.accentBlue) {
                                    state.iqaBpmRampEveryCycles = cyc
                                }
                            }
                        }
                        HStack(spacing: 6) {
                            Text("Alvo \(state.iqaBpmRampTarget)")
                                .font(.system(size: 10, weight: .bold, design: .monospaced))
                                .foregroundStyle(p.brass)
                            Slider(value: Binding(get: { Double(state.iqaBpmRampTarget) }, set: { state.iqaBpmRampTarget = Int($0) }), in: 60...220, step: 2)
                                .frame(width: 90)
                                .tint(p.brass)
                        }
                    }
                    Spacer()
                }

                HStack(spacing: 8) {
                    Text("VELOCIDADE DE ESTUDO (100% AFINAÇÃO)")
                        .font(.system(size: 9, weight: .bold))
                        .tracking(1.0)
                        .foregroundStyle(p.muted)
                    ForEach([0.50, 0.65, 0.75, 0.85, 1.00], id: \.self) { spd in
                        SayrPopoverChip("\(Int(round(spd * 100)))%", isActive: abs(state.practiceSpeedFactor - spd) < 0.02, palette: p, accent: p.micro) {
                            state.practiceSpeedFactor = spd
                            state.whisper("Velocidade de Estudo: \(Int(round(spd * 100)))% (afinação preservada)")
                        }
                    }
                    Spacer()
                }
            }
            .padding(10)
            .sayrElevatedGlassCard(palette: p, arch: state.architecture, accent: state.iqaBpmRampEnabled ? p.brass : nil, isHighlighted: state.iqaBpmRampEnabled)
        }
        .padding(14)
    }

    func mixerAndFeelDeckPane(palette p: SayrPalette) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 14) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("SOTAQUE REGIONAL")
                        .font(.system(size: 9.5, weight: .bold))
                        .foregroundStyle(p.muted)
                    Picker("Sotaque", selection: $state.iqaRegionalFeel) {
                        ForEach(IqaRegionalFeel.allCases) { feel in
                            Text(feel.label).tag(feel)
                        }
                    }
                    .labelsHidden()
                    .pickerStyle(.menu)
                }
                VStack(alignment: .leading, spacing: 4) {
                    Text("HUMANIZAÇÃO ORGÂNICA (\(Int(state.rhythmHumanize * 100))%)")
                        .font(.system(size: 9.5, weight: .bold))
                        .foregroundStyle(p.muted)
                    Slider(value: $state.rhythmHumanize, in: 0...1.0, step: 0.05)
                        .tint(p.brass)
                        .frame(width: 130)
                        .onChange(of: state.rhythmHumanize) { _, _ in state.syncAcousticModel() }
                }
                Toggle("Auto-Fill (4 ciclos)", isOn: $state.iqaAutoFill)
                    .toggleStyle(.switch)
                    .controlSize(.small)
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(p.ink)
                VStack(alignment: .leading, spacing: 4) {
                    Text("FORMA ESCULTÓRICA DA RODA (16)")
                        .font(.system(size: 9.5, weight: .bold))
                        .foregroundStyle(p.muted)
                    Picker("Escultura", selection: $ui.wheelSculptOverride) {
                        ForEach(sculptForms, id: \.id) { f in
                            Text(f.label).tag(f.id)
                        }
                    }
                    .labelsHidden()
                    .pickerStyle(.menu)
                }
                Spacer()
            }

            HStack(spacing: 16) {
                drumFader("Dum", value: $state.dumGain, color: p.luthier.rootGem, palette: p)
                drumFader("Tak", value: $state.takGain, color: p.micro, palette: p)
                drumFader("Ka", value: $state.kaGain, color: p.brass, palette: p)
                drumFader("Riqq", value: $state.riqqGain, color: p.accentBlue, palette: p)
            }

            Divider().overlay(p.line.opacity(0.4))

            // Seleção expandida de Kits Percussivos (8) + Bateria DrumLab Acoplada
            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 12) {
                    VStack(alignment: .leading, spacing: 3) {
                        Text("KIT PERCUSSIVO (16 TIMBRES)")
                            .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                            .foregroundStyle(p.muted)
                        Picker("Kit", selection: Binding(
                            get: { state.percussionKit },
                            set: { state.percussionKit = $0; state.persistPrefs() }
                        )) {
                            ForEach(PercussionKitProfile.allCases) { kit in
                                Text(kit.label).tag(kit)
                            }
                        }
                        .labelsHidden()
                        .pickerStyle(.menu)
                        .frame(width: 220)
                    }

                    Toggle("Bateria DrumLab Acoplada", isOn: Binding(
                        get: { state.drumLabCoupled },
                        set: { state.drumLabCoupled = $0; state.persistPrefs() }
                    ))
                    .toggleStyle(.switch)
                    .controlSize(.small)
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(state.drumLabCoupled ? p.accentBlue : p.ink)

                    Spacer()

                    Toggle("Overlay Compacto", isOn: Binding(
                        get: { state.iqaOverlayMode == .compact },
                        set: { state.iqaOverlayMode = $0 ? .compact : .off; state.persistPrefs() }
                    ))
                    .toggleStyle(.switch)
                    .controlSize(.small)
                    .font(.system(size: 10.5, weight: .semibold))
                    .foregroundStyle(state.iqaOverlayMode == .compact ? p.brass : p.muted)
                }

                if state.drumLabCoupled {
                    HStack(spacing: 14) {
                        drumFader("DrumLab Master", value: Binding(
                            get: { state.drumLabGain },
                            set: { state.drumLabGain = $0; state.persistPrefs() }
                        ), color: p.accentBlue, palette: p)
                        drumFader("Bumbo (Kick)", value: $state.drumLabKickGain, color: p.luthier.rootGem, palette: p)
                        drumFader("Caixa (Snare)", value: $state.drumLabSnareGain, color: p.brass, palette: p)
                        drumFader("Chimbal (Hat)", value: $state.drumLabHatGain, color: p.micro, palette: p)
                    }
                }
            }
        }
        .padding(14)
    }

    func drumFader(_ label: String, value: Binding<Double>, color: Color, palette p: SayrPalette) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(label).font(.system(size: 11, weight: .bold)).foregroundStyle(color)
                Spacer()
                Text("\(Int(value.wrappedValue * 100))%").font(.system(size: 10, design: .monospaced)).foregroundStyle(p.muted)
            }
            Slider(value: value, in: 0...1.4, step: 0.05)
                .tint(color)
                .onChange(of: value.wrappedValue) { _, _ in state.syncDrumMix() }
        }
    }

    func exportDeckPane(palette p: SayrPalette) -> some View {
        HStack(spacing: 10) {
            Button {
                state.exportIqaMidiPanel()
            } label: {
                Label("Exportar Groove MIDI (Ch 10)", systemImage: "pianokeys")
                    .font(.system(size: 11, weight: .semibold))
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                    .background(RoundedRectangle(cornerRadius: 8).fill(p.brass))
                    .foregroundStyle(p.ground)
            }
            .buttonStyle(.plain)

            Button {
                state.exportIqaStemsPanel()
            } label: {
                Label("Exportar Stems WAV (Dum/Tak/Ka/Riqq)", systemImage: "waveform.path")
                    .font(.system(size: 11, weight: .semibold))
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                    .background(RoundedRectangle(cornerRadius: 8).fill(p.elevated))
                    .overlay(RoundedRectangle(cornerRadius: 8).stroke(p.brass.opacity(0.45), lineWidth: 1))
                    .foregroundStyle(p.ink)
            }
            .buttonStyle(.plain)

            Button {
                state.exportMultitrackSessionPanel()
            } label: {
                Label("Sessão 4 Pistas WAV", systemImage: "square.stack.3d.up")
                    .font(.system(size: 11, weight: .semibold))
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                    .background(RoundedRectangle(cornerRadius: 8).fill(p.elevated))
                    .overlay(RoundedRectangle(cornerRadius: 8).stroke(p.line.opacity(0.5), lineWidth: 1))
                    .foregroundStyle(p.ink)
            }
            .buttonStyle(.plain)

            Button {
                state.exportCompleteMixAndStemsWav24Panel()
            } label: {
                Label("Mix Master + Stems 24-bit", systemImage: "waveform.badge.plus")
                    .font(.system(size: 11, weight: .semibold))
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                    .background(RoundedRectangle(cornerRadius: 8).fill(p.accentBlue.opacity(0.18)))
                    .overlay(RoundedRectangle(cornerRadius: 8).stroke(p.accentBlue.opacity(0.55), lineWidth: 1))
                    .foregroundStyle(p.ink)
            }
            .buttonStyle(.plain)

            Button {
                state.exportStudioSessionMidiPanel()
            } label: {
                Label("Sessão MIDI (SMF-1)", systemImage: "music.note.list")
                    .font(.system(size: 11, weight: .semibold))
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                    .background(RoundedRectangle(cornerRadius: 8).fill(p.micro.opacity(0.20)))
                    .overlay(RoundedRectangle(cornerRadius: 8).stroke(p.micro.opacity(0.55), lineWidth: 1))
                    .foregroundStyle(p.ink)
            }
            .buttonStyle(.plain)

            // Drag-and-drop nativo macOS direto para DAW (Logic, Ableton, Reaper)
            if let midiURL = state.makeDraggableIqaMidiURL() {
                Label("Arrastar MIDI → DAW", systemImage: "hand.draw")
                    .font(.system(size: 11, weight: .bold))
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                    .background(RoundedRectangle(cornerRadius: 8).fill(p.accentBlue.opacity(0.18)))
                    .overlay(RoundedRectangle(cornerRadius: 8).stroke(p.accentBlue.opacity(0.55), lineWidth: 1))
                    .foregroundStyle(p.accentBlue)
                    .draggable(midiURL)
                    .help("Arraste diretamente para sua DAW para importar o ciclo rítmico em .mid")
            }

            Spacer()
        }
        .padding(14)
    }


    // MARK: - Pauta Rítmica v2 (Beaming, Anel 2 Polirrítmico & Exportação PDF/MusicXML)

    func rhythmicStaffView(beats: [IqaBeatKind], iqa: IqaPattern, palette p: SayrPalette) -> some View {
        let polyCount: Int = { switch state.iqaPolyrhythmLayer { case 1, 2: return max(2, beats.count / 2); case 3: return 3; default: return 0 } }()
        return VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 8) {
                Label("Pauta Rítmica · \(iqa.meterLabel)", systemImage: "music.note.list")
                    .font(.system(size: 10.5, weight: .bold, design: .monospaced))
                    .foregroundStyle(p.brass)
                if polyCount > 0 {
                    Text("ANEL 2: \(polyCount)x")
                        .font(.system(size: 8.5, weight: .bold, design: .monospaced))
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(Capsule().fill(p.accentBlue.opacity(0.20)))
                        .foregroundStyle(p.accentBlue)
                }
                Spacer()
                Text("TAK (sup) · KA (meio) · DUM (inf)")
                    .font(.system(size: 9.5))
                    .foregroundStyle(p.muted)
                Button {
                    exportRhythmicStaffMusicXML(beats: beats, iqa: iqa)
                } label: {
                    Label("XML", systemImage: "doc.text")
                        .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                        .padding(.horizontal, 7)
                        .padding(.vertical, 3)
                        .background(Capsule().fill(p.elevated))
                        .foregroundStyle(p.ink)
                }
                .buttonStyle(.plain)
                Button {
                    exportRhythmicStaffPDF(beats: beats, iqa: iqa)
                } label: {
                    Label("PDF", systemImage: "arrow.down.doc")
                        .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                        .padding(.horizontal, 7)
                        .padding(.vertical, 3)
                        .background(Capsule().fill(p.brass.opacity(0.22)))
                        .foregroundStyle(p.brass)
                }
                .buttonStyle(.plain)
            }

            ZStack(alignment: .leading) {
                // 3 linhas horizontais da pauta percussiva (+ linha superior de polirritmia se ativa)
                VStack(spacing: 14) {
                    if polyCount > 0 {
                        Rectangle().fill(p.accentBlue.opacity(0.38)).frame(height: 0.8)
                    }
                    Rectangle().fill(p.line.opacity(0.55)).frame(height: 0.9)
                    Rectangle().fill(p.line.opacity(0.55)).frame(height: 0.9)
                    Rectangle().fill(p.line.opacity(0.55)).frame(height: 0.9)
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 14)

                HStack(spacing: 0) {
                    // Clave percussiva || + fórmula de compasso
                    HStack(spacing: 6) {
                        HStack(spacing: 2.5) {
                            RoundedRectangle(cornerRadius: 1).fill(p.ink.opacity(0.85)).frame(width: 2.5, height: 22)
                            RoundedRectangle(cornerRadius: 1).fill(p.ink.opacity(0.85)).frame(width: 2.5, height: 22)
                        }
                        Text(iqa.meterLabel)
                            .font(.system(size: 11, weight: .bold, design: .monospaced))
                            .foregroundStyle(p.brass)
                    }
                    .padding(.leading, 12)
                    .padding(.trailing, 10)

                    ForEach(Array(beats.enumerated()), id: \.offset) { idx, beat in
                        let isNow = state.transportRunning && state.currentIqaStep == idx
                        let groupSize = (beats.count % 4 == 0) ? 4 : 2
                        let inBeamGroup = (beat != .rest)
                        let hasNextInBeam = inBeamGroup && ((idx + 1) % groupSize != 0) && (idx + 1 < beats.count) && (beats[idx + 1] != .rest)
                        let isPolyHit = polyCount > 0 && ((idx * polyCount) % max(1, beats.count) < polyCount)
                        HStack(spacing: 0) {
                            if idx > 0 && idx % groupSize == 0 {
                                Rectangle()
                                    .fill(p.line.opacity(0.65))
                                    .frame(width: 1, height: polyCount > 0 ? 48 : 36)
                            }
                            Button {
                                state.cycleIqaBeat(at: idx)
                            } label: {
                                VStack(spacing: 2) {
                                    if polyCount > 0 {
                                        Image(systemName: isPolyHit ? "diamond.fill" : "circle")
                                            .font(.system(size: isPolyHit ? 6.5 : 4.5))
                                            .foregroundStyle(isPolyHit ? p.accentBlue : p.muted.opacity(0.35))
                                            .frame(height: 11)
                                    }
                                    ZStack {
                                        if isNow {
                                            RoundedRectangle(cornerRadius: 6)
                                                .fill(p.brass.opacity(0.22))
                                                .frame(width: 26, height: 42)
                                        }
                                        // Barra horizontal de ligadura (Beaming) no topo das hastes
                                        if hasNextInBeam {
                                            Rectangle()
                                                .fill(p.ink.opacity(0.70))
                                                .frame(height: 2.2)
                                                .offset(x: 12, y: -17)
                                        }
                                        switch beat {
                                        case .dum:
                                            ZStack {
                                                Rectangle().fill(p.ink.opacity(0.65)).frame(width: 1.2, height: 26).offset(x: 4.5, y: -4)
                                                Circle().fill(p.luthier.rootGem).frame(width: 10, height: 10).offset(y: 10)
                                            }
                                            .frame(height: 38)
                                        case .tak:
                                            ZStack {
                                                Rectangle().fill(p.ink.opacity(0.65)).frame(width: 1.2, height: 14).offset(x: 4.0, y: -11)
                                                Rectangle()
                                                    .fill(p.micro)
                                                    .frame(width: 8.5, height: 8.5)
                                                    .rotationEffect(.degrees(45))
                                                    .offset(y: -4)
                                            }
                                            .frame(height: 38)
                                        case .ka:
                                            ZStack {
                                                Rectangle().fill(p.ink.opacity(0.65)).frame(width: 1.2, height: 19).offset(x: 4.0, y: -8)
                                                Image(systemName: "xmark")
                                                    .font(.system(size: 10, weight: .bold))
                                                    .foregroundStyle(p.brass)
                                                    .offset(y: 2)
                                            }
                                            .frame(height: 38)
                                        case .rest:
                                            Text("𝄾")
                                                .font(.system(size: 13, weight: .medium))
                                                .foregroundStyle(p.muted.opacity(0.65))
                                                .frame(height: 38)
                                        }
                                    }
                                    Text("\(idx + 1)")
                                        .font(.system(size: 8.5, weight: isNow ? .bold : .medium, design: .monospaced))
                                        .foregroundStyle(isNow ? p.brass : p.muted.opacity(0.75))
                                }
                                .frame(maxWidth: .infinity)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
                .padding(.vertical, 6)
                .padding(.trailing, 10)
            }
            .background(RoundedRectangle(cornerRadius: 12).fill(p.panel.opacity(p.isLight ? 0.78 : 0.56)))
            .overlay(RoundedRectangle(cornerRadius: 12).stroke(p.line.opacity(0.45), lineWidth: 0.9))
        }
    }

    func exportRhythmicStaffMusicXML(beats: [IqaBeatKind], iqa: IqaPattern) {
        var xml = """
        <?xml version="1.0" encoding="UTF-8"?>
        <score-partwise version="3.1">
          <work><work-title>\(iqa.name) (\(iqa.meterLabel)) — Sayr Iqa' Studio</work-title></work>
          <part-list><score-part id="P1"><part-name>Percussão Iqa'</part-name></score-part></part-list>
          <part id="P1">
            <measure number="1">
              <attributes>
                <divisions>2</divisions>
                <time><beats>\(max(1, beats.count))</beats><beat-type>8</beat-type></time>
                <clef><sign>percussion</sign><line>2</line></clef>
              </attributes>
        """
        for beat in beats {
            switch beat {
            case .dum:
                xml += "      <note><unpitched><display-step>F</display-step><display-octave>4</display-octave></unpitched><duration>1</duration><type>eighth</type><lyric><text>Dum</text></lyric></note>\n"
            case .tak:
                xml += "      <note><unpitched><display-step>E</display-step><display-octave>5</display-octave></unpitched><duration>1</duration><type>eighth</type><notehead>diamond</notehead><lyric><text>Tak</text></lyric></note>\n"
            case .ka:
                xml += "      <note><unpitched><display-step>B</display-step><display-octave>4</display-octave></unpitched><duration>1</duration><type>eighth</type><notehead>x</notehead><lyric><text>Ka</text></lyric></note>\n"
            case .rest:
                xml += "      <note><rest/><duration>1</duration><type>eighth</type></note>\n"
            }
        }
        xml += "    </measure>\n  </part>\n</score-partwise>\n"
        let panel = NSSavePanel()
        panel.nameFieldStringValue = "Sayr-Iqa-\(iqa.id).musicxml"
        panel.allowedContentTypes = [.xml]
        if panel.runModal() == .OK, let url = panel.url {
            try? xml.write(to: url, atomically: true, encoding: .utf8)
            state.whisper("Pauta rítmica exportada: \(url.lastPathComponent)")
        }
    }

    func exportRhythmicStaffPDF(beats: [IqaBeatKind], iqa: IqaPattern) {
        let pageRect = CGRect(x: 0, y: 0, width: 792, height: 320)
        let data = NSMutableData()
        guard let consumer = CGDataConsumer(data: data as CFMutableData),
              let pdfCtx = CGContext(consumer: consumer, mediaBox: nil, nil) else { return }
        var box = pageRect
        pdfCtx.beginPage(mediaBox: &box)
        let nsCtx = NSGraphicsContext(cgContext: pdfCtx, flipped: false)
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = nsCtx
        let titleAttrs: [NSAttributedString.Key: Any] = [.font: NSFont.boldSystemFont(ofSize: 18), .foregroundColor: NSColor.black]
        let subAttrs: [NSAttributedString.Key: Any] = [.font: NSFont.monospacedSystemFont(ofSize: 11, weight: .medium), .foregroundColor: NSColor.darkGray]
        NSString(string: "Sayr Iqa' Studio — \(iqa.name) (\(iqa.meterLabel))").draw(at: CGPoint(x: 42, y: 268), withAttributes: titleAttrs)
        NSString(string: "\(iqa.region) · \(state.bpm) BPM · \(state.percussionKit.label)").draw(at: CGPoint(x: 42, y: 248), withAttributes: subAttrs)
        pdfCtx.setStrokeColor(NSColor.darkGray.cgColor)
        pdfCtx.setLineWidth(1.0)
        for l in 0..<3 {
            let y = CGFloat(130 + l * 22)
            pdfCtx.move(to: CGPoint(x: 42, y: y))
            pdfCtx.addLine(to: CGPoint(x: 750, y: y))
            pdfCtx.strokePath()
        }
        let count = max(1, beats.count)
        let stepW = CGFloat(660) / CGFloat(count)
        for (idx, beat) in beats.enumerated() {
            let x = 76 + CGFloat(idx) * stepW
            let label: String
            let y: CGFloat
            switch beat {
            case .dum: label = "D"; y = 130
            case .tak: label = "T"; y = 174
            case .ka: label = "K"; y = 152
            case .rest: label = "·"; y = 152
            }
            if beat != .rest {
                pdfCtx.setFillColor(beat == .dum ? NSColor.systemRed.cgColor : (beat == .tak ? NSColor.systemIndigo.cgColor : NSColor.systemOrange.cgColor))
                pdfCtx.fillEllipse(in: CGRect(x: x - 6, y: y - 6, width: 12, height: 12))
                pdfCtx.move(to: CGPoint(x: x + 6, y: y))
                pdfCtx.addLine(to: CGPoint(x: x + 6, y: 204))
                pdfCtx.strokePath()
            }
            NSString(string: "\(idx + 1):\(label)").draw(at: CGPoint(x: x - 10, y: 98), withAttributes: subAttrs)
        }
        NSGraphicsContext.restoreGraphicsState()
        pdfCtx.endPage()
        pdfCtx.closePDF()
        let panel = NSSavePanel()
        panel.nameFieldStringValue = "Sayr-Iqa-\(iqa.id).pdf"
        panel.allowedContentTypes = [.pdf]
        if panel.runModal() == .OK, let url = panel.url {
            try? (data as Data).write(to: url, options: .atomic)
            state.whisper("Partitura PDF salva: \(url.lastPathComponent)")
        }
    }

}

// MARK: - v30.0 Multitrack Looper 4x Deck View (Reusable across Iqa' & Workbench)

struct MultitrackLooperDeckView: View {
    @ObservedObject var state: StudioState
    @ObservedObject var looper: MultitrackLooperEngine

    var body: some View {
        let p = state.palette
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 10) {
                Button {
                    looper.isLooping.toggle()
                    if looper.isLooping && !state.transportRunning { state.startTransport() }
                } label: {
                    Label(looper.isLooping ? "Looper Ativo" : "Ativar Looper", systemImage: looper.isLooping ? "repeat.circle.fill" : "repeat.circle")
                        .font(.system(size: 11, weight: .bold))
                        .padding(.horizontal, 11)
                        .padding(.vertical, 6)
                        .background(Capsule().fill(looper.isLooping ? p.statusOk : p.brass))
                        .foregroundStyle(p.ground)
                }
                .buttonStyle(.plain)

                Toggle("Quantizar ao Compasso 1", isOn: $looper.quantizeToBarStart)
                    .toggleStyle(.switch)
                    .controlSize(.small)
                    .font(.system(size: 10.5))

                Spacer()

                Button {
                    state.exportLooperStemsWav24Panel()
                } label: {
                    Label("Stems 24-bit WAV", systemImage: "waveform.and.magnifyingglass")
                        .font(.system(size: 10.5, weight: .semibold))
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background(Capsule().fill(p.brass.opacity(0.18)))
                        .overlay(Capsule().stroke(p.brass.opacity(0.45), lineWidth: 0.8))
                        .foregroundStyle(p.brass)
                }
                .buttonStyle(.plain)

                Button {
                    state.exportCompleteMixAndStemsWav24Panel()
                } label: {
                    Label("Mix + Stems 24-bit", systemImage: "waveform.badge.plus")
                        .font(.system(size: 10.5, weight: .semibold))
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background(Capsule().fill(p.accentBlue.opacity(0.20)))
                        .overlay(Capsule().stroke(p.accentBlue.opacity(0.55), lineWidth: 0.8))
                        .foregroundStyle(p.ink)
                }
                .buttonStyle(.plain)

                Button {
                    state.exportStudioSessionMidiPanel()
                } label: {
                    Label("Sessão MIDI", systemImage: "music.note.list")
                        .font(.system(size: 10.5, weight: .semibold))
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background(Capsule().fill(p.micro.opacity(0.20)))
                        .overlay(Capsule().stroke(p.micro.opacity(0.55), lineWidth: 0.8))
                        .foregroundStyle(p.ink)
                }
                .buttonStyle(.plain)
                .help("Exportar sessão completa multi-pista (Iqa' + Looper 24-TET) em SMF Format 1")

                if let sessionURL = state.makeDraggableSessionMidiURL() {
                    Label("Sessão → DAW", systemImage: "hand.draw")
                        .font(.system(size: 10.5, weight: .bold))
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background(Capsule().fill(p.brass.opacity(0.18)))
                        .overlay(Capsule().stroke(p.brass.opacity(0.50), lineWidth: 0.8))
                        .foregroundStyle(p.brass)
                        .draggable(sessionURL)
                        .help("Arraste para sua DAW (Logic, Ableton, Reaper) para importar a sessão completa SMF-1")
                }

                Button("Limpar Tudo") { looper.clearAll() }
                    .buttonStyle(.bordered)
                    .controlSize(.mini)
            }

            VStack(spacing: 6) {
                ForEach(Array(looper.tracks.enumerated()), id: \.element.id) { idx, track in
                    HStack(spacing: 7) {
                        Button {
                            looper.toggleArm(trackId: track.id)
                        } label: {
                            Circle()
                                .fill(track.isArmed ? p.statusDanger : p.elevated)
                                .overlay(Circle().stroke(p.statusDanger.opacity(0.75), lineWidth: 1.2))
                                .frame(width: 18, height: 18)
                                .overlay(Text("R").font(.system(size: 8.5, weight: .bold)).foregroundStyle(track.isArmed ? .white : p.statusDanger))
                        }
                        .buttonStyle(.plain)
                        .help("Armar gravação de overdub nesta pista")

                        VStack(alignment: .leading, spacing: 1) {
                            Text(track.name).font(.system(size: 11, weight: .semibold)).foregroundStyle(p.ink)
                            Text("\(track.events.count) notas · \(track.cycleMultiplier)× · \(track.roleBadge)")
                                .font(.system(size: 9.5, design: .monospaced))
                                .foregroundStyle(p.muted)
                        }
                        .frame(width: 155, alignment: .leading)

                        // Mini Waveform Visualizer per track
                        HStack(alignment: .bottom, spacing: 2) {
                            ForEach(Array(track.waveformBins.enumerated()), id: \.offset) { bIdx, amp in
                                let isPlayhead = looper.isLooping && (bIdx == Int(Double(looper.activeStep) / Double(max(1, looper.activeCycleSteps)) * 24.0))
                                RoundedRectangle(cornerRadius: 1.5)
                                    .fill(isPlayhead ? p.brass : (track.isMuted ? p.muted.opacity(0.25) : p.micro.opacity(0.78)))
                                    .frame(width: 4, height: max(3, CGFloat(amp) * 22))
                            }
                        }
                        .frame(height: 24)
                        .padding(.horizontal, 6)
                        .background(RoundedRectangle(cornerRadius: 6).fill(p.ground.opacity(0.45)))

                        Button("\(track.cycleMultiplier)×") { looper.cycleTrackLength(trackId: track.id) }
                            .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                            .frame(width: 26, height: 22)
                            .background(RoundedRectangle(cornerRadius: 5).fill(track.cycleMultiplier > 1 ? p.accentBlue.opacity(0.24) : p.elevated))
                            .foregroundStyle(track.cycleMultiplier > 1 ? p.accentBlue : p.muted)
                            .buttonStyle(.plain)
                            .help("Alternar duração da pista entre 1×, 2× e 4× ciclos de Iqa'")

                        Button {
                            state.seedLooperModalOstinato(trackId: track.id)
                        } label: {
                            Image(systemName: "wand.and.stars").font(.system(size: 10)).foregroundStyle(p.brass)
                        }
                        .frame(width: 22, height: 22)
                        .background(RoundedRectangle(cornerRadius: 5).fill(p.brass.opacity(0.16)))
                        .buttonStyle(.plain)
                        .help("Gerar ostinato modal 24-TET sincronizado ao Maqam e Iqa' ativos")

                        Button("-8") { looper.transposeTrack(trackId: track.id, deltaQ: -24) }
                            .font(.system(size: 9, weight: .bold, design: .monospaced))
                            .frame(width: 22, height: 22)
                            .background(RoundedRectangle(cornerRadius: 5).fill(p.elevated))
                            .foregroundStyle(p.muted)
                            .buttonStyle(.plain)
                            .help("Transpor pista 1 oitava abaixo")

                        Button("+8") { looper.transposeTrack(trackId: track.id, deltaQ: 24) }
                            .font(.system(size: 9, weight: .bold, design: .monospaced))
                            .frame(width: 22, height: 22)
                            .background(RoundedRectangle(cornerRadius: 5).fill(p.elevated))
                            .foregroundStyle(p.muted)
                            .buttonStyle(.plain)
                            .help("Transpor pista 1 oitava acima")

                        Button {
                            looper.undoLastOverdub(trackId: track.id)
                        } label: {
                            Image(systemName: "arrow.uturn.backward").font(.system(size: 10))
                                .foregroundStyle(looper.canUndo(trackId: track.id) ? p.ink : p.muted.opacity(0.35))
                        }
                        .frame(width: 22, height: 22)
                        .background(RoundedRectangle(cornerRadius: 5).fill(p.elevated))
                        .disabled(!looper.canUndo(trackId: track.id))
                        .buttonStyle(.plain)
                        .help("Desfazer último overdub ou edição nesta pista")

                        Button("M") { looper.toggleMute(trackId: track.id) }
                            .font(.system(size: 9.5, weight: .bold))
                            .frame(width: 22, height: 22)
                            .background(RoundedRectangle(cornerRadius: 5).fill(track.isMuted ? p.statusDanger.opacity(0.25) : p.elevated))
                            .foregroundStyle(track.isMuted ? p.statusDanger : p.muted)
                            .buttonStyle(.plain)

                        Button("S") { looper.toggleSolo(trackId: track.id) }
                            .font(.system(size: 9.5, weight: .bold))
                            .frame(width: 22, height: 22)
                            .background(RoundedRectangle(cornerRadius: 5).fill(track.isSolo ? p.brass.opacity(0.30) : p.elevated))
                            .foregroundStyle(track.isSolo ? p.brass : p.muted)
                            .buttonStyle(.plain)

                        Slider(value: $looper.tracks[idx].volume, in: 0...1.2)
                            .tint(p.brass)
                            .frame(width: 60)

                        Button {
                            looper.clearTrack(trackId: track.id)
                        } label: {
                            Image(systemName: "trash").font(.system(size: 10)).foregroundStyle(p.muted)
                        }
                        .buttonStyle(.plain)
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(RoundedRectangle(cornerRadius: 9).fill(p.elevated.opacity(0.60)))
                    .overlay(RoundedRectangle(cornerRadius: 9).stroke(track.isArmed ? p.statusDanger.opacity(0.65) : p.line.opacity(0.30), lineWidth: 0.9))
                }
            }
        }
    }
}
