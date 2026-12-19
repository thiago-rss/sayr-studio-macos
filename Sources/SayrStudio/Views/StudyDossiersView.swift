import SwiftUI

private enum StudyDetailTab: String, CaseIterable, Identifiable {
    case dossier
    case coach
    case repertoire
    case notebook

    var id: String { rawValue }

    var label: String {
        switch self {
        case .dossier: return "Dossiê & Teoria"
        case .coach: return "Coach & Prática"
        case .repertoire: return "Repertório"
        case .notebook: return "Caderno & Revisão"
        }
    }

    var icon: String {
        switch self {
        case .dossier: return "book.pages"
        case .coach: return "metronome.fill"
        case .repertoire: return "music.quarternote.3"
        case .notebook: return "pencil.and.list.clipboard"
        }
    }
}

@MainActor
private final class StudyCoachUIState: ObservableObject {
    @Published var detailTab: StudyDetailTab = .dossier
    @Published var searchQuery: String = ""
    @Published var noteDraft: String = ""
    @Published var loadedNoteLessonId: String = ""
    @Published var selectedGlossaryTerm: String? = nil

    // Ear Challenge (24-TET degrees)
    @Published var earActive: Bool = false
    @Published var targetStepQ: Int = 0
    @Published var targetDegreeLabel: String = ""
    @Published var attempts: Int = 0
    @Published var hits: Int = 0
    @Published var feedback: String = ""
    @Published var lastCorrect: Bool? = nil

    // Call & Response Coach (3 speeds: 0.65x, 0.85x, 1.0x)
    @Published var callRespActive: Bool = false
    @Published var callRespSpeed: Double = 0.85
    @Published var callRespPhase: String = "IDLE" // IDLE | CALL | RESPONSE
    @Published var callRespActiveNoteIdx: Int = -1
    @Published var callRespMotifLabels: [String] = []
    @Published var callRespProgress: Double = 0.0
    private var callRespTask: Task<Void, Never>?

    // v18.0 Generative 24-TET Etudes & Live YIN Validation
    @Published var selectedEtudeKind: StudyEtudeKind = .jinsArpeggio
    @Published var yinMatchedCount: Int = 0
    @Published var yinLastCentsError: Double? = nil
    @Published var yinCheckpointHits: Set<Int> = []

    // 10-Minute Daily Warmup Timer (3 phases: 3m + 4m + 3m)
    @Published var warmupActive: Bool = false
    @Published var warmupRemainingSec: Int = 600
    private var warmupTimer: Timer?

    // Frente 4: Structured 3-Phase Guided Study Session
    @Published var guidedSessionActive: Bool = false
    @Published var guidedStepIndex: Int = 0

    func applyGuidedStep(_ step: GuidedPracticeStep, state: StudioState) {
        state.bpm = step.suggestedBpm
        state.rescheduleTransportIfRunning()
        if step.enableDrone && !state.droneEnabled { state.toggleDrone() }
        if step.enableIqa && !state.transportRunning { state.toggleTransport() }
        if !step.enableIqa && state.transportRunning { state.toggleTransport() }
        state.whisper("Sessão Guiada · \(step.title) (\(step.suggestedBpm) BPM)")
    }

    var warmupPhaseTitle: String {
        if warmupRemainingSec > 420 { return "Fase 1/3 · Afinação & Escala (3m)" }
        if warmupRemainingSec > 180 { return "Fase 2/3 · Posição & Técnica (4m)" }
        return "Fase 3/3 · Sayr & Improviso (3m)"
    }

    var formattedWarmupTime: String {
        String(format: "%02d:%02d", warmupRemainingSec / 60, warmupRemainingSec % 60)
    }

    func stopAllTimers() {
        callRespTask?.cancel()
        callRespTask = nil
        callRespActive = false
        callRespPhase = "IDLE"
        callRespActiveNoteIdx = -1
        callRespProgress = 0
        warmupTimer?.invalidate()
        warmupTimer = nil
        warmupActive = false
    }

    func toggleWarmup(state: StudioState, lesson: StudyDossier) {
        if warmupActive {
            warmupTimer?.invalidate()
            warmupTimer = nil
            warmupActive = false
            return
        }
        warmupRemainingSec = 600
        warmupActive = true
        state.applyDossier(lesson, playPreview: false, keepDrawerOpen: true)
        state.whisper("Aquecimento de 10 min iniciado · Fase 1: Afinação & Escala")
        warmupTimer?.invalidate()
        warmupTimer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { [weak self] _ in
            Task { @MainActor [weak self] in
                guard let self, self.warmupActive else { return }
                if self.warmupRemainingSec > 0 {
                    self.warmupRemainingSec -= 1
                } else {
                    self.warmupTimer?.invalidate()
                    self.warmupTimer = nil
                    self.warmupActive = false
                    state.analytics.recordLessonPractice(lesson.id, avgCents: nil, addMinutes: 10)
                    state.whisper("Aquecimento de 10 min concluído e registrado no Diário!")
                }
            }
        }
    }

    func startCallResponse(state: StudioState, lesson: StudyDossier) {
        stopCallResponse()
        let maqam = state.allMaqamat.first { $0.id == lesson.maqamId } ?? MicrotonalTheory.maqamat[0]
        let steps = Array(maqam.steps24.prefix(5))
        let baseQ = 120 + lesson.rootQ
        callRespMotifLabels = steps.map { MicrotonalTheory.noteLabel(forQuarterTone: baseQ + $0) }
        callRespActive = true
        let speed = callRespSpeed

        callRespTask = Task { [weak self] in
            guard let self else { return }
            let stepSec = 0.46 / max(0.5, speed)
            let responseSec = max(2.2, stepSec * Double(steps.count) * 1.35)
            while !Task.isCancelled && self.callRespActive {
                self.callRespPhase = "CALL"
                self.callRespProgress = 0.0
                for (idx, stepQ) in steps.enumerated() {
                    if Task.isCancelled || !self.callRespActive { return }
                    self.callRespActiveNoteIdx = idx
                    self.callRespProgress = Double(idx + 1) / Double(max(1, steps.count))
                    state.playNote(quarterTone: baseQ + stepQ, velocity: idx == 0 ? 0.90 : 0.78, recordToMotif: false)
                    try? await Task.sleep(nanoseconds: UInt64(stepSec * 1_000_000_000))
                }
                if Task.isCancelled || !self.callRespActive { return }
                self.callRespPhase = "RESPONSE"
                self.callRespActiveNoteIdx = -1
                let ticks = 20
                for t in 0...ticks {
                    if Task.isCancelled || !self.callRespActive { return }
                    self.callRespProgress = Double(t) / Double(ticks)
                    try? await Task.sleep(nanoseconds: UInt64((responseSec / Double(ticks)) * 1_000_000_000))
                }
            }
        }
    }

    func stopCallResponse() {
        callRespTask?.cancel()
        callRespTask = nil
        callRespActive = false
        callRespPhase = "IDLE"
        callRespActiveNoteIdx = -1
        callRespProgress = 0
    }
}

struct StudyDossiersView: View {
    @ObservedObject var state: StudioState
    @ObservedObject var analytics: StudyAnalyticsStore
    @StateObject private var coach = StudyCoachUIState()

    init(state: StudioState) {
        self.state = state
        self.analytics = state.analytics
    }

    private let levelFilters: [String] = [
        "Todos",
        StudyLevel.foundation.labelPt,
        StudyLevel.intermediate.labelPt,
        StudyLevel.advanced.labelPt,
        StudyLevel.mastery.labelPt,
        StudyLevel.world.labelPt,
        "Revisão"
    ]

    private var filteredModules: [StudyModule] {
        let q = coach.searchQuery.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        let dueIds = Set(analytics.dueReviews(in: StudyDossierLibrary.all).map(\.lesson.id))

        return StudyDossierLibrary.modules.compactMap { mod in
            let lessons = mod.lessons.filter { les in
                if state.studyChapterFilter == "Revisão" {
                    if !dueIds.contains(les.id) { return false }
                } else if state.studyChapterFilter != "Todos" {
                    if les.level.labelPt != state.studyChapterFilter { return false }
                }
                guard !q.isEmpty else { return true }
                return les.title.lowercased().contains(q)
                    || les.moduleTitle.lowercased().contains(q)
                    || les.subtitle.lowercased().contains(q)
                    || les.maqamId.lowercased().contains(q)
                    || les.tags.contains(where: { $0.lowercased().contains(q) })
            }
            guard !lessons.isEmpty else { return nil }
            return StudyModule(id: mod.id, order: mod.order, level: mod.level, title: mod.title, lessons: lessons)
        }
    }

