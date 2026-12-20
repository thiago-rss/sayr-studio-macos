import SwiftUI

struct StudioWorkbenchView: View {
    @ObservedObject var state: StudioState
    var instrumentKind: PortalKind // .oud, .fretlab, or .microlab
    var onCollapse: (() -> Void)? = nil

    var body: some View {
        let p = state.palette
        let arch = state.architecture
        let contentHeight = max(172, state.workbenchHeight - 44)
        let sheetRadius: CGFloat = arch.cardRadius == 0 ? 0 : max(20, min(28, arch.cardRadius + 10))
        let entity = state.activeEntity

        VStack(spacing: 0) {
            // Web Smoke & Mirrors .deck-header: Transparent pill tabs + italic serif status + collapse pill
            HStack(spacing: 6) {
                // Core 3 editorial tabs (transparent container, glass active pill)
                HStack(spacing: 4) {
                    ForEach(WorkbenchTab.allCases.filter(\.isCoreTheory)) { tab in
                        tabPill(tab, palette: p, arch: arch)
                    }
                }

                Rectangle()
                    .fill(p.line.opacity(0.42))
                    .frame(width: 1, height: 18)
                    .padding(.horizontal, 4)

                // Compact Tools Menu (ghost glass pill; Tuner moved to Tuning Selector)
                let secondaryTools = WorkbenchTab.allCases.filter { !$0.isCoreTheory && $0 != .tuner }
                let isToolActive = !state.activeWorkbenchTab.isCoreTheory
                Menu {
                    ForEach(secondaryTools) { tab in
                        Button {
                            state.activeWorkbenchTab = tab
                            if tab == .earTrainer && state.earQuestion == nil {
                                state.nextEarQuestion()
                            }
                        } label: {
                            Label(tab.title, systemImage: tab.icon)
                        }
                    }
                } label: {
                    HStack(spacing: 5) {
                        Image(systemName: isToolActive ? state.activeWorkbenchTab.icon : "wrench.and.screwdriver")
                            .font(.system(size: 10.5))
                        Text(isToolActive ? state.activeWorkbenchTab.title : SayrStrings.t("workbench.tools", lang: state.appLanguage))
                            .font(.system(size: 11.5, weight: isToolActive ? .semibold : .medium))
                        Image(systemName: "chevron.down")
                            .font(.system(size: 8.5, weight: .semibold))
                            .opacity(0.75)
                    }
                    .padding(.horizontal, 11)
                    .padding(.vertical, 6)
                    .background(
                        Capsule()
                            .fill(isToolActive ? p.accentBlue.opacity(p.isLight ? 0.16 : 0.20) : Color.clear)
                    )
                    .overlay(
                        Capsule()
                            .stroke(isToolActive ? p.accentBlue.opacity(0.58) : p.line.opacity(0.32), lineWidth: 0.9)
                    )
                    .foregroundStyle(isToolActive ? p.accentBlue : p.muted)
                }
                .menuStyle(.borderlessButton)
                .fixedSize()

                Spacer(minLength: 8)

                if state.highlightedChordId != nil {
                    Button {
                        state.clearChordHighlight()
                    } label: {
                        Label("Limpar Acorde", systemImage: "xmark.circle")
                            .font(.system(size: 10.5, weight: .medium))
                            .padding(.horizontal, 10)
                            .padding(.vertical, 5)
                            .background(Capsule().fill(p.panel.opacity(0.45)))
                            .overlay(Capsule().stroke(p.line.opacity(0.45), lineWidth: 0.8))
                            .foregroundStyle(p.muted)
                    }
                    .buttonStyle(.plain)
                }

                // Web .deck-mini-status (italic serif active entity + root)
                HStack(spacing: 8) {
                    Rectangle()
                        .fill(p.line.opacity(0.38))
                        .frame(width: 1, height: 16)

                    Text("\(entity.title) · \(state.currentRoot.label)")
                        .font(.system(size: 12, weight: .medium, design: .serif).italic())
                        .foregroundStyle(p.muted)
                        .lineLimit(1)
                }

                // Compact pill collapse button
                Button {
                    withAnimation(.spring(response: 0.24, dampingFraction: 0.86)) {
                        if let onCollapse = onCollapse {
                            onCollapse()
                        } else {
                            state.workbenchOpen = false
                        }
                    }
                } label: {
                    Image(systemName: "chevron.down")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundStyle(p.muted)
                        .frame(width: 26, height: 26)
                        .background(Circle().fill(p.panel.opacity(p.isLight ? 0.45 : 0.34)))
                        .overlay(Circle().stroke(p.line.opacity(0.38), lineWidth: 0.8))
                }
                .buttonStyle(.plain)
                .help("Recolher bloco teórico")
            }
            .padding(.horizontal, 18)
            .padding(.vertical, 9)
            .overlay(alignment: .bottom) {
                Rectangle()
                    .fill(p.line.opacity(0.34))
                    .frame(height: 0.8)
                    .padding(.horizontal, 14)
            }

            // Editorial Notebook Body (.deck-body)
            Group {
                switch state.activeWorkbenchTab {
                case .about:
                    aboutScalePanel(palette: p, arch: arch)
                case .neighbors:
                    neighborScalesPanel(palette: p, arch: arch)
                case .guide:
                    studyGuidePanel(palette: p, arch: arch)
                case .chords:
                    chordsPanel(palette: p, arch: arch)
                case .tensionDiff:
                    SayrModalDiffAndTensionView(state: state)
                case .taqsimPedal:
                    SayrTaqsimAndPedalView(state: state)
                case .earTrainer:
                    earTrainerPanel(palette: p, arch: arch)
                case .tuner:
                    tunerAndTemperamentPanel(palette: p, arch: arch)
                case .repertoire:
                    repertoireAndTaqsimPanel(palette: p, arch: arch)
                case .motif:
                    motifStudioPanel(palette: p, arch: arch)
                }
            }
            .padding(.horizontal, 18)
            .padding(.vertical, 13)
            .frame(height: contentHeight)
        }
        .sayrSmokeGlass(
            palette: p,
            cornerRadius: sheetRadius,
            material: .hudWindow,
            tintOpacity: p.isLight ? 0.62 : 0.52,
            shadowRadius: 22
        )
    }

    private func localizedTabTitle(_ tab: WorkbenchTab) -> String {
        switch tab {
        case .about: return SayrStrings.t("workbench.about", lang: state.appLanguage)
        case .neighbors: return SayrStrings.t("workbench.neighbors", lang: state.appLanguage)
        case .guide: return SayrStrings.t("workbench.guide", lang: state.appLanguage)
        case .repertoire: return SayrStrings.t("workbench.repertoire", lang: state.appLanguage)
        default: return tab.title
        }
    }

