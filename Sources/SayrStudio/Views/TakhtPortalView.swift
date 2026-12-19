import SwiftUI
import AppKit

// MARK: - Sayr Ensemble View Mode & Hover State

enum EnsembleScoreViewMode: String, CaseIterable {
    case sculpturalScore
    case tactileGrid
}

struct EnsembleHoverTarget: Equatable {
    let trackId: String
    let stepIndex: Int
    let degree: Int
}

// MARK: - Sayr Ensemble UI State (StateObject — Zero @State in Views)

@MainActor
final class TakhtUIState: ObservableObject {
    @Published var selectedPresetId: String = "open_chamber"
    @Published var chamberTitle: String = "Câmara Livre"
    @Published var bars: [TakhtBarIntiqal] = TakhtArrangementPreset.openChamberPreset().bars
    @Published var tracks: [TakhtTrack] = []
    @Published var isPlaying: Bool = false
    @Published var currentStep: Int = -1
    @Published var lastStepTimestamp: TimeInterval = 0
    @Published var showNoteNames: Bool = true
    @Published var scoreViewMode: EnsembleScoreViewMode = .sculpturalScore
    @Published var selectedBarIndex: Int = 0
    @Published var voiceHitTimestamps: [String: TimeInterval] = [:]
    @Published var instrumentPickerOpen: Bool = false
    @Published var pickerFamily: EnsembleInstrumentFamily = .plucked
    @Published var hoveredTarget: EnsembleHoverTarget? = nil
    @Published var hoveredTrackId: String? = nil
    @Published var hasSyncedInitialStudioScale: Bool = false
    nonisolated(unsafe) var timer: Timer? = nil

    deinit {
        timer?.invalidate()
    }

    var activePresetTitle: String {
        chamberTitle
    }

    func syncOpenChamberScale(maqamId: String, maqamName: String, rootQ: Int, rootLabel: String) {
        guard !hasSyncedInitialStudioScale else { return }
        hasSyncedInitialStudioScale = true
        if selectedPresetId == "open_chamber" && tracks.isEmpty {
            let label = "\(maqamName) \(rootLabel)"
            bars = (0..<8).map { TakhtBarIntiqal(id: $0, maqamId: maqamId, rootQ: rootQ, label: label) }
        }
    }

    func loadOpenChamber(maqamId: String, maqamName: String, rootQ: Int, rootLabel: String) {
        stop()
        let preset = TakhtArrangementPreset.openChamberPreset(
            maqamId: maqamId,
            maqamName: maqamName,
            rootQ: rootQ,
            rootLabel: rootLabel
        )
        selectedPresetId = preset.id
        chamberTitle = preset.title
        bars = preset.bars
        tracks = []
        selectedBarIndex = 0
        voiceHitTimestamps.removeAll()
    }

    func loadPreset(_ preset: TakhtArrangementPreset) {
        stop()
        selectedPresetId = preset.id
        chamberTitle = preset.title
        bars = preset.bars
        tracks = preset.tracks
        selectedBarIndex = 0
        voiceHitTimestamps.removeAll()
    }

    @discardableResult
    func addVoice(from template: EnsembleVoiceTemplate) -> TakhtTrack? {
        guard tracks.count < 8 else { return nil }
        let panSlots: [Double] = [-0.42, 0.42, 0.0, -0.72, 0.72, -0.20, 0.20, 0.0]
        let pan = panSlots[tracks.count % panSlots.count]
        let newTrack = TakhtTrack.makeTrack(from: template, pan: pan)
        tracks.append(newTrack)
        if selectedPresetId == "open_chamber" {
            chamberTitle = "Câmara Personalizada (\(tracks.count))"
        }
        return newTrack
    }

    func removeTrack(id: String) {
        tracks.removeAll { $0.id == id }
        voiceHitTimestamps.removeValue(forKey: id)
        if tracks.isEmpty {
            stop()
            selectedPresetId = "open_chamber"
            chamberTitle = "Câmara Livre"
        } else if selectedPresetId == "open_chamber" {
            chamberTitle = "Câmara Personalizada (\(tracks.count))"
        }
    }

    func clearAllTracks() {
        for idx in tracks.indices {
            tracks[idx].stepDegrees = Array(repeating: nil, count: 32)
        }
    }

    func clearTrack(at index: Int) {
        guard tracks.indices.contains(index) else { return }
        tracks[index].stepDegrees = Array(repeating: nil, count: 32)
    }

    func registerVoiceHit(trackId: String) {
        voiceHitTimestamps[trackId] = Date().timeIntervalSinceReferenceDate
    }

    func stop() {
        timer?.invalidate()
        timer = nil
        isPlaying = false
        currentStep = -1
    }
}

// MARK: - Sayr Ensemble Portal View (Open-Air Sculptural Chamber Atelier)

public struct TakhtPortalView: View {
    @ObservedObject var state: StudioState
    @StateObject private var ui = TakhtUIState()
    @StateObject private var capsule = SayrCapsuleController()

    private let quickModulations: [(id: String, name: String)] = [
        ("bayati", "Bayati"),
        ("rast", "Rast"),
        ("hijaz", "Hijaz"),
        ("nahawand", "Nahawand"),
        ("kurd", "Kurd"),
        ("saba", "Saba"),
        ("sikah", "Sikah"),
        ("ajam", "Ajam")
    ]

    private let quickAddTemplateIds: [String] = [
        "v_oud", "v_fretless", "v_ney", "v_kamancheh", "v_piano", "v_qanun", "v_iqa"
    ]

    public init(state: StudioState) {
        self.state = state
    }

    public var body: some View {
        let p = state.palette
        let arch = state.architecture
        let activeBarIdx = ui.currentStep >= 0 ? min(ui.bars.count - 1, ui.currentStep / 4) : ui.selectedBarIndex
        let currentBarLabel = ui.bars.indices.contains(activeBarIdx) ? ui.bars[activeBarIdx].label : "Modal"
        let activeVoiceCount = ui.tracks.filter { !$0.muted }.count
        let voicesBadge = ui.tracks.isEmpty
            ? "Palco Aberto"
            : "\(activeVoiceCount)/\(ui.tracks.count) \(ui.tracks.count == 1 ? "Voz" : "Vozes")"

        VStack(spacing: 8) {
            // 1. Floating 4-Segment Command Capsule (1:1 Atelier Parity)
            SayrCommandCapsuleBar(
                palette: p,
                architecture: arch,
                segments: [
                    SayrCommandSegment(
                        id: 0,
                        icon: "music.note.house",
                        kicker: SayrStrings.t("capsule.ensemble.arrangement", lang: state.appLanguage),
                        value: ui.activePresetTitle,
                        popoverWidth: 520,
                        popoverMaxHeight: 480
                    ),
                    SayrCommandSegment(
                        id: 1,
                        icon: "arrow.triangle.branch",
                        kicker: SayrStrings.t("capsule.ensemble.modulation", lang: state.appLanguage),
                        value: "C\(activeBarIdx + 1) · \(currentBarLabel)",
                        popoverWidth: 580,
                        popoverMaxHeight: 480
                    ),
                    SayrCommandSegment(
                        id: 2,
                        icon: "slider.horizontal.3",
                        kicker: SayrStrings.t("capsule.ensemble.voices", lang: state.appLanguage),
                        value: voicesBadge,
                        popoverWidth: 580,
                        popoverMaxHeight: 520
                    ),
                    SayrCommandSegment(
                        id: 3,
                        icon: "metronome",
                        kicker: SayrStrings.t("capsule.ensemble.tempo", lang: state.appLanguage),
                        value: "\(state.bpm) BPM · \(ui.showNoteNames ? "Notas" : "Graus")",
                        popoverWidth: 440,
                        popoverMaxHeight: 420
                    )
                ],
                controller: capsule
            ) { idx in
                ensemblePopoverContent(index: idx, palette: p)
            }
            .padding(.horizontal, 20)
            .padding(.top, 4)
            .zIndex(60)

            // 2. Main Open-Air Chamber Amphitheater + Floating Controls + Sculptural Score
            ScrollView(.vertical, showsIndicators: true) {
                VStack(spacing: 12) {
                    // Hero Sculptural Chamber Amphitheater
                    chamberAmphitheaterStage(palette: p, arch: arch)
                        .padding(.horizontal, 16)

                    // Centered Floating Stage Action Strip
                    ensembleStageToolbar(palette: p, arch: arch)
                        .padding(.horizontal, 16)

                    // Architectural 8-Bar Harmonic Horizon Rail (Compassos C1–C8)
                    modulationHorizonRail(palette: p, arch: arch)
                        .padding(.horizontal, 16)

                    if ui.tracks.isEmpty {
                        openChamberInvitationPanel(palette: p, arch: arch)
                            .padding(.horizontal, 16)
                            .padding(.bottom, 24)
                    } else {
                        // Sculptural Voice Lanes (Partitura Escultórica ou Grade Tátil)
                        ensembleVoiceLanes(palette: p, arch: arch)
                            .padding(.horizontal, 16)

                        // Subtle Open-Add Footer Strip
                        openAddFooterStrip(palette: p, arch: arch)
                            .padding(.horizontal, 16)
                            .padding(.bottom, 24)
                    }
                }
            }
        }
        .onAppear {
            ui.syncOpenChamberScale(
                maqamId: state.currentMaqam.id,
                maqamName: state.currentMaqam.name,
                rootQ: state.rootQ,
                rootLabel: state.currentRoot.label
            )
        }
        .onDisappear {
            ui.stop()
        }
    }

    // MARK: - 4-Segment Command Capsule Popovers

