import SwiftUI

struct SanctuaryShellView: View {
    @ObservedObject var state: StudioState

    var body: some View {
        let p = state.palette
        let arch = state.architecture

        GeometryReader { rootGeo in
            let winW = rootGeo.size.width
            let isCompact = winW < 1040
            let isNarrow = winW < 820
            let showRailLabels = state.railExpanded && !isCompact

            ZStack {
                // 1. Canonical 16-Motif Geometric Atmosphere (1:1 sayrInstrumentarium.css)
                SayrMotifAtmosphereView(palette: p, droneActive: state.droneEnabled)

                // 2. Zero-Overlap 2D Native Shell
                HStack(spacing: 0) {
                    portalRail(palette: p, arch: arch, expanded: showRailLabels, isNarrow: isNarrow)
                        .frame(width: showRailLabels ? 204 : (isNarrow ? 58 : 68))

                    VStack(spacing: 0) {
                        resonanceHeader(palette: p, arch: arch, isCompact: isCompact)

                        // Central Unobstructed Stage
                        Group {
                            if state.inSanctuary {
                                SanctuaryHomeView(state: state)
                            } else {
                                stageView(palette: p)
                            }
                        }
                        .frame(maxWidth: .infinity, maxHeight: .infinity)

                        telemetryFooter(palette: p, isNarrow: isNarrow)
                    }
                }

                // 3. Whisper Toast
                if let msg = state.whisperMessage {
                    VStack {
                        Text(msg)
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(p.ink)
                            .padding(.horizontal, 16)
                            .padding(.vertical, 8)
                            .background(Capsule().fill(p.panel.opacity(0.96)))
                            .overlay(Capsule().stroke(p.brass.opacity(0.68), lineWidth: 1))
                            .shadow(color: p.stageShadow, radius: 14, y: 6)
                            .padding(.top, 58)
                        Spacer()
                    }
                    .allowsHitTesting(false)
                    .transition(.opacity)
                }

                // 4. Master Mini-Mixer, 3-Band EQ & External IR Overlay (⌘⇧X)
                if state.mixerSheetOpen {
                    masterMixerOverlay(palette: p, arch: arch)
                        .transition(.opacity)
                }

                // 5. Interactive Study Dossiers Overlay (⌘J)
                if state.studyDrawerOpen {
                    StudyDossiersView(state: state)
                        .transition(.opacity)
                }

                // 6. 16-Theme & 4-Architecture Gallery Overlay (⌘⇧T)
                if state.themeGalleryOpen {
                    ThemeGalleryView(state: state)
                        .transition(.opacity)
                }

                // 7. Command Mirror Overlay (⌘K)
                if state.commandMirrorOpen {
                    commandMirrorOverlay(palette: p, arch: arch)
                }
            }
            .animation(.easeInOut(duration: 0.18), value: state.whisperMessage)
            .animation(.easeInOut(duration: 0.18), value: showRailLabels)
            .animation(.easeInOut(duration: 0.18), value: state.themeGalleryOpen)
            .animation(.easeInOut(duration: 0.18), value: state.studyDrawerOpen)
            .animation(.easeInOut(duration: 0.18), value: state.mixerSheetOpen)
        }
        .background(p.ground)
        .preferredColorScheme(p.isLight ? .light : .dark)
    }

    // MARK: - Left Studio Rail

