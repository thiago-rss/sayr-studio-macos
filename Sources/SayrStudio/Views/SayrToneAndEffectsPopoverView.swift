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

    private static func presets(for portal: PortalKind) -> [ToneFXPreset] {
        switch portal {
        case .microlab:
            return [
                ToneFXPreset(id: "piano_concert", name: "Piano Concerto", eqLow: 1, eqMid: 0, eqHigh: 1, drive: 0.0, chorus: 0.0, delay: 0.0, shimmer: 0.0, room: 0.28),
                ToneFXPreset(id: "rhodes_warm", name: "Rhodes Quente", eqLow: 2, eqMid: 1, eqHigh: -1, drive: 0.14, chorus: 0.24, delay: 0.12, shimmer: 0.0, room: 0.22),
                ToneFXPreset(id: "harpsichord_chamber", name: "Câmara Barroca", eqLow: -1, eqMid: 1, eqHigh: 2, drive: 0.0, chorus: 0.0, delay: 0.0, shimmer: 0.0, room: 0.34),
                ToneFXPreset(id: "organ_hall", name: "Catedral", eqLow: 2, eqMid: 0, eqHigh: 1, drive: 0.04, chorus: 0.08, delay: 0.14, shimmer: 0.22, room: 0.56),
                ToneFXPreset(id: "studio_dry", name: "Estúdio Dry", eqLow: 0, eqMid: 0, eqHigh: 0, drive: 0.0, chorus: 0.0, delay: 0.0, shimmer: 0.0, room: 0.06),
                ToneFXPreset(id: "stage_shimmer", name: "Palco Shimmer", eqLow: 0, eqMid: 1, eqHigh: 2, drive: 0.06, chorus: 0.20, delay: 0.26, shimmer: 0.40, room: 0.44),
            ]
        case .basslab:
            return [
                ToneFXPreset(id: "bass_punch", name: "J/P Studio Punch", eqLow: 3, eqMid: 1, eqHigh: -1, drive: 0.08, chorus: 0.0, delay: 0.0, shimmer: 0.0, room: 0.10),
                ToneFXPreset(id: "fretless_warm", name: "Fretless Mwah", eqLow: 2, eqMid: 3, eqHigh: -2, drive: 0.10, chorus: 0.16, delay: 0.08, shimmer: 0.0, room: 0.20),
                ToneFXPreset(id: "upright_wood", name: "Madeira Acústica", eqLow: 3, eqMid: 0, eqHigh: -3, drive: 0.0, chorus: 0.0, delay: 0.0, shimmer: 0.0, room: 0.26),
                ToneFXPreset(id: "dub_sub", name: "Dub Sub Quente", eqLow: 5, eqMid: -2, eqHigh: -5, drive: 0.16, chorus: 0.0, delay: 0.22, shimmer: 0.0, room: 0.18),
                ToneFXPreset(id: "chorus_jbass", name: "Chorus 80s", eqLow: 2, eqMid: 1, eqHigh: 1, drive: 0.06, chorus: 0.34, delay: 0.10, shimmer: 0.0, room: 0.22),
                ToneFXPreset(id: "studio_dry", name: "DI Seco", eqLow: 0, eqMid: 0, eqHigh: 0, drive: 0.0, chorus: 0.0, delay: 0.0, shimmer: 0.0, room: 0.02),
            ]
        case .fretlab:
            return [
                ToneFXPreset(id: "steel_natural", name: "Violão Natural", eqLow: 1, eqMid: 0, eqHigh: 1, drive: 0.0, chorus: 0.0, delay: 0.0, shimmer: 0.0, room: 0.22),
                ToneFXPreset(id: "nylon_intimate", name: "Nylon Íntimo", eqLow: 2, eqMid: 1, eqHigh: -2, drive: 0.0, chorus: 0.0, delay: 0.0, shimmer: 0.0, room: 0.28),
                ToneFXPreset(id: "jazz_clean", name: "Jazz Clean Amp", eqLow: 2, eqMid: 2, eqHigh: -3, drive: 0.06, chorus: 0.12, delay: 0.10, shimmer: 0.0, room: 0.24),
                ToneFXPreset(id: "tube_drive", name: "Drive Valvular", eqLow: 1, eqMid: 3, eqHigh: 1, drive: 0.42, chorus: 0.06, delay: 0.18, shimmer: 0.0, room: 0.20),
                ToneFXPreset(id: "studio_dry", name: "Estúdio Dry", eqLow: 0, eqMid: 0, eqHigh: 0, drive: 0.0, chorus: 0.0, delay: 0.0, shimmer: 0.0, room: 0.05),
                ToneFXPreset(id: "stage_shimmer", name: "Palco Shimmer", eqLow: 0, eqMid: 1, eqHigh: 2, drive: 0.08, chorus: 0.24, delay: 0.28, shimmer: 0.42, room: 0.44),
            ]
        default:
            return [
                ToneFXPreset(id: "dry_damascus", name: "Oud Damasco Seco", eqLow: 1, eqMid: 0, eqHigh: -1, drive: 0.0, chorus: 0.0, delay: 0.0, shimmer: 0.0, room: 0.14),
                ToneFXPreset(id: "damascus_room", name: "Sala de Damasco", eqLow: 1, eqMid: 1, eqHigh: 0, drive: 0.05, chorus: 0.08, delay: 0.12, shimmer: 0.06, room: 0.34),
                ToneFXPreset(id: "stage_shimmer", name: "Palco Shimmer", eqLow: 0, eqMid: 1, eqHigh: 2, drive: 0.10, chorus: 0.24, delay: 0.28, shimmer: 0.44, room: 0.48),
                ToneFXPreset(id: "fretless_warm", name: "Madeira Quente", eqLow: 3, eqMid: 2, eqHigh: -2, drive: 0.08, chorus: 0.10, delay: 0.08, shimmer: 0.0, room: 0.24),
                ToneFXPreset(id: "studio_dry", name: "Estúdio Dry", eqLow: 0, eqMid: 0, eqHigh: 0, drive: 0.0, chorus: 0.0, delay: 0.0, shimmer: 0.0, room: 0.04),
                ToneFXPreset(id: "tape_psych", name: "Tape Psicodélico", eqLow: 1, eqMid: 0, eqHigh: 2, drive: 0.32, chorus: 0.38, delay: 0.48, shimmer: 0.36, room: 0.42),
            ]
        }
    }

    private var previewQuarterTone: Int {
        let isBass = portal == .basslab || AcousticTimbre.bassLabTimbres.contains(state.acousticTimbre)
        return (isBass ? 60 : 120) + state.rootQ
    }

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
        state.playNote(quarterTone: previewQuarterTone, velocity: 0.80, recordToMotif: false)
    }

    public var body: some View {
        let p = state.palette
        let timbres = state.allowedTimbres(for: portal)
        let activePresets = Self.presets(for: portal)
        VStack(alignment: .leading, spacing: 11) {
                // 0. Presets 1-Clique de Timbre & FX (específicos por estúdio)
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
                        ForEach(activePresets) { preset in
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

                // 1. Timbre do Instrumento (hierarquia específica por estúdio)
                VStack(alignment: .leading, spacing: 6) {
                    HStack {
                        Text(portal == .microlab ? "TECLAS & REFERÊNCIAS" : (portal == .basslab ? "TIMBRE DO BAIXO" : (portal == .fretlab ? "VIOLÃO, GUITARRA & CORDAS" : "TIMBRE DO INSTRUMENTO")))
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
                                let q = (portal == .basslab || AcousticTimbre.bassLabTimbres.contains(t) ? 60 : 120) + state.rootQ
                                state.playNote(quarterTone: q, velocity: 0.82, recordToMotif: false)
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

                    if portal == .oud || portal == .fretlab {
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
                            state.fxRack.svfMode = 0
                            state.fxRack.phaserMix = 0
                            state.fxRack.tremoloDepth = 0
                            state.fxRack.springMix = 0
                            state.fxRack.lfoToFilter = 0
                            state.fxRack.envToFilter = 0
                            state.fxRack.duckShimmer = 0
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
                    fxRow(title: portal == .oud ? "Mic (Roseta ↔ Sala)" : "Posição de Microfone", value: Binding(
                        get: { state.stereoMicPosition },
                        set: { state.stereoMicPosition = $0; state.syncAcousticModel() }
                    ), p: p)
                    if portal != .basslab && portal != .microlab {
                        fxRow(title: "Cordas Simpáticas", value: Binding(
                            get: { state.sympatheticResonance },
                            set: { state.sympatheticResonance = $0; state.syncAcousticModel() }
                        ), p: p)
                    }
                }

                Divider().overlay(p.line.opacity(0.5))

                if state.workspaceProfile.showsProductionFXRack {
                // 4b. Fase 7B: Rack FX v2 (Filtro SVF, Optical Phaser, Tremolo/Auto-Pan, Spring Reverb) & Modulação
                VStack(alignment: .leading, spacing: 5) {
                    HStack {
                        Text("FX v2 & MODULAÇÃO (DSP C++20)")
                            .font(.system(size: 10, weight: .bold, design: .monospaced))
                            .foregroundStyle(p.muted)
                        Spacer()
                        HStack(spacing: 4) {
                            ForEach([(0, "Off"), (1, "LP"), (2, "BP"), (3, "HP")], id: \.0) { modeId, label in
                                let active = state.fxRack.svfMode == modeId
                                Button(label) {
                                    state.fxRack.svfMode = modeId
                                    state.syncFXRack()
                                }
                                .buttonStyle(.plain)
                                .font(.system(size: 9, weight: .bold, design: .monospaced))
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2.5)
                                .background(active ? p.brass : p.panel.opacity(0.65), in: RoundedRectangle(cornerRadius: 4))
                                .foregroundStyle(active ? p.ground : p.ink)
                                .overlay(RoundedRectangle(cornerRadius: 4).stroke(active ? p.brass : p.line, lineWidth: 1))
                            }
                        }
                    }

                    if state.fxRack.svfMode != 0 {
                        HStack(spacing: 8) {
                            Text("Corte SVF")
                                .font(.system(size: 10.5, weight: .medium))
                                .foregroundStyle(p.ink)
                                .frame(width: 118, alignment: .leading)
                            Slider(value: Binding(
                                get: { state.fxRack.svfCutoffHz },
                                set: { state.fxRack.svfCutoffHz = $0; state.syncFXRack() }
                            ), in: 120...14000)
                            .tint(p.brass)
                            Text("\(Int(state.fxRack.svfCutoffHz.rounded()))Hz")
                                .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                                .foregroundStyle(p.muted)
                                .frame(width: 44, alignment: .trailing)
                        }
                        HStack(spacing: 8) {
                            Text("Ressonância Q")
                                .font(.system(size: 10.5, weight: .medium))
                                .foregroundStyle(p.ink)
                                .frame(width: 118, alignment: .leading)
                            Slider(value: Binding(
                                get: { state.fxRack.svfResonance },
                                set: { state.fxRack.svfResonance = $0; state.syncFXRack() }
                            ), in: 0.5...8.0)
                            .tint(p.brass)
                            Text(String(format: "%.1f", state.fxRack.svfResonance))
                                .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                                .foregroundStyle(p.muted)
                                .frame(width: 44, alignment: .trailing)
                        }
                        fxRow(title: "LFO -> Filtro", value: Binding(
                            get: { state.fxRack.lfoToFilter },
                            set: { state.fxRack.lfoToFilter = $0; state.syncFXRack() }
                        ), p: p)
                        fxRow(title: "Env -> Filtro", value: Binding(
                            get: { state.fxRack.envToFilter },
                            set: { state.fxRack.envToFilter = $0; state.syncFXRack() }
                        ), p: p)
                    }

                    fxRow(title: "Phaser Óptico (4x)", value: Binding(
                        get: { state.fxRack.phaserMix },
                        set: { state.fxRack.phaserMix = $0; state.syncFXRack() }
                    ), p: p)
                    fxRow(title: "Tremolo / Auto-Pan", value: Binding(
                        get: { state.fxRack.tremoloDepth },
                        set: { state.fxRack.tremoloDepth = $0; state.syncFXRack() }
                    ), p: p)
                    if state.fxRack.tremoloDepth > 0.01 {
                        HStack(spacing: 8) {
                            Text("Taxa Tremolo")
                                .font(.system(size: 10.5, weight: .medium))
                                .foregroundStyle(p.ink)
                                .frame(width: 118, alignment: .leading)
                            Slider(value: Binding(
                                get: { state.fxRack.tremoloRateHz },
                                set: { state.fxRack.tremoloRateHz = $0; state.syncFXRack() }
                            ), in: 0.5...14.0)
                            .tint(p.accentBlue)
                            Text(String(format: "%.1fHz", state.fxRack.tremoloRateHz))
                                .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                                .foregroundStyle(p.muted)
                                .frame(width: 44, alignment: .trailing)
                        }
                    }
                    fxRow(title: "Spring Reverb", value: Binding(
                        get: { state.fxRack.springMix },
                        set: { state.fxRack.springMix = $0; state.syncFXRack() }
                    ), p: p)
                    if state.fxRack.shimmerMix > 0.01 {
                        fxRow(title: "Ducking Shimmer", value: Binding(
                            get: { state.fxRack.duckShimmer },
                            set: { state.fxRack.duckShimmer = $0; state.syncFXRack() }
                        ), p: p)
                    }
                }

                Divider().overlay(p.line.opacity(0.5))

                // 4c. Fase 7A & 8A: Host Nativo de Plugins Externos AUv3 / AU (3 slots seriais)
                SayrExternalAUv3RackSection(state: state, host: state.auv3Host, p: p)

                // 4d. Studio Rack Unificado por domínio musical, Modo Palco e Captura Retroativa
                HStack(spacing: 6) {
                    Button {
                        onDismiss?()
                        state.unifiedStudioRackTab = 1
                        state.showUnifiedStudioRack = true
                    } label: {
                        Text("FX v3 & Palco 2D")
                            .font(.system(size: 10, weight: .bold))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 6)
                            .background(p.brass.opacity(0.18), in: RoundedRectangle(cornerRadius: 6))
                            .foregroundStyle(p.brass)
                            .overlay(RoundedRectangle(cornerRadius: 6).stroke(p.brass.opacity(0.5), lineWidth: 1))
                    }
                    .buttonStyle(.plain)

                    Button {
                        onDismiss?()
                        state.showLiveStageDeck = true
                    } label: {
                        Text("Modo Palco")
                            .font(.system(size: 10, weight: .bold))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 6)
                            .background(p.accentBlue.opacity(0.18), in: RoundedRectangle(cornerRadius: 6))
                            .foregroundStyle(p.accentBlue)
                            .overlay(RoundedRectangle(cornerRadius: 6).stroke(p.accentBlue.opacity(0.5), lineWidth: 1))
                    }
                    .buttonStyle(.plain)

                    Button {
                        state.captureRetroactiveLastMinute(seconds: 60.0)
                    } label: {
                        Text("Capturar 60s")
                            .font(.system(size: 10, weight: .bold))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 6)
                            .background(p.panel.opacity(0.75), in: RoundedRectangle(cornerRadius: 6))
                            .foregroundStyle(p.ink)
                            .overlay(RoundedRectangle(cornerRadius: 6).stroke(p.line, lineWidth: 1))
                    }
                    .buttonStyle(.plain)
                }

                // 4e. Studio Rack: Acústica, IR True Stereo 4ch & Expressividade (Legato/Zahfa/Rash)
                Button {
                    onDismiss?()
                    state.unifiedStudioRackTab = 0
                    state.showUnifiedStudioRack = true
                } label: {
                    HStack(spacing: 6) {
                        Text("Studio Rack · Acústica · IR 4ch · Legato/Rash · Pré-Amp")
                            .font(.system(size: 10, weight: .bold))
                            .lineLimit(1)
                        Spacer()
                        Image(systemName: "arrow.up.right")
                            .font(.system(size: 9.5, weight: .bold))
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(p.brass.opacity(0.14), in: RoundedRectangle(cornerRadius: 6))
                    .foregroundStyle(p.brass)
                    .overlay(RoundedRectangle(cornerRadius: 6).stroke(p.brass.opacity(0.45), lineWidth: 1))
                }
                .buttonStyle(.plain)

                // 4f. Studio Rack: Arranjador Timeline, Looper, Partitura 24-TET & DAW Vault
                Button {
                    onDismiss?()
                    state.unifiedStudioRackTab = 3
                    state.showUnifiedStudioRack = true
                } label: {
                    HStack(spacing: 6) {
                        Text("Arranjador & Cenas · Looper · Partitura 24-TET · DAW Vault")
                            .font(.system(size: 10, weight: .bold))
                            .lineLimit(1)
                        Spacer()
                        Image(systemName: "arrow.up.right")
                            .font(.system(size: 9.5, weight: .bold))
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(p.accentBlue.opacity(0.14), in: RoundedRectangle(cornerRadius: 6))
                    .foregroundStyle(p.accentBlue)
                    .overlay(RoundedRectangle(cornerRadius: 6).stroke(p.accentBlue.opacity(0.45), lineWidth: 1))
                }
                .buttonStyle(.plain)
                } else {
                    Button {
                        state.setWorkspaceProfile(.production)
                    } label: {
                        HStack(spacing: 8) {
                            Image(systemName: "slider.horizontal.3")
                                .font(.system(size: 11, weight: .bold))
                            VStack(alignment: .leading, spacing: 1) {
                                Text("Ativar Modo Produção (Studio Rack & Plugins AUv3)")
                                    .font(.system(size: 10.5, weight: .bold))
                                    .lineLimit(1)
                                Text("Libera FX v2/v3, Host AUv3 externo, Arranjador, Looper e DAW Vault")
                                    .font(.system(size: 9.2))
                                    .foregroundStyle(p.muted)
                                    .lineLimit(1)
                            }
                            Spacer()
                            Image(systemName: "arrow.up.right")
                                .font(.system(size: 9.5, weight: .bold))
                        }
                        .padding(.horizontal, 10)
                        .padding(.vertical, 7)
                        .background(p.brass.opacity(0.12), in: RoundedRectangle(cornerRadius: 7))
                        .foregroundStyle(p.brass)
                        .overlay(RoundedRectangle(cornerRadius: 7).stroke(p.brass.opacity(0.42), lineWidth: 1))
                    }
                    .buttonStyle(.plain)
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
        .frame(maxWidth: .infinity, alignment: .leading)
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

/// Fase 7A: Seção dedicada para 3 slots de Insert AUv3/AU externos no motor nativo macOS.
private struct SayrExternalAUv3RackSection: View {
    @ObservedObject var state: StudioState
    @ObservedObject var host: SayrAUv3PluginHost
    let p: SayrPalette

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text("PLUGINS EXTERNOS (AUv3 / AU)")
                    .font(.system(size: 10, weight: .bold, design: .monospaced))
                    .foregroundStyle(p.muted)
                Spacer()
                Button(host.isScanning ? "Escaneando..." : "Escanear (\(host.availableEffects.count))") {
                    state.refreshExternalAUv3Effects()
                }
                .buttonStyle(.plain)
                .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                .foregroundStyle(p.brass)
                .disabled(host.isScanning)
            }

            ForEach(0..<SayrAUv3PluginHost.maxSlots, id: \.self) { slotIdx in
                let slotState = host.slots[slotIdx]
                HStack(spacing: 6) {
                    Text("S\(slotIdx + 1)")
                        .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                        .foregroundStyle(p.muted)
                        .frame(width: 20, alignment: .leading)

                    if let st = slotState {
                        Text(st.plugin.name)
                            .font(.system(size: 10, weight: .semibold))
                            .foregroundStyle(st.bypassed ? p.muted : p.ink)
                            .lineLimit(1)
                            .frame(maxWidth: .infinity, alignment: .leading)

                        Button(st.bypassed ? "BYP" : "ON") {
                            state.toggleExternalAUv3Bypass(slot: slotIdx)
                        }
                        .buttonStyle(.plain)
                        .font(.system(size: 9, weight: .bold, design: .monospaced))
                        .padding(.horizontal, 6)
                        .padding(.vertical, 3)
                        .background(st.bypassed ? p.panel : p.accentBlue.opacity(0.22), in: RoundedRectangle(cornerRadius: 4))
                        .foregroundStyle(st.bypassed ? p.muted : p.accentBlue)
                        .overlay(RoundedRectangle(cornerRadius: 4).stroke(st.bypassed ? p.line : p.accentBlue, lineWidth: 1))

                        Button("UI") {
                            state.openExternalAUv3UI(slot: slotIdx)
                        }
                        .buttonStyle(.plain)
                        .font(.system(size: 9, weight: .bold, design: .monospaced))
                        .padding(.horizontal, 6)
                        .padding(.vertical, 3)
                        .background(p.brass.opacity(0.18), in: RoundedRectangle(cornerRadius: 4))
                        .foregroundStyle(p.brass)
                        .overlay(RoundedRectangle(cornerRadius: 4).stroke(p.brass.opacity(0.5), lineWidth: 1))

                        Button {
                            state.removeExternalAUv3(slot: slotIdx)
                        } label: {
                            Image(systemName: "xmark")
                                .font(.system(size: 9, weight: .bold))
                                .foregroundStyle(p.muted)
                                .padding(4)
                        }
                        .buttonStyle(.plain)
                    } else {
                        Menu {
                            if host.availableEffects.isEmpty {
                                Button("Escanear efeitos instalados no macOS") {
                                    state.refreshExternalAUv3Effects()
                                }
                            } else {
                                ForEach(host.availableEffects) { plugin in
                                    Button(plugin.displayLabel) {
                                        state.loadExternalAUv3(plugin, intoSlot: slotIdx)
                                    }
                                }
                            }
                        } label: {
                            HStack {
                                Text("Inserir efeito AUv3 / AU...")
                                    .font(.system(size: 10, weight: .medium))
                                    .foregroundStyle(p.muted)
                                Spacer()
                                Image(systemName: "chevron.down")
                                    .font(.system(size: 8.5, weight: .bold))
                                    .foregroundStyle(p.muted)
                            }
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                            .background(p.panel.opacity(0.55), in: RoundedRectangle(cornerRadius: 5))
                            .overlay(RoundedRectangle(cornerRadius: 5).stroke(p.line, lineWidth: 1))
                        }
                        .menuStyle(.borderlessButton)
                    }
                }
            }

            if !host.lastStatus.isEmpty {
                Text(host.lastStatus)
                    .font(.system(size: 9, weight: .medium, design: .monospaced))
                    .foregroundStyle(p.muted)
                    .lineLimit(1)
            }
        }
        .onAppear {
            if host.availableEffects.isEmpty && !host.isScanning {
                host.refreshAvailableEffects()
            }
        }
    }
}
