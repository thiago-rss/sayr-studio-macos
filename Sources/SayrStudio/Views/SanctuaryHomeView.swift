import SwiftUI

private struct GuidedTrainingTrack: Identifiable {
    let id: String
    let badge: String
    let title: String
    let description: String
    let maqamId: String
    let rootQ: Int
    let iqaId: String
    let bpm: Int
    let primary: PortalKind
    let secondary: PortalKind
    let enableDrone: Bool
    let enableTransport: Bool
    let icon: String
}

private final class HomeUIState: ObservableObject {
    @Published var hoveredPortal: PortalKind? = nil
    @Published var hoveredTrainingId: String? = nil
    @Published var hoveredPackId: String? = nil
    @Published var expandedPackId: String? = nil
}

struct SanctuaryHomeView: View {
    @ObservedObject var state: StudioState
    @ObservedObject var analytics: StudyAnalyticsStore
    @StateObject private var ui = HomeUIState()

    init(state: StudioState) {
        self.state = state
        self.analytics = state.analytics
    }

    private let trainingTracks: [GuidedTrainingTrack] = [
        GuidedTrainingTrack(
            id: "intonation-rast",
            badge: "TREINO 01 · AFINAÇÃO",
            title: "Quartos de Tom no Rast",
            description: "Oud + Melograph lado a lado com Drone 3:2 em C para calibrar a terça neutra (-50¢) ao vivo.",
            maqamId: "rast",
            rootQ: 0,
            iqaId: "maqsum",
            bpm: 96,
            primary: .oud,
            secondary: .melograph,
            enableDrone: true,
            enableTransport: false,
            icon: "waveform.path.ecg"
        ),
        GuidedTrainingTrack(
            id: "rhythm-bayati",
            badge: "TREINO 02 · RITMO & FRASEADO",
            title: "Bayati sobre Baladi 4/4",
            description: "Oud + Iqa' Studio sincronizados em D (104 BPM) para praticar entradas sobre o Dum duplo.",
            maqamId: "bayati",
            rootQ: 4,
            iqaId: "baladi",
            bpm: 104,
            primary: .oud,
            secondary: .iqa,
            enableDrone: true,
            enableTransport: true,
            icon: "circle.dashed"
        ),
        GuidedTrainingTrack(
            id: "fusion-hijaz",
            badge: "TREINO 03 · FUSÃO & HARMÔNICOS",
            title: "Hijaz na Guitarra & 24-TET",
            description: "FretLab + MicroLab em D explorando a segunda aumentada (300¢) e a série harmônica pura.",
            maqamId: "hijaz",
            rootQ: 4,
            iqaId: "samai_thaqil",
            bpm: 92,
            primary: .fretlab,
            secondary: .microlab,
            enableDrone: true,
            enableTransport: false,
            icon: "sparkles"
        ),
        GuidedTrainingTrack(
            id: "vocal-companion-24tet",
            badge: "TREINO 04 · COMPANION VOCAL",
            title: "Afinação Vocal Microtonal 24-TET",
            description: "Melograph + Drone 3:2 para praticar registros vocais e intervalos neutros sem depender do piano.",
            maqamId: "bayati",
            rootQ: 4,
            iqaId: "maqsum",
            bpm: 84,
            primary: .melograph,
            secondary: .oud,
            enableDrone: true,
            enableTransport: false,
            icon: "mic.and.signal.meter"
        )
    ]

