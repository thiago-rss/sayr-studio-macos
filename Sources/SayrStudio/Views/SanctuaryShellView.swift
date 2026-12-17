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
                // 1. Atelier Organic + Smoke & Mirrors Atmospheric Backdrop (Light & Dark aware)
                smokeAndMirrorsBackground(palette: p)

                // 2. Zero-Overlap 2D Native Shell
                HStack(spacing: 0) {
                    portalRail(palette: p, arch: arch, expanded: showRailLabels, isNarrow: isNarrow)
                        .frame(width: showRailLabels ? 198 : (isNarrow ? 58 : 68))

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

                // 4. Interactive Study Dossiers Overlay (⌘J)
                if state.studyDrawerOpen {
                    StudyDossiersView(state: state)
                        .transition(.opacity)
                }

                // 5. 16-Theme & 4-Architecture Gallery Overlay (⌘⇧T)
                if state.themeGalleryOpen {
                    ThemeGalleryView(state: state)
                        .transition(.opacity)
                }

                // 6. Command Mirror Overlay (⌘K)
                if state.commandMirrorOpen {
                    commandMirrorOverlay(palette: p, arch: arch)
                }
            }
            .animation(.easeInOut(duration: 0.18), value: state.whisperMessage)
            .animation(.easeInOut(duration: 0.18), value: showRailLabels)
            .animation(.easeInOut(duration: 0.18), value: state.themeGalleryOpen)
            .animation(.easeInOut(duration: 0.18), value: state.studyDrawerOpen)
        }
        .background(p.ground)
        .preferredColorScheme(p.isLight ? .light : .dark)
    }

    // MARK: - Smoke & Mirrors Atmospheric Backdrop

    private func smokeAndMirrorsBackground(palette p: SayrPalette) -> some View {
        let boost = p.isLight ? 0.55 : 1.0
        return ZStack {
            p.ground.ignoresSafeArea()
            Circle()
                .fill(p.brass.opacity((state.droneEnabled ? 0.20 : 0.11) * boost))
                .frame(width: 560, height: 560)
                .blur(radius: 120)
                .offset(x: -180, y: -240)
            Circle()
                .fill(p.micro.opacity((state.droneEnabled ? 0.17 : 0.09) * boost))
                .frame(width: 480, height: 480)
                .blur(radius: 110)
                .offset(x: 280, y: 220)
            Circle()
                .fill(p.accentBlue.opacity(0.07 * boost))
                .frame(width: 420, height: 420)
                .blur(radius: 100)
                .offset(x: -260, y: 180)
        }
        .allowsHitTesting(false)
    }

    // MARK: - Mystical Portal Rail (Left)

    private func portalRail(palette p: SayrPalette, arch: SayrArchitecture, expanded: Bool, isNarrow: Bool) -> some View {
        VStack(spacing: 6) {
            Spacer().frame(height: 26)

            HStack {
                Button {
                    state.showSanctuary()
                } label: {
                    HStack(spacing: 8) {
                        Image(systemName: "square.grid.2x2.fill")
                            .font(.system(size: 13.5, weight: .semibold))
                            .foregroundStyle(p.brass)
                        if expanded {
                            Text("Início")
                                .font(.system(size: 13.5, weight: .bold, design: .serif))
                                .foregroundStyle(p.ink)
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: expanded ? .leading : .center)
                    .padding(.vertical, 8)
                    .padding(.horizontal, expanded ? 10 : 4)
                    .background(RoundedRectangle(cornerRadius: arch.cardRadius * 0.7).fill(state.inSanctuary ? p.brass.opacity(0.20) : Color.clear))
                    .overlay(RoundedRectangle(cornerRadius: arch.cardRadius * 0.7).stroke(state.inSanctuary ? p.brass.opacity(0.6) : Color.clear, lineWidth: 1))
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
                    .help("Recolher trilho (⌘\\)")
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
                .help("Expandir trilho (⌘\\)")
            }

            Divider().overlay(p.line).padding(.vertical, 2)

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
                            .background(RoundedRectangle(cornerRadius: 7).fill(p.brass.opacity(active ? 0.18 : 0.08)))
                        if expanded {
                            Text("\(portal.numeral) · \(portal.shortTitle)")
                                .font(.system(size: 12.5, weight: .semibold))
                                .foregroundStyle(active ? p.ink : p.muted)
                                .lineLimit(1)
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: expanded ? .leading : .center)
                    .padding(.vertical, 7)
                    .padding(.horizontal, expanded ? 8 : 4)
                    .background(RoundedRectangle(cornerRadius: arch.cardRadius * 0.7).fill(active ? p.brass.opacity(0.20) : Color.clear))
                    .overlay(RoundedRectangle(cornerRadius: arch.cardRadius * 0.7).stroke(active ? p.brass.opacity(0.62) : Color.clear, lineWidth: 1))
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
                            Text("16 Temas · \(state.architecture.label)")
                                .font(.system(size: 9.5))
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
        .background(p.panel.opacity(0.90))
        .overlay(alignment: .trailing) {
            Rectangle().fill(p.line).frame(width: 1)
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
                        .frame(width: 56)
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
        .background(p.panel.opacity(0.92))
        .overlay(alignment: .bottom) {
            Rectangle().fill(p.line).frame(height: 1)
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
                    .background(p.ground.opacity(0.5))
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
                    .background(p.ground.opacity(0.5))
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
            p.ground.opacity(0.95)
            Capsule()
                .fill(p.brass.opacity(0.55))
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

    // MARK: - Telemetry & Scenes Footer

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
                    .frame(width: 130)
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

            Button("Abrir .sayrpack") { state.openSayrPackPanel() }
                .buttonStyle(.bordered)
                .controlSize(.small)

            Button("Salvar .sayrpack") { state.saveSayrPackPanel() }
                .buttonStyle(.bordered)
                .controlSize(.small)

            Spacer()

            if !isNarrow {
                Text(state.midiLiveStatus)
                    .font(.system(size: 10.5, weight: .medium, design: .monospaced))
                    .foregroundStyle(state.midiDevices.isEmpty ? p.muted : p.brass)
            }

            Text("Nota: \(state.lastPlayedLabel)\(state.lastPlayedHz > 0 ? String(format: " · %.1f Hz", state.lastPlayedHz) : "")")
                .font(.system(size: 11, weight: .medium, design: .monospaced))
                .foregroundStyle(p.muted)

            Text(String(format: "v6.0 · C++20 vDSP · %.1fms", state.audioHardware.latencyMs))
                .font(.system(size: 10, weight: .bold, design: .monospaced))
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
            Rectangle().fill(p.line).frame(height: 1)
        }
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

                TextField("Buscar estúdio, fluxo dividido, maqam, tema ou dossiê...", text: $state.cmdQuery)
                    .textFieldStyle(.roundedBorder)

                ScrollView {
                    VStack(alignment: .leading, spacing: 4) {
                        if q.isEmpty || "temas paletas galeria".contains(q) {
                            cmdRow(title: "Galeria de 16 Temas & 4 Arquiteturas", tag: "VISUAL", palette: p) {
                                state.commandMirrorOpen = false
                                state.themeGalleryOpen = true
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
            .frame(width: 500)
            .background(RoundedRectangle(cornerRadius: arch.panelRadius).fill(p.panel))
            .overlay(RoundedRectangle(cornerRadius: arch.panelRadius).stroke(p.brass.opacity(0.55), lineWidth: 1))
            .shadow(color: p.stageShadow, radius: 30, y: 12)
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
