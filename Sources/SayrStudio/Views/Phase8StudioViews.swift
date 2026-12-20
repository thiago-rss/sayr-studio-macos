import SwiftUI

// MARK: - Phase 8 Lab Sheet (8A Host AUv3 Pro, 8B FX Microtonal & Matriz, 8C Morph & Captura, 8D Palco 2D, Takht & Ornamentos)

public struct SayrPhase8LabSheetView: View {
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
                    Text("ESTÚDIO FX v3 · MOTOR MICROTONAL & PALCO 2D")
                        .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                        .foregroundStyle(p.brass)
                    Text("Fase 8 · DSP C++20, AUv3 Pro, Morph & Takht Reativo")
                        .font(.system(size: 16, weight: .semibold, design: .serif))
                        .foregroundStyle(p.ink)
                }
                Spacer()
                Button("Modo Palco") {
                    state.showPhase8LabSheet = false
                    state.showLiveStageDeck = true
                }
                .buttonStyle(.plain)
                .font(.system(size: 10.5, weight: .bold))
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .background(p.brass.opacity(0.18), in: Capsule())
                .foregroundStyle(p.brass)
                .overlay(Capsule().stroke(p.brass.opacity(0.5), lineWidth: 1))

                Button("Fechar") {
                    state.showPhase8LabSheet = false
                }
                .buttonStyle(.plain)
                .font(.system(size: 11, weight: .semibold))
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .background(p.panel, in: Capsule())
                .foregroundStyle(p.ink)
                .overlay(Capsule().stroke(p.line, lineWidth: 1))
            }
            .padding(.horizontal, 18)
            .padding(.vertical, 12)
            .background(p.panel.opacity(0.85))

            // Tab Strip
            HStack(spacing: 6) {
                tabButton(0, title: "FX Microtonal & Matriz", p: p)
                tabButton(1, title: "Host AUv3 Pro & Cadeias", p: p)
                tabButton(2, title: "Morph A/B & Ornamentos", p: p)
                tabButton(3, title: "Palco 2D & Takht", p: p)
            }
            .padding(.horizontal, 18)
            .padding(.vertical, 8)
            .background(p.ground.opacity(0.6))

            Divider().overlay(p.line)

            ScrollView {
                Group {
                    switch state.phase8LabSelectedTab {
                    case 0: fxMicrotonalAndMatrixTab(p: p)
                    case 1: auv3HostProTab(p: p)
                    case 2: morphAndOrnamentsTab(p: p)
                    default: stage2DAndTakhtTab(p: p)
                    }
                }
                .padding(18)
            }
        }
        .frame(minWidth: 720, minHeight: 560)
        .background(p.ground)
    }

    private func tabButton(_ idx: Int, title: String, p: SayrPalette) -> some View {
        let active = state.phase8LabSelectedTab == idx
        return Button(title) {
            state.phase8LabSelectedTab = idx
        }
        .buttonStyle(.plain)
        .font(.system(size: 10.5, weight: active ? .bold : .medium))
        .padding(.horizontal, 12)
        .padding(.vertical, 6)
        .background(active ? p.brass : p.panel.opacity(0.7), in: Capsule())
        .foregroundStyle(active ? p.ground : p.ink)
        .overlay(Capsule().stroke(active ? p.brass : p.line, lineWidth: 1))
    }

    // MARK: - Tab 0: Phase 8B Microtonal FX & 6-Slot Mod Matrix

    private func fxMicrotonalAndMatrixTab(p: SayrPalette) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            // Modal Harmonizer 24-TET
            sectionCard(title: "HARMONIZER MODAL 24-TET (2 VOZES TRAVADAS NO MAQAM)", p: p) {
                HStack {
                    sliderRow("Mix", value: Binding(
                        get: { state.fxPhase8.harmonizerMix },
                        set: { state.fxPhase8.harmonizerMix = $0; state.syncFXRack() }
                    ), range: 0...1, fmt: { "\(Int(($0 * 100).rounded()))%" }, p: p)
                    Button("Travar no Maqam Ativo") {
                        state.syncHarmonizerToActiveMaqam()
                    }
                    .buttonStyle(.plain)
                    .font(.system(size: 10, weight: .bold))
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(p.brass.opacity(0.18), in: RoundedRectangle(cornerRadius: 6))
                    .foregroundStyle(p.brass)
                    .overlay(RoundedRectangle(cornerRadius: 6).stroke(p.brass.opacity(0.5), lineWidth: 1))
                }
                sliderRow("Voz 1 (cents)", value: Binding(
                    get: { state.fxPhase8.harmonizerVoice1Cents },
                    set: { state.fxPhase8.harmonizerVoice1Cents = $0; state.syncFXRack() }
                ), range: -1200...1200, fmt: { String(format: "%+.0f¢", $0) }, p: p)
                sliderRow("Voz 2 (cents)", value: Binding(
                    get: { state.fxPhase8.harmonizerVoice2Cents },
                    set: { state.fxPhase8.harmonizerVoice2Cents = $0; state.syncFXRack() }
                ), range: -1200...1200, fmt: { String(format: "%+.0f¢", $0) }, p: p)
            }

            // Granular Cloud
            sectionCard(title: "NUVEM GRANULAR (8 GRÃOS HANN · TEXTURAS AMBIENTAIS)", p: p) {
                sliderRow("Mix Granular", value: Binding(
                    get: { state.fxPhase8.granularMix },
                    set: { state.fxPhase8.granularMix = $0; state.syncFXRack() }
                ), range: 0...1, fmt: { "\(Int(($0 * 100).rounded()))%" }, p: p)
                sliderRow("Tamanho Grão", value: Binding(
                    get: { state.fxPhase8.granularGrainMs },
                    set: { state.fxPhase8.granularGrainMs = $0; state.syncFXRack() }
                ), range: 30...260, fmt: { String(format: "%.0f ms", $0) }, p: p)
                sliderRow("Pitch (cents)", value: Binding(
                    get: { state.fxPhase8.granularPitchCents },
                    set: { state.fxPhase8.granularPitchCents = $0; state.syncFXRack() }
                ), range: -1200...1200, fmt: { String(format: "%+.0f¢", $0) }, p: p)
                sliderRow("Dispersão Spray", value: Binding(
                    get: { state.fxPhase8.granularSpray },
                    set: { state.fxPhase8.granularSpray = $0; state.syncFXRack() }
                ), range: 0...1, fmt: { "\(Int(($0 * 100).rounded()))%" }, p: p)
            }

            // Magnetic Tape Echo + Mid/Side
            sectionCard(title: "TAPE ECHO MAGNÉTICO (SYNC IQA' ÍMPAR) & MID/SIDE", p: p) {
                HStack {
                    Toggle("Sincronizar com Iqa' (\(state.currentIqa.name))", isOn: Binding(
                        get: { state.fxPhase8.tapeEchoSyncToIqa },
                        set: { state.fxPhase8.tapeEchoSyncToIqa = $0; state.syncFXRack() }
                    ))
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(p.ink)
                    Spacer()
                    Button("Calcular Tempo Iqa'") {
                        state.syncTapeEchoToActiveIqa()
                    }
                    .buttonStyle(.plain)
                    .font(.system(size: 10, weight: .bold))
                    .padding(.horizontal, 9)
                    .padding(.vertical, 4)
                    .background(p.accentBlue.opacity(0.18), in: RoundedRectangle(cornerRadius: 6))
                    .foregroundStyle(p.accentBlue)
                }
                sliderRow("Mix Tape Echo", value: Binding(
                    get: { state.fxPhase8.tapeEchoMix },
                    set: { state.fxPhase8.tapeEchoMix = $0; state.syncFXRack() }
                ), range: 0...1, fmt: { "\(Int(($0 * 100).rounded()))%" }, p: p)
                sliderRow("Tempo", value: Binding(
                    get: { state.fxPhase8.tapeEchoTimeMs },
                    set: { state.fxPhase8.tapeEchoTimeMs = $0; state.syncFXRack() }
                ), range: 50...1400, fmt: { String(format: "%.0f ms", $0) }, p: p)
                sliderRow("Feedback", value: Binding(
                    get: { state.fxPhase8.tapeEchoFeedback },
                    set: { state.fxPhase8.tapeEchoFeedback = $0; state.syncFXRack() }
                ), range: 0...0.88, fmt: { "\(Int(($0 * 100).rounded()))%" }, p: p)
                sliderRow("Wow / Flutter", value: Binding(
                    get: { state.fxPhase8.tapeEchoWowFlutter },
                    set: { state.fxPhase8.tapeEchoWowFlutter = $0; state.syncFXRack() }
                ), range: 0...1, fmt: { "\(Int(($0 * 100).rounded()))%" }, p: p)
                Divider().overlay(p.line.opacity(0.5))
                sliderRow("Largura Mid/Side", value: Binding(
                    get: { state.fxPhase8.midSideWidth },
                    set: { state.fxPhase8.midSideWidth = $0; state.syncFXRack() }
                ), range: 0...2.0, fmt: { String(format: "%.0f%%", $0 * 100) }, p: p)
                sliderRow("Bass Mono-Maker", value: Binding(
                    get: { state.fxPhase8.bassMonoHz },
                    set: { state.fxPhase8.bassMonoHz = $0; state.syncFXRack() }
                ), range: 0...300, fmt: { $0 < 20 ? "Off" : String(format: "%.0f Hz", $0) }, p: p)
            }

            // 6-Slot Mod Matrix
            sectionCard(title: "MATRIZ DE MODULAÇÃO (6 SLOTS EM TEMPO REAL)", p: p) {
                ForEach(0..<min(6, state.fxPhase8.modSlots.count), id: \.self) { idx in
                    HStack(spacing: 8) {
                        Text("M\(idx + 1)")
                            .font(.system(size: 10, weight: .bold, design: .monospaced))
                            .foregroundStyle(p.muted)
                            .frame(width: 24, alignment: .leading)
                        Picker("Fonte", selection: Binding(
                            get: { state.fxPhase8.modSlots[idx].sourceId },
                            set: { state.fxPhase8.modSlots[idx].sourceId = $0; state.syncFXRack() }
                        )) {
                            ForEach(SayrFXModSlot.sourceNames, id: \.0) { item in
                                Text(item.1).tag(item.0)
                            }
                        }
                        .labelsHidden()
                        .frame(width: 128)
                        Image(systemName: "arrow.right")
                            .font(.system(size: 9))
                            .foregroundStyle(p.muted)
                        Picker("Destino", selection: Binding(
                            get: { state.fxPhase8.modSlots[idx].destId },
                            set: { state.fxPhase8.modSlots[idx].destId = $0; state.syncFXRack() }
                        )) {
                            ForEach(SayrFXModSlot.destNames, id: \.0) { item in
                                Text(item.1).tag(item.0)
                            }
                        }
                        .labelsHidden()
                        .frame(width: 136)
                        Slider(value: Binding(
                            get: { state.fxPhase8.modSlots[idx].amount },
                            set: { state.fxPhase8.modSlots[idx].amount = $0; state.syncFXRack() }
                        ), in: -1...1)
                        .tint(p.brass)
                        Text(String(format: "%+.0f%%", state.fxPhase8.modSlots[idx].amount * 100))
                            .font(.system(size: 10, weight: .bold, design: .monospaced))
                            .foregroundStyle(p.muted)
                            .frame(width: 44, alignment: .trailing)
                    }
                }
            }
        }
    }

    // MARK: - Tab 1: Phase 8A Host AUv3 Pro (Per-Bus Inserts, External Instrument aumu, Saved FX Chains)

    private func auv3HostProTab(p: SayrPalette) -> some View {
        let host = state.auv3Host
        return VStack(alignment: .leading, spacing: 14) {
            sectionCard(title: "INSTRUMENTO AUv3 EXTERNO (aumu · MPE 14-BIT MICROTONAL)", p: p) {
                HStack(spacing: 8) {
                    if let inst = host.externalInstrumentInfo {
                        Text(inst.displayLabel)
                            .font(.system(size: 11.5, weight: .bold))
                            .foregroundStyle(host.externalInstrumentBypassed ? p.muted : p.ink)
                        Spacer()
                        Button(host.externalInstrumentBypassed ? "BYP" : "ON") { state.toggleExternalAUv3InstrumentBypass() }
                            .buttonStyle(.plain)
                            .font(.system(size: 10, weight: .bold, design: .monospaced))
                            .padding(.horizontal, 8).padding(.vertical, 4)
                            .background(host.externalInstrumentBypassed ? p.panel : p.accentBlue.opacity(0.22), in: RoundedRectangle(cornerRadius: 5))
                            .foregroundStyle(host.externalInstrumentBypassed ? p.muted : p.accentBlue)
                        Button("Abrir UI") { state.openExternalAUv3InstrumentUI() }
                            .buttonStyle(.plain)
                            .font(.system(size: 10, weight: .bold))
                            .padding(.horizontal, 8).padding(.vertical, 4)
                            .background(p.brass.opacity(0.2), in: RoundedRectangle(cornerRadius: 5))
                            .foregroundStyle(p.brass)
                        Button("Remover") { state.unloadExternalAUv3Instrument() }
                            .buttonStyle(.plain)
                            .font(.system(size: 10, weight: .semibold))
                            .foregroundStyle(p.statusDanger)
                    } else {
                        Menu {
                            if host.availableInstruments.isEmpty {
                                Button("Escanear instrumentos AUv3 instalados") {
                                    state.refreshExternalAUv3Instruments()
                                }
                            } else {
                                ForEach(host.availableInstruments) { plugin in
                                    Button(plugin.displayLabel) {
                                        state.loadExternalAUv3Instrument(plugin)
                                    }
                                }
                            }
                        } label: {
                            HStack {
                                Text("Selecionar sintetizador / sampler AUv3 (aumu)...")
                                    .font(.system(size: 11, weight: .medium))
                                    .foregroundStyle(p.muted)
                                Spacer()
                                Image(systemName: "chevron.down").foregroundStyle(p.muted)
                            }
                            .padding(.horizontal, 10)
                            .padding(.vertical, 7)
                            .background(p.panel, in: RoundedRectangle(cornerRadius: 7))
                            .overlay(RoundedRectangle(cornerRadius: 7).stroke(p.line, lineWidth: 1))
                        }
                        .menuStyle(.borderlessButton)

                        Button("Escanear (\(host.availableInstruments.count))") {
                            state.refreshExternalAUv3Instruments()
                        }
                        .buttonStyle(.plain)
                        .font(.system(size: 10, weight: .bold, design: .monospaced))
                        .foregroundStyle(p.brass)
                    }
                }
                Text("Todas as notas tocadas no Oud, FretLab, BassLab ou MicroLab enviam Pitch Bend 14-bit MPE com a afinação microtonal ativa.")
                    .font(.system(size: 10.5))
                    .foregroundStyle(p.muted)
            }

            sectionCard(title: "ROTEAMENTO DE INSERTS AUv3 POR BARRAMENTO", p: p) {
                ForEach(0..<SayrAUv3PluginHost.maxSlots, id: \.self) { idx in
                    HStack(spacing: 8) {
                        Text("Slot \(idx + 1)")
                            .font(.system(size: 10.5, weight: .bold, design: .monospaced))
                            .foregroundStyle(p.muted)
                            .frame(width: 48, alignment: .leading)
                        if let st = host.slots[idx] {
                            Text(st.plugin.name)
                                .font(.system(size: 11, weight: .semibold))
                                .foregroundStyle(p.ink)
                                .lineLimit(1)
                            Spacer()
                            Picker("Barramento", selection: Binding(
                                get: { st.bus },
                                set: { state.setExternalAUv3Bus(slot: idx, bus: $0) }
                            )) {
                                ForEach(AUv3InsertBus.allCases) { b in
                                    Text(b.rawValue).tag(b)
                                }
                            }
                            .labelsHidden()
                            .frame(width: 118)
                            Button("UI") { state.openExternalAUv3UI(slot: idx) }
                                .buttonStyle(.plain)
                                .font(.system(size: 10, weight: .bold))
                                .foregroundStyle(p.brass)
                        } else {
                            Text("Vazio — insira um efeito no popover Timbre & FX")
                                .font(.system(size: 10.5))
                                .foregroundStyle(p.muted)
                            Spacer()
                        }
                    }
                }
            }

            sectionCard(title: "CADEIAS DE FX SALVAS (INTERNO + AUv3 FULLSTATE)", p: p) {
                HStack(spacing: 8) {
                    TextField("Nome da cadeia (ex: Oud Damasco Tape)...", text: $state.phase8NewChainName)
                        .textFieldStyle(.roundedBorder)
                    Button("Salvar Cadeia Atual") {
                        state.saveCurrentFXChain(name: state.phase8NewChainName)
                        state.phase8NewChainName = ""
                    }
                    .buttonStyle(.plain)
                    .font(.system(size: 10.5, weight: .bold))
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(p.brass, in: RoundedRectangle(cornerRadius: 6))
                    .foregroundStyle(p.ground)
                }
                if state.savedFXChains.isEmpty {
                    Text("Nenhuma cadeia salva nesta sessão ainda.")
                        .font(.system(size: 10.5))
                        .foregroundStyle(p.muted)
                } else {
                    ForEach(state.savedFXChains) { chain in
                        HStack {
                            Text(chain.name)
                                .font(.system(size: 11, weight: .semibold))
                                .foregroundStyle(p.ink)
                            Spacer()
                            Button("Aplicar") {
                                state.applyFXChain(chain)
                            }
                            .buttonStyle(.plain)
                            .font(.system(size: 10, weight: .bold))
                            .padding(.horizontal, 9)
                            .padding(.vertical, 4)
                            .background(p.accentBlue.opacity(0.2), in: RoundedRectangle(cornerRadius: 5))
                            .foregroundStyle(p.accentBlue)
                        }
                    }
                }
            }
        }
        .onAppear {
            if host.availableInstruments.isEmpty && !host.isScanning {
                host.refreshAvailableEffects()
            }
        }
    }

    // MARK: - Tab 2: Phase 8C Morph A/B & Retroactive Capture + Phase 8D Ornament Lab

    private func morphAndOrnamentsTab(p: SayrPalette) -> some View {
        let consonance = state.temperamentMorph.currentConsonanceScore(
            rootHz: MicrotonalTheory.frequencyHz(forQuarterTone: Double(120 + state.rootQ), a4Hz: state.a4Hz),
            steps24: state.activeEntity.steps24
        )
        return VStack(alignment: .leading, spacing: 14) {
            sectionCard(title: "MORPH CONTÍNUO DE TEMPERAMENTO (A ↔ B · PLOMP-LEVELT)", p: p) {
                Toggle("Ativar Morph Contínuo A/B", isOn: $state.temperamentMorph.enabled)
                    .font(.system(size: 11.5, weight: .semibold))
                    .foregroundStyle(p.ink)
                HStack(spacing: 12) {
                    Picker("Perfil A", selection: $state.temperamentMorph.profileA) {
                        ForEach(TemperamentProfile.allCases) { t in
                            Text(t.rawValue).tag(t)
                        }
                    }
                    Picker("Perfil B", selection: $state.temperamentMorph.profileB) {
                        ForEach(TemperamentProfile.allCases) { t in
                            Text(t.rawValue).tag(t)
                        }
                    }
                }
                sliderRow("Morph Alpha", value: $state.temperamentMorph.alpha, range: 0...1, fmt: { "\(Int(($0 * 100).rounded()))%" }, p: p)
                HStack {
                    Text("Consonância Plomp-Levelt ao vivo:")
                        .font(.system(size: 11))
                        .foregroundStyle(p.muted)
                    Text(String(format: "%.1f%%", consonance))
                        .font(.system(size: 12, weight: .bold, design: .monospaced))
                        .foregroundStyle(p.statusOk)
                }
            }

            sectionCard(title: "CAPTURA RETROATIVA (BUFFER CONTÍNUO DE 90 SEGUNDOS)", p: p) {
                HStack {
                    Text("\(state.retroactiveBuffer.events.count) notas em memória pronta para resgate.")
                        .font(.system(size: 11))
                        .foregroundStyle(p.ink)
                    Spacer()
                    Button("Capturar Últimos 60s -> Motivo & Looper") {
                        state.captureRetroactiveLastMinute(seconds: 60.0)
                    }
                    .buttonStyle(.plain)
                    .font(.system(size: 10.5, weight: .bold))
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(p.brass, in: RoundedRectangle(cornerRadius: 6))
                    .foregroundStyle(p.ground)
                }
            }

            sectionCard(title: "LABORATÓRIO DE ORNAMENTOS MICROTONAIS (MELOGRAPH)", p: p) {
                Picker("Ornamento", selection: $state.selectedOrnamentKind) {
                    ForEach(OrnamentKind.allCases) { kind in
                        Text(kind.rawValue).tag(kind)
                    }
                }
                Text(state.selectedOrnamentKind.description)
                    .font(.system(size: 11))
                    .foregroundStyle(p.muted)
                HStack {
                    Button("Avaliar Última Frase no Melograph") {
                        state.evaluateCurrentOrnamentFromMelograph()
                    }
                    .buttonStyle(.plain)
                    .font(.system(size: 10.5, weight: .bold))
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(p.accentBlue.opacity(0.22), in: RoundedRectangle(cornerRadius: 6))
                    .foregroundStyle(p.accentBlue)
                    .overlay(RoundedRectangle(cornerRadius: 6).stroke(p.accentBlue, lineWidth: 1))
                    Spacer()
                    if let res = state.lastOrnamentResult {
                        Text("\(res.accuracyPct)% · \(res.verdict)")
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundStyle(p.ink)
                    }
                }
            }
        }
    }

    // MARK: - Tab 3: Phase 8D Acoustic Stage 2D & Reactive Takht Companion

    private func stage2DAndTakhtTab(p: SayrPalette) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            sectionCard(title: "PALCO ACÚSTICO 2D (ITD / ILD + ABSORÇÃO DE AR C++20)", p: p) {
                sliderRow("Azimute (Esq ↔ Dir)", value: Binding(
                    get: { state.fxPhase8.stageAzimuth },
                    set: { state.fxPhase8.stageAzimuth = $0; state.syncFXRack() }
                ), range: -1...1, fmt: { String(format: "%+.0f%%", $0 * 100) }, p: p)
                sliderRow("Distância (Frente ↔ Fundo)", value: Binding(
                    get: { state.fxPhase8.stageDistance },
                    set: { state.fxPhase8.stageDistance = $0; state.syncFXRack() }
                ), range: 0...1, fmt: { "\(Int(($0 * 100).rounded()))%" }, p: p)

                // Interactive semicircular chamber preview
                GeometryReader { geo in
                    ZStack {
                        RoundedRectangle(cornerRadius: 10)
                            .fill(p.ground.opacity(0.75))
                            .overlay(RoundedRectangle(cornerRadius: 10).stroke(p.line, lineWidth: 1))
                        ForEach(state.stage2DPositions) { item in
                            let cx = geo.size.width * (0.5 + item.azimuth * 0.42)
                            let cy = geo.size.height * (0.82 - item.distance * 0.65)
                            VStack(spacing: 2) {
                                Circle()
                                    .fill(item.id == "oud" ? p.brass : p.accentBlue)
                                    .frame(width: 14, height: 14)
                                Text(item.label)
                                    .font(.system(size: 9, weight: .bold))
                                    .foregroundStyle(p.ink)
                            }
                            .position(x: cx, y: cy)
                        }
                    }
                }
                .frame(height: 150)
            }

            sectionCard(title: "COMPANHEIRO TAKHT REATIVO (WAQFA · TARJAMA · AUTO-FILL)", p: p) {
                Toggle("Ativar Takht Companion Reativo", isOn: Binding(
                    get: { state.takhtCompanionEnabled },
                    set: { on in
                        state.takhtCompanionEnabled = on
                        state.takhtCompanion.enabled = on
                    }
                ))
                .font(.system(size: 11.5, weight: .semibold))
                .foregroundStyle(p.ink)
                Text("Monitora pausas de fraseado (Waqfa >= 1,1s) para responder com ecos modais (Tarjama) no Maqam ativo e sinalizar viradas de Iqa'.")
                    .font(.system(size: 11))
                    .foregroundStyle(p.muted)
                Button("Testar Resposta Tarjama Agora") {
                    state.takhtCompanionEnabled = true
                    state.takhtCompanion.enabled = true
                    state.triggerTakhtCompanionCheck()
                }
                .buttonStyle(.plain)
                .font(.system(size: 10.5, weight: .bold))
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(p.brass.opacity(0.2), in: RoundedRectangle(cornerRadius: 6))
                .foregroundStyle(p.brass)
                .overlay(RoundedRectangle(cornerRadius: 6).stroke(p.brass.opacity(0.5), lineWidth: 1))
            }
        }
    }

    private func sectionCard<Content: View>(title: String, p: SayrPalette, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.system(size: 10, weight: .bold, design: .monospaced))
                .foregroundStyle(p.brass)
            content()
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(p.panel.opacity(0.72), in: RoundedRectangle(cornerRadius: 10))
        .overlay(RoundedRectangle(cornerRadius: 10).stroke(p.line, lineWidth: 1))
    }

    private func sliderRow(
        _ title: String,
        value: Binding<Double>,
        range: ClosedRange<Double>,
        fmt: (Double) -> String,
        p: SayrPalette
    ) -> some View {
        HStack(spacing: 8) {
            Text(title)
                .font(.system(size: 11, weight: .medium))
                .foregroundStyle(p.ink)
                .frame(width: 145, alignment: .leading)
            Slider(value: value, in: range)
                .tint(p.brass)
            Text(fmt(value.wrappedValue))
                .font(.system(size: 10.5, weight: .bold, design: .monospaced))
                .foregroundStyle(p.muted)
                .frame(width: 58, alignment: .trailing)
        }
    }
}

