import SwiftUI

public enum RightInspectorTab: String, CaseIterable, Identifiable {
    case theory
    case vocal
    case repertoire
    case studio

    public var id: String { rawValue }

    public var icon: String {
        switch self {
        case .theory: return "book.pages"
        case .vocal: return "waveform.and.mic"
        case .repertoire: return "music.note.list"
        case .studio: return "slider.horizontal.3"
        }
    }

    public func title(lang: SayrLanguage) -> String {
        switch self {
        case .theory: return SayrStrings.t("inspector.theory", lang: lang)
        case .vocal: return SayrStrings.t("inspector.vocal", lang: lang)
        case .repertoire: return SayrStrings.t("workbench.repertoire", lang: lang)
        case .studio: return SayrStrings.t("inspector.studio", lang: lang)
        }
    }
}

/// Fase 1 ("Atelier Acústico Nativo"): Inspetor Lateral Direito Contextual (328pt, recolhível com ⌘I).
/// Mantém o instrumento ou rolo óptico 100% visível no centro enquanto Teoria, Voz, Repertório e Estúdio ficam à mão.
struct SayrRightInspectorView: View {
    @ObservedObject var state: StudioState

    var body: some View {
        let p = state.palette
        let hairline = p.ink.opacity(p.isLight ? 0.09 : 0.11)
        let entity = state.activeEntity

        VStack(spacing: 0) {
            // Top Inspector Bar
            HStack(spacing: 6) {
                ForEach(RightInspectorTab.allCases) { tab in
                    let active = state.rightInspectorTab == tab
                    Button {
                        withAnimation(.easeOut(duration: 0.15)) {
                            state.rightInspectorTab = tab
                        }
                    } label: {
                        HStack(spacing: 4) {
                            Image(systemName: tab.icon)
                                .font(.system(size: 10, weight: .semibold))
                            Text(tab.title(lang: state.appLanguage))
                                .font(.system(size: 10, weight: active ? .bold : .medium))
                                .lineLimit(1)
                        }
                        .foregroundStyle(active ? p.ground : p.muted)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 5)
                        .background(Capsule().fill(active ? p.brass : Color.clear))
                    }
                    .buttonStyle(.plain)
                }

                Spacer(minLength: 2)

                Button {
                    withAnimation(.easeInOut(duration: 0.18)) {
                        state.rightInspectorOpen = false
                    }
                } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundStyle(p.muted)
                        .frame(width: 22, height: 22)
                }
                .buttonStyle(.plain)
                .help("Fechar Inspetor (⌘I)")
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 9)
            .overlay(alignment: .bottom) {
                Rectangle().fill(hairline).frame(height: 0.8)
            }

