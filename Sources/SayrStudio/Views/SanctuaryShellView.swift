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
                            .frame(width: showRailLabels ? 196 : (isNarrow ? 54 : 62))
                    }

                    VStack(spacing: 0) {
                        if !state.zenMode {
                            studioHeader(palette: p, arch: arch, isCompact: isCompact)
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
                                    Label("Sair do Zen", systemImage: "arrow.down.right.and.arrow.up.left")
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
                            telemetryFooter(palette: p, isNarrow: isNarrow)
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
    }

    // MARK: - Scrollable, Compartmentalized Smoked-Glass Left Studio Rail

    private func portalRail(palette p: SayrPalette, arch: SayrArchitecture, expanded: Bool, isNarrow: Bool) -> some View {
        let hairline = p.ink.opacity(p.isLight ? 0.09 : 0.10)
        let doneLessons = state.analytics.completedCount(in: StudyDossierLibrary.all)
        let totalLessons = max(1, StudyDossierLibrary.all.count)

        return VStack(spacing: 0) {
            // 1. Fixed Top Header (Brand + Collapse/Expand)
            VStack(spacing: 5) {
                Spacer().frame(height: 24)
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

            // 2. Scrollable Compartmentalized Navigation Body
            ScrollView(.vertical, showsIndicators: false) {
                VStack(alignment: .leading, spacing: 8) {
                    // Compartment 1: Estúdios
                    SayrSidebarSection(
                        title: "Estúdios",
                        expanded: sidebarUI.studiosExpanded,
                        isCollapsedRail: !expanded,
                        palette: p,
                        onToggle: { withAnimation(.easeOut(duration: 0.16)) { sidebarUI.studiosExpanded.toggle() } }
                    ) {
                        ForEach(PortalKind.allCases) { portal in
                            let active = !state.inSanctuary && state.activePortal == portal
                            SayrSidebarNavRow(
                                icon: portal.sfSymbol,
                                sayrIcon: SayrIconKind.forPortal(portal),
                                title: portal.shortTitle,
                                isActive: active,
                                accent: p.brass,
                                isExpandedRail: expanded,
                                palette: p,
                                arch: arch
                            ) {
                                state.enterPortal(portal)
                            }
                        }
                    }

                    // Compartment 2: Estudo & Referência
                    SayrSidebarSection(
                        title: "Estudo & Referência",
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
                        title: "Palco & Sessão",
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
                        title: "Conectividade & Espaço",
                        expanded: sidebarUI.toolsExpanded,
                        isCollapsedRail: !expanded,
                        palette: p,
                        onToggle: { withAnimation(.easeOut(duration: 0.16)) { sidebarUI.toolsExpanded.toggle() } }
                    ) {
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
                SayrNativeGlassBackdrop(material: .sidebar, blendingMode: .withinWindow)
                p.ground.opacity(p.isLight ? 0.38 : 0.34)
            }
        }
        .overlay(alignment: .trailing) {
            Rectangle().fill(hairline).frame(width: 0.8)
        }
    }

    private func sidebarSettingsFooterMenu(palette p: SayrPalette, arch: SayrArchitecture, expanded: Bool) -> some View {
        let hasAccessibilityActive = state.colorblindMode.isEnabled || state.highContrastEnabled
        return Menu {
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
                if expanded {
                    VStack(alignment: .leading, spacing: 1) {
                        Text("Ajustes")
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
            }
            .padding(.horizontal, expanded ? 10 : 6)
            .padding(.vertical, 8)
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
        .help("Ajustes Globais, Modo Daltônico, Idioma, Exportações e Paleta de Comandos")
    }

    // MARK: - Invisible Smoke & Mirrors Header (1:1 Web `header.studio-header`, atelier-organic.css §2 & §12)

    private func studioHeader(palette p: SayrPalette, arch: SayrArchitecture, isCompact: Bool) -> some View {
        let hairline = p.ink.opacity(p.isLight ? 0.12 : 0.14)
        let glassFill = p.isLight ? Color.white.opacity(0.56) : p.panel.opacity(0.46)
        let headerTitle = state.inSanctuary ? "Sayr Studio" : state.activePortal.title
        let entity = state.activeEntity

        return HStack(spacing: 14) {
            // Left: Glowing 38×38 Brand Medallion + SAYR AUDIO LABS Kicker + Serif Display Title (Zero box)
            HStack(spacing: 11) {
                SayrBrandMedallionView(palette: p, size: 36, animateFloat: state.droneEnabled || state.transportRunning)
                    .shadow(color: p.brass.opacity(state.droneEnabled ? 0.42 : 0.18), radius: 10)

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
                            Text("Tocar Escala")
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
        case .microlab: MicroLabPortalView(state: state)
        case .melograph: MelographPortalView(state: state)
        case .iqa: IqaPortalView(state: state)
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

    // MARK: - Whisper-Light Smoke & Mirrors Footer

    private func telemetryFooter(palette p: SayrPalette, isNarrow: Bool) -> some View {
        let hairline = p.ink.opacity(p.isLight ? 0.09 : 0.10)

        return HStack(spacing: 10) {
            Button {
                state.qwertyPlayEnabled.toggle()
                state.whisper(state.qwertyPlayEnabled ? "Teclado QWERTY musical ativo (A-L · 1-4)" : "Teclado QWERTY musical pausado")
            } label: {
                Text(state.qwertyPlayEnabled ? "QWERTY · ON" : "QWERTY · OFF")
                    .font(.system(size: 9, weight: .semibold, design: .monospaced))
                    .foregroundStyle(state.qwertyPlayEnabled ? p.statusOk : p.muted)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(Capsule().fill(state.qwertyPlayEnabled ? p.statusOk.opacity(0.12) : Color.clear))
                    .overlay(Capsule().stroke(state.qwertyPlayEnabled ? p.statusOk.opacity(0.42) : hairline, lineWidth: 0.8))
            }
            .buttonStyle(.plain)
            .help("Teclas A-L tocam graus 24-TET do Maqam; Z/X muda oitava; 1-4 disparam Dum/Tak/Ka/Riqq")

            Spacer()

            if !isNarrow {
                Text(state.midiLiveStatus)
                    .font(.system(size: 10, weight: .medium, design: .monospaced))
                    .foregroundStyle(state.midiDevices.isEmpty ? p.muted.opacity(0.78) : p.brass)
            }

            Text("Nota: \(state.lastPlayedLabel)\(state.lastPlayedHz > 0 ? String(format: " · %.1f Hz", state.lastPlayedHz) : "")")
                .font(.system(size: 10, weight: .medium, design: .monospaced))
                .foregroundStyle(p.muted)

            if state.colorblindMode.isEnabled {
                Button {
                    state.toggleColorblindMode()
                } label: {
                    Text("DALTÔNICO · \(state.colorblindMode.shortLabel.uppercased())")
                        .font(.system(size: 8.5, weight: .bold, design: .monospaced))
                        .foregroundStyle(p.ground)
                        .padding(.horizontal, 7)
                        .padding(.vertical, 2.5)
                        .background(Capsule().fill(p.brass))
                }
                .buttonStyle(.plain)
                .help("Modo Daltônico global ativo — clique para desativar ou ajuste no menu Ajustes da barra lateral")
            }

            Button {
                state.mixerSheetOpen = true
            } label: {
                SayrTelemetryMeterPill(telemetry: state.telemetry, palette: p)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Abrir Mixer Master e Medidor de Nível")
            .help("Clique para abrir Mini-Mixer Master, EQ 3 Bandas e IR Externo (⌘⇧X)")

            Text(String(format: "v%@ · %.1fms", state.appVersionString, state.audioHardware.latencyMs))
                .font(.system(size: 9, weight: .semibold, design: .monospaced))
                .foregroundStyle(p.brass.opacity(0.85))
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 5)
        .background(p.ground.opacity(p.isLight ? 0.36 : 0.32))
        .overlay(alignment: .top) {
            Rectangle().fill(hairline).frame(height: 0.8)
        }
    }

    // MARK: - Master Mini-Mixer, 3-Band EQ & Custom IR Overlay

    private func masterMixerOverlay(palette p: SayrPalette, arch: SayrArchitecture) -> some View {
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
                            Toggle("Ensemble Takht", isOn: $state.takhtEnsembleEnabled)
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
            .frame(width: 780)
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

    private func commandMirrorOverlay(palette p: SayrPalette, arch: SayrArchitecture) -> some View {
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
            .frame(width: 540)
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

    private func intiqalConstellationOverlay(palette p: SayrPalette, arch: SayrArchitecture) -> some View {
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
            .frame(width: 640)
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

    private func auv3IntegrationOverlay(palette p: SayrPalette) -> some View {
        let diag = state.collectDistributionDiagnostics()
        return ZStack {
            Color.black.opacity(p.isLight ? 0.30 : 0.60)
                .ignoresSafeArea()
                .onTapGesture { state.auv3SheetOpen = false }

            VStack(alignment: .leading, spacing: 14) {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("SAYR AUDIO LABS · AUDIO UNIT v3 & DIAGNÓSTICO (v\(diag.appVersion))")
                            .font(.system(size: 9, weight: .bold))
                            .tracking(1.6)
                            .foregroundStyle(p.brass)
                        Text("Suíte AUv3 (Instrumento + Retuner) & Paridade de Distribuição")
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
                    HStack(spacing: 10) {
                        Text("Instrumento: aumu / s24t / Sayr")
                            .font(.system(size: 10.5, weight: .semibold, design: .monospaced))
                            .foregroundStyle(p.brass)
                        Spacer()
                        Text("MIDI FX Retuner: aumi / sret / Sayr")
                            .font(.system(size: 10.5, weight: .semibold, design: .monospaced))
                            .foregroundStyle(p.micro)
                    }
                    Text("Embutidos em Contents/PlugIns/: SayrAUv3.appex (22 modelos físicos, 31 parâmetros automatizáveis, .aupreset e MPE ±48st) e SayrRetunerAUv3.appex (retuner microtonal 24-TET/53-TET para qualquer synth na sua DAW).")
                        .font(.system(size: 11.5))
                        .foregroundStyle(p.muted)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(12)
                .background(RoundedRectangle(cornerRadius: 14).fill(p.ink.opacity(p.isLight ? 0.04 : 0.06)))
                .overlay(RoundedRectangle(cornerRadius: 14).stroke(p.brass.opacity(0.28), lineWidth: 0.85))

                // Live Distribution & Cross-Platform Parity Diagnostics (Frente 6)
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Text("DIAGNÓSTICO DO BUNDLE & PARIDADE WEB ↔ MACOS")
                            .font(.system(size: 8.5, weight: .bold))
                            .tracking(1.2)
                            .foregroundStyle(p.micro)
                        Spacer()
                        Text("\(diag.architecture) · \(diag.schemaParityVersion)")
                            .font(.system(size: 9.5, weight: .semibold, design: .monospaced))
                            .foregroundStyle(p.muted)
                    }
                    HStack(spacing: 12) {
                        diagnosticBadge(label: "SayrAUv3.appex", ok: diag.hasEmbeddedInstrumentAUv3, palette: p)
                        diagnosticBadge(label: "SayrRetunerAUv3", ok: diag.hasEmbeddedRetunerAUv3, palette: p)
                        diagnosticBadge(label: "MetalLib GPU", ok: diag.hasCompiledMetalLib, palette: p)
                    }
                    Text("Documentos associados: \(diag.documentTypesSupported.map { "." + $0 }.joined(separator: " · "))")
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
            .frame(width: 620)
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

    private func onboardingCalibrationOverlay(palette p: SayrPalette) -> some View {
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

                HStack {
                    Button("Atualizar Hardware") {
                        state.refreshAudioHardware()
                    }
                    .font(.system(size: 10.5, weight: .medium))
                    .foregroundStyle(p.muted)
                    .buttonStyle(.plain)
                    Spacer()
                    Button("Concluir Calibração") {
                        state.onboardingSheetOpen = false
                        state.whisper("Calibração de áudio concluída")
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
            .frame(width: 560)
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

    private func scenesOverlay(palette p: SayrPalette, arch: SayrArchitecture) -> some View {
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
                                                Text("\(sc.primaryPortal.shortTitle)\(sc.mirrorPortal != nil ? " + \(sc.mirrorPortal!.shortTitle)" : "") · \(sc.bpm) BPM · A4 \(Int(sc.a4Hz))Hz")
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
            .frame(width: 540)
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