// MARK: - Phase 8C: Live Performance Deck (Minimalist Stage View with Lock & Giant Pads)

public struct SayrLiveStageDeckView: View {
    @ObservedObject var state: StudioState

    public init(state: StudioState) {
        self.state = state
    }

    public var body: some View {
        let p = state.palette
        VStack(spacing: 18) {
            // Top Stage Bar
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("MODO PALCO · LIVE PERFORMANCE DECK")
                        .font(.system(size: 10, weight: .bold, design: .monospaced))
                        .foregroundStyle(p.brass)
                    Text("\(state.activeEntity.title) em \(state.currentRoot.label) · \(state.currentIqa.name) · \(state.bpm) BPM")
                        .font(.system(size: 20, weight: .semibold, design: .serif))
                        .foregroundStyle(p.ink)
                }
                Spacer()
                Button {
                    state.liveStageLocked.toggle()
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: state.liveStageLocked ? "lock.fill" : "lock.open")
                        Text(state.liveStageLocked ? "Trava de Palco ON" : "Destravado")
                    }
                    .font(.system(size: 11, weight: .bold))
                    .padding(.horizontal, 12)
                    .padding(.vertical, 7)
                    .background(state.liveStageLocked ? p.statusDanger.opacity(0.22) : p.panel, in: Capsule())
                    .foregroundStyle(state.liveStageLocked ? p.statusDanger : p.ink)
                    .overlay(Capsule().stroke(state.liveStageLocked ? p.statusDanger : p.line, lineWidth: 1))
                }
                .buttonStyle(.plain)

                Button("Sair do Palco") {
                    state.showLiveStageDeck = false
                }
                .buttonStyle(.plain)
                .font(.system(size: 11, weight: .semibold))
                .padding(.horizontal, 12)
                .padding(.vertical, 7)
                .background(p.panel, in: Capsule())
                .foregroundStyle(p.ink)
                .overlay(Capsule().stroke(p.line, lineWidth: 1))
            }

            // Giant Stage Pads
            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible()), GridItem(.flexible())], spacing: 14) {
                stagePad(
                    title: state.droneEnabled ? "DRONE 3:2 ATIVO" : "DRONE 3:2",
                    subtitle: state.currentRoot.label,
                    active: state.droneEnabled,
                    accent: p.statusOk,
                    p: p
                ) {
                    state.toggleDrone()
                }

                stagePad(
                    title: state.transportRunning ? "IQA' TOCANDO" : "INICIAR IQA'",
                    subtitle: "\(state.currentIqa.name) · \(state.bpm) BPM",
                    active: state.transportRunning,
                    accent: p.brass,
                    p: p
                ) {
                    state.toggleTransport()
                }

                stagePad(
                    title: "CAPTURA 60s",
                    subtitle: "\(state.retroactiveBuffer.events.count) notas no buffer",
                    active: !state.retroactiveBuffer.events.isEmpty,
                    accent: p.accentBlue,
                    p: p
                ) {
                    state.captureRetroactiveLastMinute(seconds: 60.0)
                }

                stagePad(
                    title: "TAKHT REATIVO",
                    subtitle: state.takhtCompanionEnabled ? "Waqfa / Tarjama ON" : "Em espera",
                    active: state.takhtCompanionEnabled,
                    accent: p.micro,
                    p: p
                ) {
                    state.takhtCompanionEnabled.toggle()
                    state.takhtCompanion.enabled = state.takhtCompanionEnabled
                }

                stagePad(
                    title: "HARMONIZER",
                    subtitle: String(format: "%+.0f¢ / %+.0f¢", state.fxPhase8.harmonizerVoice1Cents, state.fxPhase8.harmonizerVoice2Cents),
                    active: state.fxPhase8.harmonizerMix > 0.05,
                    accent: p.brass,
                    p: p
                ) {
                    state.fxPhase8.harmonizerMix = state.fxPhase8.harmonizerMix > 0.05 ? 0.0 : 0.35
                    state.syncFXRack()
                }

                stagePad(
                    title: "PANIC / SILÊNCIO",
                    subtitle: "Cortar todas as vozes",
                    active: false,
                    accent: p.statusDanger,
                    p: p
                ) {
                    state.panicStopAll()
                }
            }
            .disabled(state.liveStageLocked)
            .opacity(state.liveStageLocked ? 0.65 : 1.0)

            Spacer()
        }
        .padding(24)
        .frame(minWidth: 740, minHeight: 460)
        .background(p.ground)
    }

    private func stagePad(
        title: String,
        subtitle: String,
        active: Bool,
        accent: Color,
        p: SayrPalette,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            VStack(spacing: 6) {
                Text(title)
                    .font(.system(size: 13, weight: .bold, design: .monospaced))
                    .foregroundStyle(active ? p.ground : p.ink)
                Text(subtitle)
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(active ? p.ground.opacity(0.85) : p.muted)
                    .lineLimit(1)
            }
            .frame(maxWidth: .infinity, minHeight: 110)
            .padding(12)
            .background(active ? accent : p.panel.opacity(0.85), in: RoundedRectangle(cornerRadius: 14))
            .overlay(RoundedRectangle(cornerRadius: 14).stroke(active ? accent : p.line, lineWidth: 1.5))
        }
        .buttonStyle(.plain)
    }
}