            // Inspector Body
            Group {
                switch state.rightInspectorTab {
                case .theory:
                    theoryInspectorPane(entity: entity, palette: p)
                case .vocal:
                    SayrVocalCompanionView(state: state, compact: true)
                        .padding(12)
                case .repertoire:
                    repertoireInspectorPane(entity: entity, palette: p)
                case .studio:
                    studioControlsInspectorPane(palette: p)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .background {
            ZStack {
                SayrNativeGlassBackdrop(material: .sidebar, blendingMode: .withinWindow)
                p.ground.opacity(p.isLight ? 0.42 : 0.38)
            }
        }
        .overlay(alignment: .leading) {
            Rectangle().fill(hairline).frame(width: 0.8)
        }
    }

    private func theoryInspectorPane(entity: ActiveEntitySnapshot, palette p: SayrPalette) -> some View {
        ScrollView(.vertical, showsIndicators: false) {
            VStack(alignment: .leading, spacing: 10) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(entity.mode.label.uppercased())
                        .font(.system(size: 8.5, weight: .bold, design: .monospaced))
                        .tracking(1.2)
                        .foregroundStyle(p.brass)
                    Text("\(entity.title) · \(state.currentRoot.label)")
                        .font(.system(size: 16, weight: .semibold, design: .serif))
                        .foregroundStyle(p.ink)
                    Text(entity.description)
                        .font(.system(size: 11))
                        .foregroundStyle(p.muted)
                        .fixedSize(horizontal: false, vertical: true)
                }

                // Scale degree pills (clickable to audition)
                let steps = entity.orderedIntervalsQ.isEmpty ? [0, 4, 7, 10, 14, 18, 21] : entity.orderedIntervalsQ
                VStack(alignment: .leading, spacing: 5) {
                    Text("GRAUS & INTERVALOS (CLIQUE PARA OUVIR)")
                        .font(.system(size: 8.5, weight: .bold, design: .monospaced))
                        .tracking(1.0)
                        .foregroundStyle(p.muted)
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 54), spacing: 5)], spacing: 5) {
                        ForEach(steps, id: \.self) { q in
                            let absPC = ((state.rootQ + q) % 24 + 24) % 24
                            let lbl = MicrotonalTheory.pitchClassLabel(forQuarterTone: absPC)
                            let isMicro = q % 2 != 0
                            let isRoot = q == 0
                            Button {
                                state.playNote(quarterTone: 96 + state.rootQ + q, velocity: 0.82, recordToMotif: false)
                            } label: {
                                VStack(spacing: 1) {
                                    Text(lbl)
                                        .font(.system(size: 10.5, weight: .bold, design: .monospaced))
                                        .foregroundStyle(isRoot ? p.ground : p.ink)
                                    Text("\(q * 50)¢")
                                        .font(.system(size: 8, design: .monospaced))
                                        .foregroundStyle(isRoot ? p.ground.opacity(0.85) : (isMicro ? p.micro : p.muted))
                                }
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 5)
                                .background(RoundedRectangle(cornerRadius: 7).fill(isRoot ? p.brass : p.elevated))
                                .overlay(RoundedRectangle(cornerRadius: 7).stroke(isMicro ? p.micro.opacity(0.65) : p.line, lineWidth: 0.85))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }

                // Quick Modulation Neighbors
                if entity.mode == .maqam {
                    let activeSet = Set(state.currentMaqam.steps24)
                    let neighbors = MicrotonalTheory.maqamat
                        .filter { $0.id != state.currentMaqam.id }
                        .map { target -> (target: MaqamDefinition, sharedCount: Int) in
                            (target, activeSet.intersection(Set(target.steps24)).count)
                        }
                        .filter { $0.sharedCount >= 5 }
                        .sorted { $0.sharedCount > $1.sharedCount }
                    if !neighbors.isEmpty {
                        VStack(alignment: .leading, spacing: 5) {
                            Text("MODULAÇÕES VIZINHAS (INTIQAL)")
                                .font(.system(size: 8.5, weight: .bold, design: .monospaced))
                                .tracking(1.0)
                                .foregroundStyle(p.muted)
                            ForEach(neighbors.prefix(4), id: \.target.id) { n in
                                Button {
                                    state.intiqalTargetMaqamId = n.target.id
                                    state.showIntiqalOverlay = true
                                    state.whisper("Sobreposição Intiqal: \(entity.shortName) → \(n.target.name)")
                                } label: {
                                    HStack {
                                        Text(n.target.name)
                                            .font(.system(size: 11, weight: .semibold))
                                            .foregroundStyle(p.ink)
                                        Spacer()
                                        Text("\(n.sharedCount) pivôs")
                                            .font(.system(size: 9.5, design: .monospaced))
                                            .foregroundStyle(p.brass)
                                    }
                                    .padding(.horizontal, 9)
                                    .padding(.vertical, 6)
                                    .background(RoundedRectangle(cornerRadius: 8).fill(p.elevated.opacity(0.75)))
                                    .overlay(RoundedRectangle(cornerRadius: 8).stroke(p.line.opacity(0.65), lineWidth: 0.8))
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                }

                HStack(spacing: 6) {
                    Button {
                        state.studyDrawerOpen = true
                    } label: {
                        Label("Abrir Dossiês", systemImage: "graduationcap.fill")
                            .font(.system(size: 10.5, weight: .bold))
                            .foregroundStyle(p.ground)
                            .padding(.horizontal, 11)
                            .padding(.vertical, 6)
                            .background(Capsule().fill(p.brass))
                    }
                    .buttonStyle(.plain)

                    Button {
                        state.playSayrPreview()
                    } label: {
                        Label("Ouvir Sayr", systemImage: "play.fill")
                            .font(.system(size: 10.5, weight: .semibold))
                            .foregroundStyle(p.ink)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 6)
                            .background(Capsule().fill(p.control))
                            .overlay(Capsule().stroke(p.line, lineWidth: 0.8))
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(12)
        }
    }

    private func repertoireInspectorPane(entity: ActiveEntitySnapshot, palette p: SayrPalette) -> some View {
        let allPieces = state.allRepertoirePieces
        let matching = allPieces.filter { $0.maqamId == state.maqamId }
        let shown = matching.isEmpty ? Array(allPieces.prefix(6)) : matching

        return ScrollView(.vertical, showsIndicators: false) {
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text("REPERTÓRIO · \(entity.shortName.uppercased())")
                        .font(.system(size: 8.5, weight: .bold, design: .monospaced))
                        .tracking(1.0)
                        .foregroundStyle(p.brass)
                    Spacer()
                    Button("Acervo (\(allPieces.count))") {
                        state.classroomVaultSheetOpen = true
                    }
                    .buttonStyle(.plain)
                    .font(.system(size: 9.5, weight: .bold))
                    .foregroundStyle(p.accentBlue)
                }

                ForEach(shown) { piece in
                    VStack(alignment: .leading, spacing: 4) {
                        HStack {
                            Text(piece.title)
                                .font(.system(size: 11.5, weight: .semibold, design: .serif))
                                .foregroundStyle(p.ink)
                            Spacer()
                            Text(piece.form)
                                .font(.system(size: 8.5, weight: .bold, design: .monospaced))
                                .foregroundStyle(p.brass)
                        }
                        Text("\(piece.composer) · \(piece.bpm) BPM")
                            .font(.system(size: 9.5))
                            .foregroundStyle(p.muted)
                        Text(piece.summary)
                            .font(.system(size: 9.5))
                            .foregroundStyle(p.muted.opacity(0.85))
                            .lineLimit(2)
                        HStack(spacing: 6) {
                            Button {
                                state.loadRepertoirePiece(piece)
                                state.playSayrPreview()
                            } label: {
                                Label("Carregar Peça", systemImage: "play.circle.fill")
                                    .font(.system(size: 9.5, weight: .bold))
                                    .foregroundStyle(p.brass)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(9)
                    .background(RoundedRectangle(cornerRadius: 9).fill(p.elevated.opacity(0.78)))
                    .overlay(RoundedRectangle(cornerRadius: 9).stroke(p.line.opacity(0.7), lineWidth: 0.8))
                }
            }
            .padding(12)
        }
    }

    private func studioControlsInspectorPane(palette p: SayrPalette) -> some View {
        ScrollView(.vertical, showsIndicators: false) {
            VStack(alignment: .leading, spacing: 10) {
                SayrInlineInstrumentTunerView(
                    state: state,
                    instrumentKind: state.activePortal == .fretlab ? .fretlab : .oud,
                    palette: p,
                    onOpenFullTuner: {
                        state.rightInspectorOpen = false
                        state.workbenchOpen = true
                        state.activeWorkbenchTab = .tuner
                    },
                    onOpenMelograph: {
                        state.enterPortal(.melograph)
                    }
                )

                VStack(alignment: .leading, spacing: 6) {
                    Text("ATALHOS DO ATELIER")
                        .font(.system(size: 8.5, weight: .bold, design: .monospaced))
                        .tracking(1.0)
                        .foregroundStyle(p.muted)

                    HStack(spacing: 6) {
                        quickActionPill("Mixer & IR", icon: "slider.vertical.3", palette: p) { state.mixerSheetOpen = true }
                        quickActionPill("Temas", icon: "paintpalette", palette: p) { state.themeGalleryOpen = true }
                    }
                    HStack(spacing: 6) {
                        quickActionPill("AUv3 DAW", icon: "puzzlepiece.extension", palette: p) { state.auv3SheetOpen = true }
                        quickActionPill("Onboarding", icon: "sparkles", palette: p) { state.onboardingSheetOpen = true }
                    }
                }
            }
            .padding(12)
        }
    }

    private func quickActionPill(_ title: String, icon: String, palette p: SayrPalette, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Label(title, systemImage: icon)
                .font(.system(size: 10, weight: .semibold))
                .foregroundStyle(p.ink)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 7)
                .background(RoundedRectangle(cornerRadius: 8).fill(p.control))
                .overlay(RoundedRectangle(cornerRadius: 8).stroke(p.line, lineWidth: 0.8))
        }
        .buttonStyle(.plain)
    }
}
