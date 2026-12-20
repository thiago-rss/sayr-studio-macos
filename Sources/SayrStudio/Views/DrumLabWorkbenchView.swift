import SwiftUI

struct DrumLabWorkbenchView: View {
    @ObservedObject var state: StudioState
    @ObservedObject var drumLab: DrumLabSessionController
    let iqa: IqaPattern
    let palette: SayrPalette

    private var cellRadius: CGFloat {
        switch palette.id {
        case "chiaroscuro", "kufic_linen", "levant_marble", "cordoba_stone": return 3
        case "damascus_oud", "andalus_sand", "isfahan_lapis", "samarqand_teal": return 8
        case "bosphorus_day", "nile_papyrus", "fez_ivory", "tezhip_parchment": return 6
        default: return 5
        }
    }

    var body: some View {
        VStack(spacing: 12) {
            topControlBar
            livePadsStrip
            trackMatrixPanel
        }
        .padding(.horizontal, 20)
        .onAppear {
            drumLab.syncStepLengthIfNeeded(to: state.activeIqaBeats.count)
        }
        .onChange(of: state.activeIqaBeats.count) { _, newCount in
            drumLab.syncStepLengthIfNeeded(to: newCount)
        }
    }

    private var topControlBar: some View {
        let p = palette
        return VStack(spacing: 8) {
            HStack(spacing: 8) {
                Menu {
                    ForEach(DrumLabPreset.curated) { preset in
                        Button {
                            drumLab.applyPreset(preset)
                            if let first = drumLab.tracks.first {
                                state.audio.triggerDrumCode(first.voice.dspCode, velocity: 0.88)
                            }
                        } label: {
                            Text("\(preset.name) — \(preset.subtitle)")
                        }
                    }
                } label: {
                    HStack(spacing: 5) {
                        Image(systemName: "square.stack.3d.up")
                            .font(.system(size: 10.5, weight: .bold))
                        Text(activePresetLabel)
                            .font(.system(size: 10.5, weight: .bold))
                            .lineLimit(1)
                        Image(systemName: "chevron.down")
                            .font(.system(size: 9, weight: .bold))
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(RoundedRectangle(cornerRadius: 8).fill(p.elevated.opacity(0.85)))
                    .overlay(RoundedRectangle(cornerRadius: 8).stroke(p.brass.opacity(0.45), lineWidth: 0.9))
                    .foregroundStyle(p.ink)
                }
                .menuStyle(.borderlessButton)
                .fixedSize()

                Button {
                    if let added = drumLab.addTrack() {
                        state.audio.triggerDrumCode(added.voice.dspCode, velocity: 0.85)
                    }
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: "plus.circle.fill")
                            .font(.system(size: 10.5, weight: .bold))
                        Text("\(SayrStrings.t("drumlab.track", lang: state.appLanguage)) (\(drumLab.tracks.count)/\(DrumLabSessionController.maxTracks))")
                            .font(.system(size: 10.5, weight: .bold, design: .monospaced))
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(RoundedRectangle(cornerRadius: 8).fill(p.brass))
                    .foregroundStyle(p.ground)
                }
                .buttonStyle(.plain)
                .disabled(drumLab.tracks.count >= DrumLabSessionController.maxTracks)
                .opacity(drumLab.tracks.count >= DrumLabSessionController.maxTracks ? 0.45 : 1.0)

                Spacer(minLength: 6)

                HStack(spacing: 4) {
                    Text(SayrStrings.t("drumlab.engine", lang: state.appLanguage))
                        .font(.system(size: 8.5, weight: .bold, design: .monospaced))
                        .foregroundStyle(p.muted)
                    ForEach(IqaDrumMixMode.allCases) { mode in
                        DrumLabModeChip(
                            title: mode.label,
                            active: state.iqaDrumMixMode == mode,
                            palette: p
                        ) {
                            state.setIqaDrumMixMode(mode)
                        }
                    }
                }
            }

            HStack(spacing: 10) {
                HStack(spacing: 4) {
                    Text(SayrStrings.t("drumlab.steps", lang: state.appLanguage))
                        .font(.system(size: 8.5, weight: .bold, design: .monospaced))
                        .foregroundStyle(p.muted)
                    DrumLabModeChip(
                        title: "Sync Iqa' (\(state.activeIqaBeats.count))",
                        active: drumLab.syncStepCountToIqa,
                        palette: p
                    ) {
                        drumLab.syncStepCountToIqa = true
                        drumLab.syncStepLengthIfNeeded(to: state.activeIqaBeats.count)
                        drumLab.persist()
                    }
                    ForEach([8, 12, 16], id: \.self) { count in
                        DrumLabModeChip(
                            title: "\(count)",
                            active: !drumLab.syncStepCountToIqa && drumLab.stepCount == count,
                            palette: p
                        ) {
                            drumLab.setStepCount(count, disableIqaSync: true)
                        }
                    }
                }

                Spacer(minLength: 8)

                HStack(spacing: 6) {
                    Text(SayrStrings.t("drumlab.gain", lang: state.appLanguage))
                        .font(.system(size: 8.5, weight: .bold, design: .monospaced))
                        .foregroundStyle(p.muted)
                    Slider(value: $state.drumLabGain, in: 0...1)
                        .tint(p.brass)
                        .frame(width: 90)
                    Text("\(Int(state.drumLabGain * 100))%")
                        .font(.system(size: 9.5, weight: .semibold, design: .monospaced))
                        .foregroundStyle(p.muted)
                        .frame(width: 32, alignment: .trailing)
                }

                Button {
                    state.exportDrumLabMidiPanel()
                } label: {
                    HStack(spacing: 3) {
                        Image(systemName: "pianokeys")
                            .font(.system(size: 9.5))
                        Text("MIDI")
                            .font(.system(size: 10, weight: .semibold))
                    }
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(RoundedRectangle(cornerRadius: 6).fill(p.elevated.opacity(0.75)))
                    .overlay(RoundedRectangle(cornerRadius: 6).stroke(p.brass.opacity(0.45), lineWidth: 0.8))
                    .foregroundStyle(p.ink)
                }
                .buttonStyle(.plain)
                .help("MIDI SMF-1 (Ch 10)")

                Button {
                    state.exportDrumLabStemsWav24Panel()
                } label: {
                    HStack(spacing: 3) {
                        Image(systemName: "waveform.path.ecg")
                            .font(.system(size: 9.5))
                        Text(SayrStrings.t("drumlab.stems24", lang: state.appLanguage))
                            .font(.system(size: 10, weight: .semibold))
                    }
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(RoundedRectangle(cornerRadius: 6).fill(p.elevated.opacity(0.75)))
                    .overlay(RoundedRectangle(cornerRadius: 6).stroke(p.brass.opacity(0.45), lineWidth: 0.8))
                    .foregroundStyle(p.ink)
                }
                .buttonStyle(.plain)
                .help("24-bit Stereo WAV Master + Stems")

                Button {
                    drumLab.clearAllSteps()
                } label: {
                    Text(SayrStrings.t("drumlab.clear", lang: state.appLanguage))
                        .font(.system(size: 10, weight: .semibold))
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(RoundedRectangle(cornerRadius: 6).fill(p.elevated.opacity(0.75)))
                        .overlay(RoundedRectangle(cornerRadius: 6).stroke(p.line.opacity(0.45), lineWidth: 0.8))
                        .foregroundStyle(p.muted)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .background(RoundedRectangle(cornerRadius: 12).fill(p.panel.opacity(p.isLight ? 0.86 : 0.72)))
        .overlay(RoundedRectangle(cornerRadius: 12).stroke(p.line.opacity(0.45), lineWidth: 0.9))
    }

    private var activePresetLabel: String {
        if let found = DrumLabPreset.curated.first(where: { $0.id == drumLab.activePresetId }) {
            return found.name
        }
        return "\(SayrStrings.t("drumlab.custom_kit", lang: state.appLanguage)) (\(drumLab.tracks.count))"
    }

    private var livePadsStrip: some View {
        let p = palette
        return ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(Array(drumLab.tracks.enumerated()), id: \.element.id) { idx, track in
                    DrumLabPadCard(
                        indexLabel: "\(idx + 1)",
                        title: track.voice.shortLabel,
                        subtitle: track.voice.label,
                        color: track.voice.color(in: p),
                        palette: p
                    ) {
                        state.audio.triggerDrumCode(track.voice.dspCode, velocity: max(0.35, track.volume))
                    }
                }
            }
            .padding(.horizontal, 2)
        }
    }

    private var trackMatrixPanel: some View {
        let p = palette
        let activeStep: Int = state.transportRunning ? (state.currentIqaStep % max(1, drumLab.stepCount)) : -1
        return VStack(spacing: 7) {
            HStack {
                Text(SayrStrings.t("drumlab.sequencer_title", lang: state.appLanguage))
                    .font(.system(size: 8.8, weight: .bold, design: .monospaced))
                    .tracking(0.8)
                    .foregroundStyle(p.brass)
                Spacer()
                Text("\(iqa.meterLabel) · \(drumLab.tracks.count) \(SayrStrings.t("drumlab.tracks_upper", lang: state.appLanguage)) · \(drumLab.stepCount) \(SayrStrings.t("drumlab.steps", lang: state.appLanguage))")
                    .font(.system(size: 9, weight: .semibold, design: .monospaced))
                    .foregroundStyle(p.muted)
            }
            .padding(.bottom, 2)

            ForEach(Array(drumLab.tracks.enumerated()), id: \.element.id) { idx, track in
                DrumLabTrackRowView(
                    track: track,
                    trackIndex: idx,
                    totalTracks: drumLab.tracks.count,
                    activeStep: activeStep,
                    cellRadius: cellRadius,
                    palette: p,
                    lang: state.appLanguage,
                    isVoicePickerOpen: Binding(
                        get: { drumLab.voicePickerTrackId == track.id },
                        set: { open in drumLab.voicePickerTrackId = open ? track.id : nil }
                    ),
                    onAudition: {
                        state.audio.triggerDrumCode(track.voice.dspCode, velocity: max(0.35, track.volume))
                    },
                    onSelectVoice: { newVoice in
                        drumLab.setVoice(trackId: track.id, voice: newVoice)
                        state.audio.triggerDrumCode(newVoice.dspCode, velocity: 0.90)
                        drumLab.voicePickerTrackId = nil
                    },
                    onPreviewVoice: { voice in
                        state.audio.triggerDrumCode(voice.dspCode, velocity: 0.88)
                    },
                    onCycleStep: { stepIdx in
                        let newLvl = drumLab.cycleStep(trackId: track.id, stepIndex: stepIdx)
                        if newLvl != .off {
                            state.audio.triggerDrumCode(track.voice.dspCode, velocity: newLvl.velocity * track.volume)
                        }
                    },
                    onVolumeChange: { v in
                        drumLab.setTrackVolume(trackId: track.id, volume: v)
                    },
                    onToggleMute: {
                        drumLab.toggleMute(trackId: track.id)
                    },
                    onToggleSolo: {
                        drumLab.toggleSolo(trackId: track.id)
                    },
                    onDuplicate: {
                        drumLab.duplicateTrack(id: track.id)
                    },
                    onMoveUp: {
                        drumLab.moveTrack(id: track.id, delta: -1)
                    },
                    onMoveDown: {
                        drumLab.moveTrack(id: track.id, delta: 1)
                    },
                    onClear: {
                        drumLab.clearTrack(id: track.id)
                    },
                    onFillEvery: { stride in
                        drumLab.fillTrack(id: track.id, every: stride)
                    },
                    onRemove: {
                        drumLab.removeTrack(id: track.id)
                    }
                )
            }
        }
        .padding(14)
        .background(
            RoundedRectangle(cornerRadius: cellRadius + 10)
                .fill(
                    LinearGradient(
                        colors: [p.panel.opacity(p.isLight ? 0.90 : 0.74), p.elevated.opacity(p.isLight ? 0.74 : 0.56)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
        )
        .overlay(
            RoundedRectangle(cornerRadius: cellRadius + 10)
                .stroke(p.brass.opacity(0.42), lineWidth: 1.1)
        )
        .shadow(color: p.brass.opacity(p.isLight ? 0.08 : 0.14), radius: 12, y: 4)
    }
}

private struct DrumLabModeChip: View {
    let title: String
    let active: Bool
    let palette: SayrPalette
    let action: () -> Void

    var body: some View {
        let bg: Color = active ? palette.brass : palette.elevated.opacity(0.75)
        let fg: Color = active ? palette.ground : palette.ink
        Button(action: action) {
            Text(title)
                .font(.system(size: 9.5, weight: active ? .bold : .semibold))
                .padding(.horizontal, 8)
                .padding(.vertical, 4.5)
                .background(RoundedRectangle(cornerRadius: 6).fill(bg))
                .foregroundStyle(fg)
        }
        .buttonStyle(.plain)
    }
}

private struct DrumLabPadCard: View {
    let indexLabel: String
    let title: String
    let subtitle: String
    let color: Color
    let palette: SayrPalette
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 6) {
                    Text(title)
                        .font(.system(size: 12.5, weight: .bold, design: .serif))
                        .foregroundStyle(palette.ink)
                    Spacer(minLength: 4)
                    Text(indexLabel)
                        .font(.system(size: 9, weight: .bold, design: .monospaced))
                        .padding(.horizontal, 5)
                        .padding(.vertical, 1.5)
                        .background(Capsule().fill(color.opacity(0.22)))
                        .foregroundStyle(color)
                }
                Text(subtitle)
                    .font(.system(size: 9.5))
                    .foregroundStyle(palette.muted)
                    .lineLimit(1)
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 8)
            .frame(width: 118, alignment: .leading)
            .background(RoundedRectangle(cornerRadius: 10).fill(palette.elevated.opacity(0.84)))
            .overlay(RoundedRectangle(cornerRadius: 10).stroke(color.opacity(0.50), lineWidth: 1.1))
        }
        .buttonStyle(.plain)
    }
}

