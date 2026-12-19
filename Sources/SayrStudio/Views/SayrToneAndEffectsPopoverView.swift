import SwiftUI

/// Menu unificado "Timbre & Efeitos" para Oud, FretLab e MicroLab.
/// Concentra seleção de timbre (filtrada por estúdio), Drone 3:2, EQ de 3 bandas,
/// Rack de Efeitos (Saturação, Chorus, Delay, Shimmer), Ambiência/IR, articulação
/// Risha/Tremolo e controles enxutos do Iqa' (Play/Stop + seletor Overlay + atalho).
public struct SayrToneAndEffectsPopoverView: View {
    @ObservedObject var state: StudioState
    public let portal: PortalKind
    public let onDismiss: (() -> Void)?

    public init(state: StudioState, portal: PortalKind, onDismiss: (() -> Void)? = nil) {
        self.state = state
        self.portal = portal
        self.onDismiss = onDismiss
    }

    private struct ToneFXPreset: Identifiable {
        let id: String
        let name: String
        let eqLow: Double
        let eqMid: Double
        let eqHigh: Double
        let drive: Double
        let chorus: Double
        let delay: Double
        let shimmer: Double
        let room: Double
    }

    private static let presets: [ToneFXPreset] = [
        ToneFXPreset(id: "dry_damascus", name: "Oud Damasco Seco", eqLow: 1, eqMid: 0, eqHigh: -1, drive: 0.0, chorus: 0.0, delay: 0.0, shimmer: 0.0, room: 0.14),
        ToneFXPreset(id: "damascus_room", name: "Sala de Damasco", eqLow: 1, eqMid: 1, eqHigh: 0, drive: 0.05, chorus: 0.08, delay: 0.12, shimmer: 0.06, room: 0.34),
        ToneFXPreset(id: "stage_shimmer", name: "Palco Shimmer", eqLow: 0, eqMid: 1, eqHigh: 2, drive: 0.10, chorus: 0.24, delay: 0.28, shimmer: 0.44, room: 0.48),
        ToneFXPreset(id: "fretless_warm", name: "Fretless Warm", eqLow: 3, eqMid: 2, eqHigh: -2, drive: 0.14, chorus: 0.16, delay: 0.10, shimmer: 0.0, room: 0.24),
        ToneFXPreset(id: "studio_dry", name: "Estúdio Dry", eqLow: 0, eqMid: 0, eqHigh: 0, drive: 0.0, chorus: 0.0, delay: 0.0, shimmer: 0.0, room: 0.04),
        ToneFXPreset(id: "tape_psych", name: "Tape Psicodélico", eqLow: 1, eqMid: 0, eqHigh: 2, drive: 0.32, chorus: 0.38, delay: 0.48, shimmer: 0.36, room: 0.42),
    ]

    private func applyPreset(_ preset: ToneFXPreset) {
        state.eqLowDb = preset.eqLow
        state.eqMidDb = preset.eqMid
        state.eqHighDb = preset.eqHigh
        state.fxRack.saturationDrive = preset.drive
        state.fxRack.chorusMix = preset.chorus
        state.fxRack.delayMix = preset.delay
        state.fxRack.shimmerMix = preset.shimmer
        state.roomAmbience = preset.room
        state.syncMixerAndEQ()
        state.syncFXRack()
        state.syncAcousticModel()
        state.persistPrefs()
        state.whisper("Preset aplicado: \(preset.name)")
        state.playNote(quarterTone: 120 + state.rootQ, velocity: 0.80, recordToMotif: false)
    }