    private func portalRail(palette p: SayrPalette, arch: SayrArchitecture, expanded: Bool, isNarrow: Bool) -> some View {
        VStack(spacing: 6) {
            Spacer().frame(height: 26)

            HStack(spacing: 6) {
                Button {
                    state.showSanctuary()
                } label: {
                    HStack(spacing: 8) {
                        SayrBrandMedallionView(palette: p, size: 22)
                        if expanded {
                            VStack(alignment: .leading, spacing: 0) {
                                Text("Sayr Studio")
                                    .font(.system(size: 13.5, weight: .bold, design: arch.headingDesign))
                                    .tracking(arch.titleTracking * 0.4)
                                    .foregroundStyle(p.ink)
                                Text(p.ornamentTag)
                                    .font(.system(size: 8.5, weight: .semibold, design: .monospaced))
                                    .foregroundStyle(p.brass)
                                    .lineLimit(1)
                            }
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: expanded ? .leading : .center)
                    .padding(.vertical, 7)
                    .padding(.horizontal, expanded ? 8 : 4)
                    .background(RoundedRectangle(cornerRadius: arch.cardRadius * 0.65).fill(state.inSanctuary ? p.brass.opacity(0.20) : Color.clear))
                    .overlay(RoundedRectangle(cornerRadius: arch.cardRadius * 0.65).stroke(state.inSanctuary ? p.brass.opacity(0.6) : Color.clear, lineWidth: 1))
                }
                .buttonStyle(.plain)
                .help("Tela Inicial (⌘0)")

                if expanded {
                    Button {
                        withAnimation(.easeInOut(duration: 0.2)) {
                            state.railExpanded.toggle()
                        }
                    } label: {
                        Image(systemName: "sidebar.left")
                            .font(.system(size: 12))
                            .foregroundStyle(p.muted)
                            .padding(6)
                    }
                    .buttonStyle(.plain)
                    .help("Recolher barra lateral (⌘\\)")
                }
            }

            if !expanded {
                Button {
                    withAnimation(.easeInOut(duration: 0.2)) {
                        state.railExpanded.toggle()
                    }
                } label: {
                    Image(systemName: "sidebar.left")
                        .font(.system(size: 12))
                        .foregroundStyle(p.muted)
                        .padding(5)
                }
                .buttonStyle(.plain)
                .help("Expandir barra lateral (⌘\\)")
            }

            SayrPurflingLine(palette: p, height: 1, opacity: 0.45).padding(.vertical, 2)

            if expanded {
                Text("ESTÚDIOS")
                    .font(.system(size: 9.5, weight: .bold))
                    .tracking(1.5)
                    .foregroundStyle(p.brass.opacity(0.88))
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, 8)
            }

            ForEach(PortalKind.allCases) { portal in
                let active = !state.inSanctuary && state.activePortal == portal
                Button {
                    state.enterPortal(portal)
                } label: {
                    HStack(spacing: 9) {
                        Image(systemName: portal.sfSymbol)
                            .font(.system(size: 14, weight: .medium))
                            .foregroundStyle(active ? p.brass : p.muted)
                            .frame(width: 24, height: 24)
                            .background(RoundedRectangle(cornerRadius: 6).fill(p.brass.opacity(active ? 0.20 : 0.08)))
                            .overlay(RoundedRectangle(cornerRadius: 6).stroke(active ? p.brass.opacity(0.5) : Color.clear, lineWidth: 0.8))
                        if expanded {
                            Text("\(portal.numeral) · \(portal.shortTitle)")
                                .font(.system(size: 12.5, weight: active ? .bold : .semibold))
                                .foregroundStyle(active ? p.ink : p.muted)
                                .lineLimit(1)
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: expanded ? .leading : .center)
                    .padding(.vertical, 7)
                    .padding(.horizontal, expanded ? 8 : 4)
                    .background(RoundedRectangle(cornerRadius: arch.cardRadius * 0.65).fill(active ? p.brass.opacity(0.18) : Color.clear))
                    .overlay(
                        Group {
                            if active && arch == .monolith {
                                HStack {
                                    Rectangle().fill(p.brass).frame(width: 3)
                                    Spacer()
                                }
                                .clipShape(RoundedRectangle(cornerRadius: 4))
                            } else {
                                RoundedRectangle(cornerRadius: arch.cardRadius * 0.65)
                                    .stroke(active ? p.brass.opacity(0.62) : Color.clear, lineWidth: 1)
                            }
                        }
                    )
                }
                .buttonStyle(.plain)
                .help(portal.title)
            }

            Divider().overlay(p.line).padding(.vertical, 4)

            if expanded {
                Text("TELA DIVIDIDA")
                    .font(.system(size: 9.5, weight: .bold))
                    .tracking(1.5)
                    .foregroundStyle(p.micro.opacity(0.92))
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, 8)
            }

            ForEach(MirrorRitual.presets) { preset in
                Button {
                    state.launchRitual(preset)
                } label: {
                    HStack(spacing: 8) {
                        Text(preset.code)
                            .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                            .foregroundStyle(p.micro)
                            .padding(.horizontal, 5)
                            .padding(.vertical, 2)
                            .background(RoundedRectangle(cornerRadius: 5).stroke(p.micro.opacity(0.45), lineWidth: 1))
                        if expanded {
                            Text(preset.title)
                                .font(.system(size: 11.5, weight: .medium))
                                .foregroundStyle(p.muted)
                                .lineLimit(1)
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: expanded ? .leading : .center)
                    .padding(.vertical, 5)
                    .padding(.horizontal, expanded ? 8 : 2)
                }
                .buttonStyle(.plain)
                .help("Tela dividida: \(preset.title)")
            }

            Spacer()

            Divider().overlay(p.line)

            // Master Mini-Mixer & EQ Button (⌘⇧X)
            Button {
                state.mixerSheetOpen = true
            } label: {
                HStack(spacing: 8) {
                    Image(systemName: "slider.vertical.3")
                        .font(.system(size: 13))
                        .foregroundStyle(p.statusOk)
                    if expanded {
                        VStack(alignment: .leading, spacing: 1) {
                            Text("Mixer & IR")
                                .font(.system(size: 11.5, weight: .semibold))
                                .foregroundStyle(p.ink)
                                .lineLimit(1)
                            Text(state.customIRName ?? "IR Interno · \(state.customIRTaps)t")
                                .font(.system(size: 9.0, design: .monospaced))
                                .foregroundStyle(p.muted)
                                .lineLimit(1)
                        }
                    }
                }
                .frame(maxWidth: .infinity, alignment: expanded ? .leading : .center)
                .padding(.vertical, 6)
                .padding(.horizontal, expanded ? 8 : 4)
            }
            .buttonStyle(.plain)
            .help("Mini-Mixer Master, EQ 3 Bandas & IR Externo (⌘⇧X)")

            // Interactive Study Dossiers Button (⌘J)
            Button {
                state.studyDrawerOpen = true
            } label: {
                HStack(spacing: 8) {
                    Image(systemName: "book.closed.fill")
                        .font(.system(size: 13))
                        .foregroundStyle(p.accentBlue)
                    if expanded {
                        Text("Dossiês (14)")
                            .font(.system(size: 11.5, weight: .semibold))
                            .foregroundStyle(p.ink)
                            .lineLimit(1)
                    }
                }
                .frame(maxWidth: .infinity, alignment: expanded ? .leading : .center)
                .padding(.vertical, 6)
                .padding(.horizontal, expanded ? 8 : 4)
            }
            .buttonStyle(.plain)
            .help("Dossiês de Estudo Interativos (⌘J)")

            // 16-Theme & 4-Architecture Gallery Button (⌘⇧T)
            Button {
                state.themeGalleryOpen = true
            } label: {
                HStack(spacing: 8) {
                    Image(systemName: "paintpalette.fill")
                        .font(.system(size: 13))
                        .foregroundStyle(p.brass)
                    if expanded {
                        VStack(alignment: .leading, spacing: 1) {
                            Text(state.palette.name)
                                .font(.system(size: 11.5, weight: .semibold))
                                .foregroundStyle(p.ink)
                                .lineLimit(1)
                            Text("\(state.architecture.label) · \(state.palette.material.labelPt)")
                                .font(.system(size: 9.0))
                                .foregroundStyle(p.muted)
                                .lineLimit(1)
                        }
                    }
                }
                .frame(maxWidth: .infinity, alignment: expanded ? .leading : .center)
                .padding(.vertical, 6)
                .padding(.horizontal, expanded ? 8 : 4)
            }
            .buttonStyle(.plain)
            .help("Galeria de 16 Paletas & 4 Arquiteturas (⌘⇧T)")
        }
        .padding(.horizontal, isNarrow ? 5 : 8)
        .padding(.bottom, 10)
        .background(
            ZStack {
                p.panel.opacity(0.92)
                SayrMaterialSheenOverlay(palette: p)
            }
        )
        .overlay(alignment: .trailing) {
            Rectangle().fill(p.brass.opacity(0.24)).frame(width: 1)
        }
    }

    // MARK: - Top Living Resonance Header

    private func resonanceHeader(palette p: SayrPalette, arch: SayrArchitecture, isCompact: Bool) -> some View {
        let btnR: CGFloat = arch.controlRadius == 999 ? 16 : arch.controlRadius

        return VStack(spacing: 6) {
            HStack(spacing: 7) {
                Picker("Maqam", selection: $state.maqamId) {
                    ForEach(state.allMaqamat) { m in
                        Text(m.name).tag(m.id)
                    }
                }
                .labelsHidden()
                .frame(width: 118)
                .onChange(of: state.maqamId) { _, _ in state.persistPrefs() }

                Picker("Tônica", selection: $state.rootQ) {
                    ForEach(MicrotonalTheory.roots) { r in
                        Text(r.label).tag(r.id)
                    }
                }
                .labelsHidden()
                .frame(width: 58)
                .onChange(of: state.rootQ) { _, _ in state.syncDrone() }

                HStack(spacing: 3) {
                    Text("\(state.bpm) BPM")
                        .font(.system(size: 11, weight: .bold, design: .monospaced))
                        .foregroundStyle(p.ink)
                        .frame(width: 56, alignment: .trailing)
                    Stepper("", value: $state.bpm, in: 40...220)
                        .labelsHidden()
                        .onChange(of: state.bpm) { _, _ in state.rescheduleTransportIfRunning() }
                    Button("Tap") { state.tapTempo() }
                        .buttonStyle(.bordered)
                        .controlSize(.small)
                }

                HStack(spacing: 3) {
                    Text(String(format: "A4 %.0f", state.a4Hz))
                        .font(.system(size: 11, weight: .semibold, design: .monospaced))
                        .foregroundStyle(p.muted)
                    Stepper("", value: $state.a4Hz, in: 415...446, step: 1)
                        .labelsHidden()
                        .onChange(of: state.a4Hz) { _, _ in state.syncDrone() }
                }

                Button {
                    state.toggleTransport()
                } label: {
                    Label(state.transportRunning ? "Pausar" : "Play Sync", systemImage: state.transportRunning ? "stop.fill" : "play.fill")
                        .font(.system(size: 11.5, weight: .bold))
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background(RoundedRectangle(cornerRadius: btnR).fill(state.transportRunning ? p.micro : p.brass))
                        .foregroundStyle(p.ground)
                }
                .buttonStyle(.plain)

                Button {
                    state.toggleDrone()
                } label: {
                    Text("Drone")
                        .font(.system(size: 11.5, weight: .semibold))
                        .padding(.horizontal, 9)
                        .padding(.vertical, 5)
                        .background(RoundedRectangle(cornerRadius: btnR).fill(state.droneEnabled ? p.brass.opacity(0.28) : p.elevated))
                        .overlay(RoundedRectangle(cornerRadius: btnR).stroke(state.droneEnabled ? p.brass : p.line, lineWidth: 1))
                        .foregroundStyle(p.ink)
                }
                .buttonStyle(.plain)

                if !isCompact {
                    Slider(value: $state.droneVolume, in: 0...1)
                        .frame(width: 54)
                        .tint(p.brass)
                        .onChange(of: state.droneVolume) { _, _ in state.syncDrone() }
                    headerSecondaryControls(palette: p, btnR: btnR)
                }

                Spacer(minLength: 4)

                Button {
                    state.toggleMirror()
                } label: {
                    Label("Dividir", systemImage: "rectangle.split.2x1")
                        .font(.system(size: 11.5, weight: .semibold))
                        .padding(.horizontal, 9)
                        .padding(.vertical, 5)
                        .background(RoundedRectangle(cornerRadius: btnR).fill(state.mirrorOpen ? p.brass.opacity(0.25) : p.elevated))
                        .overlay(RoundedRectangle(cornerRadius: btnR).stroke(state.mirrorOpen ? p.brass : p.line, lineWidth: 1))
                        .foregroundStyle(p.ink)
                }
                .buttonStyle(.plain)

                Button("⌘K") {
                    state.commandMirrorOpen = true
                }
                .font(.system(size: 11.5, weight: .bold, design: .monospaced))
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .background(RoundedRectangle(cornerRadius: btnR).fill(p.brass))
                .foregroundStyle(p.ground)
                .buttonStyle(.plain)
            }

            if isCompact {
                HStack(spacing: 8) {
                    Slider(value: $state.droneVolume, in: 0...1)
                        .frame(width: 68)
                        .tint(p.brass)
                        .onChange(of: state.droneVolume) { _, _ in state.syncDrone() }
                    headerSecondaryControls(palette: p, btnR: btnR)
                    Spacer()
                }
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 8)
        .background(
            ZStack {
                p.panel.opacity(0.92)
                SayrMaterialSheenOverlay(palette: p)
            }
        )
        .overlay(alignment: .bottom) {
            ZStack {
                Rectangle().fill(p.brass.opacity(0.24)).frame(height: 1)
                SayrTopbarGildedRule(palette: p)
            }
        }
    }

    @ViewBuilder
    private func headerSecondaryControls(palette p: SayrPalette, btnR: CGFloat) -> some View {
        Button {
            state.toggleRecording()
        } label: {
            HStack(spacing: 4) {
                Circle().fill(state.isRecording ? p.statusDanger : p.muted).frame(width: 7, height: 7)
                Text(state.isRecording ? state.formattedRecordingTime : "Gravar")
                    .font(.system(size: 11, weight: .semibold, design: .monospaced))
            }
            .padding(.horizontal, 9)
            .padding(.vertical, 5)
            .background(RoundedRectangle(cornerRadius: btnR).fill(state.isRecording ? p.statusDanger.opacity(0.22) : p.elevated))
            .overlay(RoundedRectangle(cornerRadius: btnR).stroke(state.isRecording ? p.statusDanger : p.line, lineWidth: 1))
            .foregroundStyle(p.ink)
        }
        .buttonStyle(.plain)

        if state.isRecording {
            Button("+ Marca (\(state.recordingMarkerCount))") {
                state.addRecordingMarker()
            }
            .buttonStyle(.bordered)
            .controlSize(.small)
        }

        if state.lastTake != nil && !state.isRecording {
            Button(".WAV") {
                state.exportWavPanel()
            }
            .buttonStyle(.bordered)
            .controlSize(.small)
            .tint(.green)
        }

        Menu("Exportar") {
            Button("Folha de Estudo (PDF Vetorial)...") { state.exportVectorPDFPanel() }
            Button("Captura PNG (Alta Resolução)...") { state.exportSnapshotPNGPanel() }
            Divider()
            Button("Escala Scala (.scl)...") { state.exportScalaPanel() }
            Button("Mapeamento (.kbm)...") { state.exportKbmPanel() }
            Button("Sessão (.sayrpack)...") { state.saveSayrPackPanel() }
        }
        .menuStyle(.borderlessButton)
        .font(.system(size: 11, weight: .semibold))
        .foregroundStyle(p.ink)

        Button("Silenciar") {
            state.panicStopAll()
        }
        .buttonStyle(.bordered)
        .controlSize(.small)
        .tint(.red)
    }

    // MARK: - Stage View

    private func stageView(palette p: SayrPalette) -> some View {
        GeometryReader { geo in
            let autoVertical = geo.size.width < 920
            let isVertical = state.mirrorAxisPref == .vertical || (state.mirrorAxisPref == .auto && autoVertical)

            if !state.mirrorOpen {
                portalContent(for: state.activePortal)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else if isVertical {
                VStack(spacing: 0) {
                    portalContent(for: state.activePortal)
                        .frame(height: max(180, geo.size.height * state.mirrorRatio))

                    mirrorResizerHandle(palette: p, vertical: true, totalSpan: geo.size.height)

                    VStack(spacing: 0) {
                        mirrorBar(palette: p, isVertical: true)
                        portalContent(for: state.mirrorPortal)
                            .frame(maxWidth: .infinity, maxHeight: .infinity)
                    }
                    .background(p.ground.opacity(0.45))
                }
            } else {
                HStack(spacing: 0) {
                    portalContent(for: state.activePortal)
                        .frame(width: max(260, geo.size.width * state.mirrorRatio))

                    mirrorResizerHandle(palette: p, vertical: false, totalSpan: geo.size.width)

                    VStack(spacing: 0) {
                        mirrorBar(palette: p, isVertical: false)
                        portalContent(for: state.mirrorPortal)
                            .frame(maxWidth: .infinity, maxHeight: .infinity)
                    }
                    .background(p.ground.opacity(0.45))
                }
            }
        }
    }

    @ViewBuilder
    private func portalContent(for portal: PortalKind) -> some View {
        switch portal {
        case .oud: OudPortalView(state: state)
        case .fretlab: FretLabPortalView(state: state)
        case .microlab: MicroLabPortalView(state: state)
        case .melograph: MelographPortalView(state: state)
        case .iqa: IqaPortalView(state: state)
        }
    }

    private func mirrorResizerHandle(palette p: SayrPalette, vertical: Bool, totalSpan: CGFloat) -> some View {
        ZStack {
            p.ground.opacity(0.92)
            Capsule()
                .fill(p.brass.opacity(0.62))
                .frame(width: vertical ? 64 : 3, height: vertical ? 3 : 64)
        }
        .frame(width: vertical ? nil : 9, height: vertical ? 9 : nil)
        .contentShape(Rectangle())
        .gesture(
            DragGesture()
                .onChanged { val in
                    guard totalSpan > 100 else { return }
                    let delta = vertical ? val.translation.height : val.translation.width
                    let next = state.mirrorRatio + (delta / totalSpan) * 0.35
                    state.mirrorRatio = min(0.74, max(0.28, next))
                }
        )
    }

    private func mirrorBar(palette p: SayrPalette, isVertical: Bool) -> some View {
        HStack(spacing: 8) {
            Text("PAINEL SECUNDÁRIO")
                .font(.system(size: 10, weight: .bold))
                .tracking(1.3)
                .foregroundStyle(p.brass)

            Picker("Painel Secundário", selection: $state.mirrorPortal) {
                ForEach(PortalKind.allCases) { portal in
                    Text("\(portal.numeral) · \(portal.title)").tag(portal)
                }
            }
            .labelsHidden()
            .frame(width: 165)

            Spacer()

            Button {
                state.mirrorAxisPref = isVertical ? .horizontal : .vertical
            } label: {
                Image(systemName: isVertical ? "rectangle.split.2x1" : "rectangle.split.1x2")
                    .font(.system(size: 12))
            }
            .buttonStyle(.bordered)
            .controlSize(.small)

            Button {
                let oldPrimary = state.activePortal
                state.activePortal = state.mirrorPortal
                state.mirrorPortal = oldPrimary
            } label: {
                Image(systemName: "arrow.left.arrow.right")
                    .font(.system(size: 11))
            }
            .buttonStyle(.bordered)
            .controlSize(.small)

            Button {
                state.mirrorOpen = false
            } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 11))
            }
            .buttonStyle(.bordered)
            .controlSize(.small)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 6)
        .background(p.panel.opacity(0.94))
        .overlay(alignment: .bottom) {
            Rectangle().fill(p.line).frame(height: 1)
        }
    }