    var body: some View {
        let p = state.palette
        let arch = state.architecture
        let hw = state.audioHardware

        GeometryReader { geo in
            let w = geo.size.width
            let colCount = w >= 1180 ? 4 : (w >= 760 ? 3 : 2)
            let cols = Array(repeating: GridItem(.flexible(), spacing: 14), count: colCount)
            let trainCols = Array(repeating: GridItem(.flexible(), spacing: 14), count: w >= 860 ? 2 : 1)

            ScrollView {
                VStack(spacing: 24) {
                    // Open-Air Editorial Hero (Zero Box, Animated Flat Octagonal Phase Rosette)
                    VStack(spacing: 12) {
                        SayrPhaseRosetteView(palette: p, size: 124, animated: true)
                            .padding(.bottom, 2)

                        Text(state.workspaceProfile == .production
                             ? "SAYR AUDIO LABS · HUB DE PRODUÇÃO MICROTONAL & PONTE DAW (8 AUv3s)"
                             : "SAYR AUDIO LABS · ATELIÊ ACÚSTICO & COMPANION DE AULA")
                            .font(.system(size: 9.5, weight: .bold))
                            .tracking(2.0)
                            .foregroundStyle(p.brass)

                        Text("Sayr Studio")
                            .font(.system(size: 40, weight: .regular, design: .serif))
                            .tracking(0.6)
                            .foregroundStyle(p.ink)

                        Text(state.workspaceProfile == .production
                             ? "Estúdio nativo macOS para produção 24-TET/Scala, 8 plugins AUv3 (incluindo Oud Real Rig para cordas duplas e Dream Suite) e ponte Audio-to-MPE em tempo real para sua DAW."
                             : "Sete estúdios nativos em tempo real para prática e projeção em aula, sincronizados com o Portal Web pedagógico via .scl, .sayrpack e MusicXML 4.0.")
                            .font(.system(size: 13))
                            .foregroundStyle(p.muted)
                            .multilineTextAlignment(.center)
                            .frame(maxWidth: 640)

                        // Unified Native Smoked-Glass Live Telemetry Strip
                        HStack(spacing: 12) {
                            statusItem(icon: "music.note", text: "\(state.activeEntity.title) · \(state.currentRoot.label)", color: p.brass, palette: p)
                            dividerDot(palette: p)
                            statusItem(icon: "metronome", text: "\(state.currentIqa.name) · \(state.bpm) BPM", color: p.accentBlue, palette: p)
                            dividerDot(palette: p)
                            statusItem(icon: "paintpalette", text: "\(p.name) · \(arch.label)", color: p.statusOk, palette: p)
                            dividerDot(palette: p)
                            statusItem(icon: "waveform", text: String(format: "%.1f kHz · %.1f ms", hw.sampleRate / 1000.0, hw.latencyMs), color: p.micro, palette: p)
                        }
                        .padding(.horizontal, 18)
                        .padding(.vertical, 8)
                        .sayrSmokeGlass(palette: p, cornerRadius: 999, material: .hudWindow, tintOpacity: 0.50, shadowRadius: 12)
                        .padding(.top, 4)
                    }
                    .padding(.vertical, 16)
                    .padding(.horizontal, 20)
                    .frame(maxWidth: .infinity)
                    .sayrStageWell(palette: p, arch: arch)

                    // 7 Studio Cards (Native NSVisualEffectView Glass + Specular Rim + Spring Hover)
                    LazyVGrid(columns: cols, spacing: 14) {
                        ForEach(PortalKind.allCases) { portal in
                            studioCard(portal, palette: p, arch: arch)
                        }
                    }

                    // Academia Sayr Continuity Banner (26 Modules · 78 Lessons · Spaced Review Ring)
                    academyContinuityBanner(palette: p, arch: arch)

                    // Cenas & Snapshots da Sessão + Cofre .sayrpack (Paridade Portal Web)
                    scenesQuickHubStrip(palette: p, arch: arch)

                    // Trilhas .sayrpack/v3 (Paridade 1:1 com Portal Web + Sincronização MTS-ESP Master)
                    communityPacksHubSection(palette: p, arch: arch, cols: trainCols)

                    // Interactive Guided Training Section ("Treinamento Guiado")
                    VStack(alignment: .leading, spacing: 11) {
                        HStack {
                            Text("TREINAMENTO GUIADO · PRÁTICA INTERATIVA EM 1 CLIQUE")
                                .font(.system(size: 9.5, weight: .bold))
                                .tracking(1.7)
                                .foregroundStyle(p.brass)
                            Spacer()
                            Button {
                                state.studyDrawerOpen = true
                            } label: {
                                HStack(spacing: 5) {
                                    Text("Abrir Academia (\(StudyDossierLibrary.all.count) Lições & Coach)")
                                        .font(.system(size: 11, weight: .semibold))
                                    Image(systemName: "arrow.right")
                                        .font(.system(size: 9.5, weight: .bold))
                                }
                                .foregroundStyle(p.brass)
                            }
                            .buttonStyle(.plain)
                        }

                        LazyVGrid(columns: trainCols, spacing: 14) {
                            ForEach(trainingTracks) { track in
                                trainingCard(track, palette: p, arch: arch)
                            }
                        }
                    }

                    // 4 Split-Screen Presets + Quick Triggers (Sleek Smoked-Glass Pills)
                    VStack(spacing: 12) {
                        HStack(spacing: 8) {
                            Text("TELA DIVIDIDA")
                                .font(.system(size: 9, weight: .bold))
                                .tracking(1.6)
                                .foregroundStyle(p.muted)

                            ForEach(MirrorRitual.presets) { preset in
                                Button {
                                    state.launchRitual(preset)
                                } label: {
                                    HStack(spacing: 6) {
                                        Text(preset.code)
                                            .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                                            .foregroundStyle(p.micro)
                                        Text(preset.title)
                                            .font(.system(size: 11.5, weight: .medium))
                                            .foregroundStyle(p.ink)
                                    }
                                    .padding(.horizontal, 13)
                                    .padding(.vertical, 7)
                                    .sayrSmokeGlass(palette: p, cornerRadius: 999, material: .hudWindow, tintOpacity: 0.46, shadowRadius: 8)
                                }
                                .buttonStyle(.plain)
                            }
                        }

                        HStack(spacing: 10) {
                            quickActionPill(title: "Academia · \(StudyDossierLibrary.all.count) Lições (⌘J)", icon: "book.closed.fill", accent: p.accentBlue, palette: p) {
                                state.studyDrawerOpen = true
                            }
                            quickActionPill(title: "16 Paletas & 4 Arquiteturas (⌘⇧T)", icon: "paintpalette.fill", accent: p.brass, palette: p) {
                                state.themeGalleryOpen = true
                            }
                            quickActionPill(title: "Mixer, EQ & IR Externo (⌘⇧X)", icon: "slider.vertical.3", accent: p.statusOk, palette: p) {
                                state.mixerSheetOpen = true
                            }
                            quickActionPill(title: "Folha PDF Vetorial (⌘⇧E)", icon: "doc.richtext", accent: p.micro, palette: p) {
                                state.exportVectorPDFPanel()
                            }
                        }
                    }
                    .padding(.top, 2)
                    .padding(.bottom, 18)
                }
                .padding(.horizontal, 28)
                .padding(.vertical, 12)
                .frame(minHeight: geo.size.height)
            }
        }
    }

