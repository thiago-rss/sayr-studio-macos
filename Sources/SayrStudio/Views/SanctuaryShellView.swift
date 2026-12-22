import SwiftUI

private final class SidebarSectionUIState: ObservableObject {
    @Published var studiosExpanded: Bool = true
    @Published var splitScreenExpanded: Bool = false
    @Published var studyExpanded: Bool = true
    @Published var stageExpanded: Bool = true
    @Published var toolsExpanded: Bool = false
}

struct SanctuaryShellView: View {
    @ObservedObject var state: StudioState
    @StateObject private var sidebarUI = SidebarSectionUIState()

    var body: some View {
        let p = state.palette
        let arch = state.architecture

        GeometryReader { rootGeo in
            let winW = rootGeo.size.width
            let isCompact = winW < 1040
            let isNarrow = winW < 820
            let showRailLabels = state.railExpanded && !isCompact

            ZStack {
                // 1. Canonical 16-Motif Geometric Atmosphere + Smoke & Mirrors Radial Stage Spotlight & Vignette
                SayrMotifAtmosphereView(palette: p, droneActive: state.droneEnabled)

                // Ambient Radial Stage Spotlight (Web atelier-organic.css §1)
                RadialGradient(
                    colors: [
                        p.stageSpot.opacity(p.isLight ? 0.45 : 0.65),
                        p.brass.opacity(p.isLight ? 0.05 : 0.06),
                        Color.clear
                    ],
                    center: UnitPoint(x: 0.52, y: 0.46),
                    startRadius: 20,
                    endRadius: max(rootGeo.size.width, rootGeo.size.height) * 0.62
                )
                .ignoresSafeArea()
                .allowsHitTesting(false)

                // Soft Peripheral Vignette
                RadialGradient(
                    colors: [
                        Color.clear,
                        Color.clear,
                        (p.isLight ? Color(hex: 0x704C24).opacity(0.11) : Color.black.opacity(0.36))
                    ],
                    center: .center,
                    startRadius: min(rootGeo.size.width, rootGeo.size.height) * 0.25,
                    endRadius: max(rootGeo.size.width, rootGeo.size.height) * 0.78
                )
                .ignoresSafeArea()
                .allowsHitTesting(false)

                // 2. Zero-Overlap 2D Native Shell (with Web-parity Modo Zen)
                HStack(spacing: 0) {
                    if !state.zenMode {
                        portalRail(palette: p, arch: arch, expanded: showRailLabels, isNarrow: isNarrow)
                            .frame(width: showRailLabels ? 208 : (isNarrow ? 72 : 84))
                    }

                    VStack(spacing: 0) {
                        if !state.zenMode {
                            studioHeader(palette: p, arch: arch, isCompact: isCompact)
                        }

                        if !state.zenMode && !state.inSanctuary && state.activeTrailPack != nil {
                            SayrActiveTrailBarView(state: state)
                                .transition(.move(edge: .top).combined(with: .opacity))
                        }

                        // Central Unobstructed Stage
                        ZStack(alignment: .topTrailing) {
                            Group {
                                if state.inSanctuary {
                                    SanctuaryHomeView(state: state)
                                } else {
                                    stageView(palette: p)
                                }
                            }
                            .frame(maxWidth: .infinity, maxHeight: .infinity)

                            if state.zenMode {
                                Button {
                                    withAnimation(.easeInOut(duration: 0.18)) {
                                        state.zenMode = false
                                    }
                                } label: {
                                    Label(SayrStrings.t("header.zen_exit", lang: state.appLanguage), systemImage: "arrow.down.right.and.arrow.up.left")
                                        .font(.system(size: 10.5, weight: .semibold))
                                        .padding(.horizontal, 11)
                                        .padding(.vertical, 6)
                                        .background(Capsule().fill(p.panel.opacity(0.84)))
                                        .overlay(Capsule().stroke(p.brass.opacity(0.45), lineWidth: 0.9))
                                        .foregroundStyle(p.ink)
                                }
                                .buttonStyle(.plain)
                                .padding(.top, 12)
                                .padding(.trailing, 16)
                                .zIndex(90)
                            }

                            // Overlay flutuante compacto do Iqa' Studio sobre outros estúdios
                            if !state.inSanctuary && state.activePortal != .iqa && state.iqaOverlayMode == .compact {
                                VStack {
                                    Spacer()
                                    HStack {
                                        Spacer()
                                        SayrFloatingIqaOverlayView(state: state)
                                        Spacer()
                                    }
                                    .padding(.bottom, 12)
                                }
                                .zIndex(85)
                            }
                        }

                        if !state.zenMode {
                            telemetryFooter(palette: p, isCompact: isCompact, isNarrow: isNarrow)
                        }
                    }
                }

                // 3. Whisper Toast
                if let msg = state.whisperMessage {
                    VStack {
                        Text(msg)
                            .font(.system(size: 11.5, weight: .semibold))
                            .foregroundStyle(p.ink)
                            .padding(.horizontal, 16)
                            .padding(.vertical, 8)
                            .background(Capsule().fill(p.panel.opacity(0.92)))
                            .overlay(Capsule().stroke(p.brass.opacity(0.55), lineWidth: 0.9))
                            .shadow(color: Color.black.opacity(p.isLight ? 0.12 : 0.42), radius: 16, y: 6)
                            .padding(.top, 64)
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

                // 7. Interactive Intiqal Modulation Constellation Map (⌘⇧I)
                if state.intiqalMapOpen {
                    intiqalConstellationOverlay(palette: p, arch: arch)
                        .transition(.opacity)
                }

                // 8. Global Command Palette Overlay (⌘K)
                if state.commandMirrorOpen {
                    ZStack {
                        Color.black.opacity(p.isLight ? 0.30 : 0.58)
                            .ignoresSafeArea()
                            .onTapGesture { state.commandMirrorOpen = false }
                        SayrCommandPaletteView(state: state, isPresented: $state.commandMirrorOpen)
                    }
                    .transition(.opacity)
                    .zIndex(90)
                }

                // 9. v29.0 AUv3 DAW Integration Overlay
                if state.auv3SheetOpen {
                    auv3IntegrationOverlay(palette: p)
                        .transition(.opacity)
                }

                // 10. v34.0 Interactive Onboarding & Audio Calibration Overlay
                if state.onboardingSheetOpen {
                    onboardingCalibrationOverlay(palette: p)
                        .transition(.opacity)
                }

                // 11. Global Chord Dictionary & Equivalents Overlay (⌘⇧C)
                if state.chordDictionaryOpen {
                    ChordDictionaryView(state: state)
                        .transition(.opacity)
                }

                // 12. On-Demand Study Scenes Overlay (moved out of persistent footer for unobstructed QWERTY)
                if state.scenesSheetOpen {
                    scenesOverlay(palette: p, arch: arch)
                        .transition(.opacity)
                }

                // 13. Stage, Vamps, Setlists & Hands-Free Pedal Overlay
                if state.stageWorkflowSheetOpen {
                    StageVampSetlistSheetView(state: state)
                        .transition(.opacity)
                }

                // 14. Classroom Assignments, Vault, 27-Piece Repertoire & Manual Overlay
                if state.classroomVaultSheetOpen {
                    ClassroomVaultManualSheetView(state: state)
                        .transition(.opacity)
                }

                // 15. OSC & BLE-MIDI Native Connectivity Bridge Overlay
                if state.connectivitySheetOpen {
                    ConnectivityBridgeSheetView(state: state)
                        .transition(.opacity)
                }
            }
            .animation(.easeInOut(duration: 0.18), value: state.whisperMessage)
            .animation(.easeInOut(duration: 0.18), value: state.scenesSheetOpen)
            .animation(.easeInOut(duration: 0.18), value: showRailLabels)
            .animation(.easeInOut(duration: 0.18), value: state.themeGalleryOpen)
            .animation(.easeInOut(duration: 0.18), value: state.studyDrawerOpen)
            .animation(.easeInOut(duration: 0.18), value: state.mixerSheetOpen)
            .animation(.easeInOut(duration: 0.18), value: state.intiqalMapOpen)
            .animation(.easeInOut(duration: 0.18), value: state.auv3SheetOpen)
            .animation(.easeInOut(duration: 0.18), value: state.onboardingSheetOpen)
            .animation(.easeInOut(duration: 0.18), value: state.chordDictionaryOpen)
            .animation(.easeInOut(duration: 0.18), value: state.stageWorkflowSheetOpen)
            .animation(.easeInOut(duration: 0.18), value: state.classroomVaultSheetOpen)
            .animation(.easeInOut(duration: 0.18), value: state.connectivitySheetOpen)
        }
        .background(p.ground)
        .contrast(state.highContrastEnabled ? 1.24 : 1.0)
        .preferredColorScheme(p.isLight ? .light : .dark)
        .environment(\.layoutDirection, state.appLanguage.layoutDirection)
        .sheet(isPresented: $state.showPhase8LabSheet) {
            SayrPhase8LabSheetView(state: state)
        }
        .sheet(isPresented: $state.showLiveStageDeck) {
            SayrLiveStageDeckView(state: state)
        }
        .sheet(isPresented: $state.showPhase9StudioSheet) {
            SayrPhase9StudioSheetView(state: state)
        }
        .sheet(isPresented: $state.showPhase11StudioSheet) {
            SayrPhase11StudioSheetView(state: state)
        }
        .sheet(isPresented: $state.showCommandPaletteSheet) {
            SayrCommandPaletteSheetView(state: state)
        }
        .sheet(isPresented: $state.showUnifiedStudioRack) {
            SayrUnifiedStudioRackView(state: state)
        }
    }

    // MARK: - Scrollable, Compartmentalized Smoked-Glass Left Studio Rail

    private func portalRail(palette p: SayrPalette, arch: SayrArchitecture, expanded: Bool, isNarrow: Bool) -> some View {
        let hairline = p.ink.opacity(p.isLight ? 0.09 : 0.10)
        let doneLessons = state.analytics.completedCount(in: StudyDossierLibrary.all)
        let totalLessons = max(1, StudyDossierLibrary.all.count)

        return VStack(spacing: 0) {
            // 1. Fixed Top Header (Brand + Collapse/Expand)
            VStack(spacing: 5) {
                Spacer().frame(height: 10)
                HStack(spacing: 6) {
                    Button {
                        state.showSanctuary()
                    } label: {
                        HStack(spacing: 8) {
                            SayrBrandMedallionView(palette: p, size: 22)
                            if expanded {
                                VStack(alignment: .leading, spacing: 0) {
                                    Text("Sayr Studio")
                                        .font(.system(size: 13.5, weight: .semibold, design: .serif))
                                        .foregroundStyle(p.ink)
                                    Text(p.ornamentTag)
                                        .font(.system(size: 8.5, weight: .medium, design: .monospaced))
                                        .foregroundStyle(p.brass)
                                        .lineLimit(1)
                                }
                            }
                        }
                        .frame(maxWidth: .infinity, alignment: expanded ? .leading : .center)
                        .padding(.vertical, 7)
                        .padding(.horizontal, expanded ? 8 : 4)
                        .background(Capsule().fill(state.inSanctuary ? p.brass.opacity(p.isLight ? 0.15 : 0.18) : Color.clear))
                        .overlay(Capsule().stroke(state.inSanctuary ? p.brass.opacity(0.42) : Color.clear, lineWidth: 0.9))
                    }
                    .buttonStyle(.plain)
                    .help("Tela Inicial (⌘0)")

                    if expanded {
                        Button {
                            state.showCommandPaletteSheet = true
                        } label: {
                            Text("⌘K")
                                .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                                .foregroundStyle(p.brass)
                                .padding(.horizontal, 6)
                                .padding(.vertical, 4)
                                .background(RoundedRectangle(cornerRadius: 6).fill(p.brass.opacity(0.14)))
                                .overlay(RoundedRectangle(cornerRadius: 6).stroke(p.brass.opacity(0.35), lineWidth: 0.8))
                        }
                        .buttonStyle(.plain)
                        .keyboardShortcut("k", modifiers: .command)
                        .help("Central de Comandos & Perfis Rápidos (⌘K)")
                    }

                    if expanded {
                        Button {
                            withAnimation(.easeInOut(duration: 0.2)) {
                                state.railExpanded.toggle()
                            }
                        } label: {
                            Image(systemName: "sidebar.left")
                                .font(.system(size: 11.5))
                                .foregroundStyle(p.muted)
                                .padding(5)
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
                            .font(.system(size: 11.5))
                            .foregroundStyle(p.muted)
                            .padding(5)
                    }
                    .buttonStyle(.plain)
                    .help("Expandir barra lateral (⌘\\)")
                }

                Rectangle()
                    .fill(LinearGradient(colors: [Color.clear, hairline, Color.clear], startPoint: .leading, endPoint: .trailing))
                    .frame(height: 1)
                    .padding(.vertical, 3)
            }
            .padding(.horizontal, isNarrow ? 5 : 7)

            // 2. Luthier Stage Dock (Recolhida com rótulos legíveis) vs. Navegação Compartimentalizada (Expandida)
            if !expanded {
                ScrollView(.vertical, showsIndicators: false) {
                    VStack(spacing: 6) {
                        ForEach(state.workspaceProfile.visiblePortals) { portal in
                            let active = !state.inSanctuary && state.activePortal == portal
                            Button {
                                state.enterPortal(portal)
                            } label: {
                                VStack(spacing: 4) {
                                    SayrIcon(
                                        SayrIconKind.forPortal(portal),
                                        size: 19.5,
                                        primary: active ? p.brass : p.ink.opacity(0.88),
                                        accent: p.brass,
                                        active: active
                                    )
                                    .frame(width: 24, height: 24)
                                    Text(dockShortLabel(for: portal))
                                        .font(.system(size: 10.2, weight: active ? .bold : .semibold))
                                        .foregroundStyle(active ? p.brass : p.muted)
                                        .lineLimit(1)
                                        .minimumScaleFactor(0.85)
                                }
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 8)
                                .padding(.horizontal, 3)
                                .background(
                                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                                        .fill(active ? p.brass.opacity(p.isLight ? 0.16 : 0.20) : Color.clear)
                                )
                                .overlay(
                                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                                        .stroke(active ? p.brass.opacity(0.55) : Color.clear, lineWidth: 1.0)
                                )
                                .contentShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                            }
                            .buttonStyle(.plain)
                            .help(SayrStrings.t("portal.\(portal.rawValue)", lang: state.appLanguage))
                        }

                        Rectangle()
                            .fill(LinearGradient(colors: [Color.clear, hairline, Color.clear], startPoint: .leading, endPoint: .trailing))
                            .frame(height: 1)
                            .padding(.vertical, 4)

                        dockUtilityTile(icon: "graduationcap.fill", label: "Estudos", isActive: state.studyDrawerOpen, accent: p.accentBlue, palette: p) {
                            state.studyDrawerOpen = true
                        }
                        dockUtilityTile(icon: "slider.vertical.3", label: "Mixer", isActive: state.mixerSheetOpen, accent: p.statusOk, palette: p) {
                            state.mixerSheetOpen = true
                        }
                    }
                    .padding(.horizontal, isNarrow ? 5 : 7)
                    .padding(.vertical, 8)
                }
            } else {
            ScrollView(.vertical, showsIndicators: false) {
                VStack(alignment: .leading, spacing: 8) {
                    // Compartment 1: Estúdios
                    SayrSidebarSection(
                        title: SayrStrings.t("sidebar.studios", lang: state.appLanguage),
                        expanded: sidebarUI.studiosExpanded,
                        isCollapsedRail: false,
                        palette: p,
                        onToggle: { withAnimation(.easeOut(duration: 0.16)) { sidebarUI.studiosExpanded.toggle() } }
                    ) {
                        ForEach(state.workspaceProfile.visiblePortals) { portal in
                            let active = !state.inSanctuary && state.activePortal == portal
                            SayrSidebarNavRow(
                                icon: portal.sfSymbol,
                                sayrIcon: SayrIconKind.forPortal(portal),
                                title: SayrStrings.t("portal.\(portal.rawValue)", lang: state.appLanguage),
                                isActive: active,
                                accent: p.brass,
                                isExpandedRail: true,
                                palette: p,
                                arch: arch
                            ) {
                                state.enterPortal(portal)
                            }
                        }
                    }

                    // Compartment 2: Estudo & Referência
                    SayrSidebarSection(
                        title: SayrStrings.t("sidebar.study_ref", lang: state.appLanguage),
                        expanded: sidebarUI.studyExpanded,
                        isCollapsedRail: !expanded,
                        palette: p,
                        onToggle: { withAnimation(.easeOut(duration: 0.16)) { sidebarUI.studyExpanded.toggle() } }
                    ) {
                        SayrSidebarNavRow(
                            icon: "graduationcap.fill",
                            title: "Guia de Estudos",
                            badge: "\(doneLessons)/\(totalLessons)",
                            isActive: state.studyDrawerOpen,
                            accent: p.accentBlue,
                            isExpandedRail: expanded,
                            palette: p,
                            arch: arch
                        ) {
                            state.studyDrawerOpen = true
                        }

                        SayrSidebarNavRow(
                            icon: "pianokeys",
                            title: "Acordes & Equiv.",
                            badge: "\(MicrotonalTheory.chordsCatalog.count)",
                            isActive: state.chordDictionaryOpen,
                            accent: p.brass,
                            isExpandedRail: expanded,
                            palette: p,
                            arch: arch
                        ) {
                            state.chordDictionaryOpen = true
                        }

                        SayrSidebarNavRow(
                            icon: "books.vertical",
                            title: "Sala & Vault",
                            badge: "27",
                            isActive: state.classroomVaultSheetOpen,
                            accent: p.accentBlue,
                            isExpandedRail: expanded,
                            palette: p,
                            arch: arch
                        ) {
                            state.classroomVaultSheetOpen = true
                        }
                    }

                    // Compartment 3: Palco & Sessão
                    SayrSidebarSection(
                        title: SayrStrings.t("sidebar.stage_session", lang: state.appLanguage),
                        expanded: sidebarUI.stageExpanded,
                        isCollapsedRail: !expanded,
                        palette: p,
                        onToggle: { withAnimation(.easeOut(duration: 0.16)) { sidebarUI.stageExpanded.toggle() } }
                    ) {
                        SayrSidebarNavRow(
                            icon: "bookmark.square",
                            title: "Cenas de Estudo",
                            badge: state.scenes.isEmpty ? nil : "\(state.scenes.count)",
                            isActive: state.scenesSheetOpen,
                            accent: p.accentBlue,
                            isExpandedRail: expanded,
                            palette: p,
                            arch: arch
                        ) {
                            state.scenesSheetOpen = true
                        }

                        if state.workspaceProfile.showsConnectivityAndDAW {
                            SayrSidebarNavRow(
                                icon: "music.mic.circle",
                                title: "Palco & Vamps",
                                isActive: state.stageWorkflowSheetOpen,
                                accent: p.micro,
                                isExpandedRail: expanded,
                                palette: p,
                                arch: arch
                            ) {
                                state.stageWorkflowSheetOpen = true
                            }
                        }

                        SayrSidebarNavRow(
                            icon: "slider.vertical.3",
                            title: "Mixer & IR",
                            isActive: state.mixerSheetOpen,
                            accent: p.statusOk,
                            isExpandedRail: expanded,
                            palette: p,
                            arch: arch
                        ) {
                            state.mixerSheetOpen = true
                        }

                        HStack(spacing: 2) {
                            SayrSidebarNavRow(
                                icon: "rectangle.split.2x1",
                                title: state.mirrorOpen ? "Fechar Divisão" : "Tela Dividida",
                                isActive: state.mirrorOpen,
                                accent: p.micro,
                                isExpandedRail: expanded,
                                palette: p,
                                arch: arch
                            ) {
                                if expanded {
                                    withAnimation(.easeOut(duration: 0.16)) { sidebarUI.splitScreenExpanded.toggle() }
                                } else {
                                    state.toggleMirror()
                                }
                            }
                            if expanded {
                                Button {
                                    withAnimation(.easeOut(duration: 0.16)) { sidebarUI.splitScreenExpanded.toggle() }
                                } label: {
                                    Image(systemName: sidebarUI.splitScreenExpanded ? "chevron.down" : "chevron.right")
                                        .font(.system(size: 9, weight: .bold))
                                        .foregroundStyle(p.muted)
                                        .frame(width: 20, height: 24)
                                        .contentShape(Rectangle())
                                }
                                .buttonStyle(.plain)
                                .help(sidebarUI.splitScreenExpanded ? "Recolher presets de Tela Dividida" : "Expandir presets de Tela Dividida")
                            }
                        }

                        if expanded && sidebarUI.splitScreenExpanded {
                            VStack(spacing: 2) {
                                Button {
                                    state.toggleMirror()
                                } label: {
                                    HStack(spacing: 7) {
                                        Image(systemName: state.mirrorOpen ? "xmark.circle" : "rectangle.split.2x1")
                                            .font(.system(size: 10))
                                            .foregroundStyle(p.micro)
                                        Text(state.mirrorOpen ? "Fechar Tela Dividida" : "Alternar Divisão Atual")
                                            .font(.system(size: 10.5, weight: .semibold))
                                            .foregroundStyle(p.ink)
                                        Spacer(minLength: 0)
                                    }
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 4)
                                    .contentShape(Rectangle())
                                }
                                .buttonStyle(.plain)

                                ForEach(MirrorRitual.presets) { preset in
                                    Button {
                                        state.launchRitual(preset)
                                    } label: {
                                        HStack(spacing: 7) {
                                            Text(preset.code)
                                                .font(.system(size: 8.5, weight: .bold, design: .monospaced))
                                                .foregroundStyle(p.micro)
                                                .padding(.horizontal, 5)
                                                .padding(.vertical, 1.5)
                                                .background(Capsule().stroke(p.micro.opacity(0.40), lineWidth: 0.8))
                                            Text(preset.title)
                                                .font(.system(size: 10.5, weight: .medium))
                                                .foregroundStyle(p.muted)
                                                .lineLimit(1)
                                            Spacer(minLength: 0)
                                        }
                                        .padding(.horizontal, 12)
                                        .padding(.vertical, 3.5)
                                        .contentShape(Rectangle())
                                    }
                                    .buttonStyle(.plain)
                                    .help("Tela dividida: \(preset.title)")
                                }
                            }
                            .padding(.leading, 4)
                        }
                    }

                    // Compartment 4: Conectividade & Espaço
                    SayrSidebarSection(
                        title: SayrStrings.t("sidebar.connectivity", lang: state.appLanguage),
                        expanded: sidebarUI.toolsExpanded,
                        isCollapsedRail: !expanded,
                        palette: p,
                        onToggle: { withAnimation(.easeOut(duration: 0.16)) { sidebarUI.toolsExpanded.toggle() } }
                    ) {
                        if state.workspaceProfile.showsConnectivityAndDAW {
                            SayrSidebarNavRow(
                                icon: "antenna.radiowaves.left.and.right",
                                title: "OSC & BLE-MIDI",
                                badge: state.oscBridge.isListening ? ":\(state.oscBridge.listenPort)" : nil,
                                isActive: state.connectivitySheetOpen,
                                accent: p.statusOk,
                                isExpandedRail: expanded,
                                palette: p,
                                arch: arch
                            ) {
                                state.connectivitySheetOpen = true
                            }
                        }

                        SayrSidebarNavRow(
                            icon: "paintpalette.fill",
                            title: state.palette.name,
                            isActive: state.themeGalleryOpen,
                            accent: p.brass,
                            isExpandedRail: expanded,
                            palette: p,
                            arch: arch
                        ) {
                            state.themeGalleryOpen = true
                        }

                        if state.workspaceProfile.showsConnectivityAndDAW {
                            SayrSidebarNavRow(
                                icon: "puzzlepiece.extension",
                                title: "Plugin AUv3 (DAW)",
                                isActive: state.auv3SheetOpen,
                                accent: p.brass,
                                isExpandedRail: expanded,
                                palette: p,
                                arch: arch
                            ) {
                                state.auv3SheetOpen = true
                            }
                        }

                        SayrSidebarNavRow(
                            icon: "waveform.badge.magnifyingglass",
                            title: "Calibração Áudio",
                            isActive: state.onboardingSheetOpen,
                            accent: p.micro,
                            isExpandedRail: expanded,
                            palette: p,
                            arch: arch
                        ) {
                            state.onboardingSheetOpen = true
                        }
                    }
                }
                .padding(.horizontal, isNarrow ? 5 : 7)
                .padding(.vertical, 6)
            }
            }

            // 3. Fixed Bottom Settings Footer (All Global Settings, Accessibility, Export & Panic Stop)
            VStack(spacing: 4) {
                Rectangle()
                    .fill(LinearGradient(colors: [Color.clear, hairline, Color.clear], startPoint: .leading, endPoint: .trailing))
                    .frame(height: 1)

                sidebarSettingsFooterMenu(palette: p, arch: arch, expanded: expanded)
            }
            .padding(.horizontal, isNarrow ? 5 : 7)
            .padding(.top, 4)
            .padding(.bottom, 10)
        }
        .background {
            ZStack {
                SayrNativeGlassBackdrop(material: .sidebar, blendingMode: .withinWindow, isLight: p.isLight)
                p.ground.opacity(p.isLight ? 0.38 : 0.34)
            }
        }
        .overlay(alignment: .trailing) {
            Rectangle().fill(hairline).frame(width: 0.8)
        }
    }

    private func dockShortLabel(for portal: PortalKind) -> String {
        portal.shortTitle
    }

    private func dockUtilityTile(icon: String, label: String, isActive: Bool, accent: Color, palette p: SayrPalette, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: 4) {
                Image(systemName: icon)
                    .font(.system(size: 15.5, weight: .semibold))
                    .foregroundStyle(isActive ? accent : p.ink.opacity(0.84))
                    .frame(width: 24, height: 22)
                Text(label)
                    .font(.system(size: 10, weight: isActive ? .bold : .semibold))
                    .foregroundStyle(isActive ? accent : p.muted)
                    .lineLimit(1)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 7)
            .padding(.horizontal, 3)
            .background(
                RoundedRectangle(cornerRadius: 11, style: .continuous)
                    .fill(isActive ? accent.opacity(0.16) : Color.clear)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 11, style: .continuous)
                    .stroke(isActive ? accent.opacity(0.45) : Color.clear, lineWidth: 0.9)
            )
            .contentShape(RoundedRectangle(cornerRadius: 11, style: .continuous))
        }
        .buttonStyle(.plain)
    }

    private func sidebarSettingsFooterMenu(palette p: SayrPalette, arch: SayrArchitecture, expanded: Bool) -> some View {
        let hasAccessibilityActive = state.colorblindMode.isEnabled || state.highContrastEnabled
        return Menu {
            Menu("Modo de Trabalho (\(state.workspaceProfile.shortLabel))") {
                ForEach(SayrWorkspaceProfile.allCases) { profile in
                    Button {
                        state.setWorkspaceProfile(profile)
                    } label: {
                        Text(profile.title + (state.workspaceProfile == profile ? " ✓" : ""))
                    }
                }
            }

            Divider()

            Menu("Ferramentas da Suíte") {
                Button("Acordes & Equivalentes (⌘⇧C)") { state.chordDictionaryOpen = true }
                Button("Sala & Vault · 27 Peças") { state.classroomVaultSheetOpen = true }
                Button("Cenas de Estudo") { state.scenesSheetOpen = true }
                Button("Palco & Vamps") { state.stageWorkflowSheetOpen = true }
                Divider()
                Menu("Tela Dividida") {
                    Button(state.mirrorOpen ? "Fechar Tela Dividida" : "Alternar Tela Dividida") { state.toggleMirror() }
                    Divider()
                    ForEach(MirrorRitual.presets) { preset in
                        Button("\(preset.code) · \(preset.title)") { state.launchRitual(preset) }
                    }
                }
                Divider()
                Button("OSC & BLE-MIDI") { state.connectivitySheetOpen = true }
                Button("Plugin AUv3 (DAW)") { state.auv3SheetOpen = true }
                Button("Calibração de Áudio") { state.onboardingSheetOpen = true }
            }

            Divider()

            // Global Colorblind Mode (applies across entire suite instantly)
            Menu("Modo Daltônico (\(state.colorblindMode.shortLabel))") {
                ForEach(SayrColorblindMode.allCases) { mode in
                    Button {
                        state.selectColorblindMode(mode)
                    } label: {
                        Text(mode.label + (state.colorblindMode == mode ? " ✓" : ""))
                    }
                }
            }

            Button {
                state.highContrastEnabled.toggle()
                state.persistPrefs()
                state.whisper(state.highContrastEnabled ? "Alto Contraste WCAG AAA ativo" : "Contraste padrão")
            } label: {
                Label(
                    state.highContrastEnabled ? "Alto Contraste (WCAG AAA) ✓" : "Alto Contraste (WCAG AAA)",
                    systemImage: state.highContrastEnabled ? "eye.fill" : "eye"
                )
            }

            Button {
                state.themeGalleryOpen = true
            } label: {
                Label("Galeria de Temas (16 Paletas)", systemImage: "paintpalette.fill")
            }

            Menu("Idioma (\(state.appLanguage.shortCode))") {
                ForEach(SayrLanguage.allCases) { lang in
                    Button(lang.displayName + (state.appLanguage == lang ? " ✓" : "")) {
                        state.setAppLanguage(lang)
                    }
                }
            }

            Divider()

            Menu("Exportar") {
                Button("Folha de Estudo (PDF Vetorial)...") { state.exportVectorPDFPanel() }
                Button("Workbook Didático (PDF 2 Págs)...") { state.exportWorkbookPDFPanel() }
                Button("Captura PNG (Alta Resolução)...") { state.exportSnapshotPNGPanel() }
                Divider()
                Button("Copiar Link Compartilhável (sayr://)") { state.copyShareableURLToClipboard() }
                Button("Escala Scala (.scl)...") { state.exportScalaPanel() }
                Button("Mapeamento (.kbm)...") { state.exportKbmPanel() }
                Button("Sessão (.sayrpack v3)...") { state.saveSayrPackPanel() }
                Divider()
                Button("Exportar Pacote Portátil .sayrpack (Web ↔ Mac)...") { state.exportSayrPackBundlePanel() }
                Button("Importar Pacote Portátil .sayrpack...") { state.importSayrPackBundlePanel() }
                Divider()
                Button("Diagnóstico de Distribuição (.json)...") { state.exportDiagnosticsJSONPanel() }
            }

            Button {
                state.commandMirrorOpen = true
            } label: {
                Label("Paleta de Comandos (⌘K)", systemImage: "magnifyingglass")
            }

            Divider()

            Button(role: .destructive) {
                state.panicStopAll()
            } label: {
                Label("Silenciar Tudo", systemImage: "speaker.slash.fill")
            }
        } label: {
            Group {
                if expanded {
                    HStack(spacing: 9) {
                        ZStack(alignment: .topTrailing) {
                            SayrIcon(
                                .settingsGear,
                                size: 16,
                                primary: hasAccessibilityActive ? p.brass : p.ink,
                                accent: p.brass,
                                active: hasAccessibilityActive
                            )
                            .frame(width: 24, height: 24)
                            if hasAccessibilityActive {
                                Circle()
                                    .fill(p.statusOk)
                                    .frame(width: 7, height: 7)
                                    .offset(x: 2, y: -1)
                            }
                        }
                        VStack(alignment: .leading, spacing: 1) {
                            Text(SayrStrings.t("sidebar.settings", lang: state.appLanguage))
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundStyle(p.ink)
                                .lineLimit(1)
                            Text(state.colorblindMode.isEnabled ? "Daltônico: \(state.colorblindMode.shortLabel)" : "Acessibilidade · Exportar")
                                .font(.system(size: 8.5, design: .monospaced))
                                .foregroundStyle(state.colorblindMode.isEnabled ? p.brass : p.muted)
                                .lineLimit(1)
                        }
                        Spacer(minLength: 4)
                        Image(systemName: "chevron.up.chevron.down")
                            .font(.system(size: 9, weight: .semibold))
                            .foregroundStyle(p.muted)
                    }
                } else {
                    VStack(spacing: 3) {
                        ZStack(alignment: .topTrailing) {
                            SayrIcon(
                                .settingsGear,
                                size: 16.5,
                                primary: hasAccessibilityActive ? p.brass : p.ink,
                                accent: p.brass,
                                active: hasAccessibilityActive
                            )
                            .frame(width: 22, height: 22)
                            if hasAccessibilityActive {
                                Circle()
                                    .fill(p.statusOk)
                                    .frame(width: 6.5, height: 6.5)
                                    .offset(x: 2, y: -1)
                            }
                        }
                        Text("Ajustes")
                            .font(.system(size: 10, weight: .semibold))
                            .foregroundStyle(hasAccessibilityActive ? p.brass : p.muted)
                            .lineLimit(1)
                    }
                }
            }
            .padding(.horizontal, expanded ? 10 : 4)
            .padding(.vertical, expanded ? 8 : 7)
            .frame(maxWidth: .infinity, alignment: expanded ? .leading : .center)
            .background(
                RoundedRectangle(cornerRadius: min(12, arch.cardRadius), style: .continuous)
                    .fill(hasAccessibilityActive ? p.brass.opacity(0.14) : p.control.opacity(0.75))
            )
            .overlay(
                RoundedRectangle(cornerRadius: min(12, arch.cardRadius), style: .continuous)
                    .stroke(hasAccessibilityActive ? p.brass.opacity(0.45) : p.line, lineWidth: 0.9)
            )
        }
        .menuStyle(.borderlessButton)
        .menuIndicator(.hidden)
        .help("Ferramentas da Suíte, Ajustes Globais, Modo Daltônico, Idioma e Exportações")
    }

    // MARK: - Invisible Smoke & Mirrors Header (1:1 Web `header.studio-header`, atelier-organic.css §2 & §12)

    private func studioHeader(palette p: SayrPalette, arch: SayrArchitecture, isCompact: Bool) -> some View {
        let hairline = p.ink.opacity(p.isLight ? 0.12 : 0.14)
        let glassFill = p.isLight ? Color.white.opacity(0.56) : p.panel.opacity(0.46)
        let headerTitle = state.inSanctuary ? "Sayr Studio" : state.activePortal.title
        let entity = state.activeEntity

        return HStack(spacing: 14) {
            // Left: Unified Flat 34×34 Brand Mark + SAYR AUDIO LABS Kicker + Serif Display Title
            HStack(spacing: 11) {
                SayrBrandMedallionView(palette: p, size: 34)

                VStack(alignment: .leading, spacing: 1) {
                    Text("SAYR AUDIO LABS")
                        .font(.system(size: 8.5, weight: .bold))
                        .tracking(1.9)
                        .foregroundStyle(p.brass.opacity(0.88))

                    HStack(alignment: .firstTextBaseline, spacing: 8) {
                        Text(headerTitle)
                            .font(.system(size: 19.5, weight: .medium, design: .serif))
                            .tracking(0.2)
                            .foregroundStyle(p.ink)
                            .lineLimit(1)

                        if !state.inSanctuary && !isCompact {
                            Text("· \(entity.title) em \(state.currentRoot.label)")
                                .font(.system(size: 12, weight: .regular, design: .serif))
                                .italic()
                                .foregroundStyle(p.muted.opacity(0.88))
                                .lineLimit(1)
                        }
                    }
                }
            }

            Spacer(minLength: 8)

            // ADR-002 Modular Surface Selector (Pedagogia · Lousa · Produção)
            if !isCompact {
                HStack(spacing: 2) {
                    ForEach(SayrWorkspaceProfile.allCases) { profile in
                        let active = state.workspaceProfile == profile
                        Button {
                            withAnimation(.easeInOut(duration: 0.16)) {
                                state.setWorkspaceProfile(profile)
                            }
                        } label: {
                            HStack(spacing: 4) {
                                Image(systemName: profile.sfSymbol)
                                    .font(.system(size: 9.5, weight: .semibold))
                                Text(profile.shortLabel)
                                    .font(.system(size: 10.5, weight: active ? .bold : .medium))
                            }
                            .foregroundStyle(active ? p.ground : p.muted)
                            .padding(.horizontal, 9)
                            .padding(.vertical, 5.5)
                            .background(Capsule().fill(active ? p.brass : Color.clear))
                        }
                        .buttonStyle(.plain)
                        .help(profile.subtitle)
                    }
                }
                .padding(3)
                .background(Capsule().fill(glassFill))
                .overlay(Capsule().stroke(hairline, lineWidth: 0.9))
            }

            // Right: Split Smoked-Brass Audio Capsule + Circular 36×36 Smoked-Glass Icon Buttons
            HStack(spacing: 8) {
                // Split Audio Capsule: [▶ Tocar Escala | ▾]
                HStack(spacing: 0) {
                    Button {
                        state.playSayrPreview()
                    } label: {
                        HStack(spacing: 6) {
                            Image(systemName: "play.fill")
                                .font(.system(size: 9.5, weight: .bold))
                            Text(SayrStrings.t("header.play_scale", lang: state.appLanguage))
                                .font(.system(size: 11.5, weight: .semibold))
                        }
                        .foregroundStyle(p.ink)
                        .padding(.horizontal, 13)
                        .padding(.vertical, 8)
                    }
                    .buttonStyle(.plain)
                    .help("Ouvir escala ativa subindo e descendo")

                    Rectangle()
                        .fill(p.brass.opacity(0.32))
                        .frame(width: 1, height: 18)

                    Menu {
                        Button {
                            state.toggleDrone()
                        } label: {
                            Label(state.droneEnabled ? "Desativar Drone 3:2" : "Ativar Drone 3:2", systemImage: state.droneEnabled ? "waveform.circle.fill" : "waveform.circle")
                        }
                        Button {
                            state.toggleTransport()
                        } label: {
                            Label(state.transportRunning ? "Pausar Ritmo (\(state.currentIqa.name))" : "Iniciar Ritmo (\(state.currentIqa.name))", systemImage: state.transportRunning ? "stop.fill" : "metronome")
                        }
                        Menu("Andamento (\(state.bpm) BPM)") {
                            Button("Lento · 72 BPM") { state.bpm = 72; state.rescheduleTransportIfRunning() }
                            Button("Moderado · 96 BPM") { state.bpm = 96; state.rescheduleTransportIfRunning() }
                            Button("Estudo · 108 BPM") { state.bpm = 108; state.rescheduleTransportIfRunning() }
                            Button("Ágil · 128 BPM") { state.bpm = 128; state.rescheduleTransportIfRunning() }
                            Button("Vigoroso · 148 BPM") { state.bpm = 148; state.rescheduleTransportIfRunning() }
                            Divider()
                            Button("− 4 BPM") { state.bpm = max(40, state.bpm - 4); state.rescheduleTransportIfRunning() }
                            Button("+ 4 BPM") { state.bpm = min(220, state.bpm + 4); state.rescheduleTransportIfRunning() }
                            Button("Tap Tempo") { state.tapTempo() }
                        }
                        Menu("Referência A4 (\(Int(state.a4Hz)) Hz)") {
                            ForEach([415, 432, 440, 442, 444], id: \.self) { hz in
                                Button("A4 = \(hz) Hz") { state.a4Hz = Double(hz); state.syncDrone() }
                            }
                        }
                        Divider()
                        Button {
                            state.toggleRecording()
                        } label: {
                            Label(state.isRecording ? "Parar Gravação (\(state.formattedRecordingTime))" : "Gravar Áudio (.WAV)", systemImage: state.isRecording ? "stop.circle.fill" : "record.circle")
                        }
                        if state.isRecording {
                            Button("Adicionar Marca (\(state.recordingMarkerCount))") {
                                state.addRecordingMarker()
                            }
                        }
                        if state.lastTake != nil && !state.isRecording {
                            Button("Exportar Último Take (.WAV)...") {
                                state.exportWavPanel()
                            }
                        }
                    } label: {
                        Image(systemName: "chevron.down")
                            .font(.system(size: 9.5, weight: .bold))
                            .foregroundStyle(p.brass)
                            .frame(width: 30, height: 32)
                    }
                    .menuStyle(.borderlessButton)
                    .menuIndicator(.hidden)
                    .fixedSize()
                }
                .background(
                    Capsule()
                        .fill(
                            LinearGradient(
                                colors: [p.brass.opacity(p.isLight ? 0.22 : 0.24), p.brass.opacity(p.isLight ? 0.12 : 0.12)],
                                startPoint: .top,
                                endPoint: .bottom
                            )
                        )
                )
                .overlay(Capsule().stroke(p.brass.opacity(0.48), lineWidth: 0.9))
                .shadow(color: Color.black.opacity(p.isLight ? 0.06 : 0.24), radius: 10, y: 4)

                // Direct Live Recording Indicator (only visible while recording)
                if state.isRecording {
                    Button {
                        state.toggleRecording()
                    } label: {
                        HStack(spacing: 5) {
                            Circle().fill(p.statusDanger).frame(width: 7, height: 7)
                            Text(state.formattedRecordingTime)
                                .font(.system(size: 11, weight: .bold, design: .monospaced))
                        }
                        .padding(.horizontal, 11)
                        .padding(.vertical, 7)
                        .background(Capsule().fill(p.statusDanger.opacity(0.18)))
                        .overlay(Capsule().stroke(p.statusDanger.opacity(0.58), lineWidth: 0.9))
                        .foregroundStyle(p.ink)
                    }
                    .buttonStyle(.plain)
                    .help("Clique para encerrar a gravação")
                }

                // Fase 2: Ouvido Global do Melograph (YIN) visível em qualquer portal quando o Mic está ativo
                if state.micListening && state.activePortal != .melograph {
                    SayrAmbientPitchPill(state: state, palette: p)
                }

                // Circular Smoked-Glass Mic Button
                Button {
                    state.toggleMic()
                } label: {
                    Image(systemName: state.micListening ? "mic.fill" : "mic")
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(state.micListening ? p.statusDanger : p.ink)
                        .frame(width: 36, height: 36)
                        .background(Circle().fill(state.micListening ? p.statusDanger.opacity(0.18) : glassFill))
                        .overlay(Circle().stroke(state.micListening ? p.statusDanger.opacity(0.60) : hairline, lineWidth: 0.9))
                }
                .buttonStyle(.plain)
                .help(state.micListening ? "Desativar microfone (análise YIN)" : "Ativar microfone (análise YIN)")


                // Circular Smoked-Glass Zen Mode Button
                Button {
                    withAnimation(.easeInOut(duration: 0.18)) {
                        state.zenMode.toggle()
                    }
                } label: {
                    Image(systemName: "arrow.up.left.and.arrow.down.right")
                        .font(.system(size: 12.5, weight: .medium))
                        .foregroundStyle(p.brass)
                        .frame(width: 36, height: 36)
                        .background(Circle().fill(glassFill))
                        .overlay(Circle().stroke(hairline, lineWidth: 0.9))
                }
                .buttonStyle(.plain)
                .help("Modo Zen (Foco Total)")


            }
        }
        .padding(.horizontal, 20)
        .padding(.top, 10)
        .padding(.bottom, 6)
        // ZERO background, ZERO border, ZERO box-shadow (1:1 Web Invisible Header)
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
                    .background(p.ground.opacity(0.32))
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
                    .background(p.ground.opacity(0.32))
                }
            }
        }
    }

    @ViewBuilder
    private func portalContent(for portal: PortalKind) -> some View {
        switch portal {
        case .oud: OudPortalView(state: state)
        case .fretlab: FretLabPortalView(state: state)
        case .basslab: BassLabPortalView(state: state)
        case .microlab: MicroLabPortalView(state: state)
        case .melograph: MelographPortalView(state: state)
        case .iqa: IqaPortalView(state: state)
        case .takht: TakhtPortalView(state: state)
        }
    }

    private func mirrorResizerHandle(palette p: SayrPalette, vertical: Bool, totalSpan: CGFloat) -> some View {
        ZStack {
            Color.clear
            Capsule()
                .fill(p.brass.opacity(0.48))
                .frame(width: vertical ? 56 : 3, height: vertical ? 3 : 56)
        }
        .frame(width: vertical ? nil : 8, height: vertical ? 8 : nil)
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
                .font(.system(size: 9.5, weight: .bold))
                .tracking(1.4)
                .foregroundStyle(p.brass)

            Picker("Painel Secundário", selection: $state.mirrorPortal) {
                ForEach(PortalKind.allCases) { portal in
                    Text(portal.title).tag(portal)
                }
            }
            .labelsHidden()
            .frame(width: 165)

            Spacer()

            Button {
                state.mirrorAxisPref = isVertical ? .horizontal : .vertical
            } label: {
                Image(systemName: isVertical ? "rectangle.split.2x1" : "rectangle.split.1x2")
                    .font(.system(size: 11.5))
                    .foregroundStyle(p.ink)
                    .padding(5)
            }
            .buttonStyle(.plain)

            Button {
                let oldPrimary = state.activePortal
                state.activePortal = state.mirrorPortal
                state.mirrorPortal = oldPrimary
            } label: {
                Image(systemName: "arrow.left.arrow.right")
                    .font(.system(size: 11))
                    .foregroundStyle(p.ink)
                    .padding(5)
            }
            .buttonStyle(.plain)

            Button {
                state.mirrorOpen = false
            } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 11))
                    .foregroundStyle(p.muted)
                    .padding(5)
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 6)
        .background(p.ground.opacity(0.45))
        .overlay(alignment: .bottom) {
            Rectangle().fill(p.ink.opacity(0.08)).frame(height: 0.8)
        }
    }

    // MARK: - Luthier Console 50pt Studio Hardware Strip (v37.0)

    private func telemetryFooter(palette p: SayrPalette, isCompact: Bool, isNarrow: Bool) -> some View {
        let hairline = p.ink.opacity(p.isLight ? 0.12 : 0.14)
        let liveSample = state.micListening ? state.pitchHistory.last : nil
        let liveCents = liveSample?.centsDeviation ?? 0.0
        let liveAccent: Color = abs(liveCents) <= 15.0 ? p.statusOk : (abs(liveCents) <= 30.0 ? p.brass : p.micro)

        return HStack(spacing: isNarrow ? 6 : 12) {
            // LEFT: Hardware Transport (Iqa' + BPM + Drone 3:2)
            HStack(spacing: isNarrow ? 5 : 8) {
                Button {
                    state.toggleTransport()
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: state.transportRunning ? "stop.fill" : "play.fill")
                            .font(.system(size: 10.5, weight: .bold))
                        Text(state.currentIqa.name)
                            .font(.system(size: 11.5, weight: .bold, design: .monospaced))
                            .lineLimit(1)
                    }
                    .foregroundStyle(state.transportRunning ? p.ground : p.ink)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6.5)
                    .background(Capsule().fill(state.transportRunning ? p.brass : p.control.opacity(0.90)))
                    .overlay(Capsule().stroke(state.transportRunning ? p.brass : p.brass.opacity(0.32), lineWidth: 1.0))
                }
                .buttonStyle(.plain)
                .help(state.transportRunning ? "Parar Ritmo (Espaço)" : "Tocar Ritmo Iqa' (Espaço)")

                HStack(spacing: 4) {
                    Button {
                        state.bpm = max(40, state.bpm - 2)
                        state.rescheduleTransportIfRunning()
                    } label: {
                        Text("−")
                            .font(.system(size: 12, weight: .bold, design: .monospaced))
                            .foregroundStyle(p.muted)
                            .frame(width: 22, height: 24)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    Text("\(state.bpm) BPM")
                        .font(.system(size: 11, weight: .bold, design: .monospaced))
                        .foregroundStyle(p.ink)
                        .fixedSize()
                    Button {
                        state.bpm = min(220, state.bpm + 2)
                        state.rescheduleTransportIfRunning()
                    } label: {
                        Text("+")
                            .font(.system(size: 12, weight: .bold, design: .monospaced))
                            .foregroundStyle(p.muted)
                            .frame(width: 22, height: 24)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                }
                .padding(.horizontal, 6)
                .padding(.vertical, 3.5)
                .background(Capsule().fill(p.control.opacity(0.80)))
                .overlay(Capsule().stroke(hairline, lineWidth: 0.9))

                Button {
                    state.toggleDrone()
                } label: {
                    HStack(spacing: 5) {
                        Image(systemName: "waveform")
                            .font(.system(size: 10.5, weight: .bold))
                        Text(state.droneEnabled ? "DRONE ON" : "DRONE 3:2")
                            .font(.system(size: 10.5, weight: .bold, design: .monospaced))
                            .fixedSize()
                    }
                    .foregroundStyle(state.droneEnabled ? p.statusOk : p.muted)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6.5)
                    .background(Capsule().fill(state.droneEnabled ? p.statusOk.opacity(0.16) : p.control.opacity(0.55)))
                    .overlay(Capsule().stroke(state.droneEnabled ? p.statusOk.opacity(0.50) : hairline, lineWidth: 0.9))
                }
                .buttonStyle(.plain)
                .help("Alternar Drone Acústico 3:2 na Tônica")
            }

            Spacer(minLength: 4)

            // CENTER: Sunken Acoustic Display (Note + Hz + Live YIN Cents + Quick Mic)
            HStack(spacing: 8) {
                Button {
                    state.toggleMic()
                } label: {
                    Image(systemName: state.micListening ? "mic.fill" : "mic")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(state.micListening ? p.statusDanger : p.muted)
                        .frame(width: 22, height: 22)
                        .background(Circle().fill(state.micListening ? p.statusDanger.opacity(0.18) : p.ink.opacity(0.06)))
                }
                .buttonStyle(.plain)
                .help(state.micListening ? "Desativar microfone (YIN)" : "Ativar microfone (YIN)")

                if let live = liveSample {
                    Text(live.noteLabel)
                        .font(.system(size: 12, weight: .bold, design: .monospaced))
                        .foregroundStyle(liveAccent)
                    Text(String(format: "%.1f Hz", live.frequencyHz))
                        .font(.system(size: 11, weight: .semibold, design: .monospaced))
                        .foregroundStyle(p.ink)
                    Text(String(format: "%+.0f¢", live.centsDeviation))
                        .font(.system(size: 10.5, weight: .bold, design: .monospaced))
                        .foregroundStyle(liveAccent)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(Capsule().fill(liveAccent.opacity(0.16)))
                } else {
                    Text(state.lastPlayedLabel)
                        .font(.system(size: 11.5, weight: .bold, design: .monospaced))
                        .foregroundStyle(p.brass)
                        .lineLimit(1)
                    if state.lastPlayedHz > 0 {
                        Text(String(format: "%.1f Hz", state.lastPlayedHz))
                            .font(.system(size: 11, weight: .medium, design: .monospaced))
                            .foregroundStyle(p.muted)
                            .lineLimit(1)
                    }
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 5)
            .background(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(p.ground.opacity(p.isLight ? 0.65 : 0.72))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .stroke(state.micListening ? liveAccent.opacity(0.45) : hairline, lineWidth: 0.9)
            )

            Spacer(minLength: 4)

            // RIGHT: QWERTY + Colorblind + VU Meter + Version/Latency
            HStack(spacing: isNarrow ? 6 : 9) {
                if !isCompact {
                    Button {
                        state.qwertyPlayEnabled.toggle()
                        state.whisper(state.qwertyPlayEnabled ? "Teclado QWERTY musical ativo (A-L · 1-4)" : "Teclado QWERTY musical pausado")
                    } label: {
                        Text(state.qwertyPlayEnabled ? "QWERTY · ON" : "QWERTY · OFF")
                            .font(.system(size: 10.5, weight: .semibold, design: .monospaced))
                            .foregroundStyle(state.qwertyPlayEnabled ? p.statusOk : p.muted)
                            .padding(.horizontal, 9)
                            .padding(.vertical, 5.5)
                            .background(Capsule().fill(state.qwertyPlayEnabled ? p.statusOk.opacity(0.14) : Color.clear))
                            .overlay(Capsule().stroke(state.qwertyPlayEnabled ? p.statusOk.opacity(0.45) : hairline, lineWidth: 0.9))
                    }
                    .buttonStyle(.plain)
                    .help("Teclas A-L tocam graus 24-TET do Maqam; Z/X muda oitava; 1-4 disparam Dum/Tak/Ka/Riqq")
                }

                if state.colorblindMode.isEnabled {
                    Button {
                        state.toggleColorblindMode()
                    } label: {
                        Text("DALTÔNICO · \(state.colorblindMode.shortLabel.uppercased())")
                            .font(.system(size: 10, weight: .bold, design: .monospaced))
                            .foregroundStyle(p.ground)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4.5)
                            .background(Capsule().fill(p.brass))
                    }
                    .buttonStyle(.plain)
                    .help("Modo Daltônico global ativo — clique para desativar ou ajuste no menu Ajustes")
                }

                Button {
                    state.mixerSheetOpen = true
                } label: {
                    SayrTelemetryMeterPill(telemetry: state.telemetry, palette: p)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Abrir Mixer Master e Medidor de Nível")
                .help("Clique para abrir Mini-Mixer Master, EQ 3 Bandas e IR Externo (⌘⇧X)")

                if !isNarrow {
                    Text(String(format: "v%@ · %.1fms", state.appVersionString, state.audioHardware.latencyMs))
                        .font(.system(size: 10.5, weight: .semibold, design: .monospaced))
                        .foregroundStyle(p.brass.opacity(0.90))
                        .fixedSize()
                }
            }
        }
        .frame(minHeight: 50)
        .padding(.horizontal, 16)
        .padding(.vertical, 8)
        .background {
            ZStack {
                SayrNativeGlassBackdrop(material: .headerView, blendingMode: .withinWindow, isLight: p.isLight)
                p.ground.opacity(p.isLight ? 0.42 : 0.48)
            }
        }
        .overlay(alignment: .top) {
            Rectangle().fill(p.brass.opacity(0.22)).frame(height: 1.0)
        }
    }
}