    private func tabPill(_ tab: WorkbenchTab, palette p: SayrPalette, arch: SayrArchitecture) -> some View {
        let active = state.activeWorkbenchTab == tab
        let pillRadius: CGFloat = arch.controlRadius == 999 ? 999 : max(6, arch.controlRadius)
        return Button {
            withAnimation(.easeOut(duration: 0.14)) {
                state.activeWorkbenchTab = tab
            }
            if tab == .earTrainer && state.earQuestion == nil {
                state.nextEarQuestion()
            }
        } label: {
            HStack(spacing: 5.5) {
                Image(systemName: tab.icon)
                    .font(.system(size: 10.5))
                    .foregroundStyle(active ? p.brass : p.muted.opacity(0.85))
                Text(localizedTabTitle(tab))
                    .font(.system(size: 11.5, weight: active ? .semibold : .medium))
                    .lineLimit(1)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
            .background(
                RoundedRectangle(cornerRadius: pillRadius, style: .continuous)
                    .fill(active ? p.brass.opacity(p.isLight ? 0.16 : 0.15) : Color.clear)
            )
            .overlay(
                RoundedRectangle(cornerRadius: pillRadius, style: .continuous)
                    .stroke(active ? p.brass.opacity(0.55) : Color.clear, lineWidth: 0.9)
            )
            .foregroundStyle(active ? p.ink : p.muted)
        }
        .buttonStyle(.plain)
    }

    private func glassSubCard<Content: View>(
        palette p: SayrPalette,
        arch: SayrArchitecture,
        highlighted: Bool = false,
        @ViewBuilder content: () -> Content
    ) -> some View {
        let r: CGFloat = arch.cardRadius == 0 ? 0 : max(10, min(16, arch.cardRadius))
        return content()
            .background(
                RoundedRectangle(cornerRadius: r, style: .continuous)
                    .fill(highlighted ? p.brass.opacity(p.isLight ? 0.18 : 0.16) : p.panel.opacity(p.isLight ? 0.44 : 0.30))
            )
            .overlay(
                RoundedRectangle(cornerRadius: r, style: .continuous)
                    .stroke(highlighted ? p.brass.opacity(0.65) : p.line.opacity(0.36), lineWidth: highlighted ? 1.1 : 0.8)
            )
    }

    // MARK: - Core Tab 1: Sobre a Entidade Ativa (Editorial Notebook .deck-theory-grid)

    private func aboutScalePanel(palette p: SayrPalette, arch: SayrArchitecture) -> some View {
        let entity = state.activeEntity
        let m = state.currentMaqam
        let ghammazLabel = MicrotonalTheory.pitchClassLabel(forQuarterTone: state.rootQ + entity.ghammazQ)
        let descDiffers = entity.mode == .maqam && m.intervalsDesc24 != m.steps24

        return ScrollView(.vertical, showsIndicators: false) {
            HStack(alignment: .top, spacing: 18) {
                // Left: Editorial Title, Narrative Prose & Metadata Pills
                VStack(alignment: .leading, spacing: 9) {
                    HStack(alignment: .firstTextBaseline, spacing: 8) {
                        Text(entity.title)
                            .font(.system(size: 19, weight: .semibold, design: arch.headingDesign))
                            .foregroundStyle(p.ink)
                            .lineLimit(1)
                        Text("em \(state.currentRoot.label)")
                            .font(.system(size: 13.5, weight: .medium, design: .serif).italic())
                            .foregroundStyle(p.brass)
                        Spacer()
                        Button {
                            state.playSayrPreview()
                        } label: {
                            Label("Ouvir", systemImage: "play.fill")
                                .font(.system(size: 10.5, weight: .semibold))
                                .padding(.horizontal, 11)
                                .padding(.vertical, 5)
                                .background(Capsule().fill(p.brass.opacity(0.18)))
                                .overlay(Capsule().stroke(p.brass.opacity(0.58), lineWidth: 0.9))
                                .foregroundStyle(p.brass)
                        }
                        .buttonStyle(.plain)
                    }

                    Text(entity.description)
                        .font(.system(size: 12))
                        .foregroundStyle(p.muted)
                        .lineSpacing(3)

                    HStack(spacing: 7) {
                        metaPill(kicker: "Tônica", value: state.currentRoot.label, color: p.luthier.rootGem, palette: p)
                        metaPill(kicker: entity.mode == .chord ? "Apoio" : "Dominante", value: ghammazLabel, color: p.luthier.ghammazGem, palette: p)
                    }

                    if let bridgeId = entity.bridgeMaqamId, let bridgeLabel = entity.bridgeText {
                        Button {
                            state.entityMode = .maqam
                            state.modulateTo(bridgeId)
                        } label: {
                            Label("Explorar ponte: \(bridgeLabel)", systemImage: "arrow.right.circle")
                                .font(.system(size: 11, weight: .semibold))
                                .foregroundStyle(p.accentBlue)
                        }
                        .buttonStyle(.plain)
                    } else if let cad = entity.cadence, entity.mode == .maqam {
                        Button {
                            state.selectedCadenceId = cad.id
                            state.activeCadenceStepIndex = 0
                            state.entityMode = .cadence
                            state.playActiveCadence()
                        } label: {
                            HStack(spacing: 6) {
                                Text("Cadência:")
                                    .font(.system(size: 10.5, weight: .medium))
                                    .foregroundStyle(p.muted)
                                Text(cad.steps.map(\.roman).joined(separator: " → "))
                                    .font(.system(size: 11, weight: .semibold, design: .monospaced))
                                    .foregroundStyle(p.accentBlue)
                            }
                        }
                        .buttonStyle(.plain)
                    }
                }
                .frame(minWidth: 210, maxWidth: .infinity, alignment: .leading)

                Rectangle().fill(p.line.opacity(0.32)).frame(width: 0.8)

                // Center: Structural Blocks / Cadence Progression
                VStack(alignment: .leading, spacing: 7) {
                    if entity.mode == .cadence, let cad = entity.cadence {
                        Text("PROGRESSÃO INTERATIVA")
                            .font(.system(size: 9.5, weight: .bold))
                            .tracking(1.2)
                            .foregroundStyle(p.brass)

                        ForEach(Array(cad.steps.enumerated()), id: \.offset) { sIdx, step in
                            let isActive = state.activeCadenceStepIndex == sIdx
                            Button {
                                state.selectCadenceStep(sIdx)
                            } label: {
                                HStack(spacing: 6) {
                                    Text(step.roman)
                                        .font(.system(size: 11, weight: .bold, design: .monospaced))
                                        .foregroundStyle(isActive ? p.brass : p.ink)
                                        .frame(width: 42, alignment: .leading)
                                    Text(step.role)
                                        .font(.system(size: 10.5))
                                        .foregroundStyle(p.muted)
                                        .lineLimit(1)
                                    Spacer()
                                }
                                .padding(.horizontal, 10)
                                .padding(.vertical, 6)
                                .background(
                                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                                        .fill(isActive ? p.brass.opacity(0.16) : p.panel.opacity(p.isLight ? 0.42 : 0.28))
                                )
                                .overlay(
                                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                                        .stroke(isActive ? p.brass.opacity(0.62) : p.line.opacity(0.32), lineWidth: 0.85)
                                )
                            }
                            .buttonStyle(.plain)
                        }
                    } else if entity.mode == .maqam {
                        Text("BLOCOS ESTRUTURAIS")
                            .font(.system(size: 9.5, weight: .bold))
                            .tracking(1.2)
                            .foregroundStyle(p.brass)

                        blockCard(tag: "Inferior", text: m.lowerJins, palette: p, arch: arch)
                        if !m.upperJinsAsc.isEmpty {
                            blockCard(tag: "Superior (Subida)", text: m.upperJinsAsc, palette: p, arch: arch)
                        }
                        if descDiffers && !m.upperJinsDesc.isEmpty {
                            blockCard(tag: "Superior (Descida)", text: m.upperJinsDesc, palette: p, arch: arch)
                        }
                    } else {
                        Text("ESTRUTURA & FÓRMULA")
                            .font(.system(size: 9.5, weight: .bold))
                            .tracking(1.2)
                            .foregroundStyle(p.brass)

                        blockCard(tag: entity.mode.label, text: entity.subtitle, palette: p, arch: arch)
                        blockCard(
                            tag: "Tônica Tradicional",
                            text: MicrotonalTheory.pitchClassLabel(forQuarterTone: entity.traditionalRootQ),
                            palette: p,
                            arch: arch
                        )
                    }
                }
                .frame(minWidth: 190, maxWidth: 265, alignment: .leading)

                Rectangle().fill(p.line.opacity(0.32)).frame(width: 0.8)

                // Right: Exact Pitch Degrees & Microtonal Cents Deviations
                VStack(alignment: .leading, spacing: 7) {
                    Text("GRAUS & CENTS (24-TET)")
                        .font(.system(size: 9.5, weight: .bold))
                        .tracking(1.2)
                        .foregroundStyle(p.micro)

                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 54), spacing: 6)], spacing: 6) {
                        ForEach(Array(entity.steps24.enumerated()), id: \.offset) { idx, q in
                            let note = MicrotonalTheory.pitchClassLabel(forQuarterTone: state.rootQ + q)
                            let deg = idx < entity.degrees.count ? entity.degrees[idx] : "\(idx + 1)"
                            let dev = entity.centsDev[q] ?? 0
                            let isMicro = q % 2 != 0
                            Button {
                                state.playNote(quarterTone: state.playbackBaseOctaveQ(for: instrumentKind) + state.rootQ + q, velocity: 0.85, recordToMotif: false)
                            } label: {
                                VStack(spacing: 1.5) {
                                    Text(deg)
                                        .font(.system(size: 8.5, weight: .semibold, design: .monospaced))
                                        .foregroundStyle(p.muted)
                                    Text(note)
                                        .font(.system(size: 12, weight: .bold, design: arch.headingDesign))
                                        .foregroundStyle(isMicro ? p.micro : p.ink)
                                    Text(dev == 0 ? "\(q * 50)¢" : String(format: "%+.0f¢", dev))
                                        .font(.system(size: 8.5, design: .monospaced))
                                        .foregroundStyle(dev == 0 ? p.muted : p.brass)
                                }
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 5)
                                .background(
                                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                                        .fill(p.panel.opacity(p.isLight ? 0.46 : 0.30))
                                )
                                .overlay(
                                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                                        .stroke(isMicro ? p.micro.opacity(0.55) : p.line.opacity(0.35), lineWidth: 0.85)
                                )
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
                .frame(minWidth: 190, maxWidth: 265, alignment: .leading)
            }
        }
    }