private struct DrumLabTrackRowView: View {
    let track: DrumLabTrack
    let trackIndex: Int
    let totalTracks: Int
    let activeStep: Int
    let cellRadius: CGFloat
    let palette: SayrPalette
    let lang: SayrLanguage
    @Binding var isVoicePickerOpen: Bool
    let onAudition: () -> Void
    let onSelectVoice: (DrumLabVoiceID) -> Void
    let onPreviewVoice: (DrumLabVoiceID) -> Void
    let onCycleStep: (Int) -> Void
    let onVolumeChange: (Double) -> Void
    let onToggleMute: () -> Void
    let onToggleSolo: () -> Void
    let onDuplicate: () -> Void
    let onMoveUp: () -> Void
    let onMoveDown: () -> Void
    let onClear: () -> Void
    let onFillEvery: (Int) -> Void
    let onRemove: () -> Void

    var body: some View {
        let p = palette
        let rowColor = track.voice.color(in: p)
        HStack(spacing: 6) {
            // Audition pad button
            Button(action: onAudition) {
                Circle()
                    .fill(rowColor.opacity(track.isMuted ? 0.30 : 0.90))
                    .frame(width: 18, height: 18)
                    .overlay(
                        Image(systemName: "play.fill")
                            .font(.system(size: 7.5, weight: .bold))
                            .foregroundStyle(Color.white)
                    )
            }
            .buttonStyle(.plain)
            .help("Ouvir timbre \(track.voice.label)")

            // Voice selector button + popover
            Button {
                isVoicePickerOpen = true
            } label: {
                HStack(spacing: 4) {
                    Text(track.voice.label)
                        .font(.system(size: 10, weight: .bold))
                        .lineLimit(1)
                    Spacer(minLength: 2)
                    Image(systemName: "chevron.down")
                        .font(.system(size: 8, weight: .bold))
                        .opacity(0.75)
                }
                .padding(.horizontal, 7)
                .padding(.vertical, 5)
                .frame(width: 126, alignment: .leading)
                .background(RoundedRectangle(cornerRadius: 6).fill(p.elevated.opacity(0.85)))
                .overlay(RoundedRectangle(cornerRadius: 6).stroke(rowColor.opacity(0.50), lineWidth: 0.9))
                .foregroundStyle(track.isMuted ? p.muted : p.ink)
            }
            .buttonStyle(.plain)
            .popover(isPresented: $isVoicePickerOpen, arrowEdge: .trailing) {
                DrumLabVoicePickerPopover(
                    selectedVoice: track.voice,
                    palette: p,
                    lang: lang,
                    onSelect: onSelectVoice,
                    onPreview: onPreviewVoice
                )
            }

            // Mute & Solo toggles
            DrumLabSmallToggle(label: "M", active: track.isMuted, activeColor: p.statusDanger, palette: p, action: onToggleMute)
            DrumLabSmallToggle(label: "S", active: track.isSolo, activeColor: p.brass, palette: p, action: onToggleSolo)

            // Per-track volume slider
            Slider(
                value: Binding(get: { track.volume }, set: { onVolumeChange($0) }),
                in: 0...1
            )
            .tint(rowColor)
            .frame(width: 52)

            // Interactive step cells
            HStack(spacing: 4) {
                ForEach(0..<track.steps.count, id: \.self) { stepIdx in
                    DrumLabStepCell(
                        stepIndex: stepIdx,
                        level: track.level(at: stepIdx),
                        isPlayhead: activeStep == stepIdx,
                        isMuted: track.isMuted,
                        color: rowColor,
                        radius: cellRadius,
                        palette: p
                    ) {
                        onCycleStep(stepIdx)
                    }
                }
            }

            // Track actions menu
            Menu {
                Button(SayrStrings.t("drumlab.fill_all", lang: lang)) { onFillEvery(1) }
                Button(SayrStrings.t("drumlab.fill_2", lang: lang)) { onFillEvery(2) }
                Button(SayrStrings.t("drumlab.fill_4", lang: lang)) { onFillEvery(4) }
                Divider()
                Button(SayrStrings.t("drumlab.clear_track", lang: lang)) { onClear() }
                Button(SayrStrings.t("drumlab.duplicate_track", lang: lang)) { onDuplicate() }
                    .disabled(totalTracks >= DrumLabSessionController.maxTracks)
                if trackIndex > 0 {
                    Button(SayrStrings.t("drumlab.move_up", lang: lang)) { onMoveUp() }
                }
                if trackIndex < totalTracks - 1 {
                    Button(SayrStrings.t("drumlab.move_down", lang: lang)) { onMoveDown() }
                }
                if totalTracks > DrumLabSessionController.minTracks {
                    Divider()
                    Button(SayrStrings.t("drumlab.remove_track", lang: lang), role: .destructive) { onRemove() }
                }
            } label: {
                Image(systemName: "ellipsis.circle")
                    .font(.system(size: 13))
                    .foregroundStyle(p.muted)
                    .frame(width: 22, height: 22)
            }
            .menuStyle(.borderlessButton)
            .fixedSize()
        }
        .opacity(track.isMuted ? 0.55 : 1.0)
    }
}