    @ViewBuilder
    private func ensemblePopoverContent(index: Int, palette p: SayrPalette) -> some View {
        switch index {
        case 0: // Câmara & Repertório
            VStack(alignment: .leading, spacing: 12) {
                SayrPopoverField("Câmara Livre (Sem Instrumentos Obrigatórios)", palette: p) {
                    Button {
                        ui.loadOpenChamber(
                            maqamId: state.currentMaqam.id,
                            maqamName: state.currentMaqam.name,
                            rootQ: state.rootQ,
                            rootLabel: state.currentRoot.label
                        )
                        state.whisper("Câmara Livre pronta — escolha seus instrumentos")
                        capsule.close()
                    } label: {
                        HStack(spacing: 10) {
                            Image(systemName: "sparkles")
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundStyle(p.brass)
                            VStack(alignment: .leading, spacing: 2) {
                                Text("Nova Câmara Livre (Em Branco)")
                                    .font(.system(size: 11.5, weight: .bold))
                                    .foregroundStyle(p.ink)
                                Text("Monte seu próprio conjunto com qualquer instrumento da suíte")
                                    .font(.system(size: 10))
                                    .foregroundStyle(p.muted)
                            }
                            Spacer()
                            if ui.selectedPresetId == "open_chamber" {
                                Circle().fill(p.brass).frame(width: 7, height: 7)
                            }
                        }
                        .padding(.horizontal, 11)
                        .padding(.vertical, 9)
                        .background(
                            RoundedRectangle(cornerRadius: 10, style: .continuous)
                                .fill(p.brass.opacity(p.isLight ? 0.12 : 0.16))
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 10, style: .continuous)
                                .stroke(p.brass.opacity(0.45), lineWidth: 0.95)
                        )
                    }
                    .buttonStyle(.plain)
                }

                SayrPopoverField("Arranjos de Câmara Curados (Referência)", palette: p) {
                    VStack(spacing: 6) {
                        ForEach(TakhtArrangementPreset.builtInPresets) { preset in
                            let isSelected = ui.selectedPresetId == preset.id
                            Button {
                                ui.loadPreset(preset)
                                state.bpm = preset.bpm
                                state.whisper("Sayr Ensemble: \(preset.title)")
                                capsule.close()
                            } label: {
                                HStack(spacing: 10) {
                                    Circle()
                                        .fill(isSelected ? p.brass : p.muted.opacity(0.35))
                                        .frame(width: 7.5, height: 7.5)
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(preset.title)
                                            .font(.system(size: 11.5, weight: isSelected ? .bold : .semibold))
                                            .foregroundStyle(isSelected ? p.brass : p.ink)
                                        Text(preset.subtitle)
                                            .font(.system(size: 10))
                                            .foregroundStyle(p.muted)
                                            .lineLimit(2)
                                    }
                                    Spacer()
                                    Text("\(preset.tracks.count) vozes · \(preset.bpm) BPM")
                                        .font(.system(size: 9.2, weight: .bold, design: .monospaced))
                                        .foregroundStyle(p.muted)
                                }
                                .padding(.horizontal, 10)
                                .padding(.vertical, 8)
                                .background(
                                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                                        .fill(isSelected ? p.brass.opacity(p.isLight ? 0.14 : 0.18) : p.control.opacity(0.55))
                                )
                                .overlay(
                                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                                        .stroke(isSelected ? p.brass.opacity(0.55) : p.line.opacity(0.35), lineWidth: 0.9)
                                )
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }

                if !ui.tracks.isEmpty {
                    SayrPopoverField("Ações da Partitura", palette: p) {
                        HStack(spacing: 8) {
                            SayrPopoverChip("Limpar Notas das Vozes", isActive: false, palette: p, accent: p.micro) {
                                ui.clearAllTracks()
                                state.whisper("Notas limpas — clique nas pistas para compor")
                            }
                        }
                    }
                }
            }

        case 1: // Modulação por Compasso
            VStack(alignment: .leading, spacing: 12) {
                SayrPopoverField("Compasso Selecionado (C1–C8)", palette: p) {
                    HStack(spacing: 5) {
                        ForEach(ui.bars.indices, id: \.self) { idx in
                            let sel = idx == ui.selectedBarIndex
                            SayrPopoverChip("C\(idx + 1)", isActive: sel, palette: p) {
                                ui.selectedBarIndex = idx
                            }
                        }
                    }
                }

                if ui.bars.indices.contains(ui.selectedBarIndex) {
                    let bar = ui.bars[ui.selectedBarIndex]
                    HStack(spacing: 12) {
                        SayrPopoverField("Modo / Escala (C\(ui.selectedBarIndex + 1))", palette: p) {
                            Picker("Modo", selection: Binding(
                                get: { bar.maqamId },
                                set: { newId in
                                    ui.bars[ui.selectedBarIndex].maqamId = newId
                                    let mName = state.allMaqamat.first(where: { $0.id == newId })?.name ?? newId.capitalized
                                    let rName = MicrotonalTheory.pitchClassLabel(forQuarterTone: ui.bars[ui.selectedBarIndex].rootQ)
                                    ui.bars[ui.selectedBarIndex].label = "\(mName) \(rName)"
                                }
                            )) {
                                ForEach(state.allMaqamat) { m in
                                    Text(m.name).tag(m.id)
                                }
                            }
                            .labelsHidden()
                            .pickerStyle(.menu)
                            .frame(maxWidth: .infinity, alignment: .leading)
                        }

                        SayrPopoverField("Tônica (C\(ui.selectedBarIndex + 1))", palette: p) {
                            Picker("Tônica", selection: Binding(
                                get: { bar.rootQ },
                                set: { newRoot in
                                    ui.bars[ui.selectedBarIndex].rootQ = newRoot
                                    let mName = state.allMaqamat.first(where: { $0.id == ui.bars[ui.selectedBarIndex].maqamId })?.name ?? "Modal"
                                    let rName = MicrotonalTheory.pitchClassLabel(forQuarterTone: newRoot)
                                    ui.bars[ui.selectedBarIndex].label = "\(mName) \(rName)"
                                }
                            )) {
                                ForEach(MicrotonalTheory.roots) { root in
                                    Text(root.label).tag(root.id)
                                }
                            }
                            .labelsHidden()
                            .pickerStyle(.menu)
                            .frame(maxWidth: .infinity, alignment: .leading)
                        }
                    }
                }

                SayrPopoverField("Sincronizar com o Estúdio Atual", palette: p) {
                    HStack(spacing: 8) {
                        SayrPopoverChip("Aplicar \(state.currentMaqam.name) \(state.currentRoot.label) a C\(ui.selectedBarIndex + 1)", isActive: false, palette: p) {
                            guard ui.bars.indices.contains(ui.selectedBarIndex) else { return }
                            ui.bars[ui.selectedBarIndex].maqamId = state.currentMaqam.id
                            ui.bars[ui.selectedBarIndex].rootQ = state.rootQ
                            ui.bars[ui.selectedBarIndex].label = "\(state.currentMaqam.name) \(state.currentRoot.label)"
                        }
                        SayrPopoverChip("Aplicar a Todos (C1–C8)", isActive: false, palette: p, accent: p.accentBlue) {
                            for idx in ui.bars.indices {
                                ui.bars[idx].maqamId = state.currentMaqam.id
                                ui.bars[idx].rootQ = state.rootQ
                                ui.bars[idx].label = "\(state.currentMaqam.name) \(state.currentRoot.label)"
                            }
                            state.whisper("8 compassos alinhados em \(state.currentMaqam.name) \(state.currentRoot.label)")
                        }
                    }
                }
            }

        case 2: // Instrumentação Aberta (Adicionar / Mixar / Remover)
            VStack(alignment: .leading, spacing: 10) {
                instrumentPickerBody(palette: p, compact: true)
            }

        default: // Andamento & Exportação
            VStack(alignment: .leading, spacing: 12) {
                SayrPopoverField("Andamento do Ensemble (\(state.bpm) BPM)", palette: p) {
                    Slider(
                        value: Binding(
                            get: { Double(state.bpm) },
                            set: {
                                state.bpm = Int($0.rounded())
                                if ui.isPlaying { restartPlaybackTimer() }
                            }
                        ),
                        in: 48...180,
                        step: 1
                    )
                    .tint(p.brass)
                }

                SayrPopoverField("Notação & Visualização", palette: p) {
                    HStack(spacing: 8) {
                        SayrPopoverChip("Partitura Escultórica", isActive: ui.scoreViewMode == .sculpturalScore, palette: p) {
                            ui.scoreViewMode = .sculpturalScore
                        }
                        SayrPopoverChip("Grade Tátil", isActive: ui.scoreViewMode == .tactileGrid, palette: p) {
                            ui.scoreViewMode = .tactileGrid
                        }
                    }
                    HStack(spacing: 8) {
                        SayrPopoverChip("Nomes das Notas", isActive: ui.showNoteNames, palette: p) {
                            ui.showNoteNames = true
                        }
                        SayrPopoverChip("Graus da Escala (1–7)", isActive: !ui.showNoteNames, palette: p) {
                            ui.showNoteNames = false
                        }
                    }
                }

                SayrPopoverField("Exportação & Estúdio", palette: p) {
                    HStack(spacing: 8) {
                        SayrPopoverChip("Exportar MusicXML 4.0", isActive: false, palette: p) {
                            capsule.close()
                            exportEnsembleMusicXML()
                        }
                        SayrPopoverChip("Abrir Mixer DSP", isActive: state.mixerSheetOpen, palette: p, accent: p.accentBlue) {
                            capsule.close()
                            state.mixerSheetOpen = true
                        }
                    }
                }
            }
        }
    }

    // MARK: - 1. Hero Open-Air Sculptural Chamber Amphitheater

    private func chamberAmphitheaterStage(palette p: SayrPalette, arch: SayrArchitecture) -> some View {
        let activeBarIdx = ui.currentStep >= 0 ? min(ui.bars.count - 1, ui.currentStep / 4) : ui.selectedBarIndex
        let activeBar = ui.bars.indices.contains(activeBarIdx) ? ui.bars[activeBarIdx] : nil
        let stageEnergy = min(1.0, max(Double(state.telemetry.rmsLevel) * 2.4, ui.isPlaying ? 0.36 : 0.10))

        return GeometryReader { geo in
            ZStack {
                // 1. Ambient Metal Dream-Matter / Harmonic Field Backdrop (Zero harsh walls)
                if SayrMetalRuntime.shared.isHarmonicFieldAvailable {
                    SayrDreamFieldMetalView(
                        atmosphere: state.soundBodyAtmosphere,
                        nodalOverlay: state.showHarmonicNodesOverlay,
                        normalizedFocus: CGPoint(x: 0.5, y: 0.62),
                        energy: stageEnergy,
                        palette: p
                    )
                    .allowsHitTesting(false)
                } else if SayrMetalRuntime.shared.isDreamMatterAvailable {
                    SayrDreamMatterMetalView(
                        normalizedFocus: CGPoint(x: 0.5, y: 0.62),
                        energy: stageEnergy,
                        palette: p
                    )
                    .allowsHitTesting(false)
                } else {
                    Ellipse()
                        .fill(
                            RadialGradient(
                                colors: [p.brass.opacity(p.isLight ? 0.12 : 0.20), p.stageSpot.opacity(0.24), Color.clear],
                                center: UnitPoint(x: 0.5, y: 0.65),
                                startRadius: 16,
                                endRadius: max(geo.size.width, geo.size.height) * 0.58
                            )
                        )
                        .allowsHitTesting(false)
                }

                // 2. 60fps Sculptural Chamber Amphitheater, 16-Theme Sacred Art & Spatial Voice Medallions
                TimelineView(.animation(minimumInterval: ui.isPlaying ? (1.0 / 60.0) : (1.0 / 20.0))) { timeline in
                    let now = timeline.date.timeIntervalSinceReferenceDate
                    Canvas { ctx, size in
                        drawChamberAmphitheater(ctx: &ctx, size: size, now: now, palette: p, activeBar: activeBar)
                    }
                    .drawingGroup()
                    .contentShape(Rectangle())
                    .onTapGesture { location in
                        handleAmphitheaterTap(at: location, in: geo.size)
                    }
                }

                // 3. Floating Editorial Atelier Header & Quick Actions
                VStack {
                    HStack(alignment: .top) {
                        VStack(alignment: .leading, spacing: 3) {
                            HStack(spacing: 6) {
                                Text("SAYR ENSEMBLE")
                                    .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                                    .tracking(2.2)
                                    .foregroundStyle(p.brass)
                                Text("·")
                                    .foregroundStyle(p.muted.opacity(0.6))
                                Text(ui.tracks.isEmpty ? "CÂMARA ABERTA" : "\(ui.tracks.count) \(ui.tracks.count == 1 ? "INSTRUMENTO" : "INSTRUMENTOS")")
                                    .font(.system(size: 9.0, weight: .semibold, design: .monospaced))
                                    .tracking(1.2)
                                    .foregroundStyle(p.muted)
                            }
                            Text(ui.activePresetTitle)
                                .font(.system(size: 16, weight: .semibold, design: .serif))
                                .foregroundStyle(p.ink)
                        }

                        Spacer()

                        HStack(spacing: 8) {
                            if let bar = activeBar {
                                HStack(spacing: 6) {
                                    Circle()
                                        .fill(ui.isPlaying ? p.statusOk : p.brass.opacity(0.75))
                                        .frame(width: 6.5, height: 6.5)
                                    Text("C\(activeBarIdx + 1)/8 · \(bar.label)")
                                        .font(.system(size: 10.5, weight: .semibold, design: .monospaced))
                                        .foregroundStyle(p.ink)
                                }
                                .padding(.horizontal, 11)
                                .padding(.vertical, 5.5)
                                .sayrSmokeGlass(
                                    palette: p,
                                    cornerRadius: 999,
                                    material: .hudWindow,
                                    tintOpacity: p.isLight ? 0.68 : 0.50,
                                    borderAccent: p.brass.opacity(0.42),
                                    shadowRadius: 8
                                )
                            }

                            Button {
                                ui.instrumentPickerOpen = true
                            } label: {
                                HStack(spacing: 5) {
                                    Image(systemName: "plus")
                                        .font(.system(size: 10, weight: .bold))
                                    Text("Instrumento")
                                        .font(.system(size: 10.5, weight: .bold))
                                }
                                .foregroundStyle(p.ground)
                                .padding(.horizontal, 11)
                                .padding(.vertical, 5.5)
                                .background(Capsule().fill(p.brass))
                                .shadow(color: p.brass.opacity(0.32), radius: 8, y: 2)
                            }
                            .buttonStyle(.plain)
                            .disabled(ui.tracks.count >= 8)
                            .opacity(ui.tracks.count >= 8 ? 0.45 : 1.0)
                        }
                    }
                    .padding(.horizontal, 18)
                    .padding(.top, 13)

                    Spacer()

                    // Subtle bottom whisper caption on the stage
                    HStack {
                        if let hover = ui.hoveredTarget,
                           let tr = ui.tracks.first(where: { $0.id == hover.trackId }) {
                            let info = hoverTelemetryText(track: tr, stepIndex: hover.stepIndex, degree: hover.degree)
                            SayrHoverNoteTooltip(text: info, palette: p, arch: arch)
                                .transition(.opacity)
                        } else if ui.tracks.isEmpty {
                            Text("Escolha instrumentos livremente para montar sua câmara acústica 24-TET")
                                .font(.system(size: 11, design: .serif))
                                .italic()
                                .foregroundStyle(p.muted.opacity(0.85))
                        } else {
                            Text("Toque nos medalhões do anfiteatro para audicionar · Clique nas pautas para esculpir notas")
                                .font(.system(size: 10.2))
                                .foregroundStyle(p.muted.opacity(0.75))
                        }
                    }
                    .padding(.bottom, 10)
                }
            }
        }
        .frame(height: 222)
        .clipped()
        .sayrStageWell(palette: p, arch: arch)
    }

    private func amphitheaterVoicePositions(in size: CGSize) -> [CGPoint] {
        let count = ui.tracks.count
        guard count > 0 else { return [] }
        let cx = size.width * 0.5
        let cy = size.height * 0.78
        let rx = min(size.width * 0.40, 380.0)
        let ry = min(size.height * 0.52, 108.0)

        return ui.tracks.enumerated().map { idx, tr in
            // Blend spatial pan with even arc spread so overlapping pan=0 tracks still breathe cleanly
            let evenNorm: Double = count == 1 ? 0.0 : (-1.0 + 2.0 * (Double(idx) / Double(count - 1)))
            let blendedNorm = max(-0.96, min(0.96, tr.pan * 0.55 + evenNorm * 0.45))
            // Map -1..+1 to -0.84*pi .. -0.16*pi (open acoustic semicircle)
            let ang = -0.50 * .pi + blendedNorm * (0.35 * .pi)
            return CGPoint(
                x: cx + CGFloat(cos(ang)) * rx,
                y: cy + CGFloat(sin(ang)) * ry
            )
        }
    }

    private func drawChamberAmphitheater(
        ctx: inout GraphicsContext,
        size: CGSize,
        now: TimeInterval,
        palette p: SayrPalette,
        activeBar: TakhtBarIntiqal?
    ) {
        let focal = CGPoint(x: size.width * 0.5, y: size.height * 0.76)
        let rxOuter = min(size.width * 0.42, 405.0)
        let ryOuter = min(size.height * 0.56, 118.0)

        // 1. 16-Theme Sacred / Architectural Chamber Backdrop
        drawEnsembleThemeArt(ctx: &ctx, center: focal, rx: rxOuter, ry: ryOuter, palette: p, now: now)

        // 2. Concentric Perspective Acoustic Floor Arcs (Listening Amphitheater)
        for ring in 1...3 {
            let frac = CGFloat(ring) / 3.0
            let rx = rxOuter * frac
            let ry = ryOuter * frac
            var arc = Path()
            arc.addArc(
                center: focal,
                radius: 1.0,
                startAngle: .degrees(192),
                endAngle: .degrees(348),
                clockwise: false
            )
            let scaled = arc.applying(
                CGAffineTransform(translationX: focal.x, y: focal.y)
                    .scaledBy(x: rx, y: ry)
                    .translatedBy(x: -focal.x, y: -focal.y)
            )
            ctx.stroke(
                scaled,
                with: .color(p.brass.opacity(ring == 3 ? (p.isLight ? 0.30 : 0.34) : (p.isLight ? 0.14 : 0.18))),
                style: ring == 2 ? StrokeStyle(lineWidth: 1.0, dash: [4, 5]) : StrokeStyle(lineWidth: ring == 3 ? 1.3 : 0.9)
            )
        }

        // Subtle radial compass ticks along outer amphitheater rim
        for tick in 0...12 {
            let norm = -1.0 + 2.0 * (Double(tick) / 12.0)
            let ang = -0.5 * .pi + norm * (0.42 * .pi)
            let isCard = (tick % 3 == 0)
            let r1: CGFloat = isCard ? 0.94 : 0.97
            let r2: CGFloat = 1.02
            var seg = Path()
            seg.move(to: CGPoint(x: focal.x + CGFloat(cos(ang)) * rxOuter * r1, y: focal.y + CGFloat(sin(ang)) * ryOuter * r1))
            seg.addLine(to: CGPoint(x: focal.x + CGFloat(cos(ang)) * rxOuter * r2, y: focal.y + CGFloat(sin(ang)) * ryOuter * r2))
            ctx.stroke(seg, with: .color(isCard ? p.brass.opacity(0.50) : p.line.opacity(0.32)), lineWidth: isCard ? 1.4 : 0.8)
        }

        // 3. Central Modal Compass Rose + 60fps Orbital Playhead Arc
        let coreR: CGFloat = ui.tracks.isEmpty ? 30.0 : 24.0
        let breathe = CGFloat(sin(now * (ui.isPlaying ? 3.2 : 1.1))) * 2.2
        ctx.fill(
            Path(ellipseIn: CGRect(x: focal.x - (coreR * 2.4 + breathe), y: focal.y - (coreR * 2.4 + breathe), width: (coreR * 2.4 + breathe) * 2, height: (coreR * 2.4 + breathe) * 2)),
            with: .radialGradient(
                Gradient(colors: [p.brass.opacity(ui.isPlaying ? 0.30 : 0.18), p.luthier.rootGem.opacity(0.06), Color.clear]),
                center: focal,
                startRadius: 4,
                endRadius: coreR * 2.4 + breathe
            )
        )

        // Outer engraved brass ring
        let coreRect = CGRect(x: focal.x - coreR, y: focal.y - coreR, width: coreR * 2, height: coreR * 2)
        ctx.fill(
            Path(ellipseIn: coreRect),
            with: .radialGradient(
                Gradient(colors: [p.elevated.opacity(0.94), p.ground.opacity(0.92)]),
                center: CGPoint(x: focal.x - 5, y: focal.y - 6),
                startRadius: 2,
                endRadius: coreR * 1.2
            )
        )
        ctx.stroke(Path(ellipseIn: coreRect), with: .color(p.brass.opacity(0.62)), lineWidth: 1.4)

        // Scale degree constellation dots around the central modal compass rose
        if let bar = activeBar,
           let maqam = state.allMaqamat.first(where: { $0.id == bar.maqamId }) {
            let steps = maqam.steps24.isEmpty ? [0, 4, 7, 10, 14, 18, 21] : maqam.steps24
            for relQ in steps {
                let ang = (Double(relQ) / 24.0) * 2.0 * .pi - .pi * 0.5
                let dx = focal.x + CGFloat(cos(ang)) * (coreR + 5.5)
                let dy = focal.y + CGFloat(sin(ang)) * (coreR + 5.5)
                let isRoot = (relQ == 0)
                let isMicro = (relQ % 2 != 0)
                let dotR: CGFloat = isRoot ? 3.2 : (isMicro ? 2.6 : 2.0)
                let col = isRoot ? p.luthier.rootGem : (isMicro ? p.micro : p.brass.opacity(0.75))
                ctx.fill(Path(ellipseIn: CGRect(x: dx - dotR, y: dy - dotR, width: dotR * 2, height: dotR * 2)), with: .color(col))
            }
        }

        // Smooth continuous 60fps orbital playhead progress arc
        if ui.currentStep >= 0 {
            let stepDuration = (60.0 / Double(max(40, state.bpm))) * 0.5
            let stepAge = max(0, min(stepDuration, now - ui.lastStepTimestamp))
            let smoothStep = (Double(ui.currentStep) + (stepAge / max(0.05, stepDuration))) / 32.0
            var prog = Path()
            prog.addArc(
                center: focal,
                radius: coreR,
                startAngle: .degrees(-90),
                endAngle: .degrees(-90 + min(1.0, smoothStep) * 360.0),
                clockwise: false
            )
            ctx.stroke(prog, with: .color(p.brass), style: StrokeStyle(lineWidth: 2.8, lineCap: .round))
        }

        // Central compass label
        let centerTop = ui.currentStep >= 0 ? "C\((ui.currentStep / 4) + 1)" : "24"
        let centerSub = ui.currentStep >= 0 ? "\((ui.currentStep % 4) + 1)/4" : "TET"
        ctx.draw(
            Text(centerTop)
                .font(.system(size: 11.5, weight: .bold, design: .serif))
                .foregroundStyle(p.ink),
            at: CGPoint(x: focal.x, y: focal.y - 4.5)
        )
        ctx.draw(
            Text(centerSub)
                .font(.system(size: 7.5, weight: .bold, design: .monospaced))
                .foregroundStyle(p.brass),
            at: CGPoint(x: focal.x, y: focal.y + 7.5)
        )

        // 4. Spatial Instrument Medallions & Luminous Acoustic Filaments
        let positions = amphitheaterVoicePositions(in: size)
        let hasSolo = ui.tracks.contains(where: { $0.solo })

        for (idx, tr) in ui.tracks.enumerated() where idx < positions.count {
            let pt = positions[idx]
            let accent = familyAccentColor(for: tr.family, palette: p)
            let isAudible = !tr.muted && (!hasSolo || tr.solo)
            let isHovered = (ui.hoveredTrackId == tr.id)
            let lastHit = ui.voiceHitTimestamps[tr.id] ?? 0
            let dt = now - lastHit
            let hitEnergy = (dt >= 0 && dt < 0.72) ? max(0.0, 1.0 - dt / 0.72) : 0.0
            let elastic = (dt >= 0 && dt < 0.36)
                ? SayrVisualPhysics.elasticHitScale(age: dt, duration: 0.36, peakBoost: 0.22)
                : 1.0

            // Curved silk acoustic filament connecting medallion to focal rose
            var filament = Path()
            filament.move(to: pt)
            let ctrl = CGPoint(x: (pt.x + focal.x) * 0.5, y: min(pt.y, focal.y) + 18)
            filament.addQuadCurve(to: focal, control: ctrl)
            ctx.stroke(
                filament,
                with: .linearGradient(
                    Gradient(colors: [
                        accent.opacity(isAudible ? (0.24 + hitEnergy * 0.68) : 0.07),
                        p.brass.opacity(isAudible ? (0.14 + hitEnergy * 0.50) : 0.04)
                    ]),
                    startPoint: pt,
                    endPoint: focal
                ),
                style: StrokeStyle(lineWidth: isAudible ? (1.2 + CGFloat(hitEnergy) * 2.4) : 0.8, lineCap: .round)
            )

            // Dual expanding acoustic shockwaves on note trigger
            if hitEnergy > 0.02 && isAudible {
                let t = CGFloat(1.0 - hitEnergy)
                let rWave1 = 20.0 + t * 28.0
                ctx.stroke(
                    Path(ellipseIn: CGRect(x: pt.x - rWave1, y: pt.y - rWave1, width: rWave1 * 2, height: rWave1 * 2)),
                    with: .color(accent.opacity(hitEnergy * 0.80)),
                    lineWidth: 2.0 * (1.0 - t * 0.45)
                )
                if t > 0.16 {
                    let t2 = (t - 0.16) / 0.84
                    let rWave2 = 18.0 + t2 * 18.0
                    ctx.stroke(
                        Path(ellipseIn: CGRect(x: pt.x - rWave2, y: pt.y - rWave2, width: rWave2 * 2, height: rWave2 * 2)),
                        with: .color(p.luthier.sadaf.opacity(Double(1.0 - t2) * 0.48)),
                        lineWidth: 1.1
                    )
                }
            }

            // Grounded contact shadow beneath medallion
            let baseR: CGFloat = (isHovered ? 19.5 : 17.5) * elastic
            ctx.fill(
                Path(ellipseIn: CGRect(x: pt.x - baseR + 1.5, y: pt.y - baseR + 3.5, width: baseR * 2, height: baseR * 2)),
                with: .radialGradient(
                    Gradient(colors: [Color.black.opacity(0.42), Color.clear]),
                    center: CGPoint(x: pt.x + 1.5, y: pt.y + 3.5),
                    startRadius: baseR * 0.2,
                    endRadius: baseR
                )
            )

            // Sculpted Atelier Medallion Body
            let mRect = CGRect(x: pt.x - baseR, y: pt.y - baseR, width: baseR * 2, height: baseR * 2)
            ctx.fill(
                Path(ellipseIn: mRect),
                with: .radialGradient(
                    Gradient(colors: [
                        isAudible ? accent.opacity(0.95) : p.control.opacity(0.80),
                        isAudible ? p.luthier.ebonyDark.opacity(0.90) : p.ground.opacity(0.90)
                    ]),
                    center: CGPoint(x: pt.x - baseR * 0.28, y: pt.y - baseR * 0.30),
                    startRadius: 1.5,
                    endRadius: baseR * 1.25
                )
            )
            // Outer rosette metallic bezel
            ctx.stroke(
                Path(ellipseIn: mRect),
                with: .color(tr.solo ? p.brass : (isAudible ? p.luthier.rosetteRing.opacity(0.92) : p.line.opacity(0.45))),
                lineWidth: tr.solo ? 2.4 : (isHovered ? 2.0 : 1.45)
            )
            // Inner engraved pearl ring
            let innerR = baseR * 0.78
            ctx.stroke(
                Path(ellipseIn: CGRect(x: pt.x - innerR, y: pt.y - innerR, width: innerR * 2, height: innerR * 2)),
                with: .color(Color.white.opacity(isAudible ? 0.28 : 0.10)),
                lineWidth: 0.75
            )

            // Sculpted Family Vector Emblem inside medallion
            drawFamilyEmblem(
                ctx: &ctx,
                family: tr.family,
                center: pt,
                radius: baseR * 0.48,
                color: isAudible ? Color(hex: 0xFFFDF8) : p.muted
            )

            // Crisp Instrument Name Pill beneath medallion
            ctx.draw(
                Text(tr.displayName)
                    .font(.system(size: 10.0, weight: isAudible ? .semibold : .regular))
                    .foregroundStyle(isAudible ? p.ink.opacity(0.92) : p.muted.opacity(0.55)),
                at: CGPoint(x: pt.x, y: pt.y + baseR + 12.0)
            )
        }
    }

    private func drawEnsembleThemeArt(
        ctx: inout GraphicsContext,
        center: CGPoint,
        rx: CGFloat,
        ry: CGFloat,
        palette p: SayrPalette,
        now: TimeInterval
    ) {
        let rot = now * (ui.isPlaying ? 0.16 : 0.04)
        let strokeA = p.brass.opacity(p.isLight ? 0.16 : 0.20)
        let strokeB = p.accentBlue.opacity(p.isLight ? 0.12 : 0.16)

        switch p.id {
        case "damascus_oud", "baghdad_cedar", "andalus_sand":
            // Rub el Hizb octagram star behind focal rose
            let star = SayrFretboardCanvasHelpers.octagramPath(center: center, outerR: 72, innerR: 52)
            ctx.stroke(star, with: .color(strokeA), lineWidth: 1.0)
        case "isfahan_lapis", "samarqand_teal":
            // Persian Girih 10-pointed rosette
            var star = Path()
            for i in 0..<20 {
                let a = rot + Double(i) * (.pi / 10.0)
                let r: CGFloat = (i % 2 == 0) ? 76 : 56
                let pt = CGPoint(x: center.x + CGFloat(cos(a)) * r, y: center.y + CGFloat(sin(a)) * r)
                if i == 0 { star.move(to: pt) } else { star.addLine(to: pt) }
            }
            star.closeSubpath()
            ctx.stroke(star, with: .color(strokeB), lineWidth: 1.1)
        case "chiaroscuro", "kufic_linen", "cordoba_stone", "levant_marble":
            // Kufic precision architectural axes
            var axes = Path()
            axes.move(to: CGPoint(x: center.x - rx, y: center.y))
            axes.addLine(to: CGPoint(x: center.x + rx, y: center.y))
            axes.move(to: CGPoint(x: center.x, y: center.y - ry * 1.1))
            axes.addLine(to: CGPoint(x: center.x, y: center.y + 24))
            ctx.stroke(axes, with: .color(p.ink.opacity(0.08)), lineWidth: 0.9)
        case "bosphorus_day", "nile_papyrus":
            // Sinusoidal water-wave acoustic resonance ribbon
            var wave = Path()
            let steps = 64
            for i in 0...steps {
                let t = Double(i) / Double(steps)
                let x = center.x - rx + CGFloat(t) * rx * 2
                let y = center.y - 34 + CGFloat(sin(t * .pi * 6 + now * (ui.isPlaying ? 3.2 : 1.0))) * 6.0
                if i == 0 { wave.move(to: CGPoint(x: x, y: y)) } else { wave.addLine(to: CGPoint(x: x, y: y)) }
            }
            ctx.stroke(wave, with: .color(strokeB), lineWidth: 1.1)
        default:
            // Shamsa 12-lobe filigree ring
            var shamsa = Path()
            for i in 0..<24 {
                let a = rot + Double(i) * (.pi / 12.0)
                let r: CGFloat = (i % 2 == 0) ? 74 : 62
                let pt = CGPoint(x: center.x + CGFloat(cos(a)) * r, y: center.y + CGFloat(sin(a)) * r)
                if i == 0 { shamsa.move(to: pt) } else { shamsa.addLine(to: pt) }
            }
            shamsa.closeSubpath()
            ctx.stroke(shamsa, with: .color(strokeA), lineWidth: 1.0)
        }
    }

    private func drawFamilyEmblem(
        ctx: inout GraphicsContext,
        family: EnsembleInstrumentFamily,
        center: CGPoint,
        radius r: CGFloat,
        color: Color
    ) {
        let style = StrokeStyle(lineWidth: 1.45, lineCap: .round, lineJoin: .round)
        switch family {
        case .plucked:
            // Minimalist Oud pear body + diagonal neck
            var body = Path()
            body.addEllipse(in: CGRect(x: center.x - r * 0.72, y: center.y - r * 0.15, width: r * 1.1, height: r * 0.95))
            ctx.stroke(body, with: .color(color), style: style)
            var neck = Path()
            neck.move(to: CGPoint(x: center.x + r * 0.22, y: center.y - r * 0.05))
            neck.addLine(to: CGPoint(x: center.x + r * 0.85, y: center.y - r * 0.78))
            ctx.stroke(neck, with: .color(color), style: style)

        case .bass:
            // Minimalist Bass Clef curve + 2 focus dots
            var clef = Path()
            clef.move(to: CGPoint(x: center.x - r * 0.55, y: center.y - r * 0.25))
            clef.addCurve(
                to: CGPoint(x: center.x - r * 0.45, y: center.y + r * 0.75),
                control1: CGPoint(x: center.x + r * 0.55, y: center.y - r * 0.85),
                control2: CGPoint(x: center.x + r * 0.45, y: center.y + r * 0.30)
            )
            ctx.stroke(clef, with: .color(color), style: style)
            ctx.fill(Path(ellipseIn: CGRect(x: center.x + r * 0.42, y: center.y - r * 0.42, width: 2.4, height: 2.4)), with: .color(color))
            ctx.fill(Path(ellipseIn: CGRect(x: center.x + r * 0.42, y: center.y + r * 0.05, width: 2.4, height: 2.4)), with: .color(color))

        case .windsAndVoice:
            // Diagonal reed flute + 2 breath holes
            var reed = Path()
            reed.move(to: CGPoint(x: center.x - r * 0.75, y: center.y + r * 0.65))
            reed.addLine(to: CGPoint(x: center.x + r * 0.75, y: center.y - r * 0.65))
            ctx.stroke(reed, with: .color(color), style: style)
            ctx.fill(Path(ellipseIn: CGRect(x: center.x - 1.5, y: center.y - 1.5, width: 3.0, height: 3.0)), with: .color(color))

        case .bowed:
            // Curved bow across vertical string
            var str = Path()
            str.move(to: CGPoint(x: center.x, y: center.y - r * 0.82))
            str.addLine(to: CGPoint(x: center.x, y: center.y + r * 0.82))
            ctx.stroke(str, with: .color(color.opacity(0.7)), style: StrokeStyle(lineWidth: 1.1, lineCap: .round))
            var bow = Path()
            bow.move(to: CGPoint(x: center.x - r * 0.82, y: center.y + r * 0.32))
            bow.addQuadCurve(to: CGPoint(x: center.x + r * 0.82, y: center.y - r * 0.32), control: CGPoint(x: center.x, y: center.y - r * 0.55))
            ctx.stroke(bow, with: .color(color), style: style)

        case .keysAndZithers:
            // Sculpted 3-key zither / keyboard motif
            let frame = Path(roundedRect: CGRect(x: center.x - r * 0.82, y: center.y - r * 0.55, width: r * 1.64, height: r * 1.10), cornerRadius: 2.0)
            ctx.stroke(frame, with: .color(color), style: style)
            var keys = Path()
            keys.move(to: CGPoint(x: center.x - r * 0.25, y: center.y - r * 0.55))
            keys.addLine(to: CGPoint(x: center.x - r * 0.25, y: center.y + r * 0.55))
            keys.move(to: CGPoint(x: center.x + r * 0.25, y: center.y - r * 0.55))
            keys.addLine(to: CGPoint(x: center.x + r * 0.25, y: center.y + r * 0.55))
            ctx.stroke(keys, with: .color(color), style: StrokeStyle(lineWidth: 1.1))

        case .percussion:
            // Concentric Iqa' percussion rosette
            ctx.stroke(Path(ellipseIn: CGRect(x: center.x - r * 0.72, y: center.y - r * 0.72, width: r * 1.44, height: r * 1.44)), with: .color(color), style: style)
            ctx.fill(Path(ellipseIn: CGRect(x: center.x - r * 0.26, y: center.y - r * 0.26, width: r * 0.52, height: r * 0.52)), with: .color(color))
        }
    }

    private func handleAmphitheaterTap(at location: CGPoint, in size: CGSize) {
        let positions = amphitheaterVoicePositions(in: size)
        for (idx, pt) in positions.enumerated() where idx < ui.tracks.count {
            if hypot(location.x - pt.x, location.y - pt.y) <= 24.0 {
                auditionTrack(ui.tracks[idx])
                return
            }
        }
    }

    // MARK: - 2. Centered Single-Row Floating Stage Toolbar

    private func ensembleStageToolbar(palette p: SayrPalette, arch: SayrArchitecture) -> some View {
        let strip = HStack(spacing: 7) {
            Button {
                if ui.tracks.isEmpty {
                    ui.instrumentPickerOpen = true
                } else {
                    togglePlayback()
                }
            } label: {
                HStack(spacing: 6) {
                    Image(systemName: ui.isPlaying ? "stop.fill" : "play.fill")
                        .font(.system(size: 10, weight: .bold))
                    Text(ui.isPlaying ? "Parar" : "Tocar Ensemble")
                        .font(.system(size: 11, weight: .bold))
                }
                .foregroundStyle(p.ground)
                .padding(.horizontal, 13)
                .padding(.vertical, 5.5)
                .background(Capsule().fill(ui.tracks.isEmpty ? p.muted.opacity(0.45) : (ui.isPlaying ? p.micro : p.statusOk)))
            }
            .buttonStyle(.plain)

            Button {
                ui.instrumentPickerOpen = true
            } label: {
                HStack(spacing: 5) {
                    Image(systemName: "plus.circle.fill")
                        .font(.system(size: 11, weight: .semibold))
                    Text("Instrumentos")
                        .font(.system(size: 10.5, weight: .bold))
                }
                .foregroundStyle(p.brass)
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .background(Capsule().fill(p.brass.opacity(0.15)))
                .overlay(Capsule().stroke(p.brass.opacity(0.45), lineWidth: 0.9))
            }
            .buttonStyle(.plain)
            .popover(isPresented: $ui.instrumentPickerOpen, arrowEdge: .bottom) {
                instrumentPickerBody(palette: p, compact: false)
                    .padding(16)
                    .frame(width: 560)
                    .background(p.panel)
                    .preferredColorScheme(p.isLight ? .light : .dark)
            }

            Divider().frame(height: 16).overlay(p.line)

            SayrStageToolbarPill(
                title: "Partitura",
                icon: "waveform.path",
                isActive: ui.scoreViewMode == .sculpturalScore,
                palette: p,
                arch: arch
            ) {
                withAnimation(.easeInOut(duration: 0.18)) { ui.scoreViewMode = .sculpturalScore }
            }

            SayrStageToolbarPill(
                title: "Grade",
                icon: "square.grid.3x2",
                isActive: ui.scoreViewMode == .tactileGrid,
                palette: p,
                arch: arch
            ) {
                withAnimation(.easeInOut(duration: 0.18)) { ui.scoreViewMode = .tactileGrid }
            }

            SayrStageToolbarPill(
                title: ui.showNoteNames ? "Notas" : "Graus",
                icon: "music.note",
                isActive: ui.showNoteNames,
                palette: p,
                arch: arch
            ) {
                ui.showNoteNames.toggle()
            }

            Divider().frame(height: 16).overlay(p.line)

            // Compact BPM Stepper
            HStack(spacing: 4) {
                Button {
                    state.bpm = max(48, state.bpm - 4)
                    if ui.isPlaying { restartPlaybackTimer() }
                } label: {
                    Image(systemName: "minus")
                        .font(.system(size: 9, weight: .bold))
                        .foregroundStyle(p.brass)
                        .frame(width: 20, height: 20)
                        .background(Circle().fill(p.control))
                }
                .buttonStyle(.plain)

                Text("\(state.bpm) BPM")
                    .font(.system(size: 10.5, weight: .bold, design: .monospaced))
                    .foregroundStyle(p.ink)
                    .frame(minWidth: 54)

                Button {
                    state.bpm = min(180, state.bpm + 4)
                    if ui.isPlaying { restartPlaybackTimer() }
                } label: {
                    Image(systemName: "plus")
                        .font(.system(size: 9, weight: .bold))
                        .foregroundStyle(p.brass)
                        .frame(width: 20, height: 20)
                        .background(Circle().fill(p.control))
                }
                .buttonStyle(.plain)
            }

            Divider().frame(height: 16).overlay(p.line)

            SayrStageToolbarPill(
                title: "MusicXML",
                icon: "square.and.arrow.up",
                isActive: false,
                accent: p.accentBlue,
                palette: p,
                arch: arch
            ) {
                exportEnsembleMusicXML()
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 6)
        .sayrSmokeGlass(
            palette: p,
            cornerRadius: 999,
            material: .hudWindow,
            tintOpacity: p.isLight ? 0.60 : 0.46,
            shadowRadius: 10
        )

        return ViewThatFits(in: .horizontal) {
            strip.frame(maxWidth: .infinity, alignment: .center)
            ScrollView(.horizontal, showsIndicators: false) {
                strip.padding(.horizontal, 8)
            }
        }
    }

    // MARK: - 3. Architectural 8-Bar Harmonic Horizon Rail (Compassos C1–C8)

    private func modulationHorizonRail(palette p: SayrPalette, arch: SayrArchitecture) -> some View {
        let activeBar = ui.currentStep >= 0 ? (ui.currentStep / 4) : -1
        return HStack(spacing: 10) {
            VStack(alignment: .leading, spacing: 2) {
                Text("HORIZONTE MODAL")
                    .font(.system(size: 8.8, weight: .bold, design: .monospaced))
                    .tracking(1.3)
                    .foregroundStyle(p.brass)
                Text("8 Compassos · Clique p/ modular")
                    .font(.system(size: 9.2))
                    .foregroundStyle(p.muted)
            }
            .frame(width: 204, alignment: .leading)

            HStack(spacing: 5) {
                ForEach(ui.bars.indices, id: \.self) { barIdx in
                    let bar = ui.bars[barIdx]
                    let isCurrent = (barIdx == activeBar)
                    let isSelected = (barIdx == ui.selectedBarIndex)
                    let isModulationPoint = barIdx > 0 && (
                        ui.bars[barIdx - 1].maqamId != bar.maqamId || ui.bars[barIdx - 1].rootQ != bar.rootQ
                    )

                    Menu {
                        ForEach(quickModulations, id: \.id) { mod in
                            Button("\(mod.name) em \(MicrotonalTheory.pitchClassLabel(forQuarterTone: bar.rootQ))") {
                                ui.bars[barIdx].maqamId = mod.id
                                ui.bars[barIdx].label = "\(mod.name) \(MicrotonalTheory.pitchClassLabel(forQuarterTone: bar.rootQ))"
                                ui.selectedBarIndex = barIdx
                            }
                        }
                        Divider()
                        Button("Usar Modo Atual (\(state.currentMaqam.name) \(state.currentRoot.label))") {
                            ui.bars[barIdx].maqamId = state.currentMaqam.id
                            ui.bars[barIdx].rootQ = state.rootQ
                            ui.bars[barIdx].label = "\(state.currentMaqam.name) \(state.currentRoot.label)"
                            ui.selectedBarIndex = barIdx
                        }
                    } label: {
                        VStack(spacing: 3) {
                            HStack(spacing: 4) {
                                if isModulationPoint {
                                    Text("✦")
                                        .font(.system(size: 8.5, weight: .bold))
                                        .foregroundStyle(isCurrent ? p.ground : p.micro)
                                }
                                Text("C\(barIdx + 1)")
                                    .font(.system(size: 8.5, weight: .bold, design: .monospaced))
                                    .foregroundStyle(isCurrent ? p.ground : p.brass)
                            }
                            Text(bar.label)
                                .font(.system(size: 9.8, weight: .semibold))
                                .foregroundStyle(isCurrent ? p.ground : p.ink)
                                .lineLimit(1)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 7)
                        .padding(.horizontal, 4)
                        .background(
                            RoundedRectangle(cornerRadius: arch.controlRadius, style: .continuous)
                                .fill(
                                    isCurrent
                                        ? p.brass
                                        : (isModulationPoint
                                            ? p.micro.opacity(p.isLight ? 0.11 : 0.14)
                                            : p.ink.opacity(p.isLight ? 0.040 : 0.060))
                                )
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: arch.controlRadius, style: .continuous)
                                .stroke(
                                    isCurrent
                                        ? p.brass
                                        : (isModulationPoint
                                            ? p.micro.opacity(0.45)
                                            : (isSelected ? p.brass.opacity(0.45) : p.line.opacity(0.28))),
                                    lineWidth: isCurrent ? 1.2 : 0.85
                                )
                        )
                    }
                    .menuStyle(.borderlessButton)
                }
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 9)
        .sayrSmokeGlass(
            palette: p,
            cornerRadius: arch.cardRadius,
            material: .hudWindow,
            tintOpacity: p.isLight ? 0.64 : 0.48
        )
    }

    // MARK: - 4. Open Chamber Invitation (Zero Mandatory Instruments)

    private func openChamberInvitationPanel(palette p: SayrPalette, arch: SayrArchitecture) -> some View {
        let quickTemplates = quickAddTemplateIds.compactMap { id in
            EnsembleVoiceTemplate.catalog.first { $0.id == id }
        }

        return VStack(spacing: 16) {
            VStack(spacing: 5) {
                Text("Monte Sua Câmara Acústica")
                    .font(.system(size: 16, weight: .semibold, design: .serif))
                    .foregroundStyle(p.ink)
                Text("Nenhum instrumento é imposto. Adicione livremente de 1 a 8 vozes entre 26 timbres acústicos 24-TET ou inicie por um arranjo curado.")
                    .font(.system(size: 11.5))
                    .foregroundStyle(p.muted)
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: 560)
            }

            // Quick-Add Sculptural Instrument Jewels
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 138), spacing: 8)], spacing: 8) {
                ForEach(quickTemplates) { tpl in
                    let accent = familyAccentColor(for: tpl.family, palette: p)
                    Button {
                        if let added = ui.addVoice(from: tpl) {
                            auditionTrack(added)
                            state.whisper("Adicionado à câmara: \(tpl.name)")
                        }
                    } label: {
                        HStack(spacing: 8) {
                            Image(systemName: tpl.family.sfSymbol)
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundStyle(accent)
                                .frame(width: 24, height: 24)
                                .background(Circle().fill(accent.opacity(0.15)))
                            VStack(alignment: .leading, spacing: 1) {
                                Text(tpl.name)
                                    .font(.system(size: 11, weight: .bold))
                                    .foregroundStyle(p.ink)
                                    .lineLimit(1)
                                Text(tpl.family.shortTitle)
                                    .font(.system(size: 9.2))
                                    .foregroundStyle(p.muted)
                                    .lineLimit(1)
                            }
                            Spacer(minLength: 2)
                            Image(systemName: "plus")
                                .font(.system(size: 9.5, weight: .bold))
                                .foregroundStyle(p.brass)
                        }
                        .padding(.horizontal, 10)
                        .padding(.vertical, 8)
                        .background(
                            RoundedRectangle(cornerRadius: arch.controlRadius + 2, style: .continuous)
                                .fill(p.elevated.opacity(p.isLight ? 0.78 : 0.62))
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: arch.controlRadius + 2, style: .continuous)
                                .stroke(accent.opacity(0.32), lineWidth: 0.9)
                        )
                    }
                    .buttonStyle(.plain)
                }

                // Full Catalog Trigger Card
                Button {
                    ui.instrumentPickerOpen = true
                } label: {
                    HStack(spacing: 8) {
                        Image(systemName: "square.grid.2x2")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(p.brass)
                            .frame(width: 24, height: 24)
                            .background(Circle().fill(p.brass.opacity(0.16)))
                        VStack(alignment: .leading, spacing: 1) {
                            Text("Catálogo Completo")
                                .font(.system(size: 11, weight: .bold))
                                .foregroundStyle(p.brass)
                                .lineLimit(1)
                            Text("26 instrumentos · 6 famílias")
                                .font(.system(size: 9.2))
                                .foregroundStyle(p.muted)
                                .lineLimit(1)
                        }
                        Spacer(minLength: 2)
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 8)
                    .background(
                        RoundedRectangle(cornerRadius: arch.controlRadius + 2, style: .continuous)
                            .fill(p.brass.opacity(p.isLight ? 0.12 : 0.14))
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: arch.controlRadius + 2, style: .continuous)
                            .stroke(p.brass.opacity(0.55), lineWidth: 1.0)
                    )
                }
                .buttonStyle(.plain)
            }

            // Optional Curated Reference Presets
            HStack(spacing: 8) {
                Text("OU EXPLORE UM ARRANJO CURADO:")
                    .font(.system(size: 8.8, weight: .bold, design: .monospaced))
                    .tracking(1.0)
                    .foregroundStyle(p.muted)
                ForEach(TakhtArrangementPreset.builtInPresets) { preset in
                    Button {
                        ui.loadPreset(preset)
                        state.bpm = preset.bpm
                        state.whisper("Arranjo carregado: \(preset.title)")
                    } label: {
                        Text(preset.title)
                            .font(.system(size: 10.2, weight: .semibold))
                            .foregroundStyle(p.ink.opacity(0.88))
                            .padding(.horizontal, 10)
                            .padding(.vertical, 5)
                            .background(Capsule().fill(p.control.opacity(0.75)))
                            .overlay(Capsule().stroke(p.line.opacity(0.45), lineWidth: 0.8))
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .padding(.horizontal, 22)
        .padding(.vertical, 22)
        .sayrSmokeGlass(
            palette: p,
            cornerRadius: arch.cardRadius + 4,
            material: .hudWindow,
            tintOpacity: p.isLight ? 0.66 : 0.48,
            borderAccent: p.brass.opacity(0.30)
        )
    }

    // MARK: - 5. Sculptural Voice Lanes (Partitura Escultórica & Grade Tátil)

    private func ensembleVoiceLanes(palette p: SayrPalette, arch: SayrArchitecture) -> some View {
        let hasSolo = ui.tracks.contains(where: { $0.solo })
        return VStack(spacing: 9) {
            ForEach(ui.tracks.indices, id: \.self) { tIdx in
                let track = ui.tracks[tIdx]
                let accent = familyAccentColor(for: track.family, palette: p)
                let isAudible = !track.muted && (!hasSolo || track.solo)

                HStack(spacing: 10) {
                    // Left Sculpted Voice Plate (204pt)
                    voiceHeaderPlate(
                        trackIndex: tIdx,
                        track: track,
                        accent: accent,
                        isAudible: isAudible,
                        palette: p,
                        arch: arch
                    )

                    // Right Composition Surface (Sculptural Melodic Contour Score OR Tactile Matrix)
                    if ui.scoreViewMode == .sculpturalScore {
                        sculpturalScoreLane(
                            trackIndex: tIdx,
                            track: track,
                            accent: accent,
                            isAudible: isAudible,
                            palette: p,
                            arch: arch
                        )
                    } else {
                        tactileGridLane(
                            trackIndex: tIdx,
                            track: track,
                            accent: accent,
                            isAudible: isAudible,
                            palette: p,
                            arch: arch
                        )
                    }
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 10)
                .sayrSmokeGlass(
                    palette: p,
                    cornerRadius: arch.cardRadius,
                    material: .hudWindow,
                    tintOpacity: p.isLight ? 0.64 : 0.48,
                    borderAccent: track.solo ? p.brass.opacity(0.60) : (ui.hoveredTrackId == track.id ? accent.opacity(0.45) : nil)
                )
                .onHover { hovering in
                    if hovering {
                        ui.hoveredTrackId = track.id
                    } else if ui.hoveredTrackId == track.id {
                        ui.hoveredTrackId = nil
                    }
                }
            }
        }
    }

    private func voiceHeaderPlate(
        trackIndex tIdx: Int,
        track: TakhtTrack,
        accent: Color,
        isAudible: Bool,
        palette p: SayrPalette,
        arch: SayrArchitecture
    ) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 6) {
                RoundedRectangle(cornerRadius: 2)
                    .fill(isAudible ? accent : p.muted.opacity(0.30))
                    .frame(width: 3.5, height: 18)

                // Clickable Instrument Swapper Menu (Any of 26 Instruments in-place!)
                Menu {
                    ForEach(EnsembleInstrumentFamily.allCases) { fam in
                        Menu(fam.title) {
                            ForEach(EnsembleVoiceTemplate.templates(in: fam)) { tpl in
                                Button(tpl.name) {
                                    ui.tracks[tIdx].role = tpl.role
                                    ui.tracks[tIdx].timbre = tpl.timbre
                                    ui.tracks[tIdx].customName = tpl.name
                                    auditionTrack(ui.tracks[tIdx])
                                }
                            }
                        }
                    }
                } label: {
                    VStack(alignment: .leading, spacing: 1) {
                        HStack(spacing: 4) {
                            Text(track.displayName)
                                .font(.system(size: 11.5, weight: .bold))
                                .foregroundStyle(isAudible ? p.ink : p.muted)
                                .lineLimit(1)
                            Image(systemName: "chevron.down")
                                .font(.system(size: 7.5, weight: .bold))
                                .foregroundStyle(p.muted.opacity(0.7))
                        }
                        Text(track.subtitleLabel)
                            .font(.system(size: 9.0, weight: .medium))
                            .foregroundStyle(p.muted)
                            .lineLimit(1)
                    }
                }
                .menuStyle(.borderlessButton)

                Spacer(minLength: 2)

                // Mute / Solo / Clear / Remove
                Button("M") {
                    ui.tracks[tIdx].muted.toggle()
                }
                .buttonStyle(.plain)
                .font(.system(size: 8.8, weight: .bold, design: .monospaced))
                .foregroundStyle(track.muted ? p.ground : p.muted)
                .frame(width: 20, height: 18)
                .background(RoundedRectangle(cornerRadius: 5).fill(track.muted ? p.micro : p.control))

                Button("S") {
                    ui.tracks[tIdx].solo.toggle()
                }
                .buttonStyle(.plain)
                .font(.system(size: 8.8, weight: .bold, design: .monospaced))
                .foregroundStyle(track.solo ? p.ground : p.muted)
                .frame(width: 20, height: 18)
                .background(RoundedRectangle(cornerRadius: 5).fill(track.solo ? p.brass : p.control))

                Button {
                    ui.removeTrack(id: track.id)
                } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 8.5, weight: .bold))
                        .foregroundStyle(p.muted.opacity(0.75))
                        .frame(width: 18, height: 18)
                        .background(Circle().fill(p.control.opacity(0.65)))
                }
                .buttonStyle(.plain)
                .help("Remover instrumento da câmara")
            }

            // Bottom micro-controls: Volume + Octave/Clear
            HStack(spacing: 6) {
                Image(systemName: "speaker.wave.2")
                    .font(.system(size: 8.5))
                    .foregroundStyle(p.muted.opacity(0.75))
                Slider(value: $ui.tracks[tIdx].volume, in: 0.0...1.0)
                    .controlSize(.mini)
                    .tint(accent)

                if !track.isPercussion {
                    HStack(spacing: 2) {
                        Button {
                            ui.tracks[tIdx].octaveOffset = max(-2, ui.tracks[tIdx].octaveOffset - 1)
                        } label: {
                            Text("−")
                                .font(.system(size: 9, weight: .bold, design: .monospaced))
                                .foregroundStyle(p.muted)
                                .frame(width: 14, height: 14)
                        }
                        .buttonStyle(.plain)
                        Text(track.octaveOffset == 0 ? "8ª" : "\(track.octaveOffset > 0 ? "+" : "")\(track.octaveOffset)")
                            .font(.system(size: 8.5, weight: .bold, design: .monospaced))
                            .foregroundStyle(track.octaveOffset == 0 ? p.muted : p.brass)
                            .frame(minWidth: 16)
                        Button {
                            ui.tracks[tIdx].octaveOffset = min(2, ui.tracks[tIdx].octaveOffset + 1)
                        } label: {
                            Text("+")
                                .font(.system(size: 9, weight: .bold, design: .monospaced))
                                .foregroundStyle(p.muted)
                                .frame(width: 14, height: 14)
                        }
                        .buttonStyle(.plain)
                    }
                    .padding(.horizontal, 4)
                    .padding(.vertical, 2)
                    .background(Capsule().fill(p.control.opacity(0.75)))
                }

                Button {
                    ui.clearTrack(at: tIdx)
                } label: {
                    Image(systemName: "eraser")
                        .font(.system(size: 9))
                        .foregroundStyle(p.muted.opacity(0.72))
                        .frame(width: 16, height: 16)
                }
                .buttonStyle(.plain)
                .help("Limpar notas de \(track.displayName)")
            }
        }
        .frame(width: 204)
    }

    // MARK: - 5A. Sculptural Melodic Contour & Cabochon Score Lane (Flagship Default)

    private func sculpturalScoreLane(
        trackIndex tIdx: Int,
        track: TakhtTrack,
        accent: Color,
        isAudible: Bool,
        palette p: SayrPalette,
        arch: SayrArchitecture
    ) -> some View {
        let laneHeight: CGFloat = track.isPercussion ? 58 : 82
        let degreeLevels = track.isPercussion ? 3 : 7

        return GeometryReader { geo in
            let w = max(1, geo.size.width)
            let h = max(1, geo.size.height)

            Canvas { ctx, size in
                let stepW = size.width / 32.0
                let padY: CGFloat = track.isPercussion ? 12.0 : 13.0
                let usableH = max(12.0, size.height - padY * 2)

                func yForDegree(_ d: Int) -> CGFloat {
                    let clamped = max(0, min(degreeLevels - 1, d))
                    let norm = CGFloat(clamped) / CGFloat(max(1, degreeLevels - 1))
                    return size.height - padY - norm * usableH
                }

                // 1. 8 Bar Chambers alternating wash & modulation filigree barlines
                for barIdx in 0..<8 {
                    let bx = CGFloat(barIdx * 4) * stepW
                    let bw = stepW * 4.0
                    let isEven = (barIdx % 2 == 0)
                    let isMod = barIdx > 0 && (
                        ui.bars[barIdx - 1].maqamId != ui.bars[barIdx].maqamId ||
                        ui.bars[barIdx - 1].rootQ != ui.bars[barIdx].rootQ
                    )
                    ctx.fill(
                        Path(CGRect(x: bx, y: 0, width: bw, height: size.height)),
                        with: .color(p.ink.opacity(isEven ? (p.isLight ? 0.032 : 0.044) : (p.isLight ? 0.012 : 0.018)))
                    )
                    if barIdx > 0 {
                        var barLine = Path()
                        barLine.move(to: CGPoint(x: bx, y: 4))
                        barLine.addLine(to: CGPoint(x: bx, y: size.height - 4))
                        ctx.stroke(
                            barLine,
                            with: .color(isMod ? p.micro.opacity(0.65) : p.line.opacity(0.38)),
                            style: isMod ? StrokeStyle(lineWidth: 1.4, dash: [3, 2]) : StrokeStyle(lineWidth: 0.9)
                        )
                    }
                }

                // 2. Subtle Harmonic Guide Rails (Root at bottom, Ghammaz/5th in middle, Octave top)
                if track.isPercussion {
                    let labels = ["D", "T", "K"]
                    for lvl in 0..<3 {
                        let y = yForDegree(lvl)
                        var line = Path()
                        line.move(to: CGPoint(x: 4, y: y))
                        line.addLine(to: CGPoint(x: size.width - 4, y: y))
                        ctx.stroke(line, with: .color(p.line.opacity(lvl == 0 ? 0.34 : 0.20)), lineWidth: 0.75)
                        ctx.draw(
                            Text(labels[lvl])
                                .font(.system(size: 7.5, weight: .bold, design: .monospaced))
                                .foregroundStyle(p.muted.opacity(0.45)),
                            at: CGPoint(x: 9, y: y - 5)
                        )
                    }
                } else {
                    for lvl in [0, 2, 4, 6] {
                        let y = yForDegree(lvl)
                        var line = Path()
                        line.move(to: CGPoint(x: 4, y: y))
                        line.addLine(to: CGPoint(x: size.width - 4, y: y))
                        let col = lvl == 0 ? p.brass.opacity(0.32) : (lvl == 4 ? p.luthier.ghammazGem.opacity(0.24) : p.line.opacity(0.18))
                        ctx.stroke(line, with: .color(col), lineWidth: lvl == 0 ? 0.95 : 0.70)
                    }
                }

                // 3. Playhead Light Beam
                if ui.currentStep >= 0 && ui.currentStep < 32 {
                    let px = (CGFloat(ui.currentStep) + 0.5) * stepW
                    let beamRect = CGRect(x: px - stepW * 0.5, y: 0, width: stepW, height: size.height)
                    ctx.fill(
                        Path(beamRect),
                        with: .linearGradient(
                            Gradient(colors: [accent.opacity(0.26), accent.opacity(0.08)]),
                            startPoint: CGPoint(x: px, y: 0),
                            endPoint: CGPoint(x: px, y: size.height)
                        )
                    )
                    var needle = Path()
                    needle.move(to: CGPoint(x: px, y: 0))
                    needle.addLine(to: CGPoint(x: px, y: size.height))
                    ctx.stroke(needle, with: .color(accent.opacity(0.82)), lineWidth: 1.4)
                }

                // 4. Hover Ghost Preview Cabochon
                if let hover = ui.hoveredTarget, hover.trackId == track.id, hover.stepIndex >= 0, hover.stepIndex < 32 {
                    let hx = (CGFloat(hover.stepIndex) + 0.5) * stepW
                    let hy = yForDegree(hover.degree)
                    let hr: CGFloat = 8.5
                    ctx.stroke(
                        Path(ellipseIn: CGRect(x: hx - hr, y: hy - hr, width: hr * 2, height: hr * 2)),
                        with: .color(accent.opacity(0.65)),
                        style: StrokeStyle(lineWidth: 1.2, dash: [2.5, 2.0])
                    )
                }

                // 5. Melodic Silk Contour Ribbon connecting consecutive active notes
                if !track.isPercussion {
                    var activePoints: [CGPoint] = []
                    for sIdx in 0..<min(32, track.stepDegrees.count) {
                        if let deg = track.stepDegrees[sIdx] {
                            activePoints.append(CGPoint(x: (CGFloat(sIdx) + 0.5) * stepW, y: yForDegree(deg)))
                        }
                    }
                    if activePoints.count >= 2 {
                        var ribbon = Path()
                        ribbon.move(to: activePoints[0])
                        for i in 1..<activePoints.count {
                            let prev = activePoints[i - 1]
                            let cur = activePoints[i]
                            let midX = (prev.x + cur.x) * 0.5
                            ribbon.addCurve(
                                to: cur,
                                control1: CGPoint(x: midX, y: prev.y),
                                control2: CGPoint(x: midX, y: cur.y)
                            )
                        }
                        ctx.stroke(
                            ribbon,
                            with: .color(accent.opacity(isAudible ? 0.38 : 0.12)),
                            style: StrokeStyle(lineWidth: 2.0, lineCap: .round)
                        )
                    }
                }

                // 6. Authentic Atelier Cabochon Note Jewels
                for sIdx in 0..<min(32, track.stepDegrees.count) {
                    guard let deg = track.stepDegrees[sIdx] else { continue }
                    let barIdx = sIdx / 4
                    let pt = CGPoint(x: (CGFloat(sIdx) + 0.5) * stepW, y: yForDegree(deg))
                    let isPlayhead = (sIdx == ui.currentStep)
                    let noteInfo = resolvedNoteInfo(track: track, barIdx: barIdx, degree: deg, palette: p, accent: accent)

                    ctx.drawLayer { layer in
                        layer.opacity = isAudible ? 1.0 : 0.32
                        if isPlayhead {
                            let haloR: CGFloat = 15.0
                            layer.fill(
                                Path(ellipseIn: CGRect(x: pt.x - haloR, y: pt.y - haloR, width: haloR * 2, height: haloR * 2)),
                                with: .radialGradient(
                                    Gradient(colors: [accent.opacity(0.65), Color.clear]),
                                    center: pt,
                                    startRadius: 2,
                                    endRadius: haloR
                                )
                            )
                        }

                        let jewelScale: CGFloat = isPlayhead ? 0.72 : 0.62
                        if track.isPercussion {
                            // Dum = Octagon, Tak = Circle, Ka = 4-point Star
                            SayrFretboardCanvasHelpers.drawAtelierNoteJewel(
                                ctx: &layer,
                                center: pt,
                                isRoot: deg == 0,
                                isGhammaz: deg == 1,
                                isMicro: deg >= 2,
                                isOpen: false,
                                colorblindActive: state.colorblindMode != .off,
                                luth: p.luthier,
                                scale: jewelScale
                            )
                        } else {
                            SayrFretboardCanvasHelpers.drawAtelierNoteJewel(
                                ctx: &layer,
                                center: pt,
                                isRoot: noteInfo.isRoot,
                                isGhammaz: noteInfo.isGhammaz,
                                isMicro: noteInfo.isMicro,
                                isOpen: false,
                                colorblindActive: state.colorblindMode != .off,
                                luth: p.luthier,
                                scale: jewelScale
                            )
                        }

                        layer.draw(
                            Text(noteInfo.label)
                                .font(.system(size: noteInfo.label.count > 2 ? 7.2 : 8.2, weight: .bold, design: .monospaced))
                                .foregroundStyle(Color(hex: 0xFFFDF8)),
                            at: pt
                        )
                    }
                }
            }
            .contentShape(Rectangle())
            .onContinuousHover { phase in
                switch phase {
                case .active(let loc):
                    let stepIdx = max(0, min(31, Int((loc.x / w) * 32.0)))
                    let deg = degreeFromY(loc.y, height: h, levels: degreeLevels, isPercussion: track.isPercussion)
                    ui.hoveredTarget = EnsembleHoverTarget(trackId: track.id, stepIndex: stepIdx, degree: deg)
                case .ended:
                    if ui.hoveredTarget?.trackId == track.id {
                        ui.hoveredTarget = nil
                    }
                }
            }
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onEnded { val in
                        let stepIdx = max(0, min(31, Int((val.location.x / w) * 32.0)))
                        let deg = degreeFromY(val.location.y, height: h, levels: degreeLevels, isPercussion: track.isPercussion)
                        paintOrToggleCell(trackIndex: tIdx, stepIndex: stepIdx, targetDegree: deg)
                    }
            )
            .clipShape(RoundedRectangle(cornerRadius: arch.controlRadius + 2, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: arch.controlRadius + 2, style: .continuous)
                    .stroke(p.line.opacity(0.32), lineWidth: 0.85)
            )
        }
        .frame(height: laneHeight)
    }

    private func degreeFromY(_ y: CGFloat, height: CGFloat, levels: Int, isPercussion: Bool) -> Int {
        let padY: CGFloat = isPercussion ? 12.0 : 13.0
        let usableH = max(12.0, height - padY * 2)
        let norm = 1.0 - max(0.0, min(1.0, (y - padY) / usableH))
        return max(0, min(levels - 1, Int((norm * CGFloat(levels - 1)).rounded())))
    }

    // MARK: - 5B. Tactile Grid Lane (Optional Compact Mode)

    private func tactileGridLane(
        trackIndex tIdx: Int,
        track: TakhtTrack,
        accent: Color,
        isAudible: Bool,
        palette p: SayrPalette,
        arch: SayrArchitecture
    ) -> some View {
        HStack(spacing: 5) {
            ForEach(0..<8, id: \.self) { barIdx in
                let isBarEven = (barIdx % 2 == 0)
                HStack(spacing: 2.5) {
                    ForEach(0..<4, id: \.self) { beat in
                        let stepIdx = barIdx * 4 + beat
                        let deg = stepIdx < track.stepDegrees.count ? track.stepDegrees[stepIdx] : nil
                        let isPlayhead = (stepIdx == ui.currentStep)
                        let info = deg.map { resolvedNoteInfo(track: track, barIdx: barIdx, degree: $0, palette: p, accent: accent) }

                        Button {
                            cycleCell(trackIndex: tIdx, stepIndex: stepIdx)
                        } label: {
                            Text(info?.label ?? "·")
                                .font(.system(size: deg != nil ? 9.2 : 9.0, weight: deg != nil ? .bold : .regular, design: .monospaced))
                                .foregroundStyle(isPlayhead ? p.ground : (info?.fg ?? p.muted.opacity(0.38)))
                                .lineLimit(1)
                                .minimumScaleFactor(0.72)
                                .frame(maxWidth: .infinity, minHeight: 40)
                                .background(
                                    RoundedRectangle(cornerRadius: min(7, arch.controlRadius), style: .continuous)
                                        .fill(
                                            isPlayhead
                                                ? accent
                                                : (info != nil
                                                    ? info!.bg.opacity(isAudible ? 0.24 : 0.08)
                                                    : p.ink.opacity(isBarEven ? (p.isLight ? 0.045 : 0.055) : (p.isLight ? 0.024 : 0.028)))
                                        )
                                )
                                .overlay(
                                    RoundedRectangle(cornerRadius: min(7, arch.controlRadius), style: .continuous)
                                        .stroke(
                                            isPlayhead
                                                ? p.luthier.rosetteRing
                                                : (info != nil ? info!.border.opacity(isAudible ? 0.72 : 0.22) : Color.clear),
                                            lineWidth: isPlayhead ? 1.3 : (info?.isRoot == true ? 1.2 : 0.85)
                                        )
                                )
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(2.5)
                .background(
                    RoundedRectangle(cornerRadius: min(9, arch.controlRadius + 1), style: .continuous)
                        .fill(p.ink.opacity(isBarEven ? 0.018 : 0.0))
                )
            }
        }
    }

    // MARK: - 6. Open-Add Footer Strip (When 1..7 Voices Active)

    private func openAddFooterStrip(palette p: SayrPalette, arch: SayrArchitecture) -> some View {
        HStack(spacing: 10) {
            if ui.tracks.count < 8 {
                Button {
                    ui.instrumentPickerOpen = true
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: "plus.circle")
                            .font(.system(size: 11.5, weight: .semibold))
                        Text("Adicionar Instrumento à Câmara (\(ui.tracks.count)/8)")
                            .font(.system(size: 11, weight: .semibold))
                    }
                    .foregroundStyle(p.brass)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 8)
                    .background(Capsule().fill(p.brass.opacity(0.12)))
                    .overlay(Capsule().stroke(p.brass.opacity(0.40), lineWidth: 0.9))
                }
                .buttonStyle(.plain)
            } else {
                Text("Limite de 8 vozes simultâneas na câmara atingido")
                    .font(.system(size: 10.5))
                    .foregroundStyle(p.muted)
            }

            Spacer()

            Button {
                ui.loadOpenChamber(
                    maqamId: state.currentMaqam.id,
                    maqamName: state.currentMaqam.name,
                    rootQ: state.rootQ,
                    rootLabel: state.currentRoot.label
                )
                state.whisper("Câmara esvaziada")
            } label: {
                Text("Esvaziar Câmara")
                    .font(.system(size: 10.2, weight: .medium))
                    .foregroundStyle(p.muted)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(Capsule().fill(p.control.opacity(0.65)))
            }
            .buttonStyle(.plain)
        }
        .padding(.top, 2)
    }

    // MARK: - 7. Atelier 6-Family Instrument Picker (Shared by Capsule & Stage Popover)

    private func instrumentPickerBody(palette p: SayrPalette, compact: Bool) -> some View {
        VStack(alignment: .leading, spacing: 11) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("CATÁLOGO DA CÂMARA · \(ui.tracks.count)/8 VOZES")
                        .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                        .tracking(1.2)
                        .foregroundStyle(p.brass)
                    Text("Selecione qualquer instrumento para adicionar ao conjunto")
                        .font(.system(size: 10.5))
                        .foregroundStyle(p.muted)
                }
                Spacer()
                if !compact {
                    Button("Fechar") {
                        ui.instrumentPickerOpen = false
                    }
                    .buttonStyle(.plain)
                    .font(.system(size: 10.5, weight: .semibold))
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
                    .background(Capsule().fill(p.control))
                    .foregroundStyle(p.ink)
                }
            }

            // 6 Acoustic Family Tabs
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 6) {
                    ForEach(EnsembleInstrumentFamily.allCases) { fam in
                        let sel = ui.pickerFamily == fam
                        let accent = familyAccentColor(for: fam, palette: p)
                        Button {
                            ui.pickerFamily = fam
                        } label: {
                            HStack(spacing: 5) {
                                Image(systemName: fam.sfSymbol)
                                    .font(.system(size: 10, weight: .semibold))
                                Text(fam.shortTitle)
                                    .font(.system(size: 10.2, weight: sel ? .bold : .medium))
                            }
                            .foregroundStyle(sel ? p.ground : p.ink.opacity(0.86))
                            .padding(.horizontal, 10)
                            .padding(.vertical, 5.5)
                            .background(Capsule().fill(sel ? accent : p.control.opacity(0.80)))
                        }
                        .buttonStyle(.plain)
                    }
                }
            }

            // Instrument Cards for Active Family
            let templates = EnsembleVoiceTemplate.templates(in: ui.pickerFamily)
            let accent = familyAccentColor(for: ui.pickerFamily, palette: p)
            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 7) {
                ForEach(templates) { tpl in
                    let alreadyCount = ui.tracks.filter {
                        tpl.role == .iqa ? $0.isPercussion : (!$0.isPercussion && $0.timbre == tpl.timbre)
                    }.count
                    Button {
                        if let added = ui.addVoice(from: tpl) {
                            auditionTrack(added)
                            state.whisper("Adicionado: \(tpl.name)")
                        } else {
                            state.whisper("Máximo de 8 vozes na câmara")
                        }
                    } label: {
                        HStack(spacing: 8) {
                            Circle()
                                .fill(accent.opacity(0.85))
                                .frame(width: 7, height: 7)
                            VStack(alignment: .leading, spacing: 1.5) {
                                Text(tpl.name)
                                    .font(.system(size: 11, weight: .bold))
                                    .foregroundStyle(p.ink)
                                    .lineLimit(1)
                                Text(tpl.subtitle)
                                    .font(.system(size: 9.4))
                                    .foregroundStyle(p.muted)
                                    .lineLimit(1)
                            }
                            Spacer(minLength: 4)
                            if alreadyCount > 0 {
                                Text("×\(alreadyCount)")
                                    .font(.system(size: 9.2, weight: .bold, design: .monospaced))
                                    .foregroundStyle(accent)
                                    .padding(.horizontal, 5)
                                    .padding(.vertical, 2)
                                    .background(Capsule().fill(accent.opacity(0.16)))
                            }
                            Image(systemName: "plus")
                                .font(.system(size: 10, weight: .bold))
                                .foregroundStyle(p.brass)
                        }
                        .padding(.horizontal, 10)
                        .padding(.vertical, 8)
                        .background(
                            RoundedRectangle(cornerRadius: 9, style: .continuous)
                                .fill(p.elevated.opacity(p.isLight ? 0.85 : 0.72))
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 9, style: .continuous)
                                .stroke(alreadyCount > 0 ? accent.opacity(0.45) : p.line.opacity(0.35), lineWidth: 0.9)
                        )
                    }
                    .buttonStyle(.plain)
                    .disabled(ui.tracks.count >= 8)
                }
            }
        }
    }

    // MARK: - Palette, Pitch Resolution & Hover Telemetry Helpers

    private func familyAccentColor(for family: EnsembleInstrumentFamily, palette p: SayrPalette) -> Color {
        switch family {
        case .plucked: return p.brass
        case .bass: return p.statusOk
        case .windsAndVoice: return p.micro
        case .bowed: return p.accentBlue
        case .keysAndZithers: return p.luthier.rootGem
        case .percussion: return p.luthier.ghammazGem
        }
    }

    private func resolvedNoteInfo(
        track: TakhtTrack,
        barIdx: Int,
        degree: Int,
        palette p: SayrPalette,
        accent: Color
    ) -> (label: String, fg: Color, bg: Color, border: Color, isRoot: Bool, isGhammaz: Bool, isMicro: Bool) {
        if track.isPercussion {
            switch degree {
            case 0: return ("D", p.brass, p.brass, p.luthier.rosetteRing, true, false, false)
            case 1: return ("T", p.luthier.sadaf, p.luthier.sadaf, p.luthier.sadaf, false, true, false)
            default: return ("K", p.micro, p.micro, p.micro, false, false, true)
            }
        }
        let bar = ui.bars.indices.contains(barIdx) ? ui.bars[barIdx] : ui.bars[0]
        let maqam = state.allMaqamat.first(where: { $0.id == bar.maqamId }) ?? state.allMaqamat[0]
        let steps = maqam.steps24.isEmpty ? [0, 4, 7, 10, 14, 18, 21] : maqam.steps24
        let relQ = steps[degree % steps.count]
        let isRoot = (relQ == 0)
        let isGhammaz = (maqam.ghammazQ > 0 && relQ == maqam.ghammazQ) || (degree == 4 && !isRoot)
        let isMicro = (relQ % 2 != 0)
        let absQ = track.effectiveOctaveBaseQ + bar.rootQ + relQ
        let label = ui.showNoteNames
            ? MicrotonalTheory.pitchClassLabel(forQuarterTone: absQ)
            : "\(degree + 1)"
        let fg: Color = isRoot ? p.luthier.rootGem : (isMicro ? p.micro : (isGhammaz ? p.luthier.ghammazGem : accent))
        let border: Color = isRoot ? p.luthier.rosetteRing : (isMicro ? p.micro : accent)
        return (label, fg, fg, border, isRoot, isGhammaz, isMicro)
    }

    private func hoverTelemetryText(track: TakhtTrack, stepIndex: Int, degree: Int) -> String {
        let barIdx = min(ui.bars.count - 1, max(0, stepIndex / 4))
        let beat = (stepIndex % 4) + 1
        if track.isPercussion {
            let stroke = degree == 0 ? "Dum (Grave)" : (degree == 1 ? "Tak (Borda)" : "Ka (Ornamento)")
            return "\(track.displayName) · C\(barIdx + 1):\(beat) · \(stroke)"
        }
        let bar = ui.bars[barIdx]
        let maqam = state.allMaqamat.first(where: { $0.id == bar.maqamId }) ?? state.allMaqamat[0]
        let steps = maqam.steps24.isEmpty ? [0, 4, 7, 10, 14, 18, 21] : maqam.steps24
        let relQ = steps[degree % steps.count]
        let absQ = track.effectiveOctaveBaseQ + bar.rootQ + relQ
        let noteName = MicrotonalTheory.pitchClassLabel(forQuarterTone: absQ)
        let microTag = (relQ % 2 != 0) ? " · ¼ tom" : ""
        return "\(track.displayName) · C\(barIdx + 1):\(beat) · \(noteName) (Grau \(degree + 1))\(microTag)"
    }

    // MARK: - Playback, Direct Painting & MusicXML 4.0 Export

    private func paintOrToggleCell(trackIndex: Int, stepIndex: Int, targetDegree: Int) {
        guard ui.tracks.indices.contains(trackIndex),
              stepIndex < ui.tracks[trackIndex].stepDegrees.count else { return }
        if ui.tracks[trackIndex].stepDegrees[stepIndex] == targetDegree {
            ui.tracks[trackIndex].stepDegrees[stepIndex] = nil
        } else {
            ui.tracks[trackIndex].stepDegrees[stepIndex] = targetDegree
            triggerTrackStep(track: ui.tracks[trackIndex], stepIndex: stepIndex)
        }
    }

    private func cycleCell(trackIndex: Int, stepIndex: Int) {
        guard trackIndex < ui.tracks.count, stepIndex < ui.tracks[trackIndex].stepDegrees.count else { return }
        let current = ui.tracks[trackIndex].stepDegrees[stepIndex]
        if ui.tracks[trackIndex].isPercussion {
            if current == nil { ui.tracks[trackIndex].stepDegrees[stepIndex] = 0 }
            else if current == 0 { ui.tracks[trackIndex].stepDegrees[stepIndex] = 1 }
            else if current == 1 { ui.tracks[trackIndex].stepDegrees[stepIndex] = 2 }
            else { ui.tracks[trackIndex].stepDegrees[stepIndex] = nil }
        } else {
            if let cur = current {
                ui.tracks[trackIndex].stepDegrees[stepIndex] = (cur >= 6) ? nil : (cur + 1)
            } else {
                ui.tracks[trackIndex].stepDegrees[stepIndex] = 0
            }
        }
        triggerTrackStep(track: ui.tracks[trackIndex], stepIndex: stepIndex)
    }

    private func auditionTrack(_ track: TakhtTrack) {
        let step = track.stepDegrees.firstIndex(where: { $0 != nil }) ?? 0
        if track.stepDegrees[step] != nil {
            triggerTrackStep(track: track, stepIndex: step)
        } else {
            var previewTrack = track
            previewTrack.stepDegrees[0] = 0
            triggerTrackStep(track: previewTrack, stepIndex: 0)
        }
    }

    private func togglePlayback() {
        if ui.isPlaying {
            ui.stop()
            return
        }
        guard !ui.tracks.isEmpty else { return }
        ui.isPlaying = true
        ui.currentStep = 0
        ui.lastStepTimestamp = Date().timeIntervalSinceReferenceDate
        playStep(0)
        restartPlaybackTimer()
    }

    private func restartPlaybackTimer() {
        ui.timer?.invalidate()
        let stepSec = (60.0 / Double(max(40, state.bpm))) * 0.5
        ui.timer = Timer.scheduledTimer(withTimeInterval: stepSec, repeats: true) { [weak ui] timer in
            Task { @MainActor in
                guard let ui, ui.isPlaying else {
                    timer.invalidate()
                    return
                }
                let next = (ui.currentStep + 1) % 32
                playStep(next)
            }
        }
    }

    private func playStep(_ step: Int) {
        ui.currentStep = step
        ui.lastStepTimestamp = Date().timeIntervalSinceReferenceDate
        let hasSolo = ui.tracks.contains(where: { $0.solo })
        for track in ui.tracks {
            if track.muted { continue }
            if hasSolo && !track.solo { continue }
            triggerTrackStep(track: track, stepIndex: step)
        }
    }

    private func triggerTrackStep(track: TakhtTrack, stepIndex: Int) {
        guard stepIndex < track.stepDegrees.count, let deg = track.stepDegrees[stepIndex] else { return }
        let barIdx = min(ui.bars.count - 1, max(0, stepIndex / 4))
        let bar = ui.bars[barIdx]
        ui.registerVoiceHit(trackId: track.id)

        if track.isPercussion {
            let stroke: IqaBeatKind = (deg == 0) ? .dum : (deg == 1 ? .tak : .ka)
            state.audio.triggerDrum(stroke, velocity: track.volume)
            return
        }

        let maqam = state.allMaqamat.first(where: { $0.id == bar.maqamId }) ?? state.allMaqamat[0]
        let steps = maqam.steps24.isEmpty ? [0, 4, 7, 10, 14, 18, 21] : maqam.steps24
        let relQ = steps[deg % steps.count]
        let absQ = Double(track.effectiveOctaveBaseQ + bar.rootQ + relQ)
        let hz = MicrotonalTheory.frequencyHz(forQuarterTone: absQ, rootQ: bar.rootQ, temperament: state.temperament, a4Hz: state.a4Hz)

        state.audio.updateAcousticModel(timbre: track.timbre, rishaPosition: 0.5, roomAmbience: state.roomAmbience, irMix: 0.45)
        state.audio.playPluck(frequencyHz: hz, velocity: max(0.15, track.volume * 0.92))
    }

    private func exportEnsembleMusicXML() {
        let melodicTracks = ui.tracks.filter { !$0.isPercussion }
        guard !melodicTracks.isEmpty else {
            state.whisper("Adicione ao menos um instrumento melódico antes de exportar MusicXML")
            return
        }
        var xml = "<?xml version=\"1.0\" encoding=\"UTF-8\"?>\n"
        xml += "<score-partwise version=\"4.0\">\n  <work><work-title>Sayr Ensemble — \(ui.activePresetTitle)</work-title></work>\n  <part-list>\n"
        for (idx, tr) in melodicTracks.enumerated() {
            xml += "    <score-part id=\"P\(idx + 1)\"><part-name>\(tr.displayName)</part-name></score-part>\n"
        }
        xml += "  </part-list>\n"
        for (idx, tr) in melodicTracks.enumerated() {
            xml += "  <part id=\"P\(idx + 1)\">\n"
            for barIdx in 0..<8 {
                let bar = ui.bars[barIdx]
                let maqam = state.allMaqamat.first(where: { $0.id == bar.maqamId }) ?? state.allMaqamat[0]
                let steps = maqam.steps24.isEmpty ? [0, 4, 7, 10, 14, 18, 21] : maqam.steps24
                xml += "    <measure number=\"\(barIdx + 1)\">\n"
                for beat in 0..<4 {
                    let sIdx = barIdx * 4 + beat
                    if let deg = tr.stepDegrees[sIdx] {
                        let absQ = tr.effectiveOctaveBaseQ + bar.rootQ + steps[deg % steps.count]
                        let semi = absQ / 2
                        let pitchNames = ["C", "C", "D", "D", "E", "F", "F", "G", "G", "A", "A", "B"]
                        let alters: [Double] = [0, 1, 0, 1, 0, 0, 1, 0, 1, 0, 1, 0]
                        let pc = ((semi % 12) + 12) % 12
                        let oct = max(1, (semi / 12) - 1)
                        let alterVal = alters[pc] + ((absQ % 2 == 1) ? 0.5 : 0.0)
                        xml += "      <note><pitch><step>\(pitchNames[pc])</step>"
                        if alterVal != 0 { xml += "<alter>\(alterVal)</alter>" }
                        xml += "<octave>\(oct)</octave></pitch><duration>1</duration><type>quarter</type></note>\n"
                    } else {
                        xml += "      <note><rest/><duration>1</duration><type>quarter</type></note>\n"
                    }
                }
                xml += "    </measure>\n"
            }
            xml += "  </part>\n"
        }
        xml += "</score-partwise>\n"

        let panel = NSSavePanel()
        panel.nameFieldStringValue = "sayr-ensemble-\(ui.selectedPresetId).musicxml"
        panel.canCreateDirectories = true
        if panel.runModal() == .OK, let url = panel.url {
            state.writeTextWithFeedback(xml, to: url, successMessage: "Arranjo Sayr Ensemble salvo: \(url.lastPathComponent)")
        }
    }
}