    private func academyContinuityBanner(palette p: SayrPalette, arch: SayrArchitecture) -> some View {
        let all = StudyDossierLibrary.all
        let done = analytics.completedCount(in: all)
        let mastered = analytics.masteredCount(in: all)
        let due = analytics.dueReviews(in: all)
        let nextLesson = analytics.recommendedNextLesson(in: all) ?? all.first
        let ratio = all.isEmpty ? 0.0 : Double(done) / Double(all.count)
        let r: CGFloat = arch == .monolith ? 10 : 22

        return HStack(spacing: 16) {
            ZStack {
                Circle()
                    .stroke(p.ink.opacity(0.12), lineWidth: 4.5)
                Circle()
                    .trim(from: 0, to: CGFloat(max(0.0, min(1.0, ratio))))
                    .stroke(
                        LinearGradient(colors: [p.brass, p.micro], startPoint: .topLeading, endPoint: .bottomTrailing),
                        style: StrokeStyle(lineWidth: 4.5, lineCap: .round)
                    )
                    .rotationEffect(.degrees(-90))
                VStack(spacing: 0) {
                    Text("\(Int(round(ratio * 100)))%")
                        .font(.system(size: 12, weight: .bold, design: .monospaced))
                        .foregroundStyle(p.ink)
                    Text("\(done)/\(all.count)")
                        .font(.system(size: 7.5, weight: .semibold, design: .monospaced))
                        .foregroundStyle(p.muted)
                }
            }
            .frame(width: 54, height: 54)
            .drawingGroup()

            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 8) {
                    Text(due.isEmpty ? "ACADEMIA SAYR · CONTINUIDADE DE ESTUDO" : "REVISÃO ESPAÇADA · \(due.count) LIÇÃO(ÕES) PENDENTE(S)")
                        .font(.system(size: 9, weight: .bold))
                        .tracking(1.5)
                        .foregroundStyle(due.isEmpty ? p.brass : p.micro)

                    Text("\(StudyDossierLibrary.modules.count) Módulos · \(mastered) Dominadas · \(analytics.journal.totalMinutes) min")
                        .font(.system(size: 9.5, design: .monospaced))
                        .foregroundStyle(p.muted)
                }

                if let les = nextLesson {
                    Text("#\(les.number) · \(les.title)")
                        .font(.system(size: 16.5, weight: .semibold, design: .serif))
                        .foregroundStyle(p.ink)
                        .lineLimit(1)
                    Text("\(les.moduleTitle) · \(les.duration) — \(les.subtitle)")
                        .font(.system(size: 11.5))
                        .foregroundStyle(p.muted)
                        .lineLimit(1)
                }
            }

