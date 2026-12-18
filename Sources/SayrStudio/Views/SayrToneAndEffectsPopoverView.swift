import SwiftUI

/// Menu unificado "Timbre & Efeitos" para Oud, FretLab e MicroLab.
/// Concentra seleção de timbre (filtrada por estúdio), Drone 3:2, EQ de 3 bandas,
/// Rack de Efeitos (Saturação, Chorus, Delay, Shimmer), Ambiência/IR, articulação
/// Risha/Tremolo e link direto para o Iqa' Studio (Ritmos & Metrônomo) + HUD flutuante.
public struct SayrToneAndEffectsPopoverView: View {
    @ObservedObject var state: StudioState
    public let portal: PortalKind
    public let onDismiss: (() -> Void)?

    public init(state: StudioState, portal: PortalKind, onDismiss: (() -> Void)? = nil) {
        self.state = state
        self.portal = portal
        self.onDismiss = onDismiss
    }

    public var body: some View {
        let p = state.palette
        let timbres = state.allowedTimbres(for: portal)
        ScrollView {
            VStack(alignment: .leading, spacing: 11) {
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

                // 2. Drone, Articulação & Palheta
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
                }

                Divider().overlay(p.line.opacity(0.5))

                // 5. Link direto para o Iqa' Studio (Ritmos & Metrônomo) + Modo Flutuante
                VStack(alignment: .leading, spacing: 7) {
                    HStack {
                        Text("IQA' STUDIO · RITMOS & METRÔNOMO")
                            .font(.system(size: 10, weight: .bold, design: .monospaced))
                            .foregroundStyle(p.muted)
                        Spacer()
                        Text("\(state.currentIqa.name) · \(state.bpm) BPM")
                            .font(.system(size: 9.5, weight: .semibold, design: .monospaced))
                            .foregroundStyle(p.brass)
                            .lineLimit(1)
                    }

                    // Controle do modo de exibição sobre outros estúdios
                    HStack(spacing: 5) {
                        Text("Overlay:")
                            .font(.system(size: 10, weight: .semibold))
                            .foregroundStyle(p.muted)
                        ForEach(IqaOverlayMode.allCases) { mode in
                            let selected = state.iqaOverlayMode == mode
                            Button {
                                state.iqaOverlayMode = mode
                                state.persistPrefs()
                            } label: {
                                Text(mode.label)
                                    .font(.system(size: 10, weight: selected ? .bold : .medium))
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 4)
                                    .background(selected ? p.brass : p.panel.opacity(0.65), in: Capsule())
                                    .foregroundStyle(selected ? p.ground : p.ink)
                                    .overlay(Capsule().stroke(selected ? p.brass : p.line, lineWidth: 1))
                            }
                            .buttonStyle(.plain)
                        }
                        Spacer()
                        Button {
                            state.drumLabCoupled.toggle()
                            state.persistPrefs()
                        } label: {
                            Text(state.drumLabCoupled ? "DrumLab ON" : "DrumLab")
                                .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                                .padding(.horizontal, 7)
                                .padding(.vertical, 4)
                                .background(state.drumLabCoupled ? p.accentBlue.opacity(0.22) : p.panel.opacity(0.6), in: Capsule())
                                .foregroundStyle(state.drumLabCoupled ? p.accentBlue : p.muted)
                                .overlay(Capsule().stroke(state.drumLabCoupled ? p.accentBlue : p.line, lineWidth: 1))
                        }
                        .buttonStyle(.plain)
                    }

                    Button {
                        onDismiss?()
                        state.openIqaStudioFromOverlay()
                    } label: {
                        HStack(spacing: 8) {
                            SayrIcon(.iqa, size: 14, palette: p, active: true)
                            Text("Abrir Iqa' Studio (Biblioteca Rítmica & Metrônomo)")
                                .font(.system(size: 11, weight: .bold))
                            Spacer()
                            Image(systemName: "arrow.up.right")
                                .font(.system(size: 10, weight: .bold))
                        }
                        .padding(.horizontal, 10)
                        .padding(.vertical, 8)
                        .background(p.brass.opacity(0.16), in: RoundedRectangle(cornerRadius: 8))
                        .foregroundStyle(p.brass)
                        .overlay(RoundedRectangle(cornerRadius: 8).stroke(p.brass.opacity(0.55), lineWidth: 1))
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(14)
        }
        .frame(width: 400, height: 460)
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