    private func metaPill(kicker: String, value: String, color: Color, palette p: SayrPalette) -> some View {
        HStack(spacing: 4.5) {
            Circle().fill(color).frame(width: 6, height: 6)
            Text("\(kicker):")
                .font(.system(size: 10))
                .foregroundStyle(p.muted)
            Text(value)
                .font(.system(size: 10.5, weight: .bold, design: .monospaced))
                .foregroundStyle(p.ink)
                .lineLimit(1)
        }
        .padding(.horizontal, 9)
        .padding(.vertical, 4)
        .background(Capsule().fill(p.panel.opacity(p.isLight ? 0.50 : 0.34)))
        .overlay(Capsule().stroke(p.line.opacity(0.38), lineWidth: 0.8))
    }

    private func blockCard(tag: String, text: String, palette p: SayrPalette, arch: SayrArchitecture) -> some View {
        glassSubCard(palette: p, arch: arch) {
            VStack(alignment: .leading, spacing: 2.5) {
                Text(tag.uppercased())
                    .font(.system(size: 8.5, weight: .bold, design: .monospaced))
                    .foregroundStyle(p.accentBlue)
                Text(text)
                    .font(.system(size: 11.5, weight: .medium))
                    .foregroundStyle(p.ink)
                    .lineLimit(2)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 11)
            .padding(.vertical, 7)
        }
    }

    // MARK: - Core Tab 2: Escalas Vizinhas (Modulation Bridges)