            Spacer(minLength: 8)

            if let les = nextLesson {
                HStack(spacing: 8) {
                    Button {
                        state.openStudyLesson(les.id)
                    } label: {
                        Label("Abrir Lição", systemImage: "book.pages.fill")
                            .font(.system(size: 11, weight: .semibold))
                            .padding(.horizontal, 13)
                            .padding(.vertical, 8)
                            .background(Capsule().fill(p.brass.opacity(0.22)))
                            .overlay(Capsule().stroke(p.brass.opacity(0.58), lineWidth: 0.9))
                            .foregroundStyle(p.ink)
                    }
                    .buttonStyle(.plain)

                    Button {
                        state.applyDossier(les, playPreview: true)
                    } label: {
                        Label("Praticar Agora", systemImage: "play.fill")
                            .font(.system(size: 11, weight: .semibold))
                            .padding(.horizontal, 12)
                            .padding(.vertical, 8)
                            .background(Capsule().fill(p.ink.opacity(p.isLight ? 0.06 : 0.09)))
                            .overlay(Capsule().stroke(p.ink.opacity(0.14), lineWidth: 0.85))
                            .foregroundStyle(p.ink)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 14)
        .frame(maxWidth: .infinity)
        .sayrSmokeGlass(
            palette: p,
            cornerRadius: r,
            material: .hudWindow,
            tintOpacity: p.isLight ? 0.56 : 0.52,
            borderAccent: (due.isEmpty ? p.brass : p.micro).opacity(0.32),
            shadowRadius: 14
        )
    }

    private func scenesQuickHubStrip(palette p: SayrPalette, arch: SayrArchitecture) -> some View {
        let r: CGFloat = arch == .monolith ? 10 : 20
        return VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                Text("CENAS & SNAPSHOTS DA SESSÃO · ACESSO RÁPIDO")
                    .font(.system(size: 9.5, weight: .bold))
                    .tracking(1.6)
                    .foregroundStyle(p.brass)
                Spacer()
                Button {
                    let title = "\(state.activeEntity.shortName) · \(state.currentRoot.label) · \(state.bpm) BPM"
                    let scene = StudyScene(
                        id: UUID(),
                        name: title,
                        maqamId: state.maqamId,
                        rootQ: state.rootQ,
                        bpm: state.bpm,
                        a4Hz: state.a4Hz,
                        iqaId: state.iqaId,
                        primaryPortal: state.activePortal,
                        mirrorPortal: state.mirrorOpen ? state.mirrorPortal : nil
                    )
                    state.scenes.insert(scene, at: 0)
                    state.persistPrefs()
                    state.whisper("Cena salva: \(title)")
                } label: {
                    Label("Salvar Cena Atual", systemImage: "bookmark.fill")
                        .font(.system(size: 10.5, weight: .semibold))
                        .padding(.horizontal, 11)
                        .padding(.vertical, 5.5)
                        .background(Capsule().fill(p.brass.opacity(0.20)))
                        .overlay(Capsule().stroke(p.brass.opacity(0.55), lineWidth: 0.85))
                        .foregroundStyle(p.brass)
                }
                .buttonStyle(.plain)

                Button {
                    state.openSayrPackPanel()
                } label: {
                    Label("Abrir .sayrpack", systemImage: "shippingbox")
                        .font(.system(size: 10.5, weight: .semibold))
                        .padding(.horizontal, 11)
                        .padding(.vertical, 5.5)
                        .background(Capsule().fill(p.ink.opacity(p.isLight ? 0.05 : 0.08)))
                        .overlay(Capsule().stroke(p.ink.opacity(0.14), lineWidth: 0.85))
                        .foregroundStyle(p.ink)
                }
                .buttonStyle(.plain)
            }

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(state.scenes.prefix(8)) { scene in
                        Button {
                            state.applyScene(scene)
                        } label: {
                            HStack(spacing: 7) {
                                Image(systemName: scene.primaryPortal.sfSymbol)
                                    .font(.system(size: 10.5, weight: .semibold))
                                    .foregroundStyle(p.brass)
                                VStack(alignment: .leading, spacing: 1) {
                                    Text(scene.name)
                                        .font(.system(size: 11, weight: .semibold))
                                        .foregroundStyle(p.ink)
                                        .lineLimit(1)
                                    Text("\(scene.primaryPortal.shortTitle) · \(scene.bpm) BPM · A4 \(Int(scene.a4Hz))Hz")
                                        .font(.system(size: 9, design: .monospaced))
                                        .foregroundStyle(p.muted)
                                        .lineLimit(1)
                                }
                            }
                            .padding(.horizontal, 12)
                            .padding(.vertical, 7.5)
                            .background(RoundedRectangle(cornerRadius: 11, style: .continuous).fill(p.ink.opacity(p.isLight ? 0.045 : 0.07)))
                            .overlay(RoundedRectangle(cornerRadius: 11, style: .continuous).stroke(p.brass.opacity(0.28), lineWidth: 0.85))
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .sayrSmokeGlass(palette: p, cornerRadius: r, material: .hudWindow, tintOpacity: p.isLight ? 0.54 : 0.48, shadowRadius: 12)
    }

    private func communityPacksHubSection(palette p: SayrPalette, arch: SayrArchitecture, cols: [GridItem]) -> some View {
        VStack(alignment: .leading, spacing: 11) {
            HStack(spacing: 10) {
                Text("TRILHAS .SAYRPACK/V3 · WEB ↔ MACOS + MTS-ESP")
                    .font(.system(size: 9.5, weight: .bold))
                    .tracking(1.7)
                    .foregroundStyle(p.brass)

                if !state.lastMTSESPStatus.isEmpty {
                    Text(state.lastMTSESPStatus)
                        .font(.system(size: 9.5, weight: .medium, design: .monospaced))
                        .foregroundStyle(p.statusOk)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background(Capsule().fill(p.statusOk.opacity(0.12)))
                        .overlay(Capsule().stroke(p.statusOk.opacity(0.32), lineWidth: 0.75))
                }

                Spacer()

                Button {
                    state.openSayrPackPanel()
                } label: {
                    Label("Importar .sayrpack.json", systemImage: "square.and.arrow.down")
                        .font(.system(size: 10.5, weight: .semibold))
                        .padding(.horizontal, 11)
                        .padding(.vertical, 5.5)
                        .background(Capsule().fill(p.ink.opacity(p.isLight ? 0.05 : 0.08)))
                        .overlay(Capsule().stroke(p.ink.opacity(0.14), lineWidth: 0.85))
                        .foregroundStyle(p.ink)
                }
                .buttonStyle(.plain)
            }

            LazyVGrid(columns: cols, spacing: 14) {
                ForEach(SayrCommunityPacksCatalog.all) { pack in
                    communityPackCard(pack, palette: p, arch: arch)
                }
            }
        }
    }

    private func communityPackCard(_ pack: SayrCommunityPackPreset, palette p: SayrPalette, arch: SayrArchitecture) -> some View {
        let isHovered = ui.hoveredPackId == pack.id
        let isExpanded = ui.expandedPackId == pack.id
        let isActive = state.activeTrailPack?.title == pack.title
        let r: CGFloat = arch == .monolith ? 10 : 20

        return VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 6) {
                Text(pack.level.uppercased())
                    .font(.system(size: 8.5, weight: .bold, design: .monospaced))
                    .tracking(0.9)
                    .foregroundStyle(p.brass)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(Capsule().fill(p.brass.opacity(p.isLight ? 0.14 : 0.18)))

                Text(pack.maqamLabel)
                    .font(.system(size: 9, weight: .semibold, design: .monospaced))
                    .foregroundStyle(p.ink)
                    .padding(.horizontal, 7)
                    .padding(.vertical, 3)
                    .background(Capsule().fill(p.ink.opacity(p.isLight ? 0.06 : 0.09)))

                Text(pack.temperamentLabel)
                    .font(.system(size: 9, weight: .medium, design: .monospaced))
                    .foregroundStyle(p.micro)
                    .padding(.horizontal, 7)
                    .padding(.vertical, 3)
                    .background(Capsule().fill(p.micro.opacity(0.12)))

                Spacer()

                Text("\(pack.iqaLabel) · \(pack.bpm) BPM")
                    .font(.system(size: 9, design: .monospaced))
                    .foregroundStyle(p.muted)
            }

            Text(pack.title)
                .font(.system(size: 15.5, weight: .semibold, design: .serif))
                .foregroundStyle(p.ink)
                .fixedSize(horizontal: false, vertical: true)

            Text(pack.description)
                .font(.system(size: 11.5))
                .foregroundStyle(p.muted)
                .lineSpacing(2)
                .fixedSize(horizontal: false, vertical: true)

            if isExpanded {
                VStack(alignment: .leading, spacing: 6) {
                    ForEach(Array(pack.steps.enumerated()), id: \.offset) { idx, step in
                        Button {
                            state.applyCommunityPack(pack, stepIndex: idx, openStudio: true)
                        } label: {
                            HStack(alignment: .top, spacing: 8) {
                                Text("\(idx + 1)")
                                    .font(.system(size: 9, weight: .bold, design: .monospaced))
                                    .foregroundStyle(p.brass)
                                    .frame(width: 18, height: 18)
                                    .background(Circle().fill(p.brass.opacity(0.16)))
                                VStack(alignment: .leading, spacing: 2) {
                                    HStack(spacing: 6) {
                                        Text(step.title)
                                            .font(.system(size: 11, weight: .semibold))
                                            .foregroundStyle(p.ink)
                                        Spacer()
                                        Text(step.studio.uppercased())
                                            .font(.system(size: 8.5, weight: .bold, design: .monospaced))
                                            .foregroundStyle(p.accentBlue)
                                    }
                                    if let goal = step.goal {
                                        Text(goal)
                                            .font(.system(size: 10.5))
                                            .foregroundStyle(p.muted)
                                            .fixedSize(horizontal: false, vertical: true)
                                    }
                                }
                            }
                            .padding(8)
                            .background(RoundedRectangle(cornerRadius: 10, style: .continuous).fill(p.ink.opacity(p.isLight ? 0.04 : 0.06)))
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.top, 2)
            }

            Spacer(minLength: 0)

            HStack(spacing: 8) {
                Button {
                    state.applyCommunityPack(pack, stepIndex: 0, openStudio: true)
                } label: {
                    Label(isActive ? "Trilha Ativa · Abrir" : "Aplicar + MTS-ESP", systemImage: "bolt.horizontal.fill")
                        .font(.system(size: 10.5, weight: .semibold))
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6.5)
                        .background(Capsule().fill(p.brass.opacity(p.isLight ? 0.22 : 0.24)))
                        .overlay(Capsule().stroke(p.brass.opacity(0.58), lineWidth: 0.9))
                        .foregroundStyle(p.ink)
                }
                .buttonStyle(.plain)

                Button {
                    withAnimation(.spring(response: 0.26, dampingFraction: 0.82)) {
                        ui.expandedPackId = isExpanded ? nil : pack.id
                    }
                } label: {
                    Label(isExpanded ? "Ocultar etapas" : "Etapas (\(pack.steps.count))", systemImage: isExpanded ? "chevron.up" : "list.number")
                        .font(.system(size: 10.5, weight: .medium))
                        .padding(.horizontal, 11)
                        .padding(.vertical, 6.5)
                        .background(Capsule().fill(p.ink.opacity(p.isLight ? 0.05 : 0.08)))
                        .overlay(Capsule().stroke(p.ink.opacity(0.14), lineWidth: 0.8))
                        .foregroundStyle(p.muted)
                }
                .buttonStyle(.plain)

                Spacer()

                HStack(spacing: 4) {
                    ForEach(pack.studios) { portal in
                        Image(systemName: portal.sfSymbol)
                            .font(.system(size: 10, weight: .semibold))
                            .foregroundStyle(p.muted)
                            .help(portal.title)
                    }
                }
            }
        }
        .padding(15)
        .frame(maxWidth: .infinity, minHeight: 162, alignment: .topLeading)
        .sayrSmokeGlass(
            palette: p,
            cornerRadius: r,
            material: .hudWindow,
            tintOpacity: isHovered ? 0.62 : 0.50,
            borderAccent: isActive ? p.statusOk.opacity(0.55) : (isHovered ? p.brass.opacity(0.55) : nil),
            shadowRadius: isHovered ? 18 : 11
        )
        .offset(y: isHovered ? -2 : 0)
        .animation(.spring(response: 0.28, dampingFraction: 0.78), value: isHovered)
        .onHover { hovering in ui.hoveredPackId = hovering ? pack.id : nil }
    }

    private func launchTraining(_ track: GuidedTrainingTrack) {
        state.entityMode = .maqam
        state.maqamId = track.maqamId
        state.rootQ = track.rootQ
        state.selectIqa(track.iqaId)
        state.bpm = track.bpm
        state.activePortal = track.primary
        state.mirrorPortal = track.secondary
        state.mirrorOpen = true
        state.inSanctuary = false
        if track.enableDrone && !state.droneEnabled {
            state.toggleDrone()
        } else {
            state.syncDrone()
        }
        if track.enableTransport && !state.transportRunning {
            state.toggleTransport()
        }
        state.playSayrPreview()
        state.whisper("Treino iniciado: \(track.title)")
    }

    private func trainingCard(_ track: GuidedTrainingTrack, palette p: SayrPalette, arch: SayrArchitecture) -> some View {
        let isHovered = ui.hoveredTrainingId == track.id
        let r: CGFloat = arch == .monolith ? 10 : 20

        return Button {
            launchTraining(track)
        } label: {
            VStack(alignment: .leading, spacing: 9) {
                HStack(spacing: 8) {
                    Image(systemName: track.icon)
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(p.brass)
                        .frame(width: 28, height: 28)
                        .background(Circle().fill(p.brass.opacity(p.isLight ? 0.14 : 0.18)))

                    Text(track.badge)
                        .font(.system(size: 8.5, weight: .bold, design: .monospaced))
                        .tracking(1.1)
                        .foregroundStyle(p.brass)

                    Spacer()

                    Image(systemName: "play.circle.fill")
                        .font(.system(size: 16))
                        .foregroundStyle(isHovered ? p.brass : p.muted.opacity(0.75))
                }

                Text(track.title)
                    .font(.system(size: 15.5, weight: .semibold, design: .serif))
                    .foregroundStyle(p.ink)

                Text(track.description)
                    .font(.system(size: 11.5))
                    .foregroundStyle(p.muted)
                    .lineSpacing(2)
                    .fixedSize(horizontal: false, vertical: true)

                Spacer(minLength: 0)

                HStack(spacing: 6) {
                    Text("\(track.primary.shortTitle) + \(track.secondary.shortTitle)")
                        .font(.system(size: 9.5, weight: .semibold, design: .monospaced))
                        .foregroundStyle(p.ink.opacity(0.85))
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background(Capsule().fill(p.ink.opacity(p.isLight ? 0.06 : 0.08)))

                    Text("\(track.bpm) BPM")
                        .font(.system(size: 9.5, design: .monospaced))
                        .foregroundStyle(p.muted)

                    Spacer()

                    Text("Iniciar sessão")
                        .font(.system(size: 10.5, weight: .semibold))
                        .foregroundStyle(p.brass)
                }
            }
            .padding(15)
            .frame(maxWidth: .infinity, minHeight: 142, alignment: .topLeading)
            .sayrSmokeGlass(
                palette: p,
                cornerRadius: r,
                material: .hudWindow,
                tintOpacity: isHovered ? 0.62 : 0.50,
                borderAccent: isHovered ? p.brass.opacity(0.55) : nil,
                shadowRadius: isHovered ? 18 : 11
            )
            .offset(y: isHovered ? -2.5 : 0)
            .animation(.spring(response: 0.28, dampingFraction: 0.78), value: isHovered)
        }
        .buttonStyle(.plain)
        .onHover { hovering in ui.hoveredTrainingId = hovering ? track.id : nil }
    }

    private func quickActionPill(title: String, icon: String, accent: Color, palette p: SayrPalette, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 7) {
                Image(systemName: icon)
                    .font(.system(size: 11.5, weight: .semibold))
                    .foregroundStyle(accent)
                Text(title)
                    .font(.system(size: 11.5, weight: .medium))
                    .foregroundStyle(p.ink)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 8.5)
            .sayrSmokeGlass(palette: p, cornerRadius: 999, material: .hudWindow, tintOpacity: 0.48, shadowRadius: 10)
        }
        .buttonStyle(.plain)
    }

    private func statusItem(icon: String, text: String, color: Color, palette p: SayrPalette) -> some View {
        HStack(spacing: 5) {
            Image(systemName: icon)
                .font(.system(size: 10, weight: .semibold))
                .foregroundStyle(color)
            Text(text)
                .font(.system(size: 10.5, weight: .medium, design: .monospaced))
                .foregroundStyle(p.ink)
                .lineLimit(1)
        }
    }

    private func dividerDot(palette p: SayrPalette) -> some View {
        Circle()
            .fill(p.ink.opacity(0.22))
            .frame(width: 3, height: 3)
    }

    private func studioCard(_ portal: PortalKind, palette p: SayrPalette, arch: SayrArchitecture) -> some View {
        let isHovered = ui.hoveredPortal == portal

        return VStack(spacing: 12) {
            HStack {
                Text(portal.numeral)
                    .font(.system(size: 10, weight: .bold, design: .monospaced))
                    .foregroundStyle(p.brass)
                Spacer()
                Image(systemName: portal.sfSymbol)
                    .font(.system(size: 14, weight: .medium))
                    .foregroundStyle(p.brass)
                    .frame(width: 32, height: 32)
                    .background(Circle().fill(p.brass.opacity(isHovered ? 0.20 : 0.11)))
                    .overlay(Circle().stroke(p.brass.opacity(isHovered ? 0.55 : 0.30), lineWidth: 0.9))
                    .shadow(color: p.brass.opacity(isHovered ? 0.38 : 0.12), radius: 8)
            }

            VStack(alignment: .leading, spacing: 5) {
                Text(portal.title)
                    .font(.system(size: 17, weight: .semibold, design: .serif))
                    .foregroundStyle(p.ink)
                    .frame(maxWidth: .infinity, alignment: .leading)

                Text(portal.subtitle)
                    .font(.system(size: 11.5))
                    .foregroundStyle(p.muted)
                    .lineSpacing(1.5)
                    .lineLimit(3)
                    .frame(maxWidth: .infinity, minHeight: 46, alignment: .topLeading)
            }

            HStack(spacing: 7) {
                Button("Abrir") {
                    state.enterPortal(portal)
                }
                .font(.system(size: 11.5, weight: .semibold))
                .frame(maxWidth: .infinity)
                .padding(.vertical, 6.5)
                .background(
                    Capsule()
                        .fill(p.brass.opacity(p.isLight ? 0.22 : 0.24))
                )
                .overlay(Capsule().stroke(p.brass.opacity(0.55), lineWidth: 0.9))
                .foregroundStyle(p.ink)
                .buttonStyle(.plain)

                Button("Dividir") {
                    let primary = state.activePortal == portal ? (portal == .oud ? .melograph : .oud) : state.activePortal
                    state.activePortal = primary
                    state.mirrorPortal = portal
                    state.mirrorOpen = true
                    state.inSanctuary = false
                }
                .font(.system(size: 11, weight: .medium))
                .padding(.horizontal, 12)
                .padding(.vertical, 6.5)
                .background(Capsule().fill(p.ink.opacity(p.isLight ? 0.05 : 0.07)))
                .overlay(Capsule().stroke(p.ink.opacity(0.12), lineWidth: 0.8))
                .foregroundStyle(p.muted)
                .buttonStyle(.plain)
            }
            .padding(.top, 2)
        }
        .padding(16)
        .frame(maxWidth: .infinity)
        .sayrCardSurface(palette: p, arch: arch, highlighted: isHovered, showPurfling: true)
        .offset(y: isHovered ? -3 : 0)
        .animation(.spring(response: 0.28, dampingFraction: 0.78), value: isHovered)
        .onHover { hovering in ui.hoveredPortal = hovering ? portal : nil }
        .onTapGesture {
            state.enterPortal(portal)
        }
    }
}
