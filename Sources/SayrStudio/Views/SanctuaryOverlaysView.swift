import SwiftUI

extension SanctuaryShellView {

    // MARK: - Master Mini-Mixer, 3-Band EQ & Custom IR Overlay

    func masterMixerOverlay(palette p: SayrPalette, arch: SayrArchitecture) -> some View {
        ZStack {
            Color.black.opacity(p.isLight ? 0.30 : 0.58)
                .ignoresSafeArea()
                .onTapGesture { state.mixerSheetOpen = false }

            ScrollView(.vertical, showsIndicators: false) {
                VStack(alignment: .leading, spacing: 14) {
                    // Header + Telemetry + Audition Triggers
                    HStack(alignment: .center, spacing: 10) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("SAYRDSP CORE · ATELIÊ ACÚSTICO, MIXER & CONVOLUÇÃO vDSP")
                                .font(.system(size: 9, weight: .bold))
                                .tracking(1.5)
                                .foregroundStyle(p.brass)
                            Text("Motor Acústico & Masterização em Tempo Real")
                                .font(.system(size: 18.5, weight: .semibold, design: .serif))
                                .foregroundStyle(p.ink)
                        }
                        Spacer()

                        // Live Audition Buttons right inside DSP Studio
                        Button {
                            state.playSayrPreview()
                        } label: {
                            Label("Ouvir Escala", systemImage: "play.fill")
                                .font(.system(size: 10.5, weight: .semibold))
                                .padding(.horizontal, 11)
                                .padding(.vertical, 6)
                                .background(Capsule().fill(p.brass.opacity(0.20)))
                                .overlay(Capsule().stroke(p.brass.opacity(0.55), lineWidth: 0.9))
                                .foregroundStyle(p.brass)
                        }
                        .buttonStyle(.plain)

                        Button {
                            state.toggleDrone()
                        } label: {
                            Label(state.droneEnabled ? "Drone Ativo" : "Drone", systemImage: state.droneEnabled ? "waveform.circle.fill" : "waveform.circle")
                                .font(.system(size: 10.5, weight: .semibold))
                                .padding(.horizontal, 11)
                                .padding(.vertical, 6)
                                .background(Capsule().fill(state.droneEnabled ? p.micro.opacity(0.22) : p.ink.opacity(0.06)))
                                .overlay(Capsule().stroke(state.droneEnabled ? p.micro.opacity(0.58) : p.ink.opacity(0.12), lineWidth: 0.9))
                                .foregroundStyle(state.droneEnabled ? p.micro : p.muted)
                        }
                        .buttonStyle(.plain)

                        SayrTelemetryMeterPill(telemetry: state.telemetry, palette: p)

                        Button {
                            state.mixerSheetOpen = false
                        } label: {
                            Image(systemName: "xmark")
                                .font(.system(size: 10.5, weight: .bold))
                                .foregroundStyle(p.muted)
                                .frame(width: 28, height: 28)
                                .background(Circle().fill(p.ink.opacity(0.08)))
                        }
                        .buttonStyle(.plain)
                    }

                    // Visualizers Row: Metal GPU Oscilloscope / FFT Spectrum / 2.5D Waterfall + Live 3-Band EQ Curve
                    HStack(spacing: 12) {
                        VStack(alignment: .leading, spacing: 5) {
                            HStack(spacing: 6) {
                                Button {
                                    state.visualizerMode = 0
                                    state.visualizerShowSpectrum = false
                                } label: {
                                    Text("OSCILOSCÓPIO")
                                        .font(.system(size: 8.5, weight: .bold))
                                        .tracking(1.0)
                                        .foregroundStyle(state.visualizerMode == 0 ? p.brass : p.muted)
                                }
                                .buttonStyle(.plain)
                                Text("·").font(.system(size: 9)).foregroundStyle(p.muted.opacity(0.5))
                                Button {
                                    state.visualizerMode = 1
                                    state.visualizerShowSpectrum = true
                                } label: {
                                    Text("ESPECTRO")
                                        .font(.system(size: 8.5, weight: .bold))
                                        .tracking(1.0)
                                        .foregroundStyle(state.visualizerMode == 1 ? p.micro : p.muted)
                                }
                                .buttonStyle(.plain)
                                Text("·").font(.system(size: 9)).foregroundStyle(p.muted.opacity(0.5))
                                Button {
                                    state.visualizerMode = 2
                                    state.visualizerShowSpectrum = true
                                } label: {
                                    Text("WATERFALL")
                                        .font(.system(size: 8.5, weight: .bold))
                                        .tracking(1.0)
                                        .foregroundStyle(state.visualizerMode == 2 ? p.accentBlue : p.muted)
                                }
                                .buttonStyle(.plain)
                                Spacer()
                                Text(String(format: "%d vozes · %.1f%% CPU · %.1fms", state.dspActiveVoices, state.dspCpuLoad, state.audioHardware.latencyMs))
                                    .font(.system(size: 9, weight: .semibold, design: .monospaced))
                                    .foregroundStyle(p.muted)
                            }
                            if state.visualizerMode == 2 {
                                Canvas { ctx, size in
                                    let frames = state.dspSpectrumHistory
                                    guard !frames.isEmpty else { return }
                                    let rows = frames.count
                                    let rowStepY = (size.height - 14) / CGFloat(max(1, rows))
                                    for (rIdx, bins) in frames.enumerated() {
                                        let depth = CGFloat(rIdx) / CGFloat(max(1, rows - 1))
                                        let yBase = 10 + CGFloat(rIdx) * rowStepY
                                        let insetX = (1.0 - depth) * 18.0
                                        let spanW = max(10, size.width - insetX * 2.0)
                                        let stepX = spanW / CGFloat(max(1, bins.count - 1))
                                        var path = Path()
                                        for (i, v) in bins.enumerated() {
                                            let x = insetX + CGFloat(i) * stepX
                                            let lift = CGFloat(max(0.0, min(1.0, v))) * (12.0 + depth * 10.0)
                                            let pt = CGPoint(x: x, y: yBase - lift)
                                            if i == 0 { path.move(to: pt) } else { path.addLine(to: pt) }
                                        }
                                        let strokeColor = depth > 0.72 ? p.brass : (depth > 0.38 ? p.micro : p.accentBlue)
                                        ctx.stroke(path, with: .color(strokeColor.opacity(0.22 + depth * 0.72)), lineWidth: 0.8 + depth * 0.9)
                                    }
                                }
                                .drawingGroup()
                                .frame(height: 76)
                                .background(RoundedRectangle(cornerRadius: 12).fill(p.ground.opacity(p.isLight ? 0.55 : 0.72)))
                                .overlay(RoundedRectangle(cornerRadius: 12).stroke(p.ink.opacity(0.10), lineWidth: 0.8))
                            } else if state.visualizerMode == 1 {
                                Canvas { ctx, size in
                                    let bins = state.dspSpectrum
                                    guard !bins.isEmpty else { return }
                                    let gap: CGFloat = 2.5
                                    let barW = max(2, (size.width - gap * CGFloat(bins.count + 1)) / CGFloat(bins.count))
                                    for (i, val) in bins.enumerated() {
                                        let clamped = CGFloat(max(0.04, min(1.0, val)))
                                        let h = clamped * (size.height - 8)
                                        let x = gap + CGFloat(i) * (barW + gap)
                                        let rect = CGRect(x: x, y: size.height - 4 - h, width: barW, height: h)
                                        let col = i < 10 ? p.brass : (i < 22 ? p.micro : p.accentBlue)
                                        ctx.fill(Path(roundedRect: rect, cornerRadius: 2), with: .color(col.opacity(0.85)))
                                    }
                                }
                                .drawingGroup()
                                .frame(height: 76)
                                .background(RoundedRectangle(cornerRadius: 12).fill(p.ground.opacity(p.isLight ? 0.55 : 0.70)))
                                .overlay(RoundedRectangle(cornerRadius: 12).stroke(p.ink.opacity(0.10), lineWidth: 0.8))
                            } else {
                                SayrLiveOscilloscopeView(samples: state.dspWaveform, peak: state.dspPeakLevel, palette: p)
                                    .frame(height: 76)
                            }
                        }
                        .frame(maxWidth: .infinity)

                        VStack(alignment: .leading, spacing: 5) {
                            HStack {
                                Text("CURVA DE RESPOSTA EQ (30 Hz – 16 kHz)")
                                    .font(.system(size: 8.5, weight: .bold))
                                    .tracking(1.2)
                                    .foregroundStyle(p.accentBlue)
                                Spacer()
                                Text(String(format: "%+.0f / %+.0f / %+.0f dB", state.eqLowDb, state.eqMidDb, state.eqHighDb))
                                    .font(.system(size: 9, weight: .semibold, design: .monospaced))
                                    .foregroundStyle(p.muted)
                            }
                            SayrEQCurveView(lowDb: state.eqLowDb, midDb: state.eqMidDb, highDb: state.eqHighDb, palette: p)
                                .frame(height: 76)
                        }
                        .frame(maxWidth: .infinity)
                    }

                    // Physical Model (Filtered by Active Studio) + Drone Texture (3 Textures)
                    let availableTimbres = state.allowedTimbresForCurrentPortal
                    HStack(alignment: .top, spacing: 12) {
                        VStack(alignment: .leading, spacing: 6) {
                            Text("MODELAGEM FÍSICA (\(availableTimbres.count) \(availableTimbres.count == 1 ? "TIMBRE CARACTERÍSTICO" : "INSTRUMENTOS"))")
                                .font(.system(size: 8.5, weight: .bold))
                                .tracking(1.2)
                                .foregroundStyle(p.brass)
                            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 5), count: min(5, max(1, availableTimbres.count))), spacing: 5) {
                                ForEach(availableTimbres) { timbre in
                                    let active = state.acousticTimbre == timbre
                                    Button {
                                        state.acousticTimbre = timbre
                                        state.syncAcousticModel()
                                        state.whisper("Timbre físico: \(timbre.name)")
                                    } label: {
                                        HStack(spacing: 4) {
                                            Image(systemName: timbre.sfSymbol)
                                                .font(.system(size: 9.5))
                                            Text(timbre.shortName)
                                                .font(.system(size: 10.5, weight: active ? .bold : .medium))
                                                .lineLimit(1)
                                        }
                                        .frame(maxWidth: .infinity)
                                        .padding(.vertical, 6)
                                        .background(Capsule().fill(active ? p.brass.opacity(0.22) : p.ink.opacity(p.isLight ? 0.04 : 0.06)))
                                        .overlay(Capsule().stroke(active ? p.brass.opacity(0.62) : p.ink.opacity(0.10), lineWidth: 0.85))
                                        .foregroundStyle(active ? p.brass : p.muted)
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                        }
                        .frame(maxWidth: .infinity)

                        VStack(alignment: .leading, spacing: 6) {
                            Text("TEXTURA DO DRONE")
                                .font(.system(size: 8.5, weight: .bold))
                                .tracking(1.2)
                                .foregroundStyle(p.micro)
                            HStack(spacing: 5) {
                                ForEach(DroneTimbre.allCases) { dt in
                                    let active = state.droneTimbre == dt
                                    Button {
                                        state.droneTimbre = dt
                                        state.syncAcousticModel()
                                        state.whisper("Drone: \(dt.name)")
                                    } label: {
                                        Text(dt.shortName)
                                            .font(.system(size: 10.5, weight: active ? .bold : .medium))
                                            .frame(maxWidth: .infinity)
                                            .padding(.vertical, 6)
                                            .background(Capsule().fill(active ? p.micro.opacity(0.22) : p.ink.opacity(p.isLight ? 0.04 : 0.06)))
                                            .overlay(Capsule().stroke(active ? p.micro.opacity(0.62) : p.ink.opacity(0.10), lineWidth: 0.85))
                                            .foregroundStyle(active ? p.micro : p.muted)
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                        }
                        .frame(width: 248)
                    }

                    // Master Bus Gains
                    HStack(spacing: 10) {
                        mixerSliderCard(title: "Instrumento", value: $state.instrumentGain, range: 0...1.5, unit: "%", scale: 100, palette: p, arch: arch) {
                            state.syncMixerAndEQ()
                        }
                        mixerSliderCard(title: "Drone (\(state.droneTimbre.shortName))", value: $state.droneBusGain, range: 0...1.5, unit: "%", scale: 100, palette: p, arch: arch) {
                            state.syncMixerAndEQ()
                        }
                        mixerSliderCard(title: "Percussão (Iqa')", value: $state.percussionGain, range: 0...1.5, unit: "%", scale: 100, palette: p, arch: arch) {
                            state.syncMixerAndEQ()
                        }
                    }

                    // Acoustic Resonance & Space Row
                    HStack(spacing: 10) {
                        mixerSliderCard(title: "Cordas Simpáticas", value: $state.sympatheticResonance, range: 0...1.0, unit: "%", scale: 100, palette: p, arch: arch) {
                            state.syncAcousticModel()
                        }
                        mixerSliderCard(title: "Ambiência (Allpass)", value: $state.roomAmbience, range: 0...0.85, unit: "%", scale: 100, palette: p, arch: arch) {
                            state.syncAcousticModel()
                        }
                        mixerSliderCard(title: "Corpo Acústico (IR)", value: $state.irMix, range: 0...1.0, unit: "%", scale: 100, palette: p, arch: arch) {
                            state.syncAcousticModel()
                        }
                    }

                    // v33.0 Hybrid Acoustic Synthesis + AUv3 / Calibration
                    HStack(spacing: 10) {
                        mixerSliderCard(title: "Ataque Híbrido (Palheta)", value: $state.hybridPickAttack, range: 0...1.0, unit: "%", scale: 100, palette: p, arch: arch) {
                            state.syncAcousticModel()
                        }
                        mixerSliderCard(title: "Tampo Modal (3 Placas)", value: $state.hybridBodyResonance, range: 0...1.0, unit: "%", scale: 100, palette: p, arch: arch) {
                            state.syncAcousticModel()
                        }
                        VStack(spacing: 6) {
                            Button {
                                state.mixerSheetOpen = false
                                state.auv3SheetOpen = true
                            } label: {
                                Label("Plugin AUv3 (DAW)", systemImage: "puzzlepiece.extension")
                                    .font(.system(size: 10, weight: .semibold))
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 5)
                                    .background(Capsule().fill(p.brass.opacity(0.18)))
                                    .overlay(Capsule().stroke(p.brass.opacity(0.50), lineWidth: 0.85))
                                    .foregroundStyle(p.brass)
                            }
                            .buttonStyle(.plain)
                            Button {
                                state.mixerSheetOpen = false
                                state.onboardingSheetOpen = true
                            } label: {
                                Label("Calibração CoreAudio", systemImage: "waveform.badge.magnifyingglass")
                                    .font(.system(size: 10, weight: .semibold))
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 5)
                                    .background(Capsule().fill(p.micro.opacity(0.16)))
                                    .overlay(Capsule().stroke(p.micro.opacity(0.45), lineWidth: 0.85))
                                    .foregroundStyle(p.micro)
                            }
                            .buttonStyle(.plain)
                        }
                        .padding(8)
                        .frame(maxWidth: .infinity)
                        .background(RoundedRectangle(cornerRadius: 14).fill(p.ink.opacity(p.isLight ? 0.04 : 0.06)))
                        .overlay(RoundedRectangle(cornerRadius: 14).stroke(p.ink.opacity(0.09), lineWidth: 0.8))
                    }

                    // v19.0 Stereo Stage (SayrDSPKernel v4) + Virtual Takht Ensemble + 4-Ch Multitrack WAV Export
                    HStack(spacing: 10) {
                        mixerSliderCard(title: "Mic (Roseta ↔ Ponte)", value: $state.stereoMicPosition, range: 0...1.0, unit: "%", scale: 100, palette: p, arch: arch) {
                            state.syncAcousticModel()
                        }
                        mixerSliderCard(title: "Largura Estéreo M/S", value: $state.stereoWidth, range: 0...2.0, unit: "%", scale: 100, palette: p, arch: arch) {
                            state.syncAcousticModel()
                        }
                        VStack(alignment: .leading, spacing: 6) {
                            Toggle("Sayr Ensemble", isOn: $state.takhtEnsembleEnabled)
                                .toggleStyle(.switch)
                                .controlSize(.small)
                                .font(.system(size: 10.5, weight: .semibold))
                                .foregroundStyle(p.brass)
                                .accessibilityLabel("Ativar acompanhamento modal Ensemble Takht")
                            Button {
                                state.exportMultitrackSessionPanel()
                            } label: {
                                Label("Exportar 4 Pistas WAV", systemImage: "square.and.arrow.down.on.square")
                                    .font(.system(size: 10, weight: .semibold))
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 5)
                                    .background(Capsule().fill(p.accentBlue.opacity(0.18)))
                                    .overlay(Capsule().stroke(p.accentBlue.opacity(0.50), lineWidth: 0.85))
                                    .foregroundStyle(p.accentBlue)
                            }
                            .buttonStyle(.plain)
                        }
                        .padding(10)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(RoundedRectangle(cornerRadius: 14).fill(p.ink.opacity(p.isLight ? 0.04 : 0.06)))
                        .overlay(RoundedRectangle(cornerRadius: 14).stroke(p.ink.opacity(0.09), lineWidth: 0.8))
                    }

                    // v15.2 Articulation: Double-Course Detuning, Exciter Profile & Rhythm Humanizer
                    HStack(spacing: 10) {
                        mixerSliderCard(title: "Cursos Duplos", value: $state.courseDetuneCents, range: 0...6.0, unit: "¢", scale: 1, palette: p, arch: arch) {
                            state.syncAcousticModel()
                        }
                        mixerSliderCard(title: "Humanizar Iqa'", value: $state.rhythmHumanize, range: 0...1.0, unit: "%", scale: 100, palette: p, arch: arch) {
                            state.syncAcousticModel()
                        }
                        VStack(alignment: .leading, spacing: 5) {
                            Text("EXCITADOR / PALHETA")
                                .font(.system(size: 8.5, weight: .bold))
                                .tracking(0.8)
                                .foregroundStyle(p.muted)
                            Picker("Excitador", selection: Binding(
                                get: { state.exciterProfile },
                                set: { state.exciterProfile = $0; state.syncAcousticModel() }
                            )) {
                                ForEach(ExciterProfile.allCases) { ex in
                                    Text(ex.name).tag(ex)
                                }
                            }
                            .labelsHidden()
                            .frame(maxWidth: .infinity)
                        }
                        .padding(10)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(p.ink.opacity(p.isLight ? 0.04 : 0.06)))
                        .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).stroke(p.ink.opacity(0.10), lineWidth: 0.75))
                    }

                    // v23.0 Expressividade DSP (Vibrato LFO + Portamento) & Compressor Master Soft-Knee + v28.0 MPE / WAV 24-bit
                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            Text("EXPRESSIVIDADE DSP (VIBRATO · PORTAMENTO · COMPRESSOR MASTER)")
                                .font(.system(size: 8.5, weight: .bold))
                                .tracking(1.2)
                                .foregroundStyle(p.brass)
                            Spacer()
                            Text(String(format: "GR: -%.1f dB", state.dspGainReductionDb))
                                .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                                .padding(.horizontal, 8)
                                .padding(.vertical, 2.5)
                                .background(Capsule().fill((state.dspGainReductionDb > 0.5 ? p.micro : p.statusOk).opacity(0.18)))
                                .foregroundStyle(state.dspGainReductionDb > 0.5 ? p.micro : p.statusOk)
                        }
                        HStack(spacing: 10) {
                            mixerSliderCard(title: "Vibrato Taxa", value: $state.vibratoRateHz, range: 0...10.0, unit: " Hz", scale: 1, palette: p, arch: arch) {
                                state.syncAcousticModel()
                            }
                            mixerSliderCard(title: "Vibrato Prof.", value: $state.vibratoDepthCents, range: 0...60.0, unit: "¢", scale: 1, palette: p, arch: arch) {
                                state.syncAcousticModel()
                            }
                            mixerSliderCard(title: "Portamento Glide", value: $state.portamentoGlideMs, range: 0...300.0, unit: " ms", scale: 1, palette: p, arch: arch) {
                                state.syncAcousticModel()
                            }
                        }
                        HStack(spacing: 10) {
                            mixerSliderCard(title: "Comp. Limiar", value: $state.compThresholdDb, range: -36...0, unit: " dB", scale: 1, palette: p, arch: arch) {
                                state.syncAcousticModel()
                            }
                            mixerSliderCard(title: "Comp. Razão", value: $state.compRatio, range: 1...12, unit: ":1", scale: 1, palette: p, arch: arch) {
                                state.syncAcousticModel()
                            }
                            mixerSliderCard(title: "Comp. Makeup", value: $state.compMakeupDb, range: 0...12, unit: " dB", scale: 1, palette: p, arch: arch) {
                                state.syncAcousticModel()
                            }
                        }
                        HStack(spacing: 10) {
                            Text("MIDI MPE PITCH-BEND:")
                                .font(.system(size: 8.5, weight: .bold))
                                .tracking(1.0)
                                .foregroundStyle(p.muted)
                            ForEach([2, 12, 24, 48], id: \.self) { st in
                                let sel = state.midiMpeRangeSemitones == st
                                Button("±\(st)st") {
                                    state.setMidiMpeRange(st)
                                }
                                .font(.system(size: 9.5, weight: sel ? .bold : .medium, design: .monospaced))
                                .padding(.horizontal, 9)
                                .padding(.vertical, 4)
                                .background(Capsule().fill(sel ? p.brass.opacity(0.24) : p.ink.opacity(0.06)))
                                .overlay(Capsule().stroke(sel ? p.brass.opacity(0.65) : p.ink.opacity(0.12), lineWidth: 0.8))
                                .foregroundStyle(sel ? p.brass : p.muted)
                                .buttonStyle(.plain)
                            }
                            Spacer()
                            Button {
                                state.exportActiveSequenceWav24Panel()
                            } label: {
                                Label("Exportar WAV 24-bit Estéreo", systemImage: "waveform.badge.plus")
                                    .font(.system(size: 10, weight: .semibold))
                                    .padding(.horizontal, 11)
                                    .padding(.vertical, 5)
                                    .background(Capsule().fill(p.accentBlue.opacity(0.18)))
                                    .overlay(Capsule().stroke(p.accentBlue.opacity(0.55), lineWidth: 0.85))
                                    .foregroundStyle(p.accentBlue)
                            }
                            .buttonStyle(.plain)
                        }
                    }

                    // 3-Band EQ + Acoustic Presets
                    VStack(alignment: .leading, spacing: 8) {
                        HStack(spacing: 6) {
                            Text("EQUALIZADOR MASTER 3 BANDAS (C++20 BIQUAD)")
                                .font(.system(size: 8.5, weight: .bold))
                                .tracking(1.3)
                                .foregroundStyle(p.accentBlue)
                            Spacer()
                            ForEach([
                                ("flat", "Flat"),
                                ("oud_warm", "Oud Quente"),
                                ("qanun_bright", "Brilho Qanun"),
                                ("intimate_room", "Sala Íntima")
                            ], id: \.0) { preset in
                                Button(preset.1) {
                                    state.applyAcousticPreset(preset.0)
                                }
                                .font(.system(size: 9.5, weight: .semibold))
                                .padding(.horizontal, 9)
                                .padding(.vertical, 3.5)
                                .background(Capsule().fill(p.ink.opacity(p.isLight ? 0.05 : 0.08)))
                                .overlay(Capsule().stroke(p.ink.opacity(0.12), lineWidth: 0.7))
                                .foregroundStyle(p.ink)
                                .buttonStyle(.plain)
                            }
                        }
                        HStack(spacing: 10) {
                            mixerSliderCard(title: "Graves (140 Hz)", value: $state.eqLowDb, range: -12...12, unit: " dB", scale: 1, palette: p, arch: arch) {
                                state.syncMixerAndEQ()
                            }
                            mixerSliderCard(title: "Médios (1.1 kHz)", value: $state.eqMidDb, range: -12...12, unit: " dB", scale: 1, palette: p, arch: arch) {
                                state.syncMixerAndEQ()
                            }
                            mixerSliderCard(title: "Agudos (4.8 kHz)", value: $state.eqHighDb, range: -12...12, unit: " dB", scale: 1, palette: p, arch: arch) {
                                state.syncMixerAndEQ()
                            }
                        }
                    }

                    // vDSP IR Convolution Strip (5 Curated Presets up to 2048t + External .wav up to 8192t)
                    VStack(alignment: .leading, spacing: 8) {
                        HStack(spacing: 10) {
                            VStack(alignment: .leading, spacing: 3) {
                                Text("CONVOLUÇÃO DE CORPO ACÚSTICO (vDSP · ATÉ 8192 TAPS)")
                                    .font(.system(size: 8.5, weight: .bold))
                                    .tracking(1.3)
                                    .foregroundStyle(p.micro)
                                Text(state.customIRName.map { "IR Ativo: \($0) · \(state.customIRTaps) taps" }
                                     ?? "IR Interno (\(state.acousticTimbre.name)) · \(state.customIRTaps) taps")
                                    .font(.system(size: 11.5, design: .monospaced))
                                    .foregroundStyle(p.ink)
                            }
                            Spacer()
                            Button("Carregar IR (.wav)...") {
                                state.loadCustomIRPanel()
                            }
                            .font(.system(size: 11, weight: .semibold))
                            .padding(.horizontal, 12)
                            .padding(.vertical, 6)
                            .background(Capsule().fill(p.brass.opacity(0.22)))
                            .overlay(Capsule().stroke(p.brass.opacity(0.55), lineWidth: 0.9))
                            .foregroundStyle(p.brass)
                            .buttonStyle(.plain)
                        }

                        HStack(spacing: 6) {
                            ForEach([
                                (0, "Estúdio Seco"),
                                (1, "Oud Sírio"),
                                (2, "Oud Turco"),
                                (3, "Sala de Câmara"),
                                (4, "Pátio de Pedra")
                            ], id: \.0) { preset in
                                let active = state.selectedIRPresetId == preset.0
                                Button(preset.1) {
                                    state.selectIRPreset(preset.0, name: preset.1)
                                }
                                .font(.system(size: 10, weight: active ? .bold : .medium))
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 5)
                                .background(Capsule().fill(active ? p.micro.opacity(0.22) : p.ink.opacity(p.isLight ? 0.04 : 0.07)))
                                .overlay(Capsule().stroke(active ? p.micro.opacity(0.60) : p.ink.opacity(0.10), lineWidth: 0.8))
                                .foregroundStyle(active ? p.micro : p.muted)
                                .buttonStyle(.plain)
                            }
                        }
                    }
                    .padding(12)
                    .background(RoundedRectangle(cornerRadius: 16).fill(p.ink.opacity(p.isLight ? 0.04 : 0.06)))
                    .overlay(RoundedRectangle(cornerRadius: 16).stroke(p.ink.opacity(0.10), lineWidth: 0.8))
                }
            }
            .padding(22)
            .frame(minWidth: 600, idealWidth: 780, maxWidth: 960)
            .frame(maxHeight: 650)
            .sayrSmokeGlass(
                palette: p,
                cornerRadius: 24,
                material: .hudWindow,
                tintOpacity: p.isLight ? 0.76 : 0.70,
                borderAccent: p.brass.opacity(0.32),
                shadowRadius: 32
            )
        }
    }

    private func mixerSliderCard(
        title: String,
        value: Binding<Double>,
        range: ClosedRange<Double>,
        unit: String,
        scale: Double,
        palette p: SayrPalette,
        arch: SayrArchitecture,
        onChange: @escaping () -> Void
    ) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(title)
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(p.ink)
                Spacer()
                Text(String(format: "%.0f%@", value.wrappedValue * scale, unit))
                    .font(.system(size: 10.5, weight: .bold, design: .monospaced))
                    .foregroundStyle(p.brass)
            }
            Slider(value: value, in: range)
                .tint(p.brass)
                .onChange(of: value.wrappedValue) { _, _ in onChange() }
        }
        .padding(11)
        .frame(maxWidth: .infinity)
        .background(RoundedRectangle(cornerRadius: 14).fill(p.ink.opacity(p.isLight ? 0.04 : 0.06)))
        .overlay(RoundedRectangle(cornerRadius: 14).stroke(p.ink.opacity(0.09), lineWidth: 0.8))
    }

    // MARK: - Command Mirror Overlay (⌘K)

    func commandMirrorOverlay(palette p: SayrPalette, arch: SayrArchitecture) -> some View {
        let q = state.cmdQuery.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()

        return ZStack {
            Color.black.opacity(p.isLight ? 0.30 : 0.58)
                .ignoresSafeArea()
                .onTapGesture { state.commandMirrorOpen = false }

            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Text("PALETA DE COMANDOS")
                        .font(.system(size: 9.5, weight: .bold))
                        .tracking(1.6)
                        .foregroundStyle(p.brass)
                    Spacer()
                    Button {
                        state.commandMirrorOpen = false
                    } label: {
                        Image(systemName: "xmark")
                            .font(.system(size: 10, weight: .bold))
                            .foregroundStyle(p.muted)
                            .frame(width: 26, height: 26)
                            .background(Circle().fill(p.ink.opacity(0.08)))
                    }
                    .buttonStyle(.plain)
                }

                TextField("Buscar estúdio, fluxo dividido, maqam, tema, mixer ou PDF...", text: $state.cmdQuery)
                    .textFieldStyle(.plain)
                    .font(.system(size: 13))
                    .foregroundStyle(p.ink)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                    .background(Capsule().fill(p.ink.opacity(p.isLight ? 0.05 : 0.08)))
                    .overlay(Capsule().stroke(p.ink.opacity(0.12), lineWidth: 0.9))

                ScrollView {
                    VStack(alignment: .leading, spacing: 4) {
                        if q.isEmpty || "cenas presets salvar carregar".contains(q) {
                            cmdRow(title: "Cenas de Estudo (\(state.scenes.count) salvas)", tag: "CENAS", palette: p) {
                                state.commandMirrorOpen = false
                                state.scenesSheetOpen = true
                            }
                        }
                        if q.isEmpty || "palco vamps setlists pedal afinacoes".contains(q) {
                            cmdRow(title: "Palco: Vamps, Setlists, Pedal Mãos-Livres & Afinações", tag: "PALCO", palette: p) {
                                state.commandMirrorOpen = false
                                state.stageWorkflowSheetOpen = true
                            }
                        }
                        if q.isEmpty || "sala aula classroom vault repertorio manual ajuda".contains(q) {
                            cmdRow(title: "Sala de Aula, Vault, Repertório (27) & Manual", tag: "SALA", palette: p) {
                                state.commandMirrorOpen = false
                                state.classroomVaultSheetOpen = true
                            }
                        }
                        if q.isEmpty || "osc ble midi bluetooth udp ponte".contains(q) {
                            cmdRow(title: "Ponte OSC UDP & Bluetooth BLE-MIDI", tag: "PONTE", palette: p) {
                                state.commandMirrorOpen = false
                                state.connectivitySheetOpen = true
                            }
                        }
                        if q.isEmpty || "workbook caderno pdf didatico".contains(q) {
                            cmdRow(title: "Exportar Workbook Didático (PDF 2 Páginas)", tag: "EXPORT", palette: p) {
                                state.commandMirrorOpen = false
                                state.exportWorkbookPDFPanel()
                            }
                        }
                        if q.isEmpty || "link url compartilhar sayr".contains(q) {
                            cmdRow(title: "Copiar Link Compartilhável (sayr://)", tag: "LINK", palette: p) {
                                state.commandMirrorOpen = false
                                state.copyShareableURLToClipboard()
                            }
                        }
                        if q.isEmpty || "temas paletas galeria".contains(q) {
                            cmdRow(title: "Galeria de 16 Temas & 4 Arquiteturas", tag: "VISUAL", palette: p) {
                                state.commandMirrorOpen = false
                                state.themeGalleryOpen = true
                            }
                        }
                        if q.isEmpty || "mixer eq ir convolucao".contains(q) {
                            cmdRow(title: "Mini-Mixer Master, EQ 3 Bandas & IR Externo (.wav)", tag: "DSP", palette: p) {
                                state.commandMirrorOpen = false
                                state.mixerSheetOpen = true
                            }
                        }
                        if q.isEmpty || "pdf exportar folha".contains(q) {
                            cmdRow(title: "Exportar Folha de Estudo (PDF Vetorial)", tag: "EXPORT", palette: p) {
                                state.commandMirrorOpen = false
                                state.exportVectorPDFPanel()
                            }
                        }
                        if q.isEmpty || "dossies estudo teoria".contains(q) {
                            cmdRow(title: "Abrir Dossiês de Estudo Interativos (\(StudyDossierLibrary.all.count))", tag: "ESTUDO", palette: p) {
                                state.commandMirrorOpen = false
                                state.studyDrawerOpen = true
                            }
                        }
                        if q.isEmpty || "acordes dicionario equivalentes inversoes harmonia".contains(q) {
                            cmdRow(title: "Dicionário de Acordes & Equivalentes (\(MicrotonalTheory.chordsCatalog.count) Acordes · 24-TET)", tag: "HARMONIA", palette: p) {
                                state.commandMirrorOpen = false
                                state.chordDictionaryOpen = true
                            }
                        }
                        if q.isEmpty || "intiqal mapa constelacao modulacao".contains(q) {
                            cmdRow(title: "Mapa Constelação de Modulação (Intiqal)", tag: "MODULAÇÃO", palette: p) {
                                state.commandMirrorOpen = false
                                state.intiqalMapOpen = true
                            }
                        }
                        ForEach(PortalKind.allCases.filter { q.isEmpty || $0.title.lowercased().contains(q) }) { portal in
                            cmdRow(title: portal.title, tag: "ESTÚDIO", palette: p) {
                                state.enterPortal(portal)
                                state.commandMirrorOpen = false
                            }
                        }
                        ForEach(MirrorRitual.presets.filter { q.isEmpty || $0.title.lowercased().contains(q) }) { preset in
                            cmdRow(title: preset.title, tag: "DIVIDIR", palette: p) {
                                state.launchRitual(preset)
                                state.commandMirrorOpen = false
                            }
                        }
                        if q.isEmpty || "iqa overlay compacto oculto ritmo bateria drumlab".contains(q) {
                            cmdRow(title: state.iqaOverlayMode == .compact ? "Ocultar Overlay Compacto do Iqa'" : "Mostrar Overlay Compacto do Iqa'", tag: "IQA'", palette: p) {
                                state.iqaOverlayMode = (state.iqaOverlayMode == .compact) ? .off : .compact
                                state.persistPrefs()
                                state.commandMirrorOpen = false
                            }
                        }
                        if q.isEmpty || "palco performance stage zen tela cheia".contains(q) {
                            cmdRow(title: state.zenMode ? "Sair do Modo Palco (Tela Cheia)" : "Ativar Modo Palco (Tela Cheia)", tag: "PALCO", palette: p) {
                                state.zenMode.toggle()
                                state.stagePerformanceMode = state.zenMode
                                state.commandMirrorOpen = false
                            }
                        }
                        if q.isEmpty || "vault sync preset auv3 sincronizar".contains(q) {
                            cmdRow(title: "Sincronizar Preset Vault (Standalone ↔ AUv3)", tag: "VAULT", palette: p) {
                                state.syncSharedPresetVault()
                                state.commandMirrorOpen = false
                            }
                        }
                        if q.isEmpty || "alto contraste wcag aaa acessibilidade".contains(q) {
                            cmdRow(title: state.highContrastEnabled ? "Desativar Alto Contraste (WCAG AAA)" : "Ativar Alto Contraste (WCAG AAA)", tag: "PALCO", palette: p) {
                                state.highContrastEnabled.toggle()
                                state.persistPrefs()
                                state.commandMirrorOpen = false
                                state.whisper(state.highContrastEnabled ? "Alto Contraste WCAG AAA ativo" : "Contraste padrão")
                            }
                        }
                        if q.isEmpty || "zen palco foco tela cheia".contains(q) {
                            cmdRow(title: state.zenMode ? "Sair do Modo Palco / Zen" : "Entrar no Modo Palco / Zen", tag: "PALCO", palette: p) {
                                state.zenMode.toggle()
                                state.commandMirrorOpen = false
                            }
                        }
                        if q.isEmpty || "wav 24 bit audio exportar".contains(q) {
                            cmdRow(title: "Exportar Sequência em WAV 24-bit Estéreo", tag: "EXPORT", palette: p) {
                                state.commandMirrorOpen = false
                                state.exportActiveSequenceWav24Panel()
                            }
                        }
                        if q.isEmpty || "auv3 daw plugin logic ableton reaper".contains(q) {
                            cmdRow(title: "Integração DAW / Audio Unit v3 (AUv3)", tag: "AUv3", palette: p) {
                                state.commandMirrorOpen = false
                                state.auv3SheetOpen = true
                            }
                        }
                        if q.isEmpty || "looper stems multipista gravador".contains(q) {
                            cmdRow(title: "Exportar Stems WAV 24-bit do Looper (4 Pistas)", tag: "LOOPER", palette: p) {
                                state.commandMirrorOpen = false
                                state.exportLooperStemsWav24Panel()
                            }
                        }
                        if q.isEmpty || "musicxml partitura importar repertorio".contains(q) {
                            cmdRow(title: "Importar Partitura MusicXML 4.0 (24-TET)", tag: "SCORE", palette: p) {
                                state.commandMirrorOpen = false
                                state.importMusicXmlRepertoirePanel()
                            }
                        }
                        if q.isEmpty || "calibracao onboarding audio coreaudio".contains(q) {
                            cmdRow(title: "Assistente de Calibração CoreAudio & Boas-Vindas", tag: "SETUP", palette: p) {
                                state.commandMirrorOpen = false
                                state.onboardingSheetOpen = true
                            }
                        }
                        ForEach(state.allRepertoirePieces.filter { q.isEmpty || $0.title.lowercased().contains(q) || $0.form.lowercased().contains(q) }) { piece in
                            cmdRow(title: "\(piece.title) (\(piece.form))", tag: "REPERTÓRIO", palette: p) {
                                state.loadRepertoirePiece(piece)
                                state.studyDrawerOpen = true
                                state.commandMirrorOpen = false
                            }
                        }
                        ForEach(state.allMaqamat.filter { q.isEmpty || $0.name.lowercased().contains(q) }) { m in
                            cmdRow(title: "Maqam \(m.name)", tag: "ESCALA", palette: p) {
                                state.maqamId = m.id
                                state.commandMirrorOpen = false
                                state.whisper("Maqam \(m.name)")
                            }
                        }
                        ForEach(state.allowedTimbresForCurrentPortal.filter { !q.isEmpty && $0.name.lowercased().contains(q) }) { timbre in
                            cmdRow(title: "Timbre: \(timbre.name)", tag: "TIMBRE", palette: p) {
                                state.acousticTimbre = timbre
                                state.syncAcousticModel()
                                state.commandMirrorOpen = false
                                state.whisper("Timbre físico: \(timbre.name)")
                            }
                        }
                        ForEach(TemperamentProfile.allCases.filter { !q.isEmpty && $0.name.lowercased().contains(q) }) { prof in
                            cmdRow(title: "Temperamento: \(prof.name)", tag: "MICRO", palette: p) {
                                state.selectTemperament(prof)
                                state.commandMirrorOpen = false
                            }
                        }
                        ForEach(MicrotonalTheory.guitarTunings.filter { !q.isEmpty && $0.name.lowercased().contains(q) }.prefix(8)) { tun in
                            cmdRow(title: "FretLab: \(tun.name) (\(tun.stringCount) cordas)", tag: "AFINAÇÃO", palette: p) {
                                state.guitarTuningId = tun.id
                                state.persistPrefs()
                                state.enterPortal(.fretlab)
                                state.commandMirrorOpen = false
                            }
                        }
                        ForEach(SayrPalette.all.filter { !q.isEmpty && $0.fullTitle.lowercased().contains(q) }) { th in
                            cmdRow(title: th.fullTitle, tag: "TEMA", palette: p) {
                                state.selectPalette(th.id)
                                state.commandMirrorOpen = false
                            }
                        }
                    }
                }
                .frame(maxHeight: 300)
            }
            .padding(20)
            .frame(minWidth: 440, idealWidth: 540, maxWidth: 680)
            .sayrSmokeGlass(
                palette: p,
                cornerRadius: 24,
                material: .hudWindow,
                tintOpacity: p.isLight ? 0.74 : 0.68,
                borderAccent: p.brass.opacity(0.32),
                shadowRadius: 32
            )
        }
    }

    private func cmdRow(title: String, tag: String, palette p: SayrPalette, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack {
                Text(title).font(.system(size: 13, weight: .medium)).foregroundStyle(p.ink)
                Spacer()
                Text(tag).font(.system(size: 9, weight: .bold, design: .monospaced)).foregroundStyle(p.brass)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .background(RoundedRectangle(cornerRadius: 10).fill(p.ink.opacity(p.isLight ? 0.04 : 0.06)))
        }
        .buttonStyle(.plain)
    }

    // MARK: - Interactive Intiqal Modulation Constellation Map (v15.3)

    func intiqalConstellationOverlay(palette p: SayrPalette, arch: SayrArchitecture) -> some View {
        let current = state.currentMaqam
        let currentSet = Set(current.steps24.map { (($0 % 24) + 24) % 24 })
        var seenIds = Set<String>([current.id])
        var uniqueNeighbors: [(maqam: MaqamDefinition, shared: Int)] = []
        for candidate in state.allMaqamat {
            guard !seenIds.contains(candidate.id) else { continue }
            seenIds.insert(candidate.id)
            let candSet = Set(candidate.steps24.map { (($0 % 24) + 24) % 24 })
            let overlap = currentSet.intersection(candSet).count
            uniqueNeighbors.append((maqam: candidate, shared: overlap))
        }
        let topNeighbors = Array(
            uniqueNeighbors
                .sorted { $0.shared == $1.shared ? $0.maqam.name < $1.maqam.name : $0.shared > $1.shared }
                .prefix(8)
        )

        return ZStack {
            Color.black.opacity(p.isLight ? 0.30 : 0.62)
                .ignoresSafeArea()
                .onTapGesture { state.intiqalMapOpen = false }

            VStack(alignment: .leading, spacing: 14) {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("MAPA CONSTELAÇÃO DE MODULAÇÃO · INTIQAL 24-TET")
                            .font(.system(size: 9, weight: .bold))
                            .tracking(1.6)
                            .foregroundStyle(p.brass)
                        Text("Pontes harmônicas a partir de \(current.name)")
                            .font(.system(size: 18, weight: .semibold, design: .serif))
                            .foregroundStyle(p.ink)
                    }
                    Spacer()
                    Button {
                        state.intiqalMapOpen = false
                    } label: {
                        Image(systemName: "xmark")
                            .font(.system(size: 10.5, weight: .bold))
                            .foregroundStyle(p.muted)
                            .frame(width: 28, height: 28)
                            .background(Circle().fill(p.ink.opacity(0.08)))
                    }
                    .buttonStyle(.plain)
                }

                GeometryReader { geo in
                    let center = CGPoint(x: geo.size.width * 0.5, y: geo.size.height * 0.5)
                    let radiusX = min(geo.size.width * 0.36, 215)
                    let radiusY = min(geo.size.height * 0.36, 148)

                    ZStack {
                        Canvas { ctx, _ in
                            let ringRect = CGRect(x: center.x - radiusX, y: center.y - radiusY, width: radiusX * 2, height: radiusY * 2)
                            ctx.stroke(Path(ellipseIn: ringRect), with: .color(p.brass.opacity(0.18)), style: StrokeStyle(lineWidth: 1, dash: [4, 5]))
                            for (idx, item) in topNeighbors.enumerated() {
                                let angle = (Double(idx) / Double(max(1, topNeighbors.count))) * (.pi * 2.0) - (.pi * 0.5)
                                let pt = CGPoint(x: center.x + CGFloat(cos(angle)) * radiusX, y: center.y + CGFloat(sin(angle)) * radiusY)
                                var line = Path()
                                line.move(to: center)
                                line.addLine(to: pt)
                                let alpha = 0.18 + Double(min(7, item.shared)) * 0.08
                                ctx.stroke(line, with: .color(p.micro.opacity(alpha)), lineWidth: item.shared >= 6 ? 1.8 : 1.0)
                            }
                        }
                        .drawingGroup()

                        // Center Active Maqam Node
                        VStack(spacing: 3) {
                            Text(current.name)
                                .font(.system(size: 14, weight: .bold, design: .serif))
                                .foregroundStyle(p.ink)
                            Text("\(state.currentRoot.label) · \(current.steps24.count) graus")
                                .font(.system(size: 9.5, weight: .semibold, design: .monospaced))
                                .foregroundStyle(p.brass)
                        }
                        .padding(.horizontal, 16)
                        .padding(.vertical, 10)
                        .background(Capsule().fill(p.brass.opacity(p.isLight ? 0.22 : 0.28)))
                        .overlay(Capsule().stroke(p.brass.opacity(0.75), lineWidth: 1.2))
                        .shadow(color: p.brass.opacity(0.32), radius: 14)
                        .position(center)

                        // Orbiting Modulation Targets
                        ForEach(Array(topNeighbors.enumerated()), id: \.element.maqam.id) { idx, item in
                            let angle = (Double(idx) / Double(max(1, topNeighbors.count))) * (.pi * 2.0) - (.pi * 0.5)
                            let pt = CGPoint(x: center.x + CGFloat(cos(angle)) * radiusX, y: center.y + CGFloat(sin(angle)) * radiusY)
                            Button {
                                state.maqamId = item.maqam.id
                                state.entityMode = .maqam
                                if state.smartDroneFollowModulation && state.droneEnabled {
                                    state.rootQ = item.maqam.traditionalRootQ
                                    state.syncDrone()
                                }
                                let pivotQ = 96 + state.rootQ + item.maqam.ghammazQ
                                state.playNote(quarterTone: pivotQ, velocity: 0.85, recordToMotif: false)
                                state.whisper("Intiqal → \(item.maqam.name) (\(item.shared) graus comuns)")
                            } label: {
                                VStack(spacing: 2) {
                                    Text(item.maqam.name)
                                        .font(.system(size: 11.5, weight: .semibold, design: .serif))
                                        .foregroundStyle(p.ink)
                                        .lineLimit(1)
                                    Text("\(item.shared) comuns · Ghammaz")
                                        .font(.system(size: 8.5, weight: .medium, design: .monospaced))
                                        .foregroundStyle(p.micro)
                                }
                                .padding(.horizontal, 11)
                                .padding(.vertical, 6)
                                .background(Capsule().fill(p.panel.opacity(p.isLight ? 0.88 : 0.82)))
                                .overlay(Capsule().stroke(p.micro.opacity(0.45), lineWidth: 0.9))
                            }
                            .buttonStyle(.plain)
                            .position(pt)
                        }
                    }
                }
                .frame(height: 370)

                HStack {
                    Text("Clique em qualquer satélite para modular (Intiqal) e ouvir a nota pivô (Ghammaz).")
                        .font(.system(size: 11))
                        .foregroundStyle(p.muted)
                    Spacer()
                    Toggle("Drone Segue Intiqal", isOn: $state.smartDroneFollowModulation)
                        .toggleStyle(.switch)
                        .controlSize(.small)
                        .font(.system(size: 10.5, weight: .semibold))
                        .foregroundStyle(p.brass)
                }
            }
            .padding(22)
            .frame(minWidth: 500, idealWidth: 640, maxWidth: 820)
            .sayrSmokeGlass(
                palette: p,
                cornerRadius: 24,
                material: .hudWindow,
                tintOpacity: p.isLight ? 0.78 : 0.72,
                borderAccent: p.brass.opacity(0.35),
                shadowRadius: 34
            )
        }
    }

    // MARK: - Audio Unit v3 (AUv3) DAW Integration & Distribution Diagnostics Modal

    func auv3IntegrationOverlay(palette p: SayrPalette) -> some View {
        let diag = state.collectDistributionDiagnostics()
        return ZStack {
            Color.black.opacity(p.isLight ? 0.30 : 0.60)
                .ignoresSafeArea()
                .onTapGesture { state.auv3SheetOpen = false }

            VStack(alignment: .leading, spacing: 14) {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("SAYR AUDIO LABS · HUB DAW 8 AUv3s & AUDIO-TO-MPE (v\(diag.appVersion))")
                            .font(.system(size: 9, weight: .bold))
                            .tracking(1.6)
                            .foregroundStyle(p.brass)
                        Text("Suíte Completa AUv3 (8 Plugins) & Ponte Instrumento Real ↔ DAW")
                            .font(.system(size: 17.5, weight: .semibold, design: .serif))
                            .foregroundStyle(p.ink)
                    }
                    Spacer()
                    Button {
                        state.auv3SheetOpen = false
                    } label: {
                        Image(systemName: "xmark")
                            .font(.system(size: 10.5, weight: .bold))
                            .foregroundStyle(p.muted)
                            .frame(width: 28, height: 28)
                            .background(Circle().fill(p.ink.opacity(0.08)))
                    }
                    .buttonStyle(.plain)
                }

                VStack(alignment: .leading, spacing: 8) {
                    Text("NÚCLEO MICROTONAL & OUD REAL (4 AUv3s)")
                        .font(.system(size: 8.5, weight: .bold))
                        .tracking(1.1)
                        .foregroundStyle(p.brass)
                    Text("SayrAUv3 (aumu/s24t · 28 modelos físicos) · SayrRetunerAUv3 (aumi/sret · MPE/Scala) · SayrResonatorAUv3 (aufx/sres · IR 4ch) · SayrOudRigAUv3 (aufx/soud · cordas duplas, De-Piezo, Harmonizer 24-TET & Audio-to-MPE).")
                        .font(.system(size: 11))
                        .foregroundStyle(p.muted)
                        .fixedSize(horizontal: false, vertical: true)

                    Text("SAYR DREAM SUITE (4 AUv3s · KERNEL C++20 v4.0)")
                        .font(.system(size: 8.5, weight: .bold))
                        .tracking(1.1)
                        .foregroundStyle(p.micro)
                        .padding(.top, 2)
                    Text("SayrTapeAUv3 (aufx/stpe · Looper/Fita) · SayrBodyAUv3 (aufx/sbdy · Escultor Modal/IR) · SayrKinetixAUv3 (aumi/sknx · Modulador MPE/CC) · SayrOpticAUv3 (aumu/sopt · Sintetizador Aditivo).")
                        .font(.system(size: 11))
                        .foregroundStyle(p.muted)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(12)
                .background(RoundedRectangle(cornerRadius: 14).fill(p.ink.opacity(p.isLight ? 0.04 : 0.06)))
                .overlay(RoundedRectangle(cornerRadius: 14).stroke(p.brass.opacity(0.28), lineWidth: 0.85))

                // Live Distribution & 8-AUv3 Cross-Platform Parity Diagnostics (ADR-003 Fase C)
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Text("DIAGNÓSTICO DO BUNDLE (\(diag.embeddedAUv3Count)/8 AUv3s) & PONTE WEB ↔ MACOS")
                            .font(.system(size: 8.5, weight: .bold))
                            .tracking(1.2)
                            .foregroundStyle(p.micro)
                        Spacer()
                        Text("\(diag.architecture) · \(diag.schemaParityVersion)")
                            .font(.system(size: 9.5, weight: .semibold, design: .monospaced))
                            .foregroundStyle(p.muted)
                    }
                    HStack(spacing: 8) {
                        diagnosticBadge(label: "SayrAUv3", ok: diag.hasEmbeddedInstrumentAUv3, palette: p)
                        diagnosticBadge(label: "Retuner", ok: diag.hasEmbeddedRetunerAUv3, palette: p)
                        diagnosticBadge(label: "Resonator", ok: diag.hasEmbeddedResonatorAUv3, palette: p)
                        diagnosticBadge(label: "OudRig", ok: diag.hasEmbeddedOudRigAUv3, palette: p)
                    }
                    HStack(spacing: 8) {
                        diagnosticBadge(label: "Tape", ok: diag.hasEmbeddedTapeAUv3, palette: p)
                        diagnosticBadge(label: "Body", ok: diag.hasEmbeddedBodyAUv3, palette: p)
                        diagnosticBadge(label: "Kinetix", ok: diag.hasEmbeddedKinetixAUv3, palette: p)
                        diagnosticBadge(label: "Optic", ok: diag.hasEmbeddedOpticAUv3, palette: p)
                        diagnosticBadge(label: "MetalLib", ok: diag.hasCompiledMetalLib, palette: p)
                    }
                    Text("CoreMIDI Virtual MPE: \"Sayr Audio-to-MPE Out\" (±48st) · Formatos: \(diag.documentTypesSupported.map { "." + $0 }.joined(separator: " · "))")
                        .font(.system(size: 10, design: .monospaced))
                        .foregroundStyle(p.muted)
                }
                .padding(11)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(RoundedRectangle(cornerRadius: 12).fill(p.ink.opacity(0.05)))
                .overlay(RoundedRectangle(cornerRadius: 12).stroke(p.ink.opacity(0.10), lineWidth: 0.8))

                HStack(spacing: 8) {
                    Button("Copiar Diagnóstico JSON") {
                        state.copyDiagnosticsJSONToClipboard()
                    }
                    .font(.system(size: 10.5, weight: .semibold))
                    .padding(.horizontal, 11)
                    .padding(.vertical, 6)
                    .background(Capsule().fill(p.ink.opacity(0.08)))
                    .overlay(Capsule().stroke(p.ink.opacity(0.16), lineWidth: 0.85))
                    .foregroundStyle(p.ink)
                    .buttonStyle(.plain)

                    Button("Exportar JSON...") {
                        state.exportDiagnosticsJSONPanel()
                    }
                    .font(.system(size: 10.5, weight: .semibold))
                    .padding(.horizontal, 11)
                    .padding(.vertical, 6)
                    .background(Capsule().fill(p.micro.opacity(0.18)))
                    .overlay(Capsule().stroke(p.micro.opacity(0.50), lineWidth: 0.85))
                    .foregroundStyle(p.micro)
                    .buttonStyle(.plain)

                    Spacer()

                    Button("Sincronizar Estado com DSP") {
                        state.syncAcousticModel()
                        state.syncMixerAndEQ()
                        state.syncSharedPresetVault()
                        state.whisper("Parâmetros DSP & Vault sincronizados com a suíte AUv3")
                    }
                    .font(.system(size: 11, weight: .semibold))
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(Capsule().fill(p.brass.opacity(0.22)))
                    .overlay(Capsule().stroke(p.brass.opacity(0.55), lineWidth: 0.9))
                    .foregroundStyle(p.brass)
                    .buttonStyle(.plain)
                }
            }
            .padding(22)
            .frame(minWidth: 500, idealWidth: 620, maxWidth: 780)
            .sayrSmokeGlass(
                palette: p,
                cornerRadius: 24,
                material: .hudWindow,
                tintOpacity: p.isLight ? 0.78 : 0.72,
                borderAccent: p.brass.opacity(0.35),
                shadowRadius: 34
            )
        }
    }

    private func diagnosticBadge(label: String, ok: Bool, palette p: SayrPalette) -> some View {
        HStack(spacing: 5) {
            Image(systemName: ok ? "checkmark.circle.fill" : "exclamationmark.triangle.fill")
                .font(.system(size: 10.5))
                .foregroundStyle(ok ? p.statusOk : p.statusDanger)
            Text(label)
                .font(.system(size: 10, weight: .semibold, design: .monospaced))
                .foregroundStyle(p.ink)
        }
        .padding(.horizontal, 9)
        .padding(.vertical, 4)
        .background(Capsule().fill((ok ? p.statusOk : p.statusDanger).opacity(0.12)))
        .overlay(Capsule().stroke((ok ? p.statusOk : p.statusDanger).opacity(0.40), lineWidth: 0.8))
    }

    // MARK: - Interactive Onboarding & CoreAudio Calibration Modal

    func onboardingCalibrationOverlay(palette p: SayrPalette) -> some View {
        ZStack {
            Color.black.opacity(p.isLight ? 0.30 : 0.60)
                .ignoresSafeArea()
                .onTapGesture { state.onboardingSheetOpen = false }

            VStack(alignment: .leading, spacing: 14) {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("SAYR STUDIO v\(state.appVersionString) · CALIBRAÇÃO & BOAS-VINDAS")
                            .font(.system(size: 9, weight: .bold))
                            .tracking(1.6)
                            .foregroundStyle(p.micro)
                        Text("Setup Rápido de Áudio, Referência A4 e Estúdio")
                            .font(.system(size: 17.5, weight: .semibold, design: .serif))
                            .foregroundStyle(p.ink)
                    }
                    Spacer()
                    Button {
                        state.onboardingSheetOpen = false
                    } label: {
                        Image(systemName: "xmark")
                            .font(.system(size: 10.5, weight: .bold))
                            .foregroundStyle(p.muted)
                            .frame(width: 28, height: 28)
                            .background(Circle().fill(p.ink.opacity(0.08)))
                    }
                    .buttonStyle(.plain)
                }

                HStack(spacing: 10) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("INTERFACE COREAUDIO")
                            .font(.system(size: 8.5, weight: .bold))
                            .tracking(1.1)
                            .foregroundStyle(p.muted)
                        Text(state.audioHardware.deviceName)
                            .font(.system(size: 12.5, weight: .semibold))
                            .foregroundStyle(p.ink)
                        Text(String(format: "%.0f Hz · %u frames · %.1f ms", state.audioHardware.sampleRate, state.audioHardware.bufferFrames, state.audioHardware.latencyMs))
                            .font(.system(size: 10, design: .monospaced))
                            .foregroundStyle(p.statusOk)
                    }
                    .padding(11)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(RoundedRectangle(cornerRadius: 12).fill(p.ink.opacity(0.05)))

                    VStack(alignment: .leading, spacing: 5) {
                        Text("BUFFER DE BAIXA LATÊNCIA")
                            .font(.system(size: 8.5, weight: .bold))
                            .tracking(1.1)
                            .foregroundStyle(p.muted)
                        HStack(spacing: 5) {
                            ForEach([UInt32(128), 256, 512], id: \.self) { sz in
                                let active = state.audioHardware.bufferFrames == sz
                                Button("\(sz)") {
                                    state.setAudioBufferFrames(sz)
                                }
                                .font(.system(size: 10, weight: active ? .bold : .medium, design: .monospaced))
                                .padding(.horizontal, 9)
                                .padding(.vertical, 5)
                                .background(Capsule().fill(active ? p.brass.opacity(0.24) : p.ink.opacity(0.06)))
                                .overlay(Capsule().stroke(active ? p.brass.opacity(0.6) : p.ink.opacity(0.12), lineWidth: 0.8))
                                .foregroundStyle(active ? p.brass : p.muted)
                                .buttonStyle(.plain)
                            }
                        }
                    }
                    .padding(11)
                    .background(RoundedRectangle(cornerRadius: 12).fill(p.ink.opacity(0.05)))
                }

                HStack(spacing: 10) {
                    Text("DIAPASÃO A4:")
                        .font(.system(size: 9.5, weight: .bold))
                        .foregroundStyle(p.muted)
                    ForEach([415, 432, 440, 442], id: \.self) { hz in
                        let sel = Int(state.a4Hz) == hz
                        Button("\(hz) Hz") {
                            state.a4Hz = Double(hz)
                            state.syncDrone()
                        }
                        .font(.system(size: 10, weight: sel ? .bold : .medium, design: .monospaced))
                        .padding(.horizontal, 9)
                        .padding(.vertical, 4)
                        .background(Capsule().fill(sel ? p.micro.opacity(0.22) : p.ink.opacity(0.06)))
                        .overlay(Capsule().stroke(sel ? p.micro.opacity(0.55) : p.ink.opacity(0.12), lineWidth: 0.8))
                        .foregroundStyle(sel ? p.micro : p.muted)
                        .buttonStyle(.plain)
                    }
                    Spacer()
                    Button("Testar Som (A4)") {
                        state.playNote(quarterTone: 138, velocity: 0.88, recordToMotif: false)
                    }
                    .font(.system(size: 10.5, weight: .semibold))
                    .padding(.horizontal, 11)
                    .padding(.vertical, 5)
                    .background(Capsule().fill(p.brass.opacity(0.20)))
                    .overlay(Capsule().stroke(p.brass.opacity(0.52), lineWidth: 0.85))
                    .foregroundStyle(p.brass)
                    .buttonStyle(.plain)
                }

                // Fase 5: Caminho Inicial de 60s (Instrumento ou Voz Microtonal)
                VStack(alignment: .leading, spacing: 6) {
                    Text("FOCO INICIAL (INSTRUMENTO OU VOZ)")
                        .font(.system(size: 8.5, weight: .bold))
                        .tracking(1.1)
                        .foregroundStyle(p.brass)
                    HStack(spacing: 6) {
                        ForEach([
                            (PortalKind.oud, "Oud (24-TET)", "guitars"),
                            (PortalKind.fretlab, "FretLab (Cordas)", "music.note"),
                            (PortalKind.melograph, "Voz Microtonal", "waveform.and.mic")
                        ], id: \.0) { item in
                            let active = state.activePortal == item.0
                            Button {
                                state.activePortal = item.0
                                if item.0 == .melograph {
                                    state.rightInspectorTab = .vocal
                                }
                            } label: {
                                Label(item.1, systemImage: item.2)
                                    .font(.system(size: 10.5, weight: active ? .bold : .medium))
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 6)
                                    .background(Capsule().fill(active ? p.brass.opacity(0.22) : p.ink.opacity(0.06)))
                                    .overlay(Capsule().stroke(active ? p.brass.opacity(0.60) : p.ink.opacity(0.12), lineWidth: 0.85))
                                    .foregroundStyle(active ? p.brass : p.ink)
                            }
                            .buttonStyle(.plain)
                        }
                    }

                    if state.activePortal == .melograph {
                        HStack(spacing: 4) {
                            Text("REGISTRO:")
                                .font(.system(size: 8.5, weight: .bold, design: .monospaced))
                                .foregroundStyle(p.muted)
                            ForEach(VocalRegister.allCases) { reg in
                                let sel = state.vocalRegister == reg
                                Button(reg.shortLabel) {
                                    state.vocalRegister = reg
                                }
                                .font(.system(size: 9.5, weight: sel ? .bold : .medium))
                                .padding(.horizontal, 7)
                                .padding(.vertical, 3.5)
                                .background(Capsule().fill(sel ? p.micro.opacity(0.22) : p.ink.opacity(0.06)))
                                .overlay(Capsule().stroke(sel ? p.micro.opacity(0.55) : p.ink.opacity(0.10), lineWidth: 0.8))
                                .foregroundStyle(sel ? p.micro : p.muted)
                                .buttonStyle(.plain)
                            }
                        }
                    }
                }
                .padding(10)
                .background(RoundedRectangle(cornerRadius: 12).fill(p.ink.opacity(0.04)))

                HStack {
                    Button("Atualizar Hardware") {
                        state.refreshAudioHardware()
                    }
                    .font(.system(size: 10.5, weight: .medium))
                    .foregroundStyle(p.muted)
                    .buttonStyle(.plain)
                    Spacer()
                    Button("Concluir & Abrir Estúdio") {
                        state.onboardingSheetOpen = false
                        state.enterPortal(state.activePortal)
                        if state.activePortal == .melograph {
                            state.rightInspectorOpen = true
                            state.rightInspectorTab = .vocal
                        }
                        state.whisper("Estúdio pronto · \(state.activePortal.title)")
                    }
                    .font(.system(size: 11.5, weight: .semibold))
                    .padding(.horizontal, 14)
                    .padding(.vertical, 7)
                    .background(Capsule().fill(p.brass))
                    .foregroundStyle(p.ground)
                    .buttonStyle(.plain)
                }
            }
            .padding(22)
            .frame(minWidth: 460, idealWidth: 560, maxWidth: 720)
            .sayrSmokeGlass(
                palette: p,
                cornerRadius: 24,
                material: .hudWindow,
                tintOpacity: p.isLight ? 0.78 : 0.72,
                borderAccent: p.micro.opacity(0.38),
                shadowRadius: 34
            )
        }
    }

    // MARK: - On-Demand Study Scenes Overlay (Unobstructed QWERTY Footer)

    func scenesOverlay(palette p: SayrPalette, arch: SayrArchitecture) -> some View {
        ZStack {
            Color.black.opacity(p.isLight ? 0.30 : 0.60)
                .ignoresSafeArea()
                .onTapGesture { state.scenesSheetOpen = false }

            VStack(alignment: .leading, spacing: 14) {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("CENAS DE ESTUDO · ACESSO SOB DEMANDA")
                            .font(.system(size: 9, weight: .bold))
                            .tracking(1.6)
                            .foregroundStyle(p.brass)
                        Text("Salvar & Carregar Configurações da Suíte")
                            .font(.system(size: 17.5, weight: .semibold, design: .serif))
                            .foregroundStyle(p.ink)
                    }
                    Spacer()
                    Button {
                        state.scenesSheetOpen = false
                    } label: {
                        Image(systemName: "xmark")
                            .font(.system(size: 10.5, weight: .bold))
                            .foregroundStyle(p.muted)
                            .frame(width: 28, height: 28)
                            .background(Circle().fill(p.ink.opacity(0.08)))
                    }
                    .buttonStyle(.plain)
                }

                // On-demand scene creator (only exists while this modal is open)
                HStack(spacing: 8) {
                    TextField("Nome da nova cena (ex.: Rast C · 108 BPM)...", text: $state.newSceneName)
                        .textFieldStyle(.plain)
                        .font(.system(size: 12.5))
                        .foregroundStyle(p.ink)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .background(Capsule().fill(p.ink.opacity(p.isLight ? 0.05 : 0.08)))
                        .overlay(Capsule().stroke(p.ink.opacity(0.14), lineWidth: 0.9))
                        .onSubmit {
                            state.saveCurrentScene(named: state.newSceneName)
                            state.newSceneName = ""
                        }

                    Button {
                        state.saveCurrentScene(named: state.newSceneName)
                        state.newSceneName = ""
                    } label: {
                        Label("Salvar Cena Atual", systemImage: "plus.circle.fill")
                            .font(.system(size: 11, weight: .semibold))
                            .padding(.horizontal, 13)
                            .padding(.vertical, 8)
                            .background(Capsule().fill(p.brass))
                            .foregroundStyle(p.ground)
                    }
                    .buttonStyle(.plain)
                }

                if state.scenes.isEmpty {
                    Text("Nenhuma cena salva ainda. Use o campo acima para capturar o Maqam, tônica, andamento, Iqa' e estúdio ativos.")
                        .font(.system(size: 11.5))
                        .foregroundStyle(p.muted)
                        .padding(.vertical, 16)
                } else {
                    ScrollView(.vertical, showsIndicators: false) {
                        VStack(spacing: 6) {
                            ForEach(state.scenes) { sc in
                                HStack(spacing: 10) {
                                    Button {
                                        state.applyScene(sc)
                                        state.scenesSheetOpen = false
                                    } label: {
                                        HStack(spacing: 10) {
                                            Image(systemName: sc.primaryPortal.sfSymbol)
                                                .font(.system(size: 12.5))
                                                .foregroundStyle(p.brass)
                                                .frame(width: 26, height: 26)
                                                .background(Circle().fill(p.brass.opacity(0.16)))

                                            VStack(alignment: .leading, spacing: 2) {
                                                Text(sc.name)
                                                    .font(.system(size: 12.5, weight: .semibold))
                                                    .foregroundStyle(p.ink)
                                                    .lineLimit(1)
                                                Text("\(sc.primaryPortal.shortTitle)\(sc.mirrorPortal.map { " + \($0.shortTitle)" } ?? "") · \(sc.bpm) BPM · A4 \(Int(sc.a4Hz))Hz")
                                                    .font(.system(size: 9.5, design: .monospaced))
                                                    .foregroundStyle(p.muted)
                                            }
                                            Spacer()
                                            Text("Carregar")
                                                .font(.system(size: 10, weight: .bold))
                                                .foregroundStyle(p.brass)
                                                .padding(.horizontal, 9)
                                                .padding(.vertical, 4)
                                                .background(Capsule().fill(p.brass.opacity(0.16)))
                                        }
                                        .contentShape(Rectangle())
                                    }
                                    .buttonStyle(.plain)

                                    Button {
                                        state.deleteScene(sc)
                                    } label: {
                                        Image(systemName: "trash")
                                            .font(.system(size: 11))
                                            .foregroundStyle(p.statusDanger.opacity(0.85))
                                            .frame(width: 26, height: 26)
                                            .background(Circle().fill(p.statusDanger.opacity(0.10)))
                                    }
                                    .buttonStyle(.plain)
                                    .help("Remover cena")
                                }
                                .padding(.horizontal, 11)
                                .padding(.vertical, 8)
                                .background(RoundedRectangle(cornerRadius: 12).fill(p.ink.opacity(p.isLight ? 0.04 : 0.06)))
                                .overlay(RoundedRectangle(cornerRadius: 12).stroke(p.ink.opacity(0.09), lineWidth: 0.8))
                            }
                        }
                    }
                    .frame(maxHeight: 280)
                }

                HStack {
                    Text("O menu inferior de Cenas foi movido para este modal sob demanda para manter o teclado QWERTY sempre livre.")
                        .font(.system(size: 10))
                        .foregroundStyle(p.muted)
                    Spacer()
                }
            }
            .padding(22)
            .frame(minWidth: 440, idealWidth: 540, maxWidth: 680)
            .sayrSmokeGlass(
                palette: p,
                cornerRadius: 24,
                material: .hudWindow,
                tintOpacity: p.isLight ? 0.78 : 0.72,
                borderAccent: p.brass.opacity(0.35),
                shadowRadius: 34
            )
        }
    }
}