    var body: some View {
        let p = state.palette
        let arch = state.architecture
        let active = state.selectedDossier
        let totalCount = max(1, StudyDossierLibrary.all.count)
        let doneCount = analytics.completedCount(in: StudyDossierLibrary.all)
        let masteredCount = analytics.masteredCount(in: StudyDossierLibrary.all)
        let dueReviews = analytics.dueReviews(in: StudyDossierLibrary.all)
        let progressRatio = Double(doneCount) / Double(totalCount)
        let visibleModules = filteredModules

        ZStack {
            Color.black.opacity(p.isLight ? 0.30 : 0.62)
                .ignoresSafeArea()
                .onTapGesture {
                    coach.stopAllTimers()
                    state.studyDrawerOpen = false
                }

            VStack(spacing: 0) {
                // MARK: - Top Academy Header with Progress Ring & Journal KPIs
                HStack(spacing: 14) {
                    progressRing(ratio: progressRatio, done: doneCount, total: totalCount, palette: p)

                    VStack(alignment: .leading, spacing: 2) {
                        Text("ACADEMIA SAYR · CURRÍCULO APROFUNDADO 24-TET")
                            .font(.system(size: 9, weight: .bold))
                            .tracking(1.6)
                            .foregroundStyle(p.brass)
                        Text("Guia de Estudos, Dossiês & Coach Ativo")
                            .font(.system(size: 19, weight: .semibold, design: .serif))
                            .foregroundStyle(p.ink)
                        Text("\(StudyDossierLibrary.modules.count) Módulos · \(StudyDossierLibrary.all.count) Lições · \(masteredCount) Dominadas · \(analytics.journal.studyDays.count) dias (\(analytics.journal.totalMinutes) min)")
                            .font(.system(size: 10.5))
                            .foregroundStyle(p.muted)
                    }

                    Spacer()

                    if !dueReviews.isEmpty {
                        Button {
                            state.studyChapterFilter = "Revisão"
                            if let first = dueReviews.first?.lesson {
                                selectLesson(first)
                            }
                        } label: {
                            HStack(spacing: 5) {
                                Image(systemName: "clock.badge.exclamationmark.fill")
                                    .font(.system(size: 10.5))
                                Text("\(dueReviews.count) para revisar")
                                    .font(.system(size: 10.5, weight: .bold))
                            }
                            .padding(.horizontal, 11)
                            .padding(.vertical, 6)
                            .background(Capsule().fill(p.micro.opacity(0.20)))
                            .overlay(Capsule().stroke(p.micro.opacity(0.60), lineWidth: 0.9))
                            .foregroundStyle(p.micro)
                        }
                        .buttonStyle(.plain)
                    }

                    Button {
                        analytics.logPracticeMinutes(10, lessonId: active.id)
                        state.whisper("+10 min registrados no Diário de Prática")
                    } label: {
                        Label("+10 min", systemImage: "timer")
                            .font(.system(size: 10.5, weight: .semibold))
                            .padding(.horizontal, 10)
                            .padding(.vertical, 6)
                            .background(Capsule().fill(p.ink.opacity(p.isLight ? 0.06 : 0.09)))
                            .overlay(Capsule().stroke(p.ink.opacity(0.14), lineWidth: 0.8))
                            .foregroundStyle(p.ink)
                    }
                    .buttonStyle(.plain)
                    .help("Registrar 10 minutos de estudo prático no Diário")

                    Button {
                        coach.stopAllTimers()
                        state.studyDrawerOpen = false
                    } label: {
                        Image(systemName: "xmark")
                            .font(.system(size: 11, weight: .bold))
                            .foregroundStyle(p.muted)
                            .frame(width: 28, height: 28)
                            .background(Circle().fill(p.ink.opacity(0.08)))
                    }
                    .buttonStyle(.plain)
                }
                .padding(.horizontal, 20)
                .padding(.vertical, 14)
                .overlay(alignment: .bottom) {
                    Rectangle().fill(p.ink.opacity(0.08)).frame(height: 0.8)
                }

                // MARK: - Trilha de Evolução Didática (5 Etapas Progressivas + Próximo Passo)
                let nextRecommended = StudyDossierLibrary.all.first { !analytics.progress(for: $0.id).completed } ?? StudyDossierLibrary.all.first
                HStack(spacing: 10) {
                    HStack(spacing: 6) {
                        ForEach(StudyLevel.allCases) { lvl in
                            let lvlLessons = StudyDossierLibrary.all.filter { $0.level == lvl }
                            let lvlDone = analytics.completedCount(in: lvlLessons)
                            let lvlRatio = Double(lvlDone) / Double(max(1, lvlLessons.count))
                            let isActiveLvl = state.studyChapterFilter == lvl.labelPt
                            Button {
                                state.studyChapterFilter = isActiveLvl ? "Todos" : lvl.labelPt
                                if let first = filteredModules.first?.lessons.first {
                                    selectLesson(first)
                                }
                            } label: {
                                VStack(alignment: .leading, spacing: 3) {
                                    HStack(spacing: 4) {
                                        Image(systemName: lvl.sfSymbol)
                                            .font(.system(size: 8.5, weight: .bold))
                                            .foregroundStyle(isActiveLvl ? p.brass : p.muted)
                                        Text(lvl.labelPt)
                                            .font(.system(size: 9.5, weight: isActiveLvl ? .bold : .semibold))
                                            .foregroundStyle(isActiveLvl ? p.brass : p.ink)
                                            .lineLimit(1)
                                        Spacer(minLength: 2)
                                        Text("\(lvlDone)/\(lvlLessons.count)")
                                            .font(.system(size: 8.5, weight: .bold, design: .monospaced))
                                            .foregroundStyle(lvlDone == lvlLessons.count && !lvlLessons.isEmpty ? p.statusOk : p.muted)
                                    }
                                    GeometryReader { g in
                                        ZStack(alignment: .leading) {
                                            Capsule().fill(p.ink.opacity(0.10))
                                            Capsule()
                                                .fill(lvlDone == lvlLessons.count && !lvlLessons.isEmpty ? p.statusOk : p.brass)
                                                .frame(width: max(lvlDone > 0 ? 4 : 0, g.size.width * CGFloat(lvlRatio)))
                                        }
                                    }
                                    .frame(height: 3.5)
                                }
                                .padding(.horizontal, 9)
                                .padding(.vertical, 6)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .background(RoundedRectangle(cornerRadius: 10, style: .continuous).fill(isActiveLvl ? p.brass.opacity(p.isLight ? 0.16 : 0.20) : p.ink.opacity(p.isLight ? 0.035 : 0.055)))
                                .overlay(RoundedRectangle(cornerRadius: 10, style: .continuous).stroke(isActiveLvl ? p.brass.opacity(0.60) : p.ink.opacity(0.09), lineWidth: 0.85))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .frame(maxWidth: .infinity)

                    if let next = nextRecommended {
                        Button {
                            state.studyChapterFilter = "Todos"
                            coach.searchQuery = ""
                            selectLesson(next)
                        } label: {
                            HStack(spacing: 7) {
                                Image(systemName: "arrow.right.circle.fill")
                                    .font(.system(size: 13))
                                VStack(alignment: .leading, spacing: 1) {
                                    Text("PRÓXIMO PASSO DA TRILHA")
                                        .font(.system(size: 7.5, weight: .bold))
                                        .tracking(1.0)
                                        .opacity(0.85)
                                    Text("#\(next.number) · \(next.title)")
                                        .font(.system(size: 10.5, weight: .bold))
                                        .lineLimit(1)
                                }
                            }
                            .padding(.horizontal, 12)
                            .padding(.vertical, 6.5)
                            .background(Capsule().fill(p.brass.opacity(p.isLight ? 0.22 : 0.26)))
                            .overlay(Capsule().stroke(p.brass.opacity(0.65), lineWidth: 0.95))
                            .foregroundStyle(p.ink)
                        }
                        .buttonStyle(.plain)
                        .frame(maxWidth: 250)
                        .help("Ir diretamente para a próxima lição pendente da sua jornada didática")
                    }
                }
                .padding(.horizontal, 20)
                .padding(.vertical, 8)
                .background(p.ink.opacity(p.isLight ? 0.025 : 0.04))
                .overlay(alignment: .bottom) {
                    Rectangle().fill(p.ink.opacity(0.08)).frame(height: 0.8)
                }

                // MARK: - Level Filters + Instant Search
                HStack(spacing: 10) {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 6) {
                            ForEach(levelFilters, id: \.self) { lvl in
                                let sel = state.studyChapterFilter == lvl
                                let badgeCount: Int = {
                                    if lvl == "Todos" { return StudyDossierLibrary.all.count }
                                    if lvl == "Revisão" { return dueReviews.count }
                                    return StudyDossierLibrary.all.filter { $0.level.labelPt == lvl }.count
                                }()
                                Button {
                                    state.studyChapterFilter = lvl
                                    if let first = filteredModules.first?.lessons.first {
                                        selectLesson(first)
                                    }
                                } label: {
                                    HStack(spacing: 4) {
                                        Text(lvl)
                                            .font(.system(size: 10.5, weight: sel ? .bold : .medium))
                                        Text("\(badgeCount)")
                                            .font(.system(size: 9, weight: .bold, design: .monospaced))
                                            .opacity(0.75)
                                    }
                                    .padding(.horizontal, 11)
                                    .padding(.vertical, 5)
                                    .background(Capsule().fill(sel ? p.brass.opacity(0.24) : p.ink.opacity(p.isLight ? 0.05 : 0.07)))
                                    .overlay(Capsule().stroke(sel ? p.brass.opacity(0.60) : p.ink.opacity(0.10), lineWidth: 0.85))
                                    .foregroundStyle(sel ? p.brass : p.muted)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }

                    HStack(spacing: 6) {
                        Image(systemName: "magnifyingglass")
                            .font(.system(size: 10.5))
                            .foregroundStyle(p.muted)
                        TextField("Buscar lição, maqam, tag...", text: $coach.searchQuery)
                            .textFieldStyle(.plain)
                            .font(.system(size: 11.5))
                            .foregroundStyle(p.ink)
                        if !coach.searchQuery.isEmpty {
                            Button {
                                coach.searchQuery = ""
                            } label: {
                                Image(systemName: "xmark.circle.fill")
                                    .font(.system(size: 10.5))
                                    .foregroundStyle(p.muted)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5.5)
                    .frame(width: 218)
                    .background(Capsule().fill(p.ink.opacity(p.isLight ? 0.05 : 0.08)))
                    .overlay(Capsule().stroke(p.ink.opacity(0.12), lineWidth: 0.8))
                }
                .padding(.horizontal, 20)
                .padding(.vertical, 10)
                .overlay(alignment: .bottom) {
                    Rectangle().fill(p.ink.opacity(0.08)).frame(height: 0.8)
                }

                // MARK: - Split Master-Detail Curriculum Workspace
                HStack(spacing: 0) {
                    // Left: 26-Module Grouped Curriculum Index
                    ScrollView {
                        LazyVStack(alignment: .leading, spacing: 10) {
                            if visibleModules.isEmpty {
                                Text("Nenhuma lição encontrada para este filtro.")
                                    .font(.system(size: 11.5))
                                    .foregroundStyle(p.muted)
                                    .padding(16)
                            } else {
                                ForEach(visibleModules) { mod in
                                    moduleSection(mod, activeId: active.id, palette: p)
                                }
                            }
                        }
                        .padding(12)
                    }
                    .frame(width: 320)
                    .overlay(alignment: .trailing) {
                        Rectangle().fill(p.ink.opacity(0.08)).frame(width: 0.8)
                    }

                    // Right: Lesson Header + 3 Pedagogical Sub-Tabs
                    VStack(spacing: 0) {
                        lessonHeaderBar(active, palette: p)

                        // Sub-Tab Switcher
                        HStack(spacing: 6) {
                            ForEach(StudyDetailTab.allCases) { tab in
                                let sel = coach.detailTab == tab
                                Button {
                                    coach.detailTab = tab
                                    if tab == .notebook {
                                        syncNoteDraft(for: active.id)
                                    }
                                } label: {
                                    HStack(spacing: 6) {
                                        Image(systemName: tab.icon)
                                            .font(.system(size: 11, weight: .semibold))
                                        Text(tab.label)
                                            .font(.system(size: 11, weight: sel ? .bold : .medium))
                                    }
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 6)
                                    .background(Capsule().fill(sel ? p.brass.opacity(0.20) : Color.clear))
                                    .overlay(Capsule().stroke(sel ? p.brass.opacity(0.55) : p.ink.opacity(0.10), lineWidth: 0.85))
                                    .foregroundStyle(sel ? p.brass : p.muted)
                                }
                                .buttonStyle(.plain)
                            }
                            Spacer()
                            HStack(spacing: 10) {
                                if let prev = StudyDossierLibrary.all.first(where: { $0.number == active.number - 1 }) {
                                    Button {
                                        selectLesson(prev)
                                    } label: {
                                        HStack(spacing: 4) {
                                            Image(systemName: "arrow.left")
                                                .font(.system(size: 9.5, weight: .bold))
                                            Text("#\(prev.number)")
                                                .font(.system(size: 10.5, weight: .semibold))
                                        }
                                        .foregroundStyle(p.muted)
                                    }
                                    .buttonStyle(.plain)
                                }
                                if let next = StudyDossierLibrary.nextLesson(after: active.id) {
                                    Button {
                                        selectLesson(next)
                                    } label: {
                                        HStack(spacing: 4) {
                                            Text("Próxima #\(next.number)")
                                                .font(.system(size: 10.5, weight: .semibold))
                                            Image(systemName: "arrow.right")
                                                .font(.system(size: 9.5, weight: .bold))
                                        }
                                        .foregroundStyle(p.accentBlue)
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                        }
                        .padding(.horizontal, 20)
                        .padding(.vertical, 9)
                        .overlay(alignment: .bottom) {
                            Rectangle().fill(p.ink.opacity(0.08)).frame(height: 0.8)
                        }

                        ScrollView {
                            VStack(alignment: .leading, spacing: 14) {
                                // Chips de Glossário Interativo Inline (Termos Fundamentais)
                                glossaryChipBar(palette: p)
                                switch coach.detailTab {
                                case .dossier:
                                    dossierTheoryPane(active, palette: p, arch: arch)
                                case .coach:
                                    coachPracticePane(active, palette: p, arch: arch)
                                case .repertoire:
                                    repertoirePane(palette: p, arch: arch)
                                case .notebook:
                                    notebookReviewPane(active, palette: p, arch: arch)
                                }
                            }
                            .padding(20)
                        }
                    }
                    .frame(maxWidth: .infinity)
                }
            }
            .frame(width: 1080, height: 730)
            .sayrSmokeGlass(
                palette: p,
                cornerRadius: 24,
                material: .hudWindow,
                tintOpacity: p.isLight ? 0.78 : 0.72,
                borderAccent: p.brass.opacity(0.32),
                shadowRadius: 34
            )
        }
        .onAppear {
            syncNoteDraft(for: active.id)
        }
        .onDisappear {
            coach.stopAllTimers()
        }
    }

    // MARK: - Progress Ring (Metal .drawingGroup())

    private func progressRing(ratio: Double, done: Int, total: Int, palette p: SayrPalette) -> some View {
        let clamped = max(0.0, min(1.0, ratio))
        return ZStack {
            Circle()
                .stroke(p.ink.opacity(0.12), lineWidth: 4.5)
            Circle()
                .trim(from: 0, to: CGFloat(clamped))
                .stroke(
                    LinearGradient(colors: [p.brass, p.micro], startPoint: .topLeading, endPoint: .bottomTrailing),
                    style: StrokeStyle(lineWidth: 4.5, lineCap: .round)
                )
                .rotationEffect(.degrees(-90))
            VStack(spacing: 0) {
                Text("\(Int(round(clamped * 100)))%")
                    .font(.system(size: 11.5, weight: .bold, design: .monospaced))
                    .foregroundStyle(p.ink)
                Text("\(done)/\(total)")
                    .font(.system(size: 7.5, weight: .semibold, design: .monospaced))
                    .foregroundStyle(p.muted)
            }
        }
        .frame(width: 50, height: 50)
        .drawingGroup()
    }

    // MARK: - Left Module Section

    private func moduleSection(_ mod: StudyModule, activeId: String, palette p: SayrPalette) -> some View {
        let modDone = analytics.completedCount(in: mod.lessons)
        return VStack(alignment: .leading, spacing: 5) {
            HStack(spacing: 6) {
                Image(systemName: mod.level.sfSymbol)
                    .font(.system(size: 9.5))
                    .foregroundStyle(p.brass)
                Text(mod.title)
                    .font(.system(size: 10.5, weight: .bold))
                    .foregroundStyle(p.ink.opacity(0.88))
                    .lineLimit(1)
                Spacer()
                Text("\(modDone)/\(mod.lessons.count)")
                    .font(.system(size: 9, weight: .bold, design: .monospaced))
                    .foregroundStyle(modDone == mod.lessons.count ? p.statusOk : p.muted)
            }
            .padding(.horizontal, 6)
            .padding(.top, 4)

            ForEach(mod.lessons) { les in
                let sel = les.id == activeId
                let rec = analytics.progress(for: les.id)
                let rev = analytics.reviewInfo(for: les.id)

                Button {
                    selectLesson(les)
                } label: {
                    HStack(spacing: 8) {
                        Text(String(format: "#%02d", les.number))
                            .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                            .foregroundStyle(sel ? p.brass : p.muted)
                            .frame(width: 26, alignment: .leading)

                        VStack(alignment: .leading, spacing: 2) {
                            Text(les.title)
                                .font(.system(size: 12, weight: sel ? .semibold : .medium, design: .serif))
                                .foregroundStyle(p.ink)
                                .lineLimit(2)
                                .multilineTextAlignment(.leading)

                            HStack(spacing: 6) {
                                Text(les.duration)
                                    .font(.system(size: 8.5, design: .monospaced))
                                    .foregroundStyle(p.muted)
                                Text("·")
                                    .font(.system(size: 8.5))
                                    .foregroundStyle(p.muted.opacity(0.6))
                                Text(les.entityModeLabel)
                                    .font(.system(size: 8.5, weight: .semibold, design: .monospaced))
                                    .foregroundStyle(p.accentBlue)
                                if rev.isDue {
                                    Text("REVISAR")
                                        .font(.system(size: 7.5, weight: .bold, design: .monospaced))
                                        .foregroundStyle(p.micro)
                                }
                            }
                        }

                        Spacer(minLength: 2)

                        Image(systemName: rec.completed ? "checkmark.circle.fill" : rec.stage.sfSymbol)
                            .font(.system(size: 11.5))
                            .foregroundStyle(rec.completed ? p.statusOk : (rec.stage == .practicing ? p.brass : p.muted.opacity(0.45)))
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 8)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(RoundedRectangle(cornerRadius: 11).fill(sel ? p.brass.opacity(p.isLight ? 0.16 : 0.20) : p.ink.opacity(p.isLight ? 0.03 : 0.04)))
                    .overlay(RoundedRectangle(cornerRadius: 11).stroke(sel ? p.brass.opacity(0.55) : p.ink.opacity(0.07), lineWidth: 0.85))
                }
                .buttonStyle(.plain)
            }
        }
    }

    // MARK: - Lesson Header Bar (Mastery + Completion + Preset Metadata)

    private func lessonHeaderBar(_ active: StudyDossier, palette p: SayrPalette) -> some View {
        let rec = analytics.progress(for: active.id)
        let rootLbl = MicrotonalTheory.roots.first { $0.id == active.rootQ }?.label ?? "C"

        return VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .top, spacing: 10) {
                VStack(alignment: .leading, spacing: 3) {
                    HStack(spacing: 6) {
                        Text("LIÇÃO #\(active.number)")
                            .font(.system(size: 9, weight: .bold, design: .monospaced))
                            .foregroundStyle(p.brass)
                        Text("·")
                            .foregroundStyle(p.muted)
                        Text(active.level.labelPt.uppercased())
                            .font(.system(size: 9, weight: .bold))
                            .tracking(1.1)
                            .foregroundStyle(p.micro)
                        Text("·")
                            .foregroundStyle(p.muted)
                        Text("\(active.duration) · \(active.entityModeLabel) em \(rootLbl) · \(active.bpm) BPM")
                            .font(.system(size: 9.5, design: .monospaced))
                            .foregroundStyle(p.muted)
                    }

                    Text(active.title)
                        .font(.system(size: 21, weight: .semibold, design: .serif))
                        .foregroundStyle(p.ink)

                    Text(active.subtitle)
                        .font(.system(size: 12))
                        .foregroundStyle(p.muted)
                        .lineSpacing(2)
                }

                Spacer()

                VStack(alignment: .trailing, spacing: 6) {
                    Button {
                        analytics.toggleLessonCompleted(active.id)
                    } label: {
                        HStack(spacing: 5) {
                            Image(systemName: rec.completed ? "checkmark.circle.fill" : "circle")
                                .font(.system(size: 12, weight: .bold))
                            Text(rec.completed ? "Concluída" : "Marcar Concluída")
                                .font(.system(size: 10.5, weight: .semibold))
                        }
                        .padding(.horizontal, 11)
                        .padding(.vertical, 6)
                        .background(Capsule().fill(rec.completed ? p.statusOk.opacity(0.20) : p.ink.opacity(0.06)))
                        .overlay(Capsule().stroke(rec.completed ? p.statusOk.opacity(0.60) : p.ink.opacity(0.14), lineWidth: 0.85))
                        .foregroundStyle(rec.completed ? p.statusOk : p.ink)
                    }
                    .buttonStyle(.plain)

                    // 3 Mastery Stages (Web studyCoachView.js parity)
                    HStack(spacing: 4) {
                        ForEach(StudyMasteryStage.allCases) { stg in
                            let isStage = rec.stage == stg
                            Button {
                                analytics.setLessonStage(active.id, stage: stg)
                                state.whisper("Estágio: \(stg.labelPt)")
                            } label: {
                                Text(stg.labelPt)
                                    .font(.system(size: 9.5, weight: isStage ? .bold : .medium))
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 3.5)
                                    .background(Capsule().fill(isStage ? p.brass.opacity(0.22) : Color.clear))
                                    .overlay(Capsule().stroke(isStage ? p.brass.opacity(0.55) : p.ink.opacity(0.10), lineWidth: 0.75))
                                    .foregroundStyle(isStage ? p.brass : p.muted)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
            }

            HStack(spacing: 8) {
                if !active.tags.isEmpty {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 6) {
                            ForEach(active.tags, id: \.self) { tag in
                                Text(tag)
                                    .font(.system(size: 9.5, weight: .medium, design: .monospaced))
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 3)
                                    .background(Capsule().fill(p.ink.opacity(p.isLight ? 0.05 : 0.08)))
                                    .foregroundStyle(p.muted)
                            }
                        }
                    }
                }
                if state.activeLessonValidationId == active.id {
                    let totalDeg = max(1, state.activeEntity.steps24.count)
                    let validDeg = state.lessonValidatedDegrees.count
                    HStack(spacing: 5) {
                        Image(systemName: validDeg >= totalDeg ? "checkmark.seal.fill" : "waveform.path.ecg")
                            .font(.system(size: 9.5))
                        Text("Sayr ao Vivo: \(validDeg)/\(totalDeg) graus")
                            .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                    }
                    .padding(.horizontal, 9)
                    .padding(.vertical, 3.5)
                    .background(Capsule().fill((validDeg >= totalDeg ? p.statusOk : p.brass).opacity(0.18)))
                    .overlay(Capsule().stroke((validDeg >= totalDeg ? p.statusOk : p.brass).opacity(0.55), lineWidth: 0.8))
                    .foregroundStyle(validDeg >= totalDeg ? p.statusOk : p.brass)
                }
            }
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 14)
        .overlay(alignment: .bottom) {
            Rectangle().fill(p.ink.opacity(0.08)).frame(height: 0.8)
        }
    }

    // MARK: - Tab 1: Dossiê & Teoria

    private func dossierTheoryPane(_ active: StudyDossier, palette p: SayrPalette, arch: SayrArchitecture) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            // 1-Click Studio Launch Strip
            HStack(spacing: 8) {
                Button {
                    state.applyDossier(active, playPreview: true)
                } label: {
                    Label("Aplicar no Estúdio & Ouvir", systemImage: "play.fill")
                        .font(.system(size: 11.5, weight: .semibold))
                        .padding(.horizontal, 14)
                        .padding(.vertical, 8)
                        .background(Capsule().fill(p.brass.opacity(0.24)))
                        .overlay(Capsule().stroke(p.brass.opacity(0.62), lineWidth: 0.95))
                        .foregroundStyle(p.ink)
                }
                .buttonStyle(.plain)

                Button {
                    state.applyDossier(active, playPreview: false)
                    if !state.droneEnabled { state.toggleDrone() }
                    if !state.transportRunning { state.toggleTransport() }
                    state.whisper("Sessão guiada com Drone + \(state.currentIqa.name)")
                } label: {
                    Label("Drone + Iqa' (\(active.bpm) BPM)", systemImage: "metronome.fill")
                        .font(.system(size: 11, weight: .semibold))
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .background(Capsule().fill(p.accentBlue.opacity(0.16)))
                        .overlay(Capsule().stroke(p.accentBlue.opacity(0.50), lineWidth: 0.9))
                        .foregroundStyle(p.accentBlue)
                }
                .buttonStyle(.plain)

                Button {
                    state.applyDossier(active, playPreview: false)
                    state.activePortal = .oud
                    state.mirrorPortal = .melograph
                    state.mirrorOpen = true
                    if !state.droneEnabled { state.toggleDrone() }
                    state.whisper("Oud + Melograph abertos para Lição #\(active.number)")
                } label: {
                    Label("Treinar no Melograph", systemImage: "waveform.path.ecg")
                        .font(.system(size: 11, weight: .semibold))
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .background(Capsule().fill(p.micro.opacity(0.16)))
                        .overlay(Capsule().stroke(p.micro.opacity(0.50), lineWidth: 0.9))
                        .foregroundStyle(p.micro)
                }
                .buttonStyle(.plain)
            }

            // Interactive Dossier Audition Strip (Frente 4C)
            VStack(alignment: .leading, spacing: 8) {
                Text("AUDIÇÃO INTERATIVA DO DOSSIÊ")
                    .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                    .tracking(1.1)
                    .foregroundStyle(p.brass)
                HStack(spacing: 8) {
                    Button {
                        state.auditionDossierTonic(active)
                    } label: {
                        Label("Tônica (Qarar)", systemImage: "tuningfork")
                            .font(.system(size: 10.5, weight: .semibold))
                            .padding(.horizontal, 10)
                            .padding(.vertical, 6)
                            .background(Capsule().fill(p.ink.opacity(p.isLight ? 0.06 : 0.10)))
                            .overlay(Capsule().stroke(p.ink.opacity(0.16), lineWidth: 0.8))
                            .foregroundStyle(p.ink)
                    }
                    .buttonStyle(.plain)

                    Button {
                        state.auditionDossierLowerJins(active)
                    } label: {
                        Label("Jins Inferior", systemImage: "music.note.list")
                            .font(.system(size: 10.5, weight: .semibold))
                            .padding(.horizontal, 10)
                            .padding(.vertical, 6)
                            .background(Capsule().fill(p.ink.opacity(p.isLight ? 0.06 : 0.10)))
                            .overlay(Capsule().stroke(p.ink.opacity(0.16), lineWidth: 0.8))
                            .foregroundStyle(p.ink)
                    }
                    .buttonStyle(.plain)

                    Button {
                        state.auditionDossierSayr(active)
                    } label: {
                        Label("Trajetória Sayr", systemImage: "waveform.path")
                            .font(.system(size: 10.5, weight: .semibold))
                            .padding(.horizontal, 10)
                            .padding(.vertical, 6)
                            .background(Capsule().fill(p.brass.opacity(0.18)))
                            .overlay(Capsule().stroke(p.brass.opacity(0.45), lineWidth: 0.85))
                            .foregroundStyle(p.ink)
                    }
                    .buttonStyle(.plain)

                    Spacer()

                    Button {
                        let maqam = state.allMaqamat.first(where: { $0.id == active.maqamId }) ?? state.currentMaqam
                        let etude = StudyEtudeGenerator.generate(
                            kind: coach.selectedEtudeKind,
                            maqam: maqam,
                            rootQ: active.rootQ,
                            bpm: active.bpm
                        )
                        state.startEtudeFollowAlong(etude)
                        coach.detailTab = .coach
                    } label: {
                        Label("Follow-Along no Étude", systemImage: "mic.fill")
                            .font(.system(size: 10.5, weight: .semibold))
                            .padding(.horizontal, 11)
                            .padding(.vertical, 6)
                            .background(Capsule().fill(p.micro.opacity(0.20)))
                            .overlay(Capsule().stroke(p.micro.opacity(0.55), lineWidth: 0.85))
                            .foregroundStyle(p.micro)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(12)
            .background(RoundedRectangle(cornerRadius: 12).fill(p.ink.opacity(p.isLight ? 0.035 : 0.055)))
            .overlay(RoundedRectangle(cornerRadius: 12).stroke(p.brass.opacity(0.22), lineWidth: 0.85))

            // Guided Task & Ear Tip (WEB Study Guide Core)
            if !active.task.isEmpty || !active.earTip.isEmpty {
                HStack(alignment: .top, spacing: 10) {
                    if !active.task.isEmpty {
                        dossierCard(title: "TAREFA PRÁTICA", icon: "target", body: active.task, accent: p.statusOk, palette: p)
                    }
                    if !active.earTip.isEmpty {
                        dossierCard(title: "DICA AUDITIVA (OUVIDO 24-TET)", icon: "ear.fill", body: active.earTip, accent: p.brass, palette: p)
                    }
                }
            }

            // Deep Theoretical Dossier Cards
            dossierCard(title: "ESTRUTURA & CONDUÇÃO (SAYR)", icon: "square.stack.3d.up.fill", body: active.structure, accent: p.brass, palette: p)
            if !active.temperament.isEmpty {
                dossierCard(title: "TEMPERAMENTO & AFINAÇÃO MICROTONAL", icon: "tuningfork", body: active.temperament, accent: p.micro, palette: p)
            }
            if !active.pitfall.isEmpty {
                dossierCard(title: "ARMADILHA COMUM & SOLUÇÃO", icon: "exclamationmark.triangle.fill", body: active.pitfall, accent: p.statusDanger, palette: p)
            }

            // Repertoire References
            if !active.repertoire.isEmpty {
                VStack(alignment: .leading, spacing: 8) {
                    Text("REPERTÓRIO DE REFERÊNCIA")
                        .font(.system(size: 9.5, weight: .bold))
                        .tracking(1.5)
                        .foregroundStyle(p.accentBlue)

                    ForEach(active.repertoire) { ref in
                        VStack(alignment: .leading, spacing: 3) {
                            HStack(alignment: .firstTextBaseline) {
                                Text(ref.piece)
                                    .font(.system(size: 13, weight: .semibold, design: .serif))
                                    .foregroundStyle(p.ink)
                                Spacer()
                                Text(ref.artist)
                                    .font(.system(size: 10.5, weight: .medium))
                                    .foregroundStyle(p.brass)
                            }
                            Text(ref.listenFor)
                                .font(.system(size: 11.5))
                                .foregroundStyle(p.muted)
                                .lineSpacing(2)
                        }
                        .padding(12)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(RoundedRectangle(cornerRadius: 12).fill(p.ink.opacity(p.isLight ? 0.04 : 0.06)))
                        .overlay(RoundedRectangle(cornerRadius: 12).stroke(p.ink.opacity(0.08), lineWidth: 0.8))
                    }
                }
            }
        }
    }

    // MARK: - Tab 2: Coach & Prática (Call & Response + 10m Warmup + A/B Contrast + Ear Quiz)

    private func coachPracticePane(_ active: StudyDossier, palette p: SayrPalette, arch: SayrArchitecture) -> some View {
        let maqam = state.allMaqamat.first { $0.id == active.maqamId } ?? MicrotonalTheory.maqamat[0]
        let baseQ = 120 + active.rootQ
        let rootLbl = MicrotonalTheory.roots.first { $0.id == active.rootQ }?.label ?? state.currentRoot.label
        let guidedPlan = GuidedStudySessionEngine.buildPlan(entityName: maqam.name, rootLabel: rootLbl, iqaName: state.currentIqa.name, baseBpm: active.bpm)

        return VStack(alignment: .leading, spacing: 14) {
            // Frente 4: Structured 3-Phase Guided Study Session Card
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("SESSÃO GUIADA EM 3 FASES · \(guidedPlan.totalDurationSec / 60) MIN")
                            .font(.system(size: 9.5, weight: .bold))
                            .tracking(1.4)
                            .foregroundStyle(p.micro)
                        Text("\(guidedPlan.entityName) em \(guidedPlan.rootLabel) · \(guidedPlan.iqaName)")
                            .font(.system(size: 12.5, weight: .semibold, design: .serif))
                            .foregroundStyle(p.ink)
                    }
                    Spacer()
                    Button {
                        if coach.guidedSessionActive {
                            coach.guidedSessionActive = false
                            state.whisper("Sessão Guiada encerrada")
                        } else {
                            coach.guidedSessionActive = true
                            coach.guidedStepIndex = 0
                            state.applyDossier(active, playPreview: false, keepDrawerOpen: true)
                            if let first = guidedPlan.steps.first {
                                coach.applyGuidedStep(first, state: state)
                            }
                        }
                    } label: {
                        Label(coach.guidedSessionActive ? "Encerrar" : "Iniciar Sessão Guiada", systemImage: coach.guidedSessionActive ? "stop.fill" : "play.circle.fill")
                            .font(.system(size: 11, weight: .semibold))
                            .padding(.horizontal, 12)
                            .padding(.vertical, 6)
                            .background(Capsule().fill(coach.guidedSessionActive ? p.statusDanger.opacity(0.20) : p.micro.opacity(0.22)))
                            .overlay(Capsule().stroke(coach.guidedSessionActive ? p.statusDanger.opacity(0.55) : p.micro.opacity(0.60), lineWidth: 0.9))
                            .foregroundStyle(p.ink)
                    }
                    .buttonStyle(.plain)
                }

                HStack(spacing: 8) {
                    ForEach(Array(guidedPlan.steps.enumerated()), id: \.element.id) { idx, step in
                        let isCurrent = coach.guidedSessionActive && coach.guidedStepIndex == idx
                        Button {
                            coach.guidedSessionActive = true
                            coach.guidedStepIndex = idx
                            coach.applyGuidedStep(step, state: state)
                        } label: {
                            VStack(alignment: .leading, spacing: 4) {
                                HStack {
                                    Text(step.title)
                                        .font(.system(size: 10.5, weight: .bold))
                                        .foregroundStyle(isCurrent ? p.micro : p.ink)
                                        .lineLimit(1)
                                    Spacer()
                                    Text("\(step.suggestedBpm) BPM")
                                        .font(.system(size: 9, weight: .semibold, design: .monospaced))
                                        .foregroundStyle(p.brass)
                                }
                                Text(step.instruction)
                                    .font(.system(size: 10))
                                    .foregroundStyle(p.muted)
                                    .lineLimit(3)
                                    .multilineTextAlignment(.leading)
                            }
                            .padding(10)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(RoundedRectangle(cornerRadius: 11).fill(isCurrent ? p.micro.opacity(0.15) : p.ground.opacity(p.isLight ? 0.55 : 0.42)))
                            .overlay(RoundedRectangle(cornerRadius: 11).stroke(isCurrent ? p.micro.opacity(0.65) : p.ink.opacity(0.10), lineWidth: isCurrent ? 1.2 : 0.8))
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            .padding(14)
            .background(RoundedRectangle(cornerRadius: 16).fill(p.ink.opacity(p.isLight ? 0.04 : 0.06)))
            .overlay(RoundedRectangle(cornerRadius: 16).stroke(p.micro.opacity(0.26), lineWidth: 0.9))

            // Adaptive Practice Card (Frente 4B)
            let adaptiveRec = state.adaptiveDrillRecommendation()
            VStack(alignment: .leading, spacing: 10) {
                HStack(alignment: .center, spacing: 8) {
                    VStack(alignment: .leading, spacing: 3) {
                        Text("PRÁTICA ADAPTATIVA (ANALYTICS)")
                            .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                            .tracking(1.1)
                            .foregroundStyle(p.brass)
                        Text("\(adaptiveRec.maqamName) · \(adaptiveRec.etudeKind.titlePt) · \(adaptiveRec.targetBpm) BPM")
                            .font(.system(size: 13.5, weight: .semibold))
                            .foregroundStyle(p.ink)
                    }
                    Spacer()
                    Text(adaptiveRec.focusMetricLabel)
                        .font(.system(size: 10, weight: .semibold, design: .monospaced))
                        .padding(.horizontal, 9)
                        .padding(.vertical, 4)
                        .background(Capsule().fill(p.brass.opacity(0.16)))
                        .foregroundStyle(p.brass)
                }
                Text(adaptiveRec.rationalePt)
                    .font(.system(size: 11.5))
                    .foregroundStyle(p.muted)
                    .fixedSize(horizontal: false, vertical: true)
                HStack {
                    Spacer()
                    Button {
                        coach.selectedEtudeKind = adaptiveRec.etudeKind
                        state.launchAdaptiveDrill()
                    } label: {
                        Label("Iniciar Treino Adaptativo", systemImage: "sparkles")
                            .font(.system(size: 11, weight: .semibold))
                            .padding(.horizontal, 13)
                            .padding(.vertical, 7)
                            .background(Capsule().fill(p.micro.opacity(0.22)))
                            .overlay(Capsule().stroke(p.micro.opacity(0.55), lineWidth: 0.9))
                            .foregroundStyle(p.micro)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(14)
            .background(RoundedRectangle(cornerRadius: 16).fill(p.ink.opacity(p.isLight ? 0.04 : 0.06)))
            .overlay(RoundedRectangle(cornerRadius: 16).stroke(p.brass.opacity(0.28), lineWidth: 0.9))

            SayrAcademyProEarAndProjectPanel(state: state)

            // 1. Call & Response Coach (3 Speeds)
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("COACH · CALL & RESPONSE EM 3 VELOCIDADES")
                            .font(.system(size: 9.5, weight: .bold))
                            .tracking(1.4)
                            .foregroundStyle(p.brass)
                        Text("O estúdio toca o motivo 24-TET da lição e abre uma janela de resposta para você repetir no instrumento.")
                            .font(.system(size: 11.5))
                            .foregroundStyle(p.muted)
                    }
                    Spacer()

                    HStack(spacing: 4) {
                        ForEach([0.65, 0.85, 1.0], id: \.self) { sp in
                            let sel = abs(coach.callRespSpeed - sp) < 0.01
                            Button(String(format: "%.2g×", sp)) {
                                coach.callRespSpeed = sp
                                if coach.callRespActive {
                                    coach.startCallResponse(state: state, lesson: active)
                                }
                            }
                            .font(.system(size: 10, weight: sel ? .bold : .medium, design: .monospaced))
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                            .background(Capsule().fill(sel ? p.brass.opacity(0.22) : p.ink.opacity(0.06)))
                            .overlay(Capsule().stroke(sel ? p.brass.opacity(0.55) : p.ink.opacity(0.10), lineWidth: 0.8))
                            .foregroundStyle(sel ? p.brass : p.muted)
                            .buttonStyle(.plain)
                        }
                    }

                    Button {
                        if coach.callRespActive {
                            coach.stopCallResponse()
                        } else {
                            coach.startCallResponse(state: state, lesson: active)
                        }
                    } label: {
                        Label(coach.callRespActive ? "Parar" : "Iniciar Call & Response", systemImage: coach.callRespActive ? "stop.fill" : "repeat")
                            .font(.system(size: 11, weight: .semibold))
                            .padding(.horizontal, 12)
                            .padding(.vertical, 7)
                            .background(Capsule().fill(coach.callRespActive ? p.statusDanger.opacity(0.22) : p.brass.opacity(0.24)))
                            .overlay(Capsule().stroke(coach.callRespActive ? p.statusDanger.opacity(0.60) : p.brass.opacity(0.60), lineWidth: 0.9))
                            .foregroundStyle(p.ink)
                    }
                    .buttonStyle(.plain)
                }

                if coach.callRespActive {
                    VStack(alignment: .leading, spacing: 8) {
                        HStack(spacing: 8) {
                            Text(coach.callRespPhase == "CALL" ? "OUÇA O MOTIVO" : "SUA VEZ NO INSTRUMENTO")
                                .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                                .padding(.horizontal, 9)
                                .padding(.vertical, 4)
                                .background(Capsule().fill((coach.callRespPhase == "CALL" ? p.accentBlue : p.statusOk).opacity(0.20)))
                                .foregroundStyle(coach.callRespPhase == "CALL" ? p.accentBlue : p.statusOk)

                            ForEach(Array(coach.callRespMotifLabels.enumerated()), id: \.offset) { idx, lbl in
                                let playing = coach.callRespPhase == "CALL" && coach.callRespActiveNoteIdx == idx
                                Text(lbl)
                                    .font(.system(size: 11, weight: .bold, design: .monospaced))
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 4)
                                    .background(Capsule().fill(playing ? p.brass.opacity(0.32) : p.ink.opacity(0.06)))
                                    .overlay(Capsule().stroke(playing ? p.brass : p.ink.opacity(0.10), lineWidth: 0.85))
                                    .foregroundStyle(playing ? p.ink : p.muted)
                            }
                            Spacer()
                        }

                        GeometryReader { g in
                            ZStack(alignment: .leading) {
                                Capsule().fill(p.ink.opacity(0.10))
                                Capsule()
                                    .fill(coach.callRespPhase == "CALL" ? p.accentBlue : p.statusOk)
                                    .frame(width: max(4, g.size.width * CGFloat(coach.callRespProgress)))
                            }
                        }
                        .frame(height: 5)
                    }
                    .padding(11)
                    .background(RoundedRectangle(cornerRadius: 12).fill(p.ground.opacity(p.isLight ? 0.55 : 0.45)))
                }

                let cpSteps: [(idx: Int, title: String, stepQ: Int)] = [
                    (0, "Tônica", 0),
                    (1, "Grau Modal", maqam.steps24.count > 2 ? maqam.steps24[2] : 4),
                    (2, "Ghammaz", maqam.ghammazQ)
                ]
                HStack(spacing: 8) {
                    Button {
                        state.toggleMic()
                    } label: {
                        Label(state.micListening ? "YIN Ativo" : "Ativar Mic YIN", systemImage: state.micListening ? "mic.fill" : "mic")
                            .font(.system(size: 10, weight: .bold))
                            .padding(.horizontal, 10)
                            .padding(.vertical, 5)
                            .background(Capsule().fill(state.micListening ? p.statusOk.opacity(0.22) : p.ink.opacity(0.07)))
                            .overlay(Capsule().stroke(state.micListening ? p.statusOk.opacity(0.60) : p.ink.opacity(0.12), lineWidth: 0.85))
                            .foregroundStyle(state.micListening ? p.statusOk : p.ink)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Ativar validação acústica YIN por microfone")

                    ForEach(cpSteps, id: \.idx) { cp in
                        let hit = coach.yinCheckpointHits.contains(cp.idx)
                        let noteName = MicrotonalTheory.pitchClassLabel(forQuarterTone: baseQ + cp.stepQ)
                        HStack(spacing: 4) {
                            Image(systemName: hit ? "checkmark.circle.fill" : "circle")
                                .font(.system(size: 9.5))
                            Text("\(cp.title) (\(noteName))")
                                .font(.system(size: 9.5, weight: hit ? .bold : .medium, design: .monospaced))
                        }
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(Capsule().fill(hit ? p.statusOk.opacity(0.18) : p.ink.opacity(0.05)))
                        .overlay(Capsule().stroke(hit ? p.statusOk.opacity(0.55) : p.ink.opacity(0.10), lineWidth: 0.75))
                        .foregroundStyle(hit ? p.statusOk : p.muted)
                    }

                    Spacer()
                    if let lastSample = state.pitchHistory.last, state.micListening {
                        Text(String(format: "%@ (%+.0f¢) · %d acertos", lastSample.noteLabel, lastSample.centsDeviation, coach.yinMatchedCount))
                            .font(.system(size: 9.5, weight: .semibold, design: .monospaced))
                            .foregroundStyle(abs(lastSample.centsDeviation) <= 22.0 ? p.statusOk : p.micro)
                    } else {
                        Text("Tolerância ±22¢")
                            .font(.system(size: 9.5, design: .monospaced))
                            .foregroundStyle(p.muted)
                    }
                }
                .onChange(of: state.pitchHistory.last?.id) { _, _ in
                    guard state.micListening, let sample = state.pitchHistory.last else { return }
                    let sampleRelQ = ((sample.quarterTone - Double(active.rootQ)).truncatingRemainder(dividingBy: 24.0) + 24.0).truncatingRemainder(dividingBy: 24.0)
                    for cp in cpSteps {
                        let target = Double(((cp.stepQ % 24) + 24) % 24)
                        let diffQ = min(abs(sampleRelQ - target), 24.0 - abs(sampleRelQ - target))
                        if diffQ <= 0.44 {
                            coach.yinCheckpointHits.insert(cp.idx)
                            coach.yinMatchedCount += 1
                            coach.yinLastCentsError = diffQ * 50.0
                            if coach.yinCheckpointHits.count == 3 {
                                analytics.recordLessonPractice(active.id, avgCents: diffQ * 50.0, addMinutes: 2)
                            }
                        }
                    }
                }
            }
            .padding(14)
            .background(RoundedRectangle(cornerRadius: 16).fill(p.ink.opacity(p.isLight ? 0.04 : 0.06)))
            .overlay(RoundedRectangle(cornerRadius: 16).stroke(p.brass.opacity(0.26), lineWidth: 0.9))

            // 2. 10-Min Daily Warmup + A/B Microtonal Contrast
            HStack(alignment: .top, spacing: 12) {
                VStack(alignment: .leading, spacing: 8) {
                    Text("AQUECIMENTO DIÁRIO (10 MIN)")
                        .font(.system(size: 9.5, weight: .bold))
                        .tracking(1.3)
                        .foregroundStyle(p.statusOk)
                    Text(coach.warmupActive ? coach.warmupPhaseTitle : "3m Afinação/Escala · 4m Posição/Técnica · 3m Sayr/Improviso")
                        .font(.system(size: 11))
                        .foregroundStyle(p.muted)
                    HStack {
                        Button {
                            coach.toggleWarmup(state: state, lesson: active)
                        } label: {
                            Label(coach.warmupActive ? "Pausar (\(coach.formattedWarmupTime))" : "Iniciar Rotina 10:00", systemImage: coach.warmupActive ? "pause.fill" : "timer")
                                .font(.system(size: 11, weight: .semibold))
                                .padding(.horizontal, 12)
                                .padding(.vertical, 7)
                                .background(Capsule().fill(p.statusOk.opacity(0.20)))
                                .overlay(Capsule().stroke(p.statusOk.opacity(0.55), lineWidth: 0.9))
                                .foregroundStyle(p.ink)
                        }
                        .buttonStyle(.plain)
                        Spacer()
                    }
                }
                .padding(14)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(RoundedRectangle(cornerRadius: 16).fill(p.ink.opacity(p.isLight ? 0.04 : 0.06)))
                .overlay(RoundedRectangle(cornerRadius: 16).stroke(p.ink.opacity(0.09), lineWidth: 0.8))

                VStack(alignment: .leading, spacing: 8) {
                    Text("CONTRASTE AUDITIVO A/B (A4 = \(Int(state.a4Hz)) Hz)")
                        .font(.system(size: 9.5, weight: .bold))
                        .tracking(1.3)
                        .foregroundStyle(p.micro)
                    Text("Compare instantaneamente a 3ª menor temperada (300¢) com a 3ª neutra Rast (350¢).")
                        .font(.system(size: 11))
                        .foregroundStyle(p.muted)
                    HStack(spacing: 8) {
                        Button {
                            playContrast(baseQ: baseQ, deltaQ: 6, label: "A · 3ª Menor (b3 · 300¢)")
                        } label: {
                            Label("A · b3 (300¢)", systemImage: "speaker.wave.2.fill")
                                .font(.system(size: 10.5, weight: .semibold))
                                .padding(.horizontal, 11)
                                .padding(.vertical, 6.5)
                                .background(Capsule().fill(p.ink.opacity(0.07)))
                                .overlay(Capsule().stroke(p.ink.opacity(0.14), lineWidth: 0.8))
                                .foregroundStyle(p.ink)
                        }
                        .buttonStyle(.plain)

                        Button {
                            playContrast(baseQ: baseQ, deltaQ: 7, label: "B · 3ª Neutra (3- · 350¢)")
                        } label: {
                            Label("B · 3- (350¢)", systemImage: "speaker.wave.2.fill")
                                .font(.system(size: 10.5, weight: .semibold))
                                .padding(.horizontal, 11)
                                .padding(.vertical, 6.5)
                                .background(Capsule().fill(p.micro.opacity(0.18)))
                                .overlay(Capsule().stroke(p.micro.opacity(0.55), lineWidth: 0.85))
                                .foregroundStyle(p.micro)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(14)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(RoundedRectangle(cornerRadius: 16).fill(p.ink.opacity(p.isLight ? 0.04 : 0.06)))
                .overlay(RoundedRectangle(cornerRadius: 16).stroke(p.ink.opacity(0.09), lineWidth: 0.8))
            }

            // 3. Interactive 24-TET Ear Challenge
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    Text("DESAFIO AUDITIVO 24-TET · GRAUS DE \(maqam.name.uppercased())")
                        .font(.system(size: 9.5, weight: .bold))
                        .tracking(1.3)
                        .foregroundStyle(p.accentBlue)
                    Spacer()
                    if coach.attempts > 0 {
                        Text("Acertos: \(coach.hits)/\(coach.attempts)")
                            .font(.system(size: 10, weight: .bold, design: .monospaced))
                            .foregroundStyle(p.statusOk)
                    }
                    Button {
                        startEarChallenge(maqam: maqam, rootQ: active.rootQ)
                    } label: {
                        Label(coach.earActive ? "Nova Nota" : "Iniciar Desafio", systemImage: "ear.fill")
                            .font(.system(size: 10.5, weight: .semibold))
                            .padding(.horizontal, 11)
                            .padding(.vertical, 6)
                            .background(Capsule().fill(p.accentBlue.opacity(0.18)))
                            .overlay(Capsule().stroke(p.accentBlue.opacity(0.55), lineWidth: 0.85))
                            .foregroundStyle(p.accentBlue)
                    }
                    .buttonStyle(.plain)
                }

                if coach.earActive {
                    HStack(spacing: 8) {
                        Button("Ouvir Tônica + Alvo") {
                            playEarPrompt(rootQ: active.rootQ, targetQ: coach.targetStepQ)
                        }
                        .font(.system(size: 10.5, weight: .semibold))
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background(Capsule().fill(p.brass.opacity(0.20)))
                        .foregroundStyle(p.brass)
                        .buttonStyle(.plain)

                        Text(coach.feedback.isEmpty ? "Qual grau do \(maqam.name) soou após a tônica?" : coach.feedback)
                            .font(.system(size: 11, weight: .medium))
                            .foregroundStyle(coach.lastCorrect == true ? p.statusOk : (coach.lastCorrect == false ? p.statusDanger : p.ink))
                    }

                    HStack(spacing: 6) {
                        ForEach(Array(maqam.steps24.enumerated()), id: \.offset) { idx, stepQ in
                            let degLbl = idx < maqam.degreesAsc.count ? maqam.degreesAsc[idx] : "\(idx + 1)"
                            let noteLbl = MicrotonalTheory.noteLabel(forQuarterTone: baseQ + stepQ)
                            Button {
                                submitEarAnswer(stepQ: stepQ, label: "\(degLbl) (\(noteLbl))", maqam: maqam, rootQ: active.rootQ)
                            } label: {
                                VStack(spacing: 1) {
                                    Text(degLbl)
                                        .font(.system(size: 10.5, weight: .bold, design: .monospaced))
                                    Text(noteLbl)
                                        .font(.system(size: 9))
                                        .foregroundStyle(p.muted)
                                }
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 6)
                                .background(RoundedRectangle(cornerRadius: 8).fill(p.ink.opacity(p.isLight ? 0.05 : 0.08)))
                                .overlay(RoundedRectangle(cornerRadius: 8).stroke(stepQ % 2 == 1 ? p.micro.opacity(0.45) : p.ink.opacity(0.10), lineWidth: 0.8))
                                .foregroundStyle(p.ink)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
            }
            .padding(14)
            .background(RoundedRectangle(cornerRadius: 16).fill(p.ink.opacity(p.isLight ? 0.04 : 0.06)))
            .overlay(RoundedRectangle(cornerRadius: 16).stroke(p.ink.opacity(0.09), lineWidth: 0.8))

            let generatedEtude = StudyEtudeGenerator.generate(
                kind: coach.selectedEtudeKind,
                maqam: maqam,
                rootQ: active.rootQ,
                bpm: active.bpm
            )
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("GERADOR NATIVO DE ÉTUDES 24-TET · 5 ARQUÉTIPOS")
                            .font(.system(size: 9.5, weight: .bold))
                            .tracking(1.3)
                            .foregroundStyle(p.brass)
                        Text(generatedEtude.subtitle)
                            .font(.system(size: 11))
                            .foregroundStyle(p.muted)
                    }
                    Spacer()
                    Button {
                        state.playEtude(generatedEtude)
                    } label: {
                        Label("Tocar Étude", systemImage: "play.fill")
                            .font(.system(size: 10.5, weight: .semibold))
                            .padding(.horizontal, 11)
                            .padding(.vertical, 6)
                            .background(Capsule().fill(p.brass.opacity(0.22)))
                            .overlay(Capsule().stroke(p.brass.opacity(0.58), lineWidth: 0.85))
                            .foregroundStyle(p.ink)
                    }
                    .buttonStyle(.plain)

                    Button {
                        if state.followAlongActive {
                            state.stopEtudeFollowAlong()
                        } else {
                            state.startEtudeFollowAlong(generatedEtude)
                        }
                    } label: {
                        Label(
                            state.followAlongActive ? "Pausar Follow-Along" : "Follow-Along (Mic)",
                            systemImage: state.followAlongActive ? "stop.circle.fill" : "mic.fill"
                        )
                            .font(.system(size: 10.5, weight: .semibold))
                            .padding(.horizontal, 11)
                            .padding(.vertical, 6)
                            .background(Capsule().fill(state.followAlongActive ? p.micro.opacity(0.30) : p.micro.opacity(0.16)))
                            .overlay(Capsule().stroke(p.micro.opacity(0.60), lineWidth: 0.85))
                            .foregroundStyle(p.micro)
                    }
                    .buttonStyle(.plain)

                    Button {
                        state.loadEtudeIntoMotif(generatedEtude)
                    } label: {
                        Label("Motif", systemImage: "square.and.arrow.down")
                            .font(.system(size: 10, weight: .semibold))
                            .padding(.horizontal, 9)
                            .padding(.vertical, 6)
                            .background(Capsule().fill(p.ink.opacity(0.07)))
                            .overlay(Capsule().stroke(p.ink.opacity(0.14), lineWidth: 0.8))
                            .foregroundStyle(p.ink)
                    }
                    .buttonStyle(.plain)

                    Button {
                        state.exportEtudeMusicXmlPanel(generatedEtude)
                    } label: {
                        Label("MusicXML", systemImage: "doc.text")
                            .font(.system(size: 10, weight: .semibold))
                            .padding(.horizontal, 9)
                            .padding(.vertical, 6)
                            .background(Capsule().fill(p.accentBlue.opacity(0.16)))
                            .overlay(Capsule().stroke(p.accentBlue.opacity(0.50), lineWidth: 0.8))
                            .foregroundStyle(p.accentBlue)
                    }
                    .buttonStyle(.plain)
                }

                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 6) {
                        ForEach(StudyEtudeKind.allCases) { kind in
                            let sel = coach.selectedEtudeKind == kind
                            Button {
                                coach.selectedEtudeKind = kind
                            } label: {
                                Label(kind.titlePt, systemImage: kind.sfSymbol)
                                    .font(.system(size: 10, weight: sel ? .bold : .medium))
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 5)
                                    .background(Capsule().fill(sel ? p.brass.opacity(0.22) : p.ink.opacity(0.05)))
                                    .overlay(Capsule().stroke(sel ? p.brass.opacity(0.55) : p.ink.opacity(0.10), lineWidth: 0.8))
                                    .foregroundStyle(sel ? p.brass : p.muted)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }

                if let session = state.followAlongSession {
                    VStack(alignment: .leading, spacing: 6) {
                        HStack(spacing: 10) {
                            Text(session.completed ? "ÉTUDE CONCLUÍDO" : "ALVO: \(session.currentTarget?.noteLabel ?? "—")")
                                .font(.system(size: 10, weight: .bold, design: .monospaced))
                                .foregroundStyle(session.completed ? p.brass : p.micro)
                            Text(String(format: "%+.0f¢", session.lastDeltaCents))
                                .font(.system(size: 10, weight: .semibold, design: .monospaced))
                                .foregroundStyle(abs(session.lastDeltaCents) <= session.toleranceCents ? p.micro : p.muted)
                            Spacer()
                            Text("Precisão \(session.accuracyPct)% · Seq. \(session.bestStreak) · \(session.currentNoteIndex)/\(session.etude.notes.count)")
                                .font(.system(size: 9.5, weight: .medium, design: .monospaced))
                                .foregroundStyle(p.muted)
                        }
                        GeometryReader { geo in
                            ZStack(alignment: .leading) {
                                Capsule().fill(p.ink.opacity(0.10))
                                Capsule()
                                    .fill(session.completed ? p.brass : p.micro)
                                    .frame(width: max(4, geo.size.width * CGFloat(session.progress)))
                            }
                        }
                        .frame(height: 5)
                    }
                    .padding(9)
                    .background(RoundedRectangle(cornerRadius: 9).fill(p.ground.opacity(p.isLight ? 0.65 : 0.50)))
                    .overlay(RoundedRectangle(cornerRadius: 9).stroke(p.micro.opacity(0.35), lineWidth: 0.8))
                }

                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 5) {
                        let faSession = state.followAlongSession
                        ForEach(Array(generatedEtude.notes.enumerated()), id: \.element.id) { idx, note in
                            let isCompleted = faSession.map { idx < $0.currentNoteIndex } ?? false
                            let isCurrent = faSession.map { idx == $0.currentNoteIndex && !$0.completed } ?? false
                            VStack(spacing: 1) {
                                Text(note.noteLabel)
                                    .font(.system(size: 10, weight: .bold, design: .monospaced))
                                    .foregroundStyle(isCurrent ? p.micro : (isCompleted ? p.brass : p.ink))
                                Text("\(note.degreeLabel) · \(note.stroke)")
                                    .font(.system(size: 8, design: .monospaced))
                                    .foregroundStyle(isCurrent ? p.micro : (idx == 0 || isCompleted ? p.brass : p.muted))
                            }
                            .padding(.horizontal, 7)
                            .padding(.vertical, 4)
                            .background(
                                RoundedRectangle(cornerRadius: 7)
                                    .fill(isCurrent ? p.micro.opacity(0.18) : (isCompleted ? p.brass.opacity(0.14) : p.ground.opacity(p.isLight ? 0.55 : 0.45)))
                            )
                            .overlay(
                                RoundedRectangle(cornerRadius: 7)
                                    .stroke(isCurrent ? p.micro.opacity(0.75) : (isCompleted ? p.brass.opacity(0.45) : p.ink.opacity(0.10)), lineWidth: isCurrent ? 1.2 : 0.7)
                            )
                        }
                    }
                }
            }
            .padding(14)
            .background(RoundedRectangle(cornerRadius: 16).fill(p.ink.opacity(p.isLight ? 0.04 : 0.06)))
            .overlay(RoundedRectangle(cornerRadius: 16).stroke(p.brass.opacity(0.22), lineWidth: 0.85))
        }
    }

    // MARK: - Tab 3: Repertório Tradicional Interativo (v26.0)

    private func repertoirePane(palette p: SayrPalette, arch: SayrArchitecture) -> some View {
        let piece = state.selectedRepertoirePiece
        let mCount = max(1, piece.measures.count)

        return VStack(alignment: .leading, spacing: 14) {
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text("CADERNO DE REPERTÓRIO TRADICIONAL (\(state.allRepertoirePieces.count) PEÇAS) · LOOP A–B & MUSICXML 4.0")
                        .font(.system(size: 9.5, weight: .bold))
                        .tracking(1.4)
                        .foregroundStyle(p.brass)
                    Spacer()
                    Button {
                        state.importMusicXmlRepertoirePanel()
                    } label: {
                        Label("Importar MusicXML 4.0", systemImage: "doc.badge.plus")
                            .font(.system(size: 10, weight: .semibold))
                            .padding(.horizontal, 10)
                            .padding(.vertical, 5)
                            .background(Capsule().fill(p.micro.opacity(0.18)))
                            .overlay(Capsule().stroke(p.micro.opacity(0.55), lineWidth: 0.85))
                            .foregroundStyle(p.micro)
                    }
                    .buttonStyle(.plain)
                }

                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 7) {
                        ForEach(state.allRepertoirePieces) { item in
                            let sel = item.id == piece.id
                            Button {
                                state.loadRepertoirePiece(item)
                            } label: {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(item.title)
                                        .font(.system(size: 11.5, weight: sel ? .bold : .semibold, design: .serif))
                                        .foregroundStyle(sel ? p.brass : p.ink)
                                    Text("\(item.form) · \(item.bpm) BPM")
                                        .font(.system(size: 9, design: .monospaced))
                                        .foregroundStyle(p.muted)
                                }
                                .padding(.horizontal, 11)
                                .padding(.vertical, 7)
                                .background(RoundedRectangle(cornerRadius: 11).fill(sel ? p.brass.opacity(0.20) : p.ink.opacity(p.isLight ? 0.04 : 0.06)))
                                .overlay(RoundedRectangle(cornerRadius: 11).stroke(sel ? p.brass.opacity(0.60) : p.ink.opacity(0.10), lineWidth: 0.85))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
            }

            VStack(alignment: .leading, spacing: 8) {
                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(piece.title)
                            .font(.system(size: 18, weight: .semibold, design: .serif))
                            .foregroundStyle(p.ink)
                        Text("\(piece.composer) · \(piece.form) · \(piece.bpm) BPM")
                            .font(.system(size: 10.5, design: .monospaced))
                            .foregroundStyle(p.brass)
                    }
                    Spacer()
                    HStack(spacing: 6) {
                        Button {
                            state.loadRepertoirePiece(piece)
                        } label: {
                            Label("Carregar no Estúdio", systemImage: "arrow.up.right.square")
                                .font(.system(size: 10.5, weight: .semibold))
                                .padding(.horizontal, 10)
                                .padding(.vertical, 6)
                                .background(Capsule().fill(p.ink.opacity(0.07)))
                                .overlay(Capsule().stroke(p.ink.opacity(0.14), lineWidth: 0.8))
                                .foregroundStyle(p.ink)
                        }
                        .buttonStyle(.plain)

                        Button {
                            if state.repertoirePlaying { state.stopRepertoireLoop() } else { state.playRepertoireLoop() }
                        } label: {
                            Label(state.repertoirePlaying ? "Parar Loop" : "Tocar Loop A–B", systemImage: state.repertoirePlaying ? "stop.fill" : "play.fill")
                                .font(.system(size: 10.5, weight: .bold))
                                .padding(.horizontal, 12)
                                .padding(.vertical, 6)
                                .background(Capsule().fill(state.repertoirePlaying ? p.statusDanger.opacity(0.22) : p.brass.opacity(0.24)))
                                .overlay(Capsule().stroke(state.repertoirePlaying ? p.statusDanger.opacity(0.60) : p.brass.opacity(0.60), lineWidth: 0.9))
                                .foregroundStyle(p.ink)
                        }
                        .buttonStyle(.plain)

                        Button {
                            state.exportRepertoireWav24Panel()
                        } label: {
                            Label("WAV 24-bit", systemImage: "waveform.badge.plus")
                                .font(.system(size: 10.5, weight: .semibold))
                                .padding(.horizontal, 10)
                                .padding(.vertical, 6)
                                .background(Capsule().fill(p.accentBlue.opacity(0.16)))
                                .overlay(Capsule().stroke(p.accentBlue.opacity(0.50), lineWidth: 0.85))
                                .foregroundStyle(p.accentBlue)
                        }
                        .buttonStyle(.plain)
                    }
                }

                Text(piece.summary)
                    .font(.system(size: 11.5))
                    .foregroundStyle(p.muted)
                    .lineSpacing(2.5)

                HStack(spacing: 12) {
                    HStack(spacing: 6) {
                        Text("Loop A:")
                            .font(.system(size: 10, weight: .bold, design: .monospaced))
                            .foregroundStyle(p.muted)
                        Picker("Loop A", selection: $state.repertoireLoopStart) {
                            ForEach(0..<mCount, id: \.self) { i in
                                Text("Comp. \(i + 1)").tag(i)
                            }
                        }
                        .labelsHidden()
                        .frame(width: 96)
                    }
                    HStack(spacing: 6) {
                        Text("Loop B:")
                            .font(.system(size: 10, weight: .bold, design: .monospaced))
                            .foregroundStyle(p.muted)
                        Picker("Loop B", selection: $state.repertoireLoopEnd) {
                            ForEach(0..<mCount, id: \.self) { i in
                                Text("Comp. \(i + 1)").tag(i)
                            }
                        }
                        .labelsHidden()
                        .frame(width: 96)
                    }
                    Spacer()
                }
            }
            .padding(14)
            .background(RoundedRectangle(cornerRadius: 15).fill(p.ink.opacity(p.isLight ? 0.04 : 0.06)))
            .overlay(RoundedRectangle(cornerRadius: 15).stroke(p.brass.opacity(0.24), lineWidth: 0.85))

            VStack(spacing: 8) {
                ForEach(Array(piece.measures.enumerated()), id: \.element.id) { idx, measure in
                    let isCurrent = state.repertoirePlaying && state.repertoireActiveMeasure == idx
                    let inLoop = idx >= min(state.repertoireLoopStart, state.repertoireLoopEnd) && idx <= max(state.repertoireLoopStart, state.repertoireLoopEnd)
                    VStack(alignment: .leading, spacing: 6) {
                        HStack {
                            Text("COMPASSO \(idx + 1) · \(measure.sectionLabel.uppercased())")
                                .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                                .foregroundStyle(isCurrent ? p.brass : (inLoop ? p.ink : p.muted))
                            Spacer()
                            if inLoop {
                                Text("NO LOOP A–B")
                                    .font(.system(size: 8, weight: .bold, design: .monospaced))
                                    .foregroundStyle(p.statusOk)
                            }
                        }
                        HStack(spacing: 6) {
                            ForEach(measure.notes) { note in
                                let absQ = 120 + piece.rootQ + note.offsetQ
                                let lbl = MicrotonalTheory.noteLabel(forQuarterTone: absQ)
                                Button {
                                    state.playNote(quarterTone: absQ, velocity: note.velocity, recordToMotif: false)
                                } label: {
                                    VStack(spacing: 1) {
                                        Text(lbl)
                                            .font(.system(size: 11, weight: .bold, design: .monospaced))
                                            .foregroundStyle(p.ink)
                                        Text(String(format: "%.1ft", note.durationBeats))
                                            .font(.system(size: 8.5, design: .monospaced))
                                            .foregroundStyle(p.muted)
                                    }
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 6)
                                    .background(RoundedRectangle(cornerRadius: 8).fill(p.ground.opacity(p.isLight ? 0.58 : 0.48)))
                                    .overlay(RoundedRectangle(cornerRadius: 8).stroke(isCurrent ? p.brass.opacity(0.65) : p.ink.opacity(0.10), lineWidth: 0.8))
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                    .padding(11)
                    .background(RoundedRectangle(cornerRadius: 12).fill(isCurrent ? p.brass.opacity(0.14) : p.ink.opacity(p.isLight ? 0.03 : 0.05)))
                    .overlay(RoundedRectangle(cornerRadius: 12).stroke(isCurrent ? p.brass : p.ink.opacity(0.08), lineWidth: isCurrent ? 1.2 : 0.8))
                }
            }
        }
    }

    // MARK: - Tab 4: Caderno & Revisão Espaçada

    private func notebookReviewPane(_ active: StudyDossier, palette p: SayrPalette, arch: SayrArchitecture) -> some View {
        let rec = analytics.progress(for: active.id)
        let rev = analytics.reviewInfo(for: active.id)
        let ageStr = SpacedReviewEngine.relativeAgePt(daysSince: rev.daysSince)
        let nextStr: String = {
            if rev.isDue { return "Revisão vencida (recomendada hoje)" }
            if let days = rev.nextReviewInDays { return "Próxima revisão em \(days) dia(s)" }
            return "Pratique esta lição para ativar o ciclo de revisão espaçada"
        }()

        return VStack(alignment: .leading, spacing: 14) {
            // Spaced Review Card
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Label("MOTOR DE REVISÃO ESPAÇADA (2d · 4d · 10d)", systemImage: "calendar.badge.clock")
                        .font(.system(size: 9.5, weight: .bold))
                        .tracking(1.3)
                        .foregroundStyle(rev.isDue ? p.micro : p.brass)
                    Spacer()
                    Text("Estágio: \(rec.stage.labelPt) (\(Int(rev.intervalDays))d)")
                        .font(.system(size: 10, weight: .bold, design: .monospaced))
                        .foregroundStyle(p.ink)
                }

                HStack(spacing: 14) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("ÚLTIMA PRÁTICA")
                            .font(.system(size: 8.5, weight: .bold))
                            .foregroundStyle(p.muted)
                        Text(ageStr)
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(p.ink)
                    }
                    VStack(alignment: .leading, spacing: 2) {
                        Text("SESSÕES")
                            .font(.system(size: 8.5, weight: .bold))
                            .foregroundStyle(p.muted)
                        Text("\(rec.sessions)")
                            .font(.system(size: 13, weight: .semibold, design: .monospaced))
                            .foregroundStyle(p.ink)
                    }
                    VStack(alignment: .leading, spacing: 2) {
                        Text("STATUS DE REVISÃO")
                            .font(.system(size: 8.5, weight: .bold))
                            .foregroundStyle(p.muted)
                        Text(nextStr)
                            .font(.system(size: 12, weight: .medium))
                            .foregroundStyle(rev.isDue ? p.micro : p.statusOk)
                    }
                    Spacer()
                    Button("Registrar Revisão Hoje") {
                        analytics.recordLessonPractice(active.id, avgCents: nil, addMinutes: 5)
                        state.whisper("Revisão registrada para Lição #\(active.number)")
                    }
                    .font(.system(size: 10.5, weight: .semibold))
                    .padding(.horizontal, 12)
                    .padding(.vertical, 7)
                    .background(Capsule().fill(p.brass.opacity(0.22)))
                    .overlay(Capsule().stroke(p.brass.opacity(0.55), lineWidth: 0.9))
                    .foregroundStyle(p.ink)
                    .buttonStyle(.plain)
                }
            }
            .padding(15)
            .background(RoundedRectangle(cornerRadius: 16).fill(p.ink.opacity(p.isLight ? 0.04 : 0.06)))
            .overlay(RoundedRectangle(cornerRadius: 16).stroke((rev.isDue ? p.micro : p.brass).opacity(0.32), lineWidth: 0.9))

            // Personal Lesson Notebook
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Label("CADERNO DE ANOTAÇÕES PESSOAIS (LIÇÃO #\(active.number))", systemImage: "pencil.line")
                        .font(.system(size: 9.5, weight: .bold))
                        .tracking(1.3)
                        .foregroundStyle(p.accentBlue)
                    Spacer()
                    Button("Salvar Anotação") {
                        analytics.setLessonNote(active.id, note: coach.noteDraft)
                        state.whisper("Anotação salva para Lição #\(active.number)")
                    }
                    .font(.system(size: 10.5, weight: .semibold))
                    .padding(.horizontal, 11)
                    .padding(.vertical, 5)
                    .background(Capsule().fill(p.accentBlue.opacity(0.20)))
                    .overlay(Capsule().stroke(p.accentBlue.opacity(0.55), lineWidth: 0.85))
                    .foregroundStyle(p.accentBlue)
                    .buttonStyle(.plain)
                }

                Text("Registre dedilhados, desvios de entonação em cents, passagens de repertório ou lembretes de postura para esta lição.")
                    .font(.system(size: 11))
                    .foregroundStyle(p.muted)

                TextEditor(text: $coach.noteDraft)
                    .font(.system(size: 12.5))
                    .foregroundStyle(p.ink)
                    .scrollContentBackground(.hidden)
                    .padding(10)
                    .frame(minHeight: 160)
                    .background(RoundedRectangle(cornerRadius: 12).fill(p.ground.opacity(p.isLight ? 0.65 : 0.55)))
                    .overlay(RoundedRectangle(cornerRadius: 12).stroke(p.ink.opacity(0.14), lineWidth: 0.85))
                    .onChange(of: coach.noteDraft) { _, newValue in
                        if coach.loadedNoteLessonId == active.id {
                            analytics.setLessonNote(active.id, note: newValue)
                        }
                    }
            }
            .padding(15)
            .background(RoundedRectangle(cornerRadius: 16).fill(p.ink.opacity(p.isLight ? 0.04 : 0.06)))
            .overlay(RoundedRectangle(cornerRadius: 16).stroke(p.ink.opacity(0.09), lineWidth: 0.8))

            HStack(spacing: 10) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("PORTABILIDADE & BOLETIM DO ESTUDANTE (v18.0)")
                        .font(.system(size: 9.5, weight: .bold))
                        .tracking(1.3)
                        .foregroundStyle(p.brass)
                    Text("Exporte ou restaure todo o progresso, anotações e diário em .json portátil ou imprima o boletim vetorial em PDF.")
                        .font(.system(size: 11))
                        .foregroundStyle(p.muted)
                }
                Spacer()
                Button {
                    state.exportStudentBackupPanel()
                } label: {
                    Label("Backup .json", systemImage: "square.and.arrow.up")
                        .font(.system(size: 10.5, weight: .semibold))
                        .padding(.horizontal, 11)
                        .padding(.vertical, 6)
                        .background(Capsule().fill(p.ink.opacity(0.07)))
                        .overlay(Capsule().stroke(p.ink.opacity(0.14), lineWidth: 0.8))
                        .foregroundStyle(p.ink)
                }
                .buttonStyle(.plain)

                Button {
                    state.importStudentBackupPanel()
                } label: {
                    Label("Restaurar", systemImage: "square.and.arrow.down")
                        .font(.system(size: 10.5, weight: .semibold))
                        .padding(.horizontal, 11)
                        .padding(.vertical, 6)
                        .background(Capsule().fill(p.ink.opacity(0.07)))
                        .overlay(Capsule().stroke(p.ink.opacity(0.14), lineWidth: 0.8))
                        .foregroundStyle(p.ink)
                }
                .buttonStyle(.plain)

                Button {
                    state.exportStudentReportPDFPanel()
                } label: {
                    Label("Boletim PDF", systemImage: "doc.richtext")
                        .font(.system(size: 10.5, weight: .semibold))
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .background(Capsule().fill(p.brass.opacity(0.22)))
                        .overlay(Capsule().stroke(p.brass.opacity(0.58), lineWidth: 0.9))
                        .foregroundStyle(p.ink)
                }
                .buttonStyle(.plain)
            }
            .padding(14)
            .background(RoundedRectangle(cornerRadius: 16).fill(p.ink.opacity(p.isLight ? 0.04 : 0.06)))
            .overlay(RoundedRectangle(cornerRadius: 16).stroke(p.brass.opacity(0.24), lineWidth: 0.85))
        }
    }

    // MARK: - Helpers

    private func selectLesson(_ les: StudyDossier) {
        coach.stopCallResponse()
        state.selectedDossierId = les.id
        coach.earActive = false
        coach.feedback = ""
        coach.lastCorrect = nil
        syncNoteDraft(for: les.id)
    }

    private func syncNoteDraft(for lessonId: String) {
        coach.loadedNoteLessonId = lessonId
        coach.noteDraft = analytics.progress(for: lessonId).note
    }

    private func playContrast(baseQ: Int, deltaQ: Int, label: String) {
        state.playNote(quarterTone: baseQ, velocity: 0.84, recordToMotif: false)
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.34) {
            state.playNote(quarterTone: baseQ + deltaQ, velocity: 0.90, recordToMotif: false)
        }
        state.whisper(label)
    }

    private func startEarChallenge(maqam: MaqamDefinition, rootQ: Int) {
        let nonZero = maqam.steps24.enumerated().filter { $0.element != 0 }
        guard let pick = nonZero.randomElement() else { return }
        coach.earActive = true
        coach.targetStepQ = pick.element
        let degLbl = pick.offset < maqam.degreesAsc.count ? maqam.degreesAsc[pick.offset] : "\(pick.offset + 1)"
        let noteLbl = MicrotonalTheory.noteLabel(forQuarterTone: 120 + rootQ + pick.element)
        coach.targetDegreeLabel = "\(degLbl) (\(noteLbl))"
        coach.feedback = ""
        coach.lastCorrect = nil
        playEarPrompt(rootQ: rootQ, targetQ: pick.element)
    }

    private func playEarPrompt(rootQ: Int, targetQ: Int) {
        let baseQ = 120 + rootQ
        state.playNote(quarterTone: baseQ, velocity: 0.82, recordToMotif: false)
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.42) {
            state.playNote(quarterTone: baseQ + targetQ, velocity: 0.92, recordToMotif: false)
        }
    }

    private func submitEarAnswer(stepQ: Int, label: String, maqam: MaqamDefinition, rootQ: Int) {
        coach.attempts += 1
        if stepQ == coach.targetStepQ {
            coach.hits += 1
            coach.lastCorrect = true
            coach.feedback = "Exato! Grau \(label) reconhecido."
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.75) {
                startEarChallenge(maqam: maqam, rootQ: rootQ)
            }
        } else {
            coach.lastCorrect = false
            coach.feedback = "Quase! Você escolheu \(label); o alvo era \(coach.targetDegreeLabel)."
            playEarPrompt(rootQ: rootQ, targetQ: coach.targetStepQ)
        }
    }

    private func dossierCard(title: String, icon: String, body: String, accent: Color, palette p: SayrPalette) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 6) {
                Image(systemName: icon)
                    .font(.system(size: 10.5, weight: .bold))
                    .foregroundStyle(accent)
                Text(title)
                    .font(.system(size: 9.5, weight: .bold))
                    .tracking(1.4)
                    .foregroundStyle(accent)
            }
            Text(body)
                .font(.system(size: 12))
                .foregroundStyle(p.ink.opacity(0.92))
                .lineSpacing(3.2)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 15).fill(p.ink.opacity(p.isLight ? 0.04 : 0.06)))
        .overlay(RoundedRectangle(cornerRadius: 15).stroke(accent.opacity(0.24), lineWidth: 0.85))
    }

    private func glossaryChipBar(palette p: SayrPalette) -> some View {
        let terms: [(id: String, term: String, desc: String)] = [
            ("jins", "Jins / Ajnas", "Bloco melódico de 3 a 5 notas (tricorde, tetracorde ou pentacorde) que forma a célula básica de um Maqam."),
            ("qarar", "Qarar", "Tônica fundamental ou nota de repouso onde o Maqam resolve sua tensão melódica."),
            ("ghammaz", "Ghammaz", "Grau pivô (geralmente o 4º ou 5º) que conecta o Jins inferior ao Jins superior e serve de ponte de modulação."),
            ("sayr", "Sayr", "Trajetória melódica idiomática que define por quais regiões, ênfases e cadências o Maqam se desenvolve."),
            ("zahfa", "Zahfa", "Deslizamento ou inflexão microtonal expressiva ao atacar ou resolver graus neutros (3-, 7-)."),
            ("iqa", "Iqa'", "Ciclo rítmico estruturado pela alternância de graves (Dum), agudos (Tak/Ka) e pausas (Es)."),
            ("taqsim", "Taqsim", "Improvisação solo em ritmo livre dedicada a revelar o caráter, o Sayr e as modulações de um Maqam.")
        ]
        return VStack(alignment: .leading, spacing: 6) {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 6) {
                    Text("GLOSSÁRIO")
                        .font(.system(size: 9, weight: .bold, design: .monospaced))
                        .foregroundStyle(p.muted)
                    ForEach(terms, id: \.id) { item in
                        let active = coach.selectedGlossaryTerm == item.id
                        Button {
                            coach.selectedGlossaryTerm = active ? nil : item.id
                        } label: {
                            Text(item.term)
                                .font(.system(size: 10, weight: active ? .bold : .medium))
                                .padding(.horizontal, 8)
                                .padding(.vertical, 3.5)
                                .background(Capsule().fill(active ? p.brass : p.panel.opacity(0.65)))
                                .foregroundStyle(active ? p.ground : p.ink)
                                .overlay(Capsule().stroke(active ? p.brass : p.line.opacity(0.5), lineWidth: 0.85))
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            if let sel = coach.selectedGlossaryTerm, let match = terms.first(where: { $0.id == sel }) {
                HStack(alignment: .top, spacing: 8) {
                    Text(match.term)
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(p.brass)
                    Text(match.desc)
                        .font(.system(size: 11))
                        .foregroundStyle(p.ink.opacity(0.9))
                        .fixedSize(horizontal: false, vertical: true)
                    Spacer(minLength: 4)
                    Button {
                        coach.selectedGlossaryTerm = nil
                    } label: {
                        Image(systemName: "xmark")
                            .font(.system(size: 9, weight: .bold))
                            .foregroundStyle(p.muted)
                    }
                    .buttonStyle(.plain)
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 7)
                .background(RoundedRectangle(cornerRadius: 9).fill(p.panel.opacity(0.78)))
                .overlay(RoundedRectangle(cornerRadius: 9).stroke(p.brass.opacity(0.45), lineWidth: 0.9))
            }
        }
    }
}