    // MARK: - Telemetry, Live dBFS Meter & Scenes Footer

    private func telemetryFooter(palette p: SayrPalette, isNarrow: Bool) -> some View {
        HStack(spacing: 8) {
            Menu("Cenas (\(state.scenes.count))") {
                ForEach(state.scenes) { sc in
                    Button(sc.name) { state.applyScene(sc) }
                }
            }
            .menuStyle(.borderlessButton)
            .font(.system(size: 11.5, weight: .semibold))
            .foregroundStyle(p.ink)

            if !isNarrow {
                TextField("Nova cena...", text: $state.newSceneName)
                    .textFieldStyle(.roundedBorder)
                    .controlSize(.small)
                    .frame(width: 116)
                    .onSubmit {
                        state.saveCurrentScene(named: state.newSceneName)
                        state.newSceneName = ""
                    }
            }

            Button("+ Cena") {
                state.saveCurrentScene(named: state.newSceneName)
                state.newSceneName = ""
            }
            .buttonStyle(.bordered)
            .controlSize(.small)

            Button {
                state.qwertyPlayEnabled.toggle()
                state.whisper(state.qwertyPlayEnabled ? "Teclado QWERTY musical ativo (A-L · 1-4)" : "Teclado QWERTY musical pausado")
            } label: {
                Text(state.qwertyPlayEnabled ? "QWERTY: ON" : "QWERTY: OFF")
                    .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                    .foregroundStyle(state.qwertyPlayEnabled ? p.statusOk : p.muted)
                    .padding(.horizontal, 7)
                    .padding(.vertical, 3)
                    .background(Capsule().fill(p.elevated))
                    .overlay(Capsule().stroke(state.qwertyPlayEnabled ? p.statusOk.opacity(0.5) : p.line, lineWidth: 1))
            }
            .buttonStyle(.plain)
            .help("Teclas A-L tocam graus 24-TET do Maqam; Z/X muda oitava; 1-4 disparam Dum/Tak/Ka/Riqq")

            Spacer()

            if !isNarrow {
                Text(state.midiLiveStatus)
                    .font(.system(size: 10.5, weight: .medium, design: .monospaced))
                    .foregroundStyle(state.midiDevices.isEmpty ? p.muted : p.brass)
            }

            Text("Nota: \(state.lastPlayedLabel)\(state.lastPlayedHz > 0 ? String(format: " · %.1f Hz", state.lastPlayedHz) : "")")
                .font(.system(size: 10.5, weight: .medium, design: .monospaced))
                .foregroundStyle(p.muted)

            // Live dBFS Peak / RMS Level Meter (click opens Master Mini-Mixer)
            Button {
                state.mixerSheetOpen = true
            } label: {
                SayrLiveLevelMeterView(peak: state.dspPeakLevel, rms: state.dspRmsLevel, palette: p)
            }
            .buttonStyle(.plain)
            .help("Clique para abrir Mini-Mixer Master, EQ 3 Bandas e IR Externo (⌘⇧X)")

            Text(String(format: "v7.0 · C++20 vDSP · %.1fms", state.audioHardware.latencyMs))
                .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                .padding(.horizontal, 8)
                .padding(.vertical, 3)
                .background(Capsule().fill(p.brass.opacity(0.16)))
                .overlay(Capsule().stroke(p.brass.opacity(0.55), lineWidth: 1))
                .foregroundStyle(p.brass)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 6)
        .background(p.panel.opacity(0.94))
        .overlay(alignment: .top) {
            Rectangle().fill(p.brass.opacity(0.24)).frame(height: 1)
        }
    }