    private func neighborScalesPanel(palette p: SayrPalette, arch: SayrArchitecture) -> some View {
        let current = state.currentMaqam
        let currentSet = Set(current.steps24)
        let ranked = state.allMaqamat
            .filter { $0.id != current.id }
            .map { candidate -> (maqam: MaqamDefinition, shared: [Int], diffCount: Int) in
                let candSet = Set(candidate.steps24)
                let shared = Array(currentSet.intersection(candSet)).sorted()
                let diff = candSet.symmetricDifference(currentSet).count
                return (candidate, shared, diff)
            }
            .sorted {
                if $0.shared.count != $1.shared.count { return $0.shared.count > $1.shared.count }
                return $0.diffCount < $1.diffCount
            }
            .prefix(10)

        return VStack(alignment: .leading, spacing: 9) {
            HStack {
                Text("ESCALAS VIZINHAS & PONTES DE MODULAÇÃO · \(current.name.uppercased())")
                    .font(.system(size: 9.5, weight: .bold))
                    .tracking(1.3)
                    .foregroundStyle(p.brass)
                Spacer()
                Text("Clique para modular ou ative 'Comparar' para destacar pivôs no braço")
                    .font(.system(size: 10.5))
                    .foregroundStyle(p.muted)
            }

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 10) {
                    ForEach(Array(ranked), id: \.maqam.id) { item in
                        let isOverlay = state.showIntiqalOverlay && state.intiqalTargetMaqamId == item.maqam.id
                        glassSubCard(palette: p, arch: arch, highlighted: isOverlay) {
                            VStack(alignment: .leading, spacing: 5.5) {
                                HStack {
                                    Text(item.maqam.name)
                                        .font(.system(size: 14, weight: .semibold, design: arch.headingDesign))
                                        .foregroundStyle(p.ink)
                                        .lineLimit(1)
                                    Spacer()
                                    Text("\(item.shared.count)/\(current.steps24.count)")
                                        .font(.system(size: 10, weight: .bold, design: .monospaced))
                                        .foregroundStyle(p.statusOk)
                                        .padding(.horizontal, 6.5)
                                        .padding(.vertical, 2)
                                        .background(Capsule().fill(p.statusOk.opacity(0.15)))
                                }

                                Text(item.maqam.ajnas)
                                    .font(.system(size: 10))
                                    .foregroundStyle(p.muted)
                                    .lineLimit(1)

                                Text("Pivôs: " + item.shared.map { MicrotonalTheory.pitchClassLabel(forQuarterTone: state.rootQ + $0) }.joined(separator: " · "))
                                    .font(.system(size: 10, weight: .semibold, design: .monospaced))
                                    .foregroundStyle(p.brass)
                                    .lineLimit(1)

                                Spacer(minLength: 2)

                                HStack(spacing: 6) {
                                    Button {
                                        state.modulateTo(item.maqam.id)
                                    } label: {
                                        Text("Modular")
                                            .font(.system(size: 10.5, weight: .semibold))
                                            .padding(.horizontal, 9)
                                            .padding(.vertical, 4)
                                            .background(Capsule().fill(p.brass.opacity(0.18)))
                                            .overlay(Capsule().stroke(p.brass.opacity(0.55), lineWidth: 0.8))
                                            .foregroundStyle(p.brass)
                                    }
                                    .buttonStyle(.plain)

                                    Button {
                                        if isOverlay {
                                            state.showIntiqalOverlay = false
                                        } else {
                                            state.intiqalTargetMaqamId = item.maqam.id
                                            state.showIntiqalOverlay = true
                                        }
                                        state.persistPrefs()
                                    } label: {
                                        Text(isOverlay ? "Comparando" : "Comparar")
                                            .font(.system(size: 10.5, weight: .medium))
                                            .padding(.horizontal, 9)
                                            .padding(.vertical, 4)
                                            .background(Capsule().fill(isOverlay ? p.accentBlue.opacity(0.18) : Color.clear))
                                            .overlay(Capsule().stroke(isOverlay ? p.accentBlue.opacity(0.55) : p.line.opacity(0.45), lineWidth: 0.8))
                                            .foregroundStyle(isOverlay ? p.accentBlue : p.muted)
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                            .padding(12)
                            .frame(width: 214, height: 120, alignment: .leading)
                        }
                    }
                }
                .padding(.vertical, 2)
            }
        }
    }

    // MARK: - Core Tab 3: Guia de Estudos (Interactive Playable Sayr Phrases)

    private func studyGuidePanel(palette p: SayrPalette, arch: SayrArchitecture) -> some View {
        let entity = state.activeEntity
        let m = state.currentMaqam
        let isMaqam = entity.mode == .maqam
        let phrases = isMaqam ? m.sayrPhrases : []
        let nextLesson = StudyDossierLibrary.all.first { !state.analytics.progress(for: $0.id).completed } ?? StudyDossierLibrary.all.first
        let domLabel = MicrotonalTheory.pitchClassLabel(forQuarterTone: state.rootQ + (entity.ghammazQ >= 0 ? entity.ghammazQ : 14))

        return VStack(alignment: .leading, spacing: 9) {
            HStack(spacing: 8) {
                Text("GUIA DE ESTUDOS · \(entity.title.uppercased()) (\(state.currentRoot.label)) · \(instrumentKind.shortTitle.uppercased())")
                    .font(.system(size: 9.5, weight: .bold))
                    .tracking(1.3)
                    .foregroundStyle(p.brass)
                Spacer()
                if let next = nextLesson {
                    Button {
                        state.selectedDossierId = next.id
                        state.studyDrawerOpen = true
                    } label: {
                        Label("Próxima: #\(next.number) \(next.title)", systemImage: "arrow.right.circle.fill")
                            .font(.system(size: 10, weight: .semibold))
                            .lineLimit(1)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 5)
                            .background(Capsule().fill(p.accentBlue.opacity(0.16)))
                            .overlay(Capsule().stroke(p.accentBlue.opacity(0.50), lineWidth: 0.8))
                            .foregroundStyle(p.accentBlue)
                    }
                    .buttonStyle(.plain)
                    .frame(maxWidth: 250)
                }
                Button {
                    state.studyDrawerOpen = true
                } label: {
                    Label("Abrir Trilha da Academia (\(StudyDossierLibrary.all.count) Lições)", systemImage: "graduationcap.fill")
                        .font(.system(size: 10.5, weight: .semibold))
                        .padding(.horizontal, 11)
                        .padding(.vertical, 5)
                        .background(Capsule().fill(p.panel.opacity(0.45)))
                        .overlay(Capsule().stroke(p.line.opacity(0.45), lineWidth: 0.8))
                        .foregroundStyle(p.ink)
                }
                .buttonStyle(.plain)
            }

            if phrases.isEmpty {
                glassSubCard(palette: p, arch: arch) {
                    HStack(spacing: 14) {
                        VStack(alignment: .leading, spacing: 6) {
                            Text("Estudo guiado de \(entity.title) no \(instrumentKind.shortTitle)")
                                .font(.system(size: 15, weight: .semibold, design: arch.headingDesign))
                                .foregroundStyle(p.ink)
                            Text(isMaqam
                                ? "Explore a estrutura \(m.lowerJins). Comece ouvindo a escala completa e depois pratique a improvisação em torno do grau dominante (\(domLabel))."
                                : "\(entity.description) Pratique no registro do \(instrumentKind.shortTitle) articulando a tônica (\(state.currentRoot.label)) e o ponto de apoio (\(domLabel)).")
                                .font(.system(size: 12))
                                .foregroundStyle(p.muted)
                                .lineSpacing(2.5)
                        }
                        Spacer()
                        Button {
                            state.playSayrPreview()
                        } label: {
                            Label("Ouvir Escala Completa", systemImage: "play.fill")
                                .font(.system(size: 11, weight: .bold))
                                .padding(.horizontal, 13)
                                .padding(.vertical, 7)
                                .background(Capsule().fill(p.brass))
                                .foregroundStyle(p.ground)
                        }
                        .buttonStyle(.plain)
                    }
                    .padding(14)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                }
            } else {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 10) {
                        ForEach(phrases) { phrase in
                            let isPlaying = state.playingPhraseId == phrase.id
                            glassSubCard(palette: p, arch: arch, highlighted: isPlaying) {
                                VStack(alignment: .leading, spacing: 6) {
                                    HStack {
                                        Text(phrase.title)
                                            .font(.system(size: 13, weight: .semibold, design: arch.headingDesign))
                                            .foregroundStyle(isPlaying ? p.brass : p.ink)
                                            .lineLimit(1)
                                        Spacer()
                                        Image(systemName: isPlaying ? "waveform" : "play.circle")
                                            .font(.system(size: 14))
                                            .foregroundStyle(p.brass)
                                    }

                                    Text(phrase.summary)
                                        .font(.system(size: 11))
                                        .foregroundStyle(p.muted)
                                        .lineLimit(2)

                                    Spacer(minLength: 0)

                                    HStack(spacing: 4) {
                                        ForEach(Array(phrase.steps.prefix(8).enumerated()), id: \.offset) { sIdx, step in
                                            let isStepNow = isPlaying && state.activePhraseStepIndex == sIdx
                                            let lbl = MicrotonalTheory.pitchClassLabel(forQuarterTone: state.rootQ + step.intervalQ)
                                            Text(lbl)
                                                .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                                                .padding(.horizontal, 5.5)
                                                .padding(.vertical, 2.5)
                                                .background(Capsule().fill(isStepNow ? p.brass : p.panel.opacity(0.55)))
                                                .foregroundStyle(isStepNow ? p.ground : (step.accent ? p.brass : p.muted))
                                        }
                                    }
                                }
                                .padding(12)
                                .frame(width: 284, height: 118, alignment: .leading)
                            }
                            .contentShape(Rectangle())
                            .onTapGesture {
                                state.playSayrPhrase(phrase)
                            }
                        }
                    }
                    .padding(.vertical, 2)
                }
            }
        }
    }

    // MARK: - Secondary Tab: Modal Chord Builder & Harmony

    private func chordsPanel(palette p: SayrPalette, arch: SayrArchitecture) -> some View {
        let chords = MicrotonalTheory.modalChords(for: state.currentMaqam, rootQ: state.rootQ)
        return VStack(alignment: .leading, spacing: 9) {
            HStack(spacing: 8) {
                Text("HARMONIA MODAL & VOICINGS QUARTAIS · \(state.currentMaqam.name.uppercased()) (\(state.currentRoot.label))")
                    .font(.system(size: 9.5, weight: .bold))
                    .tracking(1.3)
                    .foregroundStyle(p.brass)
                Spacer()
                Button {
                    state.chordDictionaryOpen = true
                } label: {
                    Label("Dicionário & Equivalentes (\(MicrotonalTheory.chordsCatalog.count) Acordes + Construtor)", systemImage: "pianokeys")
                        .font(.system(size: 10.5, weight: .bold))
                        .padding(.horizontal, 11)
                        .padding(.vertical, 5)
                        .background(Capsule().fill(p.brass.opacity(0.18)))
                        .overlay(Capsule().stroke(p.brass.opacity(0.55), lineWidth: 0.9))
                        .foregroundStyle(p.brass)
                }
                .buttonStyle(.plain)
                .help("Abrir Dicionário de Acordes, Inversões, Equivalentes & Construtor 24-TET (⌘⇧C)")
            }

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 9) {
                    ForEach(chords) { chord in
                        let selected = state.highlightedChordId == chord.id
                        Button {
                            state.selectAndPlayChord(chord)
                        } label: {
                            glassSubCard(palette: p, arch: arch, highlighted: selected) {
                                VStack(alignment: .leading, spacing: 5) {
                                    HStack {
                                        Text(chord.degreeRoman)
                                            .font(.system(size: 11.5, weight: .bold, design: arch.headingDesign))
                                            .foregroundStyle(p.brass)
                                        Spacer()
                                        Image(systemName: "speaker.wave.2")
                                            .font(.system(size: 10))
                                            .foregroundStyle(selected ? p.brass : p.muted)
                                    }
                                    Text(chord.name)
                                        .font(.system(size: 13.5, weight: .semibold, design: arch.headingDesign))
                                        .foregroundStyle(p.ink)
                                        .lineLimit(1)
                                    Text(chord.relSteps24.map { MicrotonalTheory.pitchClassLabel(forQuarterTone: state.rootQ + $0) }.joined(separator: " · "))
                                        .font(.system(size: 10.5, weight: .semibold, design: .monospaced))
                                        .foregroundStyle(p.muted)
                                }
                                .padding(12)
                                .frame(width: 146, height: 104, alignment: .leading)
                            }
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.vertical, 2)
            }
        }
    }

    // MARK: - Secondary Tab: Interactive 24-TET Ear Trainer

    private func earTrainerPanel(palette p: SayrPalette, arch: SayrArchitecture) -> some View {
        HStack(spacing: 16) {
            VStack(alignment: .leading, spacing: 8) {
                Text("TREINADOR DE OUVIDO 24-TET")
                    .font(.system(size: 9.5, weight: .bold))
                    .tracking(1.3)
                    .foregroundStyle(p.brass)

                HStack(spacing: 6) {
                    modeButton(id: "maqam", label: "Reconhecer Maqam", palette: p)
                    modeButton(id: "interval", label: "Intervalos 24-TET", palette: p)
                }

                HStack(spacing: 8) {
                    Button {
                        state.replayEarQuestion()
                    } label: {
                        Label("Ouvir Novamente", systemImage: "play.circle.fill")
                            .font(.system(size: 11, weight: .bold))
                            .padding(.horizontal, 12)
                            .padding(.vertical, 6)
                            .background(Capsule().fill(p.brass))
                            .foregroundStyle(p.ground)
                    }
                    .buttonStyle(.plain)

                    Button("Próxima Questão") {
                        state.nextEarQuestion()
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.small)
                }

                Text("Acertos: \(state.earScore)/\(state.earTotal) · Sequência: \(state.earStreak)")
                    .font(.system(size: 11, weight: .semibold, design: .monospaced))
                    .foregroundStyle(p.muted)

                if let fb = state.earFeedback {
                    Text(fb)
                        .font(.system(size: 11.5, weight: .semibold))
                        .foregroundStyle(fb.hasPrefix("Correto") ? p.statusOk : p.statusWarn)
                }
            }
            .frame(width: 280, alignment: .leading)

            VStack(alignment: .leading, spacing: 8) {
                Text(state.earQuestion?.promptTitle ?? "Clique em 'Ouvir Novamente' para iniciar o desafio")
                    .font(.system(size: 14, weight: .semibold, design: arch.headingDesign))
                    .foregroundStyle(p.ink)

                if let q = state.earQuestion {
                    let cols = [GridItem(.flexible()), GridItem(.flexible())]
                    LazyVGrid(columns: cols, spacing: 8) {
                        ForEach(q.options, id: \.id) { opt in
                            Button {
                                state.submitEarAnswer(opt.id)
                            } label: {
                                glassSubCard(palette: p, arch: arch) {
                                    Text(opt.label)
                                        .font(.system(size: 12, weight: .semibold))
                                        .frame(maxWidth: .infinity)
                                        .padding(.vertical, 10)
                                        .foregroundStyle(p.ink)
                                }
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private func modeButton(id: String, label: String, palette p: SayrPalette) -> some View {
        let active = state.earTrainerMode == id
        return Button {
            state.earTrainerMode = id
            state.nextEarQuestion()
        } label: {
            Text(label)
                .font(.system(size: 10.5, weight: active ? .bold : .medium))
                .padding(.horizontal, 10)
                .padding(.vertical, 4.5)
                .background(Capsule().fill(active ? p.micro.opacity(0.22) : Color.clear))
                .overlay(Capsule().stroke(active ? p.micro.opacity(0.65) : p.line.opacity(0.38), lineWidth: 0.85))
                .foregroundStyle(active ? p.micro : p.muted)
        }
        .buttonStyle(.plain)
    }

    // MARK: - Secondary Tab: Tuner, Temperament & SayrDSP Core

    private func tunerAndTemperamentPanel(palette p: SayrPalette, arch: SayrArchitecture) -> some View {
        let bassTuning = state.currentBassTuning
        let tuningTitle: String = {
            switch instrumentKind {
            case .basslab: return bassTuning.name
            case .fretlab: return state.currentGuitarTuning.name
            case .microlab: return "Referência MicroLab (A4 = \(Int(state.a4Hz)) Hz)"
            default: return state.currentOudTuning.name
            }
        }()
        let refNotes: [(id: Int, name: String, openQ: Int)] = {
            switch instrumentKind {
            case .basslab:
                return bassTuning.stringsTopToBottom.reversed().map { ($0.index, $0.label, $0.openQ) }
            case .fretlab:
                return state.currentGuitarTuning.courses.map { ($0.id, $0.name, $0.openQ) }
            case .microlab:
                return [(0, "C2", 72), (1, "C3", 96), (2, "A3", 114), (3, "C4", 120), (4, "A4", 138)]
            default:
                return state.currentOudTuning.courses.map { ($0.id, $0.name, $0.openQ) }
            }
        }()
        let latest = state.pitchHistory.last
        let cents = latest?.centsDeviation ?? 0.0
        let hw = state.audioHardware

        return HStack(spacing: 16) {
            VStack(alignment: .leading, spacing: 7) {
                HStack {
                    Text("AFINADOR · \(tuningTitle.uppercased())")
                        .font(.system(size: 9.5, weight: .bold))
                        .tracking(1.2)
                        .foregroundStyle(p.brass)
                    Spacer()
                    Button {
                        state.toggleMic()
                    } label: {
                        Label(state.micListening ? "Mic Ativo" : "Mic", systemImage: state.micListening ? "mic.fill" : "mic")
                            .font(.system(size: 10, weight: .semibold))
                            .padding(.horizontal, 8)
                            .padding(.vertical, 3)
                            .background(Capsule().fill(state.micListening ? p.statusDanger.opacity(0.22) : p.panel.opacity(0.45)))
                            .overlay(Capsule().stroke(state.micListening ? p.statusDanger : p.line.opacity(0.45), lineWidth: 0.85))
                            .foregroundStyle(p.ink)
                    }
                    .buttonStyle(.plain)
                }

                HStack(spacing: 5) {
                    ForEach(refNotes, id: \.id) { item in
                        let hz = MicrotonalTheory.frequencyHz(forQuarterTone: Double(item.openQ), a4Hz: state.a4Hz)
                        Button {
                            if instrumentKind == .fretlab {
                                state.triggerGuitarPluck(stringIndex: item.id, fret: 0, quarterTone: item.openQ)
                            } else if instrumentKind == .oud {
                                state.triggerOudPluck(courseIndex: item.id, stepQ: 0, quarterTone: item.openQ)
                            } else {
                                state.playNote(quarterTone: item.openQ, velocity: 0.88, recordToMotif: false)
                            }
                        } label: {
                            VStack(spacing: 1) {
                                Text(item.name)
                                    .font(.system(size: 11.5, weight: .bold, design: arch.headingDesign))
                                    .foregroundStyle(p.ink)
                                Text(String(format: "%.0f", hz))
                                    .font(.system(size: 8.5, design: .monospaced))
                                    .foregroundStyle(p.muted)
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 5)
                            .background(RoundedRectangle(cornerRadius: 9, style: .continuous).fill(p.panel.opacity(p.isLight ? 0.45 : 0.30)))
                            .overlay(RoundedRectangle(cornerRadius: 9, style: .continuous).stroke(p.line.opacity(0.38), lineWidth: 0.8))
                        }
                        .buttonStyle(.plain)
                    }
                }

                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 5) {
                        ForEach(TemperamentProfile.allCases) { prof in
                            let active = state.temperament == prof
                            Button {
                                state.selectTemperament(prof)
                            } label: {
                                Text(prof.name)
                                    .font(.system(size: 10, weight: active ? .bold : .medium))
                                    .padding(.horizontal, 9)
                                    .padding(.vertical, 4)
                                    .background(Capsule().fill(active ? p.micro.opacity(0.20) : Color.clear))
                                    .overlay(Capsule().stroke(active ? p.micro.opacity(0.60) : p.line.opacity(0.36), lineWidth: 0.8))
                                    .foregroundStyle(active ? p.micro : p.muted)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }

                HStack(spacing: 10) {
                    Text("Leitura: \(latest?.noteLabel ?? state.lastPlayedLabel)")
                        .font(.system(size: 11, weight: .bold, design: .monospaced))
                        .foregroundStyle(p.brass)
                    Text(String(format: "%+.1f ¢", cents))
                        .font(.system(size: 11, weight: .bold, design: .monospaced))
                        .foregroundStyle(abs(cents) <= 10 ? p.statusOk : p.micro)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            Rectangle().fill(p.line.opacity(0.32)).frame(width: 0.8)

            VStack(alignment: .leading, spacing: 7) {
                Text("MOTOR SAYRDSP CORE · MODELAGEM FÍSICA")
                    .font(.system(size: 9.5, weight: .bold))
                    .tracking(1.2)
                    .foregroundStyle(p.brass)

                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 5) {
                        ForEach(state.allowedTimbres(for: instrumentKind)) { timbre in
                            let active = state.acousticTimbre == timbre
                            Button {
                                state.acousticTimbre = timbre
                                state.syncAcousticModel()
                                state.whisper("Timbre físico: \(timbre.name)")
                            } label: {
                                Text(timbre.shortName)
                                    .font(.system(size: 10.5, weight: active ? .bold : .medium))
                                    .padding(.horizontal, 9)
                                    .padding(.vertical, 5)
                                    .background(Capsule().fill(active ? p.brass.opacity(0.20) : Color.clear))
                                    .overlay(Capsule().stroke(active ? p.brass.opacity(0.60) : p.line.opacity(0.36), lineWidth: 0.8))
                                    .foregroundStyle(active ? p.brass : p.muted)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }

                HStack(spacing: 8) {
                    Text("Palheta")
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundStyle(p.muted)
                        .frame(width: 44, alignment: .leading)
                    Slider(value: $state.rishaPosition, in: 0...1)
                        .tint(p.brass)
                        .onChange(of: state.rishaPosition) { _, _ in state.syncAcousticModel() }
                    Text(state.rishaPosition < 0.35 ? "Roseta" : (state.rishaPosition > 0.68 ? "Cavalete" : "Centro"))
                        .font(.system(size: 9.5, design: .monospaced))
                        .foregroundStyle(p.ink)
                        .frame(width: 54, alignment: .trailing)
                }

                HStack(spacing: 8) {
                    Text("Caixa IR")
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundStyle(p.muted)
                        .frame(width: 48, alignment: .leading)
                    Slider(value: $state.irMix, in: 0...1)
                        .tint(p.accentBlue)
                        .onChange(of: state.irMix) { _, _ in state.syncAcousticModel() }
                    Text(String(format: "%.0f%%", state.irMix * 100))
                        .font(.system(size: 9.5, design: .monospaced))
                        .foregroundStyle(p.ink)
                        .frame(width: 44, alignment: .trailing)
                }

                HStack(spacing: 8) {
                    Text("Sala")
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundStyle(p.muted)
                        .frame(width: 48, alignment: .leading)
                    Slider(value: $state.roomAmbience, in: 0...0.85)
                        .tint(p.micro)
                        .onChange(of: state.roomAmbience) { _, _ in state.syncAcousticModel() }
                    Text(String(format: "%.0f%%", state.roomAmbience * 100))
                        .font(.system(size: 9.5, design: .monospaced))
                        .foregroundStyle(p.ink)
                        .frame(width: 44, alignment: .trailing)
                }

                HStack(spacing: 8) {
                    Text("Simpát.")
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundStyle(p.muted)
                        .frame(width: 48, alignment: .leading)
                    Slider(value: $state.sympatheticResonance, in: 0...1.0)
                        .tint(p.statusOk)
                        .onChange(of: state.sympatheticResonance) { _, _ in state.syncAcousticModel() }
                    Text(String(format: "%.0f%%", state.sympatheticResonance * 100))
                        .font(.system(size: 9.5, design: .monospaced))
                        .foregroundStyle(p.ink)
                        .frame(width: 44, alignment: .trailing)
                }

                HStack(spacing: 5) {
                    Text("Drone")
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundStyle(p.muted)
                        .frame(width: 44, alignment: .leading)
                    ForEach(DroneTimbre.allCases) { dt in
                        let active = state.droneTimbre == dt
                        Button {
                            state.droneTimbre = dt
                            state.syncAcousticModel()
                        } label: {
                            Text(dt.shortName)
                                .font(.system(size: 9.5, weight: active ? .bold : .medium))
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 3.5)
                                .background(Capsule().fill(active ? p.micro.opacity(0.20) : Color.clear))
                                .overlay(Capsule().stroke(active ? p.micro.opacity(0.60) : p.line.opacity(0.36), lineWidth: 0.8))
                                .foregroundStyle(active ? p.micro : p.muted)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            Rectangle().fill(p.line.opacity(0.32)).frame(width: 0.8)

            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text("COREAUDIO HAL · C++20 vDSP")
                        .font(.system(size: 9, weight: .bold))
                        .tracking(1.1)
                        .foregroundStyle(p.micro)
                    Spacer()
                    Button {
                        state.refreshAudioHardware()
                    } label: {
                        Image(systemName: "arrow.clockwise")
                            .font(.system(size: 10))
                            .foregroundStyle(p.muted)
                    }
                    .buttonStyle(.plain)
                    .help("Atualizar dispositivo CoreAudio")
                }

                Text(hw.deviceName)
                    .font(.system(size: 11.5, weight: .bold, design: arch.headingDesign))
                    .foregroundStyle(p.ink)
                    .lineLimit(1)

                let dsp = state.audio.dspTelemetry()
                Text(String(format: "%.1f kHz · %u fr · %.1f ms · IR %dt", hw.sampleRate / 1000.0, hw.bufferFrames, hw.latencyMs, dsp.irLengthTaps))
                    .font(.system(size: 9.5, weight: .semibold, design: .monospaced))
                    .foregroundStyle(p.brass)

                HStack(spacing: 4) {
                    ForEach([UInt32(64), 128, 256, 512], id: \.self) { size in
                        let active = hw.bufferFrames == size
                        Button {
                            state.setAudioBufferFrames(size)
                        } label: {
                            Text("\(size)")
                                .font(.system(size: 10, weight: active ? .bold : .medium, design: .monospaced))
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 4)
                                .background(Capsule().fill(active ? p.micro.opacity(0.20) : Color.clear))
                                .overlay(Capsule().stroke(active ? p.micro.opacity(0.60) : p.line.opacity(0.36), lineWidth: 0.8))
                                .foregroundStyle(active ? p.micro : p.muted)
                        }
                        .buttonStyle(.plain)
                    }
                }

                HStack(spacing: 6) {
                    Button {
                        state.loadCustomIRPanel()
                    } label: {
                        Label(state.customIRName != nil ? "Trocar IR" : "IR .wav", systemImage: "waveform.badge.plus")
                            .font(.system(size: 9.5, weight: .semibold))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 5)
                            .background(Capsule().fill(p.panel.opacity(0.45)))
                            .overlay(Capsule().stroke(p.brass.opacity(0.45), lineWidth: 0.8))
                            .foregroundStyle(p.ink)
                    }
                    .buttonStyle(.plain)

                    Button {
                        state.mixerSheetOpen = true
                    } label: {
                        Label("Mixer/EQ", systemImage: "slider.vertical.3")
                            .font(.system(size: 9.5, weight: .semibold))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 5)
                            .background(Capsule().fill(p.brass.opacity(0.18)))
                            .overlay(Capsule().stroke(p.brass.opacity(0.55), lineWidth: 0.8))
                            .foregroundStyle(p.brass)
                    }
                    .buttonStyle(.plain)
                }
            }
            .frame(width: 232, alignment: .leading)
        }
    }

    // MARK: - Secondary Tab: Repertoire & 4-Act Improvisation Coach

    private func repertoireAndTaqsimPanel(palette p: SayrPalette, arch: SayrArchitecture) -> some View {
        let acts = [
            ("1. Abertura", "Apresente o 1º tetracorde e firme a tônica."),
            ("2. Desenvolvimento", "Explore a 5ª (dominante) e realize modulações."),
            ("3. Clímax", "Expanda a frase na oitava aguda."),
            ("4. Cadência", "Descida resolutiva de volta à tônica.")
        ]

        return HStack(spacing: 16) {
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text("REPERTÓRIO EXECUTÁVEL · FRASES, IMPROVISAÇÃO & FUSÃO")
                        .font(.system(size: 9.5, weight: .bold))
                        .tracking(1.3)
                        .foregroundStyle(p.brass)
                    Spacer()
                    Button {
                        state.classroomVaultSheetOpen = true
                    } label: {
                        Label("Acervo Completo (27 Peças)", systemImage: "books.vertical")
                            .font(.system(size: 10, weight: .semibold))
                            .padding(.horizontal, 9)
                            .padding(.vertical, 4)
                            .background(Capsule().fill(p.brass.opacity(0.16)))
                            .overlay(Capsule().stroke(p.brass.opacity(0.48), lineWidth: 0.8))
                            .foregroundStyle(p.brass)
                    }
                    .buttonStyle(.plain)
                }

                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 9) {
                        ForEach(MicrotonalTheory.repertoirePhrases) { phrase in
                            let isPlaying = state.playingPhraseId == phrase.id
                            Button {
                                state.playRepertoirePhrase(phrase)
                            } label: {
                                glassSubCard(palette: p, arch: arch, highlighted: isPlaying) {
                                    VStack(alignment: .leading, spacing: 4) {
                                        HStack {
                                            Text(phrase.category.uppercased())
                                                .font(.system(size: 8.5, weight: .bold, design: .monospaced))
                                                .foregroundStyle(p.brass)
                                            Spacer()
                                            Image(systemName: isPlaying ? "waveform" : "play.fill")
                                                .font(.system(size: 10))
                                                .foregroundStyle(isPlaying ? p.brass : p.muted)
                                        }
                                        Text(phrase.title)
                                            .font(.system(size: 13, weight: .semibold, design: arch.headingDesign))
                                            .foregroundStyle(p.ink)
                                            .lineLimit(1)
                                        Text(phrase.description)
                                            .font(.system(size: 10.5))
                                            .foregroundStyle(p.muted)
                                            .lineLimit(2)
                                    }
                                    .padding(11)
                                    .frame(width: 196, height: 98, alignment: .leading)
                                }
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.vertical, 2)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            Rectangle().fill(p.line.opacity(0.32)).frame(width: 0.8)

            VStack(alignment: .leading, spacing: 6) {
                Text("ARCO DE IMPROVISAÇÃO (4 FASES)")
                    .font(.system(size: 9.5, weight: .bold))
                    .tracking(1.3)
                    .foregroundStyle(p.micro)

                ForEach(0..<4, id: \.self) { idx in
                    let active = state.taqsimActiveAct == idx
                    Button {
                        state.taqsimActiveAct = idx
                    } label: {
                        HStack(spacing: 6) {
                            Text(acts[idx].0)
                                .font(.system(size: 10.5, weight: .bold))
                                .foregroundStyle(active ? p.brass : p.ink)
                            Text(acts[idx].1)
                                .font(.system(size: 10))
                                .foregroundStyle(p.muted)
                                .lineLimit(1)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.horizontal, 9)
                        .padding(.vertical, 4.5)
                        .background(RoundedRectangle(cornerRadius: 8, style: .continuous).fill(active ? p.brass.opacity(0.15) : Color.clear))
                    }
                    .buttonStyle(.plain)
                }
            }
            .frame(width: 280, alignment: .leading)
        }
    }

    // MARK: - Secondary Tab: Motif Studio + MIDI 14-bit + MusicXML 4.0

    private func motifStudioPanel(palette p: SayrPalette, arch: SayrArchitecture) -> some View {
        let durations: [(val: Double, glyph: String)] = [(0.5, "♪"), (1.0, "♩"), (1.5, "♩."), (2.0, "𝅗𝅥")]
        let baseQ = state.playbackBaseOctaveQ(for: instrumentKind) + state.rootQ

        return VStack(alignment: .leading, spacing: 9) {
            HStack(spacing: 8) {
                Text("MOTIF STUDIO · EXPORTAÇÃO MICROTONAL 24-TET")
                    .font(.system(size: 9.5, weight: .bold))
                    .tracking(1.2)
                    .foregroundStyle(p.brass)

                Button {
                    state.motifRecording.toggle()
                    state.whisper(state.motifRecording ? "Captura ativa: toque no braço para gravar notas" : "Captura pausada")
                } label: {
                    HStack(spacing: 4) {
                        Circle().fill(state.motifRecording ? p.statusDanger : p.muted).frame(width: 7, height: 7)
                        Text(state.motifRecording ? "Capturando..." : "Capturar do Braço")
                            .font(.system(size: 10.5, weight: .semibold))
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4.5)
                    .background(Capsule().fill(state.motifRecording ? p.statusDanger.opacity(0.20) : p.panel.opacity(0.45)))
                    .overlay(Capsule().stroke(state.motifRecording ? p.statusDanger : p.line.opacity(0.45), lineWidth: 0.85))
                    .foregroundStyle(p.ink)
                }
                .buttonStyle(.plain)

                HStack(spacing: 3) {
                    ForEach(durations, id: \.val) { d in
                        let active = abs(state.motifStepDuration - d.val) < 0.05
                        Button {
                            state.motifStepDuration = d.val
                        } label: {
                            Text(d.glyph)
                                .font(.system(size: 12, weight: .bold))
                                .frame(width: 28, height: 24)
                                .background(Capsule().fill(active ? p.brass.opacity(0.22) : Color.clear))
                                .overlay(Capsule().stroke(active ? p.brass.opacity(0.60) : p.line.opacity(0.32), lineWidth: 0.8))
                                .foregroundStyle(active ? p.brass : p.muted)
                        }
                        .buttonStyle(.plain)
                    }
                }

                Spacer()

                Button {
                    state.playMotif()
                } label: {
                    Label("Tocar", systemImage: "play.fill")
                        .font(.system(size: 10.5, weight: .bold))
                        .padding(.horizontal, 10)
                        .padding(.vertical, 4.5)
                        .background(Capsule().fill(p.brass))
                        .foregroundStyle(p.ground)
                }
                .buttonStyle(.plain)

                Button("Carregar Maqam") { state.loadMotifFromCurrentMaqam() }
                    .buttonStyle(.bordered)
                    .controlSize(.small)
                Button("Desfazer") { state.undoMotifStep() }
                    .buttonStyle(.bordered)
                    .controlSize(.small)
                Button("Limpar") { state.clearMotif() }
                    .buttonStyle(.bordered)
                    .controlSize(.small)
            }

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 6) {
                    if state.motifSteps.isEmpty {
                        Text("Ative 'Capturar do Braço' e clique nas cordas do Oud/Guitarra ou carregue a escala do Maqam atual.")
                            .font(.system(size: 11.5))
                            .foregroundStyle(p.muted)
                            .padding(.vertical, 14)
                    } else {
                        ForEach(Array(state.motifSteps.enumerated()), id: \.element.id) { idx, step in
                            let q = baseQ + step.offsetQ
                            let label = MicrotonalTheory.noteLabel(forQuarterTone: q)
                            let isQuarter = (abs(step.offsetQ) % 2) == 1
                            Button {
                                state.playNote(quarterTone: q, velocity: step.velocity, recordToMotif: false)
                            } label: {
                                VStack(spacing: 2) {
                                    Text("\(idx + 1)")
                                        .font(.system(size: 8.5, design: .monospaced))
                                        .foregroundStyle(p.muted)
                                    Text(label)
                                        .font(.system(size: 12, weight: .bold, design: arch.headingDesign))
                                        .foregroundStyle(isQuarter ? p.micro : p.ink)
                                    Text(step.durationGlyph)
                                        .font(.system(size: 11))
                                        .foregroundStyle(p.brass)
                                }
                                .frame(width: 52, height: 56)
                                .background(RoundedRectangle(cornerRadius: 10, style: .continuous).fill(p.panel.opacity(0.42)))
                                .overlay(RoundedRectangle(cornerRadius: 10, style: .continuous).stroke(isQuarter ? p.micro.opacity(0.55) : p.line.opacity(0.42), lineWidth: 0.85))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
            }

            HStack(spacing: 8) {
                Button {
                    state.exportMotifMidiPanel()
                } label: {
                    Label("MIDI 14-bit", systemImage: "pianokeys")
                        .font(.system(size: 10.5, weight: .bold))
                        .padding(.horizontal, 11)
                        .padding(.vertical, 5)
                        .background(Capsule().fill(p.brass))
                        .foregroundStyle(p.ground)
                }
                .buttonStyle(.plain)

                Button {
                    state.exportMotifMusicXmlPanel()
                } label: {
                    Label("MusicXML 4.0", systemImage: "doc.text.fill")
                        .font(.system(size: 10.5, weight: .bold))
                        .padding(.horizontal, 11)
                        .padding(.vertical, 5)
                        .background(Capsule().fill(p.micro))
                        .foregroundStyle(Color(hex: 0xFFFDF8))
                }
                .buttonStyle(.plain)

                Button {
                    state.exportVectorPDFPanel()
                } label: {
                    Label("PDF Estudo", systemImage: "doc.richtext")
                        .font(.system(size: 10.5, weight: .semibold))
                        .padding(.horizontal, 11)
                        .padding(.vertical, 5)
                        .background(Capsule().fill(p.panel.opacity(0.45)))
                        .overlay(Capsule().stroke(p.brass.opacity(0.48), lineWidth: 0.85))
                        .foregroundStyle(p.ink)
                }
                .buttonStyle(.plain)

                Button {
                    state.exportSnapshotPNGPanel()
                } label: {
                    Label("PNG 2x", systemImage: "photo")
                        .font(.system(size: 10.5, weight: .semibold))
                        .padding(.horizontal, 11)
                        .padding(.vertical, 5)
                        .background(Capsule().fill(p.panel.opacity(0.45)))
                        .overlay(Capsule().stroke(p.line.opacity(0.45), lineWidth: 0.85))
                        .foregroundStyle(p.ink)
                }
                .buttonStyle(.plain)

                Spacer()

                Text("\(state.motifSteps.count) nota(s) · Pitch Bend ±2 st · <alter> 24-TET")
                    .font(.system(size: 10, design: .monospaced))
                    .foregroundStyle(p.muted)
            }
        }
    }
}
