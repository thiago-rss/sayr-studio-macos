import SwiftUI

struct StudioWorkbenchView: View {
    @ObservedObject var state: StudioState
    var instrumentKind: PortalKind // .oud or .fretlab

    var body: some View {
        let p = state.palette
        let arch = state.architecture
        let contentHeight = max(145, state.workbenchHeight - 40)

        VStack(spacing: 0) {
            // Workbench Tab Bar
            HStack(spacing: 6) {
                ForEach(WorkbenchTab.allCases) { tab in
                    let active = state.activeWorkbenchTab == tab
                    Button {
                        state.activeWorkbenchTab = tab
                        if tab == .earTrainer && state.earQuestion == nil {
                            state.nextEarQuestion()
                        }
                    } label: {
                        HStack(spacing: 5) {
                            Image(systemName: tab.icon)
                                .font(.system(size: 11))
                            Text(tab.title)
                                .font(.system(size: 11, weight: active ? .bold : .medium))
                        }
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background(
                            RoundedRectangle(cornerRadius: arch.controlRadius == 999 ? 14 : arch.controlRadius)
                                .fill(active ? p.brass : p.elevated.opacity(0.8))
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: arch.controlRadius == 999 ? 14 : arch.controlRadius)
                                .stroke(active ? p.brass : p.line, lineWidth: 1)
                        )
                        .foregroundStyle(active ? p.ground : p.ink)
                    }
                    .buttonStyle(.plain)
                }

                Spacer()

                if state.highlightedChordId != nil {
                    Button("Limpar Acorde") {
                        state.clearChordHighlight()
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.small)
                }

                Button {
                    withAnimation(.easeInOut(duration: 0.18)) {
                        state.workbenchOpen = false
                    }
                } label: {
                    Image(systemName: "chevron.down")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(p.muted)
                        .padding(5)
                }
                .buttonStyle(.plain)
                .help("Recolher bancada")
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 7)
            .background(p.panel.opacity(0.94))
            .overlay(alignment: .top) {
                SayrPurflingLine(palette: p, height: 1.5, opacity: 0.65)
            }
            .overlay(alignment: .bottom) {
                Rectangle().fill(p.line).frame(height: 1)
            }

            // Tab Content Body (Resizable via Workbench Handle)
            Group {
                switch state.activeWorkbenchTab {
                case .staff:
                    MusicalStaffView(state: state)
                case .chords:
                    chordsPanel(palette: p, arch: arch)
                case .earTrainer:
                    earTrainerPanel(palette: p, arch: arch)
                case .tuner:
                    tunerAndTemperamentPanel(palette: p, arch: arch)
                case .repertoire:
                    repertoireAndTaqsimPanel(palette: p, arch: arch)
                case .motif:
                    motifStudioPanel(palette: p, arch: arch)
                }
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
            .frame(height: contentHeight)
            .background(p.panel.opacity(0.88))
        }
    }

    // MARK: - Tab 2: Modal Chord Builder & Harmony