    public var body: some View {
        let p = state.palette
        let timbres = state.allowedTimbres(for: portal)
        ScrollView {
            VStack(alignment: .leading, spacing: 11) {
                // 0. Presets 1-Clique de Timbre & FX
                VStack(alignment: .leading, spacing: 6) {
                    HStack {
                        Text("PRESETS RÁPIDOS (1-CLIQUE)")
                            .font(.system(size: 10, weight: .bold, design: .monospaced))
                            .foregroundStyle(p.muted)
                        Spacer()
                        Text("EQ · FX · Sala")
                            .font(.system(size: 9.5, weight: .medium, design: .monospaced))
                            .foregroundStyle(p.brass.opacity(0.85))
                    }
                    LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible()), GridItem(.flexible())], spacing: 5) {
                        ForEach(Self.presets) { preset in
                            Button {
                                applyPreset(preset)
                            } label: {
                                Text(preset.name)
                                    .font(.system(size: 9.5, weight: .semibold))
                                    .lineLimit(1)
                                    .minimumScaleFactor(0.82)
                                    .frame(maxWidth: .infinity)
                                    .padding(.horizontal, 6)
                                    .padding(.vertical, 5)
                                    .background(p.panel.opacity(0.72), in: RoundedRectangle(cornerRadius: 6))
                                    .foregroundStyle(p.ink)
                                    .overlay(RoundedRectangle(cornerRadius: 6).stroke(p.brass.opacity(0.35), lineWidth: 1))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }

                Divider().overlay(p.line.opacity(0.5))

                // 1. Timbre do Instrumento (escopo específico por estúdio)
                VStack(alignment: .leading, spacing: 6) {
                    HStack {
                        Text(portal == .microlab ? "TIMBRE DO MOTOR ACÚSTICO" : "TIMBRE DO INSTRUMENTO")
                            .font(.system(size: 10, weight: .bold, design: .monospaced))
                            .foregroundStyle(p.muted)
                        Spacer()
                        Text(state.acousticTimbre.name)
                            .font(.system(size: 10, weight: .semibold, design: .monospaced))
                            .foregroundStyle(p.brass)
                    }
                    LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 5) {
                        ForEach(timbres) { t in
                            let active = state.acousticTimbre == t
                            Button {
                                state.acousticTimbre = t
                                state.syncAcousticModel()
                                state.persistPrefs()
                                state.playNote(quarterTone: 120 + state.rootQ, velocity: 0.82, recordToMotif: false)
                            } label: {
                                Text(t.name)
                                    .font(.system(size: 10.5, weight: active ? .bold : .medium))
                                    .lineLimit(1)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 5)
                                    .background(active ? p.brass : p.panel.opacity(0.65), in: RoundedRectangle(cornerRadius: 6))
                                    .foregroundStyle(active ? p.ground : p.ink)
                                    .overlay(RoundedRectangle(cornerRadius: 6).stroke(active ? p.brass : p.line, lineWidth: 1))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }

                Divider().overlay(p.line.opacity(0.5))

                // 2. Drone & Articulação
                HStack(spacing: 6) {
                    Button {
                        state.toggleDrone()
                    } label: {
                        HStack(spacing: 5) {
                            Image(systemName: state.droneEnabled ? "waveform.circle.fill" : "waveform.circle")
                                .font(.system(size: 11))
                            Text(state.droneEnabled ? "Drone 3:2 Ativo" : "Drone 3:2")
                                .font(.system(size: 10.5, weight: .bold))
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 6)
                        .background(state.droneEnabled ? p.accentBlue.opacity(0.22) : p.panel.opacity(0.6), in: RoundedRectangle(cornerRadius: 7))
                        .foregroundStyle(state.droneEnabled ? p.accentBlue : p.ink)
                        .overlay(RoundedRectangle(cornerRadius: 7).stroke(state.droneEnabled ? p.accentBlue : p.line, lineWidth: 1))
                    }
                    .buttonStyle(.plain)

                    Button {
                        state.rishaTremoloEnabled.toggle()
                        state.whisper(state.rishaTremoloEnabled ? "Articulação Risha / Tremolo ativada" : "Articulação Risha / Tremolo desativada")
                    } label: {
                        HStack(spacing: 5) {
                            Image(systemName: state.rishaTremoloEnabled ? "bolt.horizontal.fill" : "bolt.horizontal")
                                .font(.system(size: 11))
                            Text(portal == .oud ? "Risha / Tremolo" : "Tremolo / Palheta")
                                .font(.system(size: 10.5, weight: .bold))
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 6)
                        .background(state.rishaTremoloEnabled ? p.brass.opacity(0.22) : p.panel.opacity(0.6), in: RoundedRectangle(cornerRadius: 7))
                        .foregroundStyle(state.rishaTremoloEnabled ? p.brass : p.ink)
                        .overlay(RoundedRectangle(cornerRadius: 7).stroke(state.rishaTremoloEnabled ? p.brass : p.line, lineWidth: 1))
                    }
                    .buttonStyle(.plain)
                }

                // 3. Equalizador 3 Bandas (Graves / Médios / Agudos)
                VStack(alignment: .leading, spacing: 5) {
                    HStack {
                        Text("EQUALIZAÇÃO (3 BANDAS)")
                            .font(.system(size: 10, weight: .bold, design: .monospaced))
                            .foregroundStyle(p.muted)
                        Spacer()
                        Button("Flat") {
                            state.eqLowDb = 0
                            state.eqMidDb = 0
                            state.eqHighDb = 0
                            state.syncMixerAndEQ()
                        }
                        .buttonStyle(.plain)
                        .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                        .foregroundStyle(p.brass)
                    }
                    eqRow(title: "Graves", value: Binding(
                        get: { state.eqLowDb },
                        set: { state.eqLowDb = $0; state.syncMixerAndEQ() }
                    ), range: -12...12, suffix: " dB", p: p)
                    eqRow(title: "Médios", value: Binding(
                        get: { state.eqMidDb },
                        set: { state.eqMidDb = $0; state.syncMixerAndEQ() }
                    ), range: -12...12, suffix: " dB", p: p)
                    eqRow(title: "Agudos", value: Binding(
                        get: { state.eqHighDb },
                        set: { state.eqHighDb = $0; state.syncMixerAndEQ() }
                    ), range: -12...12, suffix: " dB", p: p)
                }

                Divider().overlay(p.line.opacity(0.5))

                // 4. Rack de Efeitos: Saturação, Modulação (Chorus), Delay, Shimmer & Ambiência
                VStack(alignment: .leading, spacing: 5) {
                    HStack {
                        Text("EFEITOS, DISTORÇÃO & MODULAÇÃO")
                            .font(.system(size: 10, weight: .bold, design: .monospaced))
                            .foregroundStyle(p.muted)
                        Spacer()
                        Button("Limpar FX") {
                            state.fxRack.saturationDrive = 0
                            state.fxRack.chorusMix = 0
                            state.fxRack.delayMix = 0
                            state.fxRack.shimmerMix = 0
                            state.syncFXRack()
                        }
                        .buttonStyle(.plain)
                        .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                        .foregroundStyle(p.brass)
                    }
                    fxRow(title: "Drive / Saturação", value: Binding(
                        get: { state.fxRack.saturationDrive },
                        set: { state.fxRack.saturationDrive = $0; state.syncFXRack() }
                    ), p: p)
                    fxRow(title: "Chorus / Modulação", value: Binding(
                        get: { state.fxRack.chorusMix },
                        set: { state.fxRack.chorusMix = $0; state.syncFXRack() }
                    ), p: p)
                    fxRow(title: "Delay / Eco", value: Binding(
                        get: { state.fxRack.delayMix },
                        set: { state.fxRack.delayMix = $0; state.syncFXRack() }
                    ), p: p)
                    fxRow(title: "Shimmer / Reverb", value: Binding(
                        get: { state.fxRack.shimmerMix },
                        set: { state.fxRack.shimmerMix = $0; state.syncFXRack() }
                    ), p: p)
                    fxRow(title: "Ambiência / Sala IR", value: Binding(
                        get: { state.roomAmbience },
                        set: { state.roomAmbience = $0; state.syncAcousticModel() }
                    ), p: p)
                    fxRow(title: "Mic (Roseta ↔ Sala)", value: Binding(
                        get: { state.stereoMicPosition },
                        set: { state.stereoMicPosition = $0; state.syncAcousticModel() }
                    ), p: p)
                    fxRow(title: "Cordas Simpáticas", value: Binding(
                        get: { state.sympatheticResonance },
                        set: { state.sympatheticResonance = $0; state.syncAcousticModel() }
                    ), p: p)
                }

                Divider().overlay(p.line.opacity(0.5))

                // 5. Bateria / Iqa' enxuto: apenas Play/Stop + seletor Overlay + link ao estúdio
                VStack(alignment: .leading, spacing: 8) {
                    HStack(spacing: 8) {
                        Button {
                            state.toggleTransport()
                        } label: {
                            HStack(spacing: 5) {
                                Image(systemName: state.transportRunning ? "stop.fill" : "play.fill")
                                    .font(.system(size: 10, weight: .bold))
                                Text(state.transportRunning ? "Parar" : "Tocar")
                                    .font(.system(size: 10.5, weight: .bold))
                            }
                            .padding(.horizontal, 11)
                            .padding(.vertical, 6)
                            .background(state.transportRunning ? p.brass : p.panel, in: Capsule())
                            .foregroundStyle(state.transportRunning ? p.ground : p.ink)
                            .overlay(Capsule().stroke(state.transportRunning ? p.brass : p.line, lineWidth: 1))
                        }
                        .buttonStyle(.plain)

                        VStack(alignment: .leading, spacing: 1) {
                            Text("BATERIA · IQA'")
                                .font(.system(size: 9, weight: .bold, design: .monospaced))
                                .foregroundStyle(p.muted)
                            Text("\(state.currentIqa.name) · \(state.bpm) BPM")
                                .font(.system(size: 10.5, weight: .semibold, design: .monospaced))
                                .foregroundStyle(p.brass)
                                .lineLimit(1)
                        }

                        Spacer()

                        Toggle(isOn: Binding(
                            get: { state.iqaOverlayMode == .compact },
                            set: { on in
                                state.iqaOverlayMode = on ? .compact : .off
                                state.persistPrefs()
                            }
                        )) {
                            Text("Overlay")
                                .font(.system(size: 10.5, weight: .semibold))
                                .foregroundStyle(p.ink)
                        }
                        .toggleStyle(.switch)
                        .controlSize(.mini)
                    }

                    Button {
                        onDismiss?()
                        state.openIqaStudioFromOverlay()
                    } label: {
                        HStack(spacing: 8) {
                            SayrIcon(.iqa, size: 14, palette: p, active: true)
                            Text("Abrir Iqa' Studio")
                                .font(.system(size: 11, weight: .bold))
                            Spacer()
                            Image(systemName: "arrow.up.right")
                                .font(.system(size: 10, weight: .bold))
                        }
                        .padding(.horizontal, 10)
                        .padding(.vertical, 7)
                        .background(p.brass.opacity(0.16), in: RoundedRectangle(cornerRadius: 8))
                        .foregroundStyle(p.brass)
                        .overlay(RoundedRectangle(cornerRadius: 8).stroke(p.brass.opacity(0.55), lineWidth: 1))
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(14)
        }
        .frame(width: 395, height: 495)
        .background(p.elevated)
    }

    private func eqRow(title: String, value: Binding<Double>, range: ClosedRange<Double>, suffix: String, p: SayrPalette) -> some View {
        HStack(spacing: 8) {
            Text(title)
                .font(.system(size: 10.5, weight: .medium))
                .foregroundStyle(p.ink)
                .frame(width: 58, alignment: .leading)
            Slider(value: value, in: range)
                .tint(p.brass)
            Text(String(format: "%+.0f%@", value.wrappedValue, suffix))
                .font(.system(size: 10, weight: .bold, design: .monospaced))
                .foregroundStyle(p.muted)
                .frame(width: 44, alignment: .trailing)
        }
    }

    private func fxRow(title: String, value: Binding<Double>, p: SayrPalette) -> some View {
        HStack(spacing: 8) {
            Text(title)
                .font(.system(size: 10.5, weight: .medium))
                .foregroundStyle(p.ink)
                .frame(width: 118, alignment: .leading)
            Slider(value: value, in: 0...1)
                .tint(p.accentBlue)
            Text("\(Int((value.wrappedValue * 100).rounded()))%")
                .font(.system(size: 10, weight: .bold, design: .monospaced))
                .foregroundStyle(p.muted)
                .frame(width: 34, alignment: .trailing)
        }
    }
}