private struct DrumLabSmallToggle: View {
    let label: String
    let active: Bool
    let activeColor: Color
    let palette: SayrPalette
    let action: () -> Void

    var body: some View {
        let bg: Color = active ? activeColor : palette.elevated.opacity(0.68)
        let fg: Color = active ? Color.white : palette.muted
        Button(action: action) {
            Text(label)
                .font(.system(size: 9, weight: .bold, design: .monospaced))
                .frame(width: 20, height: 20)
                .background(RoundedRectangle(cornerRadius: 5).fill(bg))
                .foregroundStyle(fg)
        }
        .buttonStyle(.plain)
    }
}

private struct DrumLabStepCell: View {
    let stepIndex: Int
    let level: DrumLabStepLevel
    let isPlayhead: Bool
    let isMuted: Bool
    let color: Color
    let radius: CGFloat
    let palette: SayrPalette
    let action: () -> Void

    var body: some View {
        let isDownbeat = (stepIndex % 4 == 0)
        let fillOpacity: Double = {
            switch level {
            case .off: return isPlayhead ? 0.90 : (isDownbeat ? 0.58 : 0.36)
            case .ghost: return isPlayhead ? 0.65 : 0.38
            case .hit: return isPlayhead ? 0.96 : 0.78
            case .accent: return 1.0
            }
        }()
        let fillColor: Color = (level == .off) ? palette.elevated.opacity(fillOpacity) : color.opacity(isMuted ? fillOpacity * 0.45 : fillOpacity)
        let strokeColor: Color = isPlayhead ? palette.brass : (level == .accent ? Color.white.opacity(0.85) : (level != .off ? color : (isDownbeat ? palette.brass.opacity(0.40) : palette.line.opacity(0.35))))
        let strokeWidth: CGFloat = isPlayhead ? 2.0 : (level == .accent ? 1.5 : 0.8)
        let labelColor: Color = (level == .off) ? (isDownbeat ? palette.brass : palette.muted.opacity(0.72)) : Color.white
        let dotSize: CGFloat = (level == .accent) ? 5.0 : (level == .hit ? 3.5 : 2.2)

        Button(action: action) {
            RoundedRectangle(cornerRadius: radius)
                .fill(fillColor)
                .overlay(RoundedRectangle(cornerRadius: radius).stroke(strokeColor, lineWidth: strokeWidth))
                .frame(height: 30)
                .overlay(
                    VStack(spacing: 1) {
                        Text("\(stepIndex + 1)")
                            .font(.system(size: 8.5, weight: isDownbeat ? .bold : .semibold, design: .monospaced))
                            .foregroundStyle(labelColor)
                        if level != .off {
                            Circle()
                                .fill(Color.white.opacity(level == .ghost ? 0.55 : 0.92))
                                .frame(width: dotSize, height: dotSize)
                        }
                    }
                )
        }
        .buttonStyle(.plain)
    }
}