    // MARK: - Master Mini-Mixer, 3-Band EQ & Custom IR Overlay (Onda A + Onda C)

    private func masterMixerOverlay(palette p: SayrPalette, arch: SayrArchitecture) -> some View {
        ZStack {
            Color.black.opacity(p.isLight ? 0.34 : 0.62)
                .ignoresSafeArea()
                .onTapGesture { state.mixerSheetOpen = false }

            VStack(alignment: .leading, spacing: 14) {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("SAYRDSP CORE FASE 3 · MIXER MASTER, EQ & CONVOLUÇÃO vDSP")
                            .font(.system(size: 9.5, weight: .bold))
                            .tracking(1.4)
                            .foregroundStyle(p.brass)
                        Text("Mini-Mixer Acústico & Impulse Response Externo")
                            .font(.system(size: 18, weight: .semibold, design: arch.headingDesign))
                            .foregroundStyle(p.ink)
                    }
                    Spacer()
                    SayrLiveLevelMeterView(peak: state.dspPeakLevel, rms: state.dspRmsLevel, palette: p)
                    Button("Fechar") { state.mixerSheetOpen = false }
                        .buttonStyle(.bordered)
                        .controlSize(.small)
                }

                // 3-Bus Master Mini-Mixer
                HStack(spacing: 12) {
                    mixerSliderCard(title: "Instrumento", value: $state.instrumentGain, range: 0...1.5, unit: "%", scale: 100, palette: p, arch: arch) {
                        state.syncMixerAndEQ()
                    }
                    mixerSliderCard(title: "Drone 3:2", value: $state.droneBusGain, range: 0...1.5, unit: "%", scale: 100, palette: p, arch: arch) {
                        state.syncMixerAndEQ()
                    }
                    mixerSliderCard(title: "Percussão (Iqa')", value: $state.percussionGain, range: 0...1.5, unit: "%", scale: 100, palette: p, arch: arch) {
                        state.syncMixerAndEQ()
                    }
                }

                // 3-Band Master EQ
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Text("EQUALIZADOR MASTER 3 BANDAS (C++20 BIQUAD)")
                            .font(.system(size: 9.5, weight: .bold))
                            .tracking(1.3)
                            .foregroundStyle(p.accentBlue)
                        Spacer()
                        Button("Resetar EQ") {
                            state.eqLowDb = 0; state.eqMidDb = 0; state.eqHighDb = 0
                            state.syncMixerAndEQ()
                        }
                        .buttonStyle(.bordered)
                        .controlSize(.mini)
                    }
                    HStack(spacing: 12) {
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

                // External .wav IR Convolution Loader (up to 4096 taps via Accelerate vDSP_conv)
                HStack(spacing: 10) {
                    VStack(alignment: .leading, spacing: 3) {
                        Text("CONVOLUÇÃO DE CORPO ACÚSTICO (ACCELERATE vDSP)")
                            .font(.system(size: 9.5, weight: .bold))
                            .tracking(1.3)
                            .foregroundStyle(p.micro)
                        Text(state.customIRName != nil
                             ? "IR Externo ativo: \(state.customIRName!) · \(state.customIRTaps) taps"
                             : "IR Sintético Interno (\(state.acousticTimbre.name)) · \(state.customIRTaps) taps")
                            .font(.system(size: 11.5, design: .monospaced))
                            .foregroundStyle(p.ink)
                    }
                    Spacer()
                    Button("Carregar IR (.wav)...") {
                        state.loadCustomIRPanel()
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(p.brass)
                    .controlSize(.small)

                    if state.customIRName != nil {
                        Button("IR Interno") {
                            state.resetCustomIR()
                        }
                        .buttonStyle(.bordered)
                        .controlSize(.small)
                    }
                }
                .padding(12)
                .sayrCardSurface(palette: p, arch: arch, highlighted: state.customIRName != nil, showPurfling: false)
            }
            .padding(20)
            .frame(width: 640)
            .sayrStageWell(palette: p, arch: arch)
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
        .padding(10)
        .frame(maxWidth: .infinity)
        .sayrCardSurface(palette: p, arch: arch, highlighted: false, showPurfling: false)
    }