    private func chordsPanel(palette p: SayrPalette, arch: SayrArchitecture) -> some View {
        let chords = MicrotonalTheory.modalChords(for: state.currentMaqam, rootQ: state.rootQ)
        return VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("HARMONIA MODAL & VOICINGS QUARTAIS · \(state.currentMaqam.name.uppercased()) (\(state.currentRoot.label))")
                    .font(.system(size: 9.5, weight: .bold))
                    .tracking(1.3)
                    .foregroundStyle(p.brass)
                Spacer()
                Text("Clique em um acorde para arpejar e destacar as notas no braço")
                    .font(.system(size: 10.5))
                    .foregroundStyle(p.muted)
            }

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(chords) { chord in
                        let selected = state.highlightedChordId == chord.id
                        Button {
                            state.selectAndPlayChord(chord)
                        } label: {
                            VStack(alignment: .leading, spacing: 5) {
                                HStack {
                                    Text(chord.degreeRoman)
                                        .font(.system(size: 11, weight: .bold, design: arch.headingDesign))
                                        .foregroundStyle(selected ? p.ground : p.brass)
                                    Spacer()
                                    Image(systemName: "speaker.wave.2.fill")
                                        .font(.system(size: 10))
                                        .foregroundStyle(selected ? p.ground : p.muted)
                                }
                                Text(chord.name)
                                    .font(.system(size: 13, weight: .bold, design: arch.headingDesign))
                                    .foregroundStyle(selected ? p.ground : p.ink)
                                    .lineLimit(1)
                                Text(chord.relSteps24.map { MicrotonalTheory.pitchClassLabel(forQuarterTone: state.rootQ + $0) }.joined(separator: " · "))
                                    .font(.system(size: 10.5, weight: .semibold, design: .monospaced))
                                    .foregroundStyle(selected ? p.ground.opacity(0.9) : p.muted)
                            }
                            .padding(11)
                            .frame(width: 142, height: 104, alignment: .leading)
                            .background(selected ? AnyView(RoundedRectangle(cornerRadius: arch.cardRadius).fill(p.brass)) : AnyView(Color.clear))
                            .sayrCardSurface(palette: p, arch: arch, highlighted: selected, showPurfling: !selected)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.vertical, 2)
            }
        }
    }

    // MARK: - Tab 3: Interactive 24-TET Ear Trainer

    private func earTrainerPanel(palette p: SayrPalette, arch: SayrArchitecture) -> some View {
        HStack(spacing: 16) {
            VStack(alignment: .leading, spacing: 8) {
                Text("TREINADOR DE OUVIDO 24-TET")
                    .font(.system(size: 9.5, weight: .bold))
                    .tracking(1.3)
                    .foregroundStyle(p.brass)

                HStack(spacing: 6) {
                    modeButton(id: "maqam", label: "Reconhecer Maqam", palette: p, arch: arch)
                    modeButton(id: "interval", label: "Intervalos 24-TET", palette: p, arch: arch)
                }

                HStack(spacing: 8) {
                    Button {
                        state.replayEarQuestion()
                    } label: {
                        Label("Ouvir Novamente", systemImage: "play.circle.fill")
                            .font(.system(size: 11.5, weight: .bold))
                            .padding(.horizontal, 11)
                            .padding(.vertical, 6)
                            .background(RoundedRectangle(cornerRadius: 8).fill(p.brass))
                            .foregroundStyle(p.ground)
                    }
                    .buttonStyle(.plain)

                    Button("Próxima Questão") {
                        state.nextEarQuestion()
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.small)
                }

                Text("Acertos: \(state.earScore)/\(state.earTotal) · Sequência: \(state.earStreak)")
                    .font(.system(size: 11, weight: .semibold, design: .monospaced))
                    .foregroundStyle(p.muted)

                if let fb = state.earFeedback {
                    Text(fb)
                        .font(.system(size: 11.5, weight: .semibold))
                        .foregroundStyle(fb.hasPrefix("Correto") ? p.statusOk : p.statusWarn)
                }
            }
            .frame(width: 280, alignment: .leading)

            VStack(alignment: .leading, spacing: 8) {
                Text(state.earQuestion?.promptTitle ?? "Clique em 'Ouvir Novamente' para iniciar o desafio")
                    .font(.system(size: 13.5, weight: .semibold, design: arch.headingDesign))
                    .foregroundStyle(p.ink)

                if let q = state.earQuestion {
                    let cols = [GridItem(.flexible()), GridItem(.flexible())]
                    LazyVGrid(columns: cols, spacing: 8) {
                        ForEach(q.options, id: \.id) { opt in
                            Button {
                                state.submitEarAnswer(opt.id)
                            } label: {
                                Text(opt.label)
                                    .font(.system(size: 12, weight: .semibold))
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 10)
                                    .foregroundStyle(p.ink)
                                    .sayrCardSurface(palette: p, arch: arch, highlighted: false, showPurfling: false)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private func modeButton(id: String, label: String, palette p: SayrPalette, arch: SayrArchitecture) -> some View {
        let active = state.earTrainerMode == id
        return Button {
            state.earTrainerMode = id
            state.nextEarQuestion()
        } label: {
            Text(label)
                .font(.system(size: 10.5, weight: active ? .bold : .medium))
                .padding(.horizontal, 9)
                .padding(.vertical, 4)
                .background(RoundedRectangle(cornerRadius: 8).fill(active ? p.micro : p.elevated))
                .foregroundStyle(active ? Color(hex: 0xFFFDF8) : p.ink)
        }
        .buttonStyle(.plain)
    }

    // MARK: - Tab 4: SayrDSP Core Phase 3 Physical Modeling, External IR & HAL Buffer

    private func tunerAndTemperamentPanel(palette p: SayrPalette, arch: SayrArchitecture) -> some View {
        let tuning = instrumentKind == .fretlab ? state.currentGuitarTuning : state.currentOudTuning
        let latest = state.pitchHistory.last
        let cents = latest?.centsDeviation ?? 0.0
        let hw = state.audioHardware

        return HStack(spacing: 14) {
            // Column 1: Open Strings Tuner & Regional Temperament
            VStack(alignment: .leading, spacing: 7) {
                HStack {
                    Text("AFINADOR · \(tuning.name.uppercased())")
                        .font(.system(size: 9.5, weight: .bold))
                        .tracking(1.2)
                        .foregroundStyle(p.brass)
                    Spacer()
                    Button {
                        state.toggleMic()
                    } label: {
                        Label(state.micListening ? "Mic Ativo" : "Mic", systemImage: state.micListening ? "mic.fill" : "mic")
                            .font(.system(size: 10, weight: .semibold))
                            .padding(.horizontal, 7)
                            .padding(.vertical, 2.5)
                            .background(Capsule().fill(state.micListening ? p.statusDanger.opacity(0.25) : p.elevated))
                            .overlay(Capsule().stroke(state.micListening ? p.statusDanger : p.lineStrong, lineWidth: 1))
                            .foregroundStyle(p.ink)
                    }
                    .buttonStyle(.plain)
                }

                HStack(spacing: 5) {
                    ForEach(tuning.courses) { course in
                        let hz = MicrotonalTheory.frequencyHz(forQuarterTone: Double(course.openQ), a4Hz: state.a4Hz)
                        Button {
                            if instrumentKind == .fretlab {
                                state.triggerGuitarPluck(stringIndex: course.id, fret: 0, quarterTone: course.openQ)
                            } else {
                                state.triggerOudPluck(courseIndex: course.id, stepQ: 0, quarterTone: course.openQ)
                            }
                        } label: {
                            VStack(spacing: 1) {
                                Text(course.name)
                                    .font(.system(size: 11.5, weight: .bold, design: arch.headingDesign))
                                    .foregroundStyle(p.ink)
                                Text(String(format: "%.0f", hz))
                                    .font(.system(size: 8.5, design: .monospaced))
                                    .foregroundStyle(p.muted)
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 5)
                            .background(RoundedRectangle(cornerRadius: 6).fill(p.elevated))
                            .overlay(RoundedRectangle(cornerRadius: 6).stroke(p.lineStrong, lineWidth: 1))
                        }
                        .buttonStyle(.plain)
                    }
                }

                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 5) {
                        ForEach(TemperamentProfile.allCases) { prof in
                            let active = state.temperament == prof
                            Button {
                                state.selectTemperament(prof)
                            } label: {
                                Text(prof.name)
                                    .font(.system(size: 10, weight: active ? .bold : .medium))
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 4)
                                    .background(RoundedRectangle(cornerRadius: 6).fill(active ? p.micro : p.elevated))
                                    .overlay(RoundedRectangle(cornerRadius: 6).stroke(active ? p.micro : p.line, lineWidth: 1))
                                    .foregroundStyle(active ? Color(hex: 0xFFFDF8) : p.ink)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }

                HStack(spacing: 10) {
                    Text("Leitura: \(latest?.noteLabel ?? state.lastPlayedLabel)")
                        .font(.system(size: 11, weight: .bold, design: .monospaced))
                        .foregroundStyle(p.brass)
                    Text(String(format: "%+.1f ¢", cents))
                        .font(.system(size: 11, weight: .bold, design: .monospaced))
                        .foregroundStyle(abs(cents) <= 10 ? p.statusOk : p.micro)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            Divider().overlay(p.line)

            // Column 2: SayrDSP Core Physical Modeling
            VStack(alignment: .leading, spacing: 7) {
                Text("MOTOR SAYRDSP CORE · MODELAGEM FÍSICA")
                    .font(.system(size: 9.5, weight: .bold))
                    .tracking(1.2)
                    .foregroundStyle(p.brass)

                HStack(spacing: 5) {
                    ForEach(AcousticTimbre.allCases) { timbre in
                        let active = state.acousticTimbre == timbre
                        Button {
                            state.acousticTimbre = timbre
                            state.syncAcousticModel()
                            state.whisper("Timbre físico: \(timbre.name)")
                        } label: {
                            Text(timbre.shortName)
                                .font(.system(size: 10.5, weight: active ? .bold : .medium))
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 5)
                                .background(RoundedRectangle(cornerRadius: 7).fill(active ? p.brass : p.elevated))
                                .overlay(RoundedRectangle(cornerRadius: 7).stroke(active ? p.brass : p.line, lineWidth: 1))
                                .foregroundStyle(active ? p.ground : p.ink)
                        }
                        .buttonStyle(.plain)
                    }
                }

                HStack(spacing: 8) {
                    Text("Palheta")
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundStyle(p.muted)
                        .frame(width: 44, alignment: .leading)
                    Slider(value: $state.rishaPosition, in: 0...1)
                        .tint(p.brass)
                        .onChange(of: state.rishaPosition) { _, _ in state.syncAcousticModel() }
                    Text(state.rishaPosition < 0.35 ? "Roseta" : (state.rishaPosition > 0.68 ? "Cavalete" : "Centro"))
                        .font(.system(size: 9.5, design: .monospaced))
                        .foregroundStyle(p.ink)
                        .frame(width: 54, alignment: .trailing)
                }

                HStack(spacing: 8) {
                    Text("Caixa IR")
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundStyle(p.muted)
                        .frame(width: 48, alignment: .leading)
                    Slider(value: $state.irMix, in: 0...1)
                        .tint(p.accentBlue)
                        .onChange(of: state.irMix) { _, _ in state.syncAcousticModel() }
                    Text(String(format: "%.0f%%", state.irMix * 100))
                        .font(.system(size: 9.5, design: .monospaced))
                        .foregroundStyle(p.ink)
                        .frame(width: 44, alignment: .trailing)
                }

                HStack(spacing: 8) {
                    Text("Sala")
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundStyle(p.muted)
                        .frame(width: 48, alignment: .leading)
                    Slider(value: $state.roomAmbience, in: 0...0.85)
                        .tint(p.micro)
                        .onChange(of: state.roomAmbience) { _, _ in state.syncAcousticModel() }
                    Text(String(format: "%.0f%%", state.roomAmbience * 100))
                        .font(.system(size: 9.5, design: .monospaced))
                        .foregroundStyle(p.ink)
                        .frame(width: 44, alignment: .trailing)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            Divider().overlay(p.line)

            // Column 3: CoreAudio HAL + External IR Loader + Buffer Selector
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text("COREAUDIO HAL · C++20 vDSP")
                        .font(.system(size: 9, weight: .bold))
                        .tracking(1.1)
                        .foregroundStyle(p.micro)
                    Spacer()
                    Button {
                        state.refreshAudioHardware()
                    } label: {
                        Image(systemName: "arrow.clockwise")
                            .font(.system(size: 10))
                            .foregroundStyle(p.muted)
                    }
                    .buttonStyle(.plain)
                    .help("Atualizar dispositivo CoreAudio")
                }

                Text(hw.deviceName)
                    .font(.system(size: 11.5, weight: .bold, design: arch.headingDesign))
                    .foregroundStyle(p.ink)
                    .lineLimit(1)

                let dsp = state.audio.dspTelemetry()
                Text(String(format: "%.1f kHz · %u fr · %.1f ms · IR %dt", hw.sampleRate / 1000.0, hw.bufferFrames, hw.latencyMs, dsp.irLengthTaps))
                    .font(.system(size: 9.5, weight: .semibold, design: .monospaced))
                    .foregroundStyle(p.brass)

                HStack(spacing: 4) {
                    ForEach([UInt32(64), 128, 256, 512], id: \.self) { size in
                        let active = hw.bufferFrames == size
                        Button {
                            state.setAudioBufferFrames(size)
                        } label: {
                            Text("\(size)")
                                .font(.system(size: 10, weight: active ? .bold : .medium, design: .monospaced))
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 4)
                                .background(RoundedRectangle(cornerRadius: 6).fill(active ? p.micro : p.elevated))
                                .overlay(RoundedRectangle(cornerRadius: 6).stroke(active ? p.micro : p.line, lineWidth: 1))
                                .foregroundStyle(active ? Color(hex: 0xFFFDF8) : p.ink)
                        }
                        .buttonStyle(.plain)
                    }
                }

                HStack(spacing: 5) {
                    Button {
                        state.loadCustomIRPanel()
                    } label: {
                        Label(state.customIRName != nil ? "Trocar IR" : "IR .wav", systemImage: "waveform.badge.plus")
                            .font(.system(size: 9.5, weight: .semibold))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 4)
                            .background(RoundedRectangle(cornerRadius: 6).fill(p.elevated))
                            .overlay(RoundedRectangle(cornerRadius: 6).stroke(p.brass.opacity(0.45), lineWidth: 1))
                            .foregroundStyle(p.ink)
                    }
                    .buttonStyle(.plain)

                    Button {
                        state.mixerSheetOpen = true
                    } label: {
                        Label("Mixer/EQ", systemImage: "slider.vertical.3")
                            .font(.system(size: 9.5, weight: .semibold))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 4)
                            .background(RoundedRectangle(cornerRadius: 6).fill(p.brass.opacity(0.18)))
                            .overlay(RoundedRectangle(cornerRadius: 6).stroke(p.brass.opacity(0.55), lineWidth: 1))
                            .foregroundStyle(p.ink)
                    }
                    .buttonStyle(.plain)
                }
            }
            .frame(width: 232, alignment: .leading)
        }
    }

    // MARK: - Tab 5: Playable Dulab Repertoire & 4-Act Taqsim Coach

    private func repertoireAndTaqsimPanel(palette p: SayrPalette, arch: SayrArchitecture) -> some View {
        let acts = [
            ("1. Abertura", "Apresente o 1º tetracorde e firme a tônica."),
            ("2. Desenvolvimento", "Explore a 5ª (dominante) e realize modulações."),
            ("3. Clímax", "Expanda a frase na oitava aguda."),
            ("4. Cadência", "Descida resolutiva de volta à tônica.")
        ]

        return HStack(spacing: 14) {
            VStack(alignment: .leading, spacing: 7) {
                Text("REPERTÓRIO EXECUTÁVEL · FRASES, IMPROVISAÇÃO & FUSÃO")
                    .font(.system(size: 9.5, weight: .bold))
                    .tracking(1.3)
                    .foregroundStyle(p.brass)

                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(MicrotonalTheory.repertoirePhrases) { phrase in
                            let isPlaying = state.playingPhraseId == phrase.id
                            Button {
                                state.playRepertoirePhrase(phrase)
                            } label: {
                                VStack(alignment: .leading, spacing: 4) {
                                    HStack {
                                        Text(phrase.category.uppercased())
                                            .font(.system(size: 8.5, weight: .bold, design: .monospaced))
                                            .foregroundStyle(isPlaying ? p.ground : p.brass)
                                        Spacer()
                                        Image(systemName: isPlaying ? "waveform" : "play.fill")
                                            .font(.system(size: 10))
                                            .foregroundStyle(isPlaying ? p.ground : p.muted)
                                    }
                                    Text(phrase.title)
                                        .font(.system(size: 12.5, weight: .bold, design: arch.headingDesign))
                                        .foregroundStyle(isPlaying ? p.ground : p.ink)
                                        .lineLimit(1)
                                    Text(phrase.description)
                                        .font(.system(size: 10))
                                        .foregroundStyle(isPlaying ? p.ground.opacity(0.9) : p.muted)
                                        .lineLimit(2)
                                }
                                .padding(10)
                                .frame(width: 192, height: 96, alignment: .leading)
                                .background(isPlaying ? AnyView(RoundedRectangle(cornerRadius: arch.cardRadius).fill(p.brass)) : AnyView(Color.clear))
                                .sayrCardSurface(palette: p, arch: arch, highlighted: isPlaying, showPurfling: !isPlaying)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.vertical, 2)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            Divider().overlay(p.line)

            VStack(alignment: .leading, spacing: 6) {
                Text("ARCO DE IMPROVISAÇÃO (4 FASES)")
                    .font(.system(size: 9.5, weight: .bold))
                    .tracking(1.3)
                    .foregroundStyle(p.micro)

                ForEach(0..<4, id: \.self) { idx in
                    let active = state.taqsimActiveAct == idx
                    Button {
                        state.taqsimActiveAct = idx
                    } label: {
                        HStack(spacing: 6) {
                            Text(acts[idx].0)
                                .font(.system(size: 10.5, weight: .bold))
                                .foregroundStyle(active ? p.brass : p.ink)
                            Text(acts[idx].1)
                                .font(.system(size: 10))
                                .foregroundStyle(p.muted)
                                .lineLimit(1)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(RoundedRectangle(cornerRadius: 6).fill(active ? p.brass.opacity(0.16) : Color.clear))
                    }
                    .buttonStyle(.plain)
                }
            }
            .frame(width: 280, alignment: .leading)
        }
    }

    // MARK: - Tab 6: Motif Studio + MIDI 14-bit + MusicXML 4.0 + Vector PDF / PNG

    private func motifStudioPanel(palette p: SayrPalette, arch: SayrArchitecture) -> some View {
        let durations: [(val: Double, glyph: String)] = [(0.5, "♪"), (1.0, "♩"), (1.5, "♩."), (2.0, "𝅗𝅥")]
        let baseQ = 120 + state.rootQ

        return VStack(alignment: .leading, spacing: 9) {
            HStack(spacing: 8) {
                Text("MOTIF STUDIO · EXPORTAÇÃO MICROTONAL 24-TET")
                    .font(.system(size: 9.5, weight: .bold))
                    .tracking(1.2)
                    .foregroundStyle(p.brass)

                Button {
                    state.motifRecording.toggle()
                    state.whisper(state.motifRecording ? "Captura ativa: toque no braço para gravar notas" : "Captura pausada")
                } label: {
                    HStack(spacing: 4) {
                        Circle().fill(state.motifRecording ? p.statusDanger : p.muted).frame(width: 7, height: 7)
                        Text(state.motifRecording ? "Capturando..." : "Capturar do Braço")
                            .font(.system(size: 10.5, weight: .semibold))
                    }
                    .padding(.horizontal, 9)
                    .padding(.vertical, 4)
                    .background(Capsule().fill(state.motifRecording ? p.statusDanger.opacity(0.22) : p.elevated))
                    .overlay(Capsule().stroke(state.motifRecording ? p.statusDanger : p.lineStrong, lineWidth: 1))
                    .foregroundStyle(p.ink)
                }
                .buttonStyle(.plain)

                HStack(spacing: 3) {
                    ForEach(durations, id: \.val) { d in
                        let active = abs(state.motifStepDuration - d.val) < 0.05
                        Button {
                            state.motifStepDuration = d.val
                        } label: {
                            Text(d.glyph)
                                .font(.system(size: 12, weight: .bold))
                                .frame(width: 26, height: 22)
                                .background(RoundedRectangle(cornerRadius: 6).fill(active ? p.brass : p.elevated))
                                .foregroundStyle(active ? p.ground : p.ink)
                        }
                        .buttonStyle(.plain)
                    }
                }

                Spacer()

                Button {
                    state.playMotif()
                } label: {
                    Label("Tocar", systemImage: "play.fill")
                        .font(.system(size: 10.5, weight: .bold))
                        .padding(.horizontal, 9)
                        .padding(.vertical, 4)
                        .background(RoundedRectangle(cornerRadius: 7).fill(p.brass))
                        .foregroundStyle(p.ground)
                }
                .buttonStyle(.plain)

                Button("Carregar Maqam") { state.loadMotifFromCurrentMaqam() }
                    .buttonStyle(.bordered)
                    .controlSize(.small)
                Button("Desfazer") { state.undoMotifStep() }
                    .buttonStyle(.bordered)
                    .controlSize(.small)
                Button("Limpar") { state.clearMotif() }
                    .buttonStyle(.bordered)
                    .controlSize(.small)
            }

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 6) {
                    if state.motifSteps.isEmpty {
                        Text("Ative 'Capturar do Braço' e clique nas cordas do Oud/Guitarra ou carregue a escala do Maqam atual.")
                            .font(.system(size: 11.5))
                            .foregroundStyle(p.muted)
                            .padding(.vertical, 14)
                    } else {
                        ForEach(Array(state.motifSteps.enumerated()), id: \.element.id) { idx, step in
                            let q = baseQ + step.offsetQ
                            let label = MicrotonalTheory.noteLabel(forQuarterTone: q)
                            let isQuarter = (abs(step.offsetQ) % 2) == 1
                            Button {
                                state.playNote(quarterTone: q, velocity: step.velocity, recordToMotif: false)
                            } label: {
                                VStack(spacing: 2) {
                                    Text("\(idx + 1)")
                                        .font(.system(size: 8.5, design: .monospaced))
                                        .foregroundStyle(p.muted)
                                    Text(label)
                                        .font(.system(size: 12, weight: .bold, design: arch.headingDesign))
                                        .foregroundStyle(isQuarter ? p.micro : p.ink)
                                    Text(step.durationGlyph)
                                        .font(.system(size: 11))
                                        .foregroundStyle(p.brass)
                                }
                                .frame(width: 52, height: 56)
                                .background(RoundedRectangle(cornerRadius: 8).fill(p.elevated))
                                .overlay(RoundedRectangle(cornerRadius: 8).stroke(isQuarter ? p.micro.opacity(0.6) : p.lineStrong, lineWidth: 1))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
            }

            HStack(spacing: 8) {
                Button {
                    state.exportMotifMidiPanel()
                } label: {
                    Label("MIDI 14-bit", systemImage: "pianokeys")
                        .font(.system(size: 10.5, weight: .bold))
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background(RoundedRectangle(cornerRadius: 8).fill(p.brass))
                        .foregroundStyle(p.ground)
                }
                .buttonStyle(.plain)

                Button {
                    state.exportMotifMusicXmlPanel()
                } label: {
                    Label("MusicXML 4.0", systemImage: "doc.text.fill")
                        .font(.system(size: 10.5, weight: .bold))
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background(RoundedRectangle(cornerRadius: 8).fill(p.micro))
                        .foregroundStyle(Color(hex: 0xFFFDF8))
                }
                .buttonStyle(.plain)

                Button {
                    state.exportVectorPDFPanel()
                } label: {
                    Label("PDF Estudo", systemImage: "doc.richtext")
                        .font(.system(size: 10.5, weight: .semibold))
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background(RoundedRectangle(cornerRadius: 8).fill(p.elevated))
                        .overlay(RoundedRectangle(cornerRadius: 8).stroke(p.brass.opacity(0.55), lineWidth: 1))
                        .foregroundStyle(p.ink)
                }
                .buttonStyle(.plain)

                Button {
                    state.exportSnapshotPNGPanel()
                } label: {
                    Label("PNG 2x", systemImage: "photo")
                        .font(.system(size: 10.5, weight: .semibold))
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background(RoundedRectangle(cornerRadius: 8).fill(p.elevated))
                        .overlay(RoundedRectangle(cornerRadius: 8).stroke(p.lineStrong, lineWidth: 1))
                        .foregroundStyle(p.ink)
                }
                .buttonStyle(.plain)

                Spacer()

                Text("\(state.motifSteps.count) nota(s) · Pitch Bend ±2 st · <alter> 24-TET")
                    .font(.system(size: 10, design: .monospaced))
                    .foregroundStyle(p.muted)
            }
        }
    }
}