private struct DrumLabVoicePickerPopover: View {
    let selectedVoice: DrumLabVoiceID
    let palette: SayrPalette
    let lang: SayrLanguage
    let onSelect: (DrumLabVoiceID) -> Void
    let onPreview: (DrumLabVoiceID) -> Void

    var body: some View {
        let p = palette
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text(SayrStrings.t("drumlab.picker_title", lang: lang))
                    .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                    .foregroundStyle(p.brass)
                Spacer()
            }

            ScrollView {
                VStack(alignment: .leading, spacing: 10) {
                    ForEach(DrumLabVoiceFamily.allCases) { family in
                        VStack(alignment: .leading, spacing: 5) {
                            Text(family.label.uppercased())
                                .font(.system(size: 8.5, weight: .bold, design: .monospaced))
                                .foregroundStyle(p.muted)
                            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 5) {
                                ForEach(DrumLabVoiceID.voices(in: family)) { voice in
                                    let active = (voice == selectedVoice)
                                    let vColor = voice.color(in: p)
                                    HStack(spacing: 4) {
                                        Button {
                                            onSelect(voice)
                                        } label: {
                                            HStack(spacing: 5) {
                                                Circle()
                                                    .fill(vColor)
                                                    .frame(width: 7, height: 7)
                                                Text(voice.label)
                                                    .font(.system(size: 10, weight: active ? .bold : .medium))
                                                    .lineLimit(1)
                                                Spacer(minLength: 2)
                                            }
                                            .padding(.horizontal, 8)
                                            .padding(.vertical, 5)
                                            .background(RoundedRectangle(cornerRadius: 6).fill(active ? p.brass : p.elevated.opacity(0.80)))
                                            .foregroundStyle(active ? p.ground : p.ink)
                                        }
                                        .buttonStyle(.plain)

                                        Button {
                                            onPreview(voice)
                                        } label: {
                                            Image(systemName: "speaker.wave.2.fill")
                                                .font(.system(size: 9))
                                                .frame(width: 22, height: 22)
                                                .background(RoundedRectangle(cornerRadius: 5).fill(p.elevated.opacity(0.75)))
                                                .foregroundStyle(vColor)
                                        }
                                        .buttonStyle(.plain)
                                        .help("Ouvir \(voice.label)")
                                    }
                                }
                            }
                        }
                    }
                }
            }
            .frame(maxHeight: 340)
        }
        .padding(14)
        .frame(width: 420)
        .background(p.panel)
        .preferredColorScheme(p.isLight ? .light : .dark)
    }
}