    // MARK: - Command Mirror Overlay (⌘K)

    private func commandMirrorOverlay(palette p: SayrPalette, arch: SayrArchitecture) -> some View {
        let q = state.cmdQuery.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()

        return ZStack {
            Color.black.opacity(p.isLight ? 0.34 : 0.62)
                .ignoresSafeArea()
                .onTapGesture { state.commandMirrorOpen = false }

            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    Text("PALETA DE COMANDOS")
                        .font(.system(size: 10, weight: .bold))
                        .tracking(1.6)
                        .foregroundStyle(p.brass)
                    Spacer()
                    Button("Fechar") { state.commandMirrorOpen = false }
                        .buttonStyle(.bordered)
                        .controlSize(.small)
                }

                TextField("Buscar estúdio, fluxo dividido, maqam, tema, mixer ou PDF...", text: $state.cmdQuery)
                    .textFieldStyle(.roundedBorder)

                ScrollView {
                    VStack(alignment: .leading, spacing: 4) {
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
                            cmdRow(title: "Abrir Dossiês de Estudo Interativos (14)", tag: "ESTUDO", palette: p) {
                                state.commandMirrorOpen = false
                                state.studyDrawerOpen = true
                            }
                        }
                        ForEach(PortalKind.allCases.filter { q.isEmpty || $0.title.lowercased().contains(q) }) { portal in
                            cmdRow(title: "\(portal.numeral) · \(portal.title)", tag: "ESTÚDIO", palette: p) {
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
                        ForEach(state.allMaqamat.filter { q.isEmpty || $0.name.lowercased().contains(q) }) { m in
                            cmdRow(title: "Maqam \(m.name) (\(m.arabicName))", tag: "MAQAM", palette: p) {
                                state.maqamId = m.id
                                state.commandMirrorOpen = false
                                state.whisper("Maqam \(m.name)")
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
            .padding(18)
            .frame(width: 520)
            .sayrStageWell(palette: p, arch: arch)
        }
    }

    private func cmdRow(title: String, tag: String, palette p: SayrPalette, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack {
                Text(title).font(.system(size: 13, weight: .medium)).foregroundStyle(p.ink)
                Spacer()
                Text(tag).font(.system(size: 9.5, weight: .bold)).foregroundStyle(p.brass)
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 7)
            .background(RoundedRectangle(cornerRadius: 8).fill(p.elevated.opacity(0.85)))
        }
        .buttonStyle(.plain)
    }
}
