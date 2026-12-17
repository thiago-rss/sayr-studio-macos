import SwiftUI

struct StudioWorkbenchView: View {
    @ObservedObject var state: StudioState
    var instrumentKind: PortalKind // .oud or .fretlab

    var body: some View {
        let p = state.palette
        let arch = state.architecture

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
                Rectangle().fill(p.line).frame(height: 1)
            }
            .overlay(alignment: .bottom) {
                Rectangle().fill(p.line).frame(height: 1)
            }

            // Tab Content Body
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
                }
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
            .frame(height: 184)
            .background(p.panel.opacity(0.86))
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
                                        .font(.system(size: 11, weight: .bold, design: .serif))
                                        .foregroundStyle(selected ? p.ground : p.brass)
                                    Spacer()
                                    Image(systemName: "speaker.wave.2.fill")
                                        .font(.system(size: 10))
                                        .foregroundStyle(selected ? p.ground : p.muted)
                                }
                                Text(chord.name)
                                    .font(.system(size: 13, weight: .bold, design: .serif))
                                    .foregroundStyle(selected ? p.ground : p.ink)
                                    .lineLimit(1)
                                Text(chord.relSteps24.map { MicrotonalTheory.pitchClassLabel(forQuarterTone: state.rootQ + $0) }.joined(separator: " · "))
                                    .font(.system(size: 10.5, weight: .semibold, design: .monospaced))
                                    .foregroundStyle(selected ? p.ground.opacity(0.9) : p.muted)
                            }
                            .padding(11)
                            .frame(width: 138, height: 104, alignment: .leading)
                            .background(RoundedRectangle(cornerRadius: arch.cardRadius).fill(selected ? p.brass : p.elevated))
                            .overlay(RoundedRectangle(cornerRadius: arch.cardRadius).stroke(selected ? p.brass : p.lineStrong, lineWidth: 1))
                        }
                        .buttonStyle(.plain)
                    }
                }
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
                    .font(.system(size: 13.5, weight: .semibold, design: .serif))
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
                                    .background(RoundedRectangle(cornerRadius: arch.cardRadius).fill(p.elevated))
                                    .overlay(RoundedRectangle(cornerRadius: arch.cardRadius).stroke(p.lineStrong, lineWidth: 1))
                                    .foregroundStyle(p.ink)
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

    // MARK: - Tab 4: Precision String Tuner & Regional Temperament Selector

    private func tunerAndTemperamentPanel(palette p: SayrPalette, arch: SayrArchitecture) -> some View {
        let tuning = instrumentKind == .fretlab ? state.currentGuitarTuning : state.currentOudTuning
        let latest = state.pitchHistory.last
        let cents = latest?.centsDeviation ?? 0.0

        return HStack(spacing: 16) {
            // Left: Open Strings Reference & Live Mic Tuner
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text("AFINADOR POR CORDA · \(tuning.name.uppercased())")
                        .font(.system(size: 9.5, weight: .bold))
                        .tracking(1.3)
                        .foregroundStyle(p.brass)
                    Spacer()
                    Button {
                        state.toggleMic()
                    } label: {
                        Label(state.micListening ? "Mic Ativo" : "Ativar Mic", systemImage: state.micListening ? "mic.fill" : "mic")
                            .font(.system(size: 10.5, weight: .semibold))
                            .padding(.horizontal, 8)
                            .padding(.vertical, 3)
                            .background(Capsule().fill(state.micListening ? p.statusDanger.opacity(0.25) : p.elevated))
                            .overlay(Capsule().stroke(state.micListening ? p.statusDanger : p.lineStrong, lineWidth: 1))
                            .foregroundStyle(p.ink)
                    }
                    .buttonStyle(.plain)
                }

                HStack(spacing: 6) {
                    ForEach(tuning.courses) { course in
                        let hz = MicrotonalTheory.frequencyHz(forQuarterTone: Double(course.openQ), a4Hz: state.a4Hz)
                        Button {
                            if instrumentKind == .fretlab {
                                state.triggerGuitarPluck(stringIndex: course.id, fret: 0, quarterTone: course.openQ)
                            } else {
                                state.triggerOudPluck(courseIndex: course.id, stepQ: 0, quarterTone: course.openQ)
                            }
                        } label: {
                            VStack(spacing: 2) {
                                Text(course.name)
                                    .font(.system(size: 12.5, weight: .bold, design: .serif))
                                    .foregroundStyle(p.ink)
                                Text(String(format: "%.0fHz", hz))
                                    .font(.system(size: 9, design: .monospaced))
                                    .foregroundStyle(p.muted)
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 8)
                            .background(RoundedRectangle(cornerRadius: arch.cardRadius * 0.7).fill(p.elevated))
                            .overlay(RoundedRectangle(cornerRadius: arch.cardRadius * 0.7).stroke(p.lineStrong, lineWidth: 1))
                        }
                        .buttonStyle(.plain)
                    }
                }

                HStack(spacing: 12) {
                    Text("Leitura: \(latest?.noteLabel ?? state.lastPlayedLabel)")
                        .font(.system(size: 12, weight: .bold, design: .monospaced))
                        .foregroundStyle(p.brass)
                    Text(String(format: "%+.1f ¢", cents))
                        .font(.system(size: 12, weight: .bold, design: .monospaced))
                        .foregroundStyle(abs(cents) <= 10 ? p.statusOk : p.micro)
                    Text(String(format: "A4 = %.0f Hz", state.a4Hz))
                        .font(.system(size: 11, design: .monospaced))
                        .foregroundStyle(p.muted)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            Divider().overlay(p.line)

            // Right: 5 Regional Temperament Profiles
            VStack(alignment: .leading, spacing: 7) {
                Text("TEMPERAMENTO & ESCOLA DE ENTONAÇÃO")
                    .font(.system(size: 9.5, weight: .bold))
                    .tracking(1.3)
                    .foregroundStyle(p.micro)

                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 6) {
                        ForEach(TemperamentProfile.allCases) { prof in
                            let active = state.temperament == prof
                            Button {
                                state.selectTemperament(prof)
                            } label: {
                                Text(prof.name)
                                    .font(.system(size: 11, weight: active ? .bold : .medium))
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 6)
                                    .background(RoundedRectangle(cornerRadius: 8).fill(active ? p.micro : p.elevated))
                                    .overlay(RoundedRectangle(cornerRadius: 8).stroke(active ? p.micro : p.line, lineWidth: 1))
                                    .foregroundStyle(active ? Color(hex: 0xFFFDF8) : p.ink)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }

                Text(state.temperament.subtitle)
                    .font(.system(size: 11.5))
                    .foregroundStyle(p.muted)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    // MARK: - Tab 5: Playable Dulab Repertoire & 4-Act Taqsim Coach

    private func repertoireAndTaqsimPanel(palette p: SayrPalette, arch: SayrArchitecture) -> some View {
        let acts = [
            ("1. Istihlal", "Apresente o 1º Jins e firme a tônica."),
            ("2. Ghammaz", "Desenvolva o 2º Jins e faça Intiqal."),
            ("3. Jawab", "Clímax expressivo na oitava aguda."),
            ("4. Qafla", "Descida cadencial de volta ao Qarar.")
        ]

        return HStack(spacing: 14) {
            VStack(alignment: .leading, spacing: 7) {
                Text("REPERTÓRIO EXECUTÁVEL · DULAB, TAQSIM & FUSÃO")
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
                                        .font(.system(size: 12.5, weight: .bold, design: .serif))
                                        .foregroundStyle(isPlaying ? p.ground : p.ink)
                                        .lineLimit(1)
                                    Text(phrase.description)
                                        .font(.system(size: 10))
                                        .foregroundStyle(isPlaying ? p.ground.opacity(0.9) : p.muted)
                                        .lineLimit(2)
                                }
                                .padding(10)
                                .frame(width: 190, height: 96, alignment: .leading)
                                .background(RoundedRectangle(cornerRadius: arch.cardRadius).fill(isPlaying ? p.brass : p.elevated))
                                .overlay(RoundedRectangle(cornerRadius: arch.cardRadius).stroke(isPlaying ? p.brass : p.lineStrong, lineWidth: 1))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            Divider().overlay(p.line)

            VStack(alignment: .leading, spacing: 6) {
                Text("ARCO DO TAQSIM (4 ATOS)")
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
}
