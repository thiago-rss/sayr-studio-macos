import AppKit
import SwiftUI
import UniformTypeIdentifiers

// MARK: - Sayr Ensemble View Mode & Hover State

enum EnsembleScoreViewMode: String, CaseIterable {
    case sculpturalScore
    case tactileGrid
    case microtonalStaff
}

struct EnsembleHoverTarget: Equatable {
    let trackId: String
    let stepIndex: Int
    let degree: Int
}

// MARK: - View-Local Transient UI State (StateObject)

@MainActor
final class TakhtUIState: ObservableObject {
    @Published var showNoteNames: Bool = true
    @Published var scoreViewMode: EnsembleScoreViewMode = .sculpturalScore
    @Published var instrumentPickerOpen: Bool = false
    @Published var brushPopoverOpen: Bool = false
    @Published var pickerFamily: EnsembleInstrumentFamily = .plucked
    @Published var hoveredTarget: EnsembleHoverTarget? = nil
    @Published var hoveredTrackId: String? = nil
    @Published var draggingTrackId: String? = nil
    @Published var renamingTrackId: String? = nil
    @Published var renameDraft: String = ""
    @Published var iqaRegionFilter: String = "all"
}

// MARK: - Sayr Ensemble Portal View (Open-Air Sculptural Chamber Atelier)

public struct TakhtPortalView: View {
    @ObservedObject var state: StudioState
    @ObservedObject var ensemble: EnsembleSessionController
    @StateObject var ui = TakhtUIState()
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
        self.ensemble = state.ensemble
    }

    public var body: some View {
        let p = state.palette
        let arch = state.architecture
        let spb = max(1, ensemble.stepsPerBar)
        let activeBarIdx = ensemble.currentStep >= 0
            ? min(ensemble.bars.count - 1, ensemble.currentStep / spb)
            : min(ensemble.bars.count - 1, ensemble.selectedBarIndex)
        let currentBarLabel = ensemble.bars.indices.contains(activeBarIdx) ? ensemble.bars[activeBarIdx].label : "Modal"
        let activeVoiceCount = ensemble.tracks.filter { !$0.muted }.count
        let voicesBadge = ensemble.tracks.isEmpty
            ? "Palco Aberto"
            : "\(activeVoiceCount)/\(ensemble.tracks.count) \(ensemble.tracks.count == 1 ? "Voz" : "Vozes")"
        let tempoBadge = ensemble.playAlongEnabled
            ? "\(state.bpm) BPM · Ensaio \(ensemble.playAlongSpeed.label)"
            : "\(state.bpm) BPM · \(ensemble.timeSignature.rawValue)"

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
                        value: ensemble.chamberTitle,
                        popoverWidth: 540,
                        popoverMaxHeight: 520
                    ),
                    SayrCommandSegment(
                        id: 1,
                        icon: "arrow.triangle.branch",
                        kicker: SayrStrings.t("capsule.ensemble.modulation", lang: state.appLanguage),
                        value: "C\(activeBarIdx + 1)/\(ensemble.barCount) · \(currentBarLabel)",
                        popoverWidth: 600,
                        popoverMaxHeight: 540
                    ),
                    SayrCommandSegment(
                        id: 2,
                        icon: "slider.horizontal.3",
                        kicker: SayrStrings.t("capsule.ensemble.voices", lang: state.appLanguage),
                        value: voicesBadge,
                        popoverWidth: 600,
                        popoverMaxHeight: 540
                    ),
                    SayrCommandSegment(
                        id: 3,
                        icon: "metronome",
                        kicker: SayrStrings.t("capsule.ensemble.tempo", lang: state.appLanguage),
                        value: tempoBadge,
                        popoverWidth: 480,
                        popoverMaxHeight: 540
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
                    chamberAmphitheaterStage(palette: p, arch: arch)
                        .padding(.horizontal, 16)

                    ensembleStageToolbar(palette: p, arch: arch)
                        .padding(.horizontal, 16)

                    modulationHorizonRail(palette: p, arch: arch)
                        .padding(.horizontal, 16)

                    if ensemble.tracks.isEmpty {
                        openChamberInvitationPanel(palette: p, arch: arch)
                            .padding(.horizontal, 16)
                            .padding(.bottom, 24)
                    } else {
                        ensembleVoiceLanes(palette: p, arch: arch)
                            .padding(.horizontal, 16)

                        openAddFooterStrip(palette: p, arch: arch)
                            .padding(.horizontal, 16)
                            .padding(.bottom, 24)
                    }
                }
            }
        }
        .onAppear {
            ensemble.syncOpenChamberScale(
                maqamId: state.currentMaqam.id,
                maqamName: state.currentMaqam.name,
                rootQ: state.rootQ,
                rootLabel: state.currentRoot.label
            )
        }
        .sheet(isPresented: Binding(
            get: { ui.renamingTrackId != nil },
            set: { if !$0 { ui.renamingTrackId = nil } }
        )) {
            renameTrackSheet(palette: p)
        }
    }

    // MARK: - 4-Segment Command Capsule Popovers

    @ViewBuilder
    private func ensemblePopoverContent(index: Int, palette p: SayrPalette) -> some View {
        switch index {
        case 0: // Câmara, Projeto (.sayr) & Repertório
            VStack(alignment: .leading, spacing: 12) {
                SayrPopoverField("Projeto Sayr Ensemble (.sayr) & Histórico", palette: p) {
                    VStack(alignment: .leading, spacing: 6) {
                        HStack(spacing: 7) {
                            SayrPopoverChip(SayrStrings.t("ensemble.save", lang: state.appLanguage), isActive: false, palette: p, accent: p.brass) {
                                capsule.close()
                                ensemble.saveProjectPanel(state: state)
                            }
                            SayrPopoverChip(SayrStrings.t("ensemble.open", lang: state.appLanguage), isActive: false, palette: p, accent: p.accentBlue) {
                                capsule.close()
                                ensemble.openProjectPanel(state: state)
                            }
                            SayrPopoverChip(SayrStrings.t("ensemble.undo", lang: state.appLanguage), isActive: ensemble.canUndo, palette: p) {
                                ensemble.undo()
                            }
                            SayrPopoverChip(SayrStrings.t("ensemble.redo", lang: state.appLanguage), isActive: ensemble.canRedo, palette: p) {
                                ensemble.redo()
                            }
                        }
                        SayrPopoverChip(SayrStrings.t("ensemble.import_xml", lang: state.appLanguage), isActive: false, palette: p, accent: p.micro) {
                            capsule.close()
                            ensemble.importMusicXMLPanel(state: state)
                        }
                    }
                }

                SayrPopoverField("Câmara Livre (Sem Instrumentos Obrigatórios)", palette: p) {
                    Button {
                        ensemble.loadOpenChamber(
                            maqamId: state.currentMaqam.id,
                            maqamName: state.currentMaqam.name,
                            rootQ: state.rootQ,
                            rootLabel: state.currentRoot.label,
                            bpm: state.bpm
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
                            if ensemble.selectedPresetId == "open_chamber" {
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
                            let isSelected = ensemble.selectedPresetId == preset.id
                            Button {
                                ensemble.loadPreset(preset)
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

                if !ensemble.tracks.isEmpty {
                    SayrPopoverField("Ações da Partitura", palette: p) {
                        HStack(spacing: 8) {
                            SayrPopoverChip("Limpar Notas das Vozes", isActive: false, palette: p, accent: p.micro) {
                                ensemble.clearAllTracks(bpm: state.bpm)
                                state.whisper("Notas limpas — clique nas pistas para compor")
                            }
                        }
                    }
                }
            }

        case 1: // Métrica, Subdivisão, Compassos, Modulação & Loop
            VStack(alignment: .leading, spacing: 12) {
                SayrPopoverField("Fórmula de Compasso", palette: p) {
                    HStack(spacing: 5) {
                        ForEach(EnsembleTimeSignature.allCases) { meter in
                            SayrPopoverChip(meter.rawValue, isActive: ensemble.timeSignature == meter, palette: p) {
                                ensemble.setMetric(timeSignature: meter, bpm: state.bpm)
                                if ensemble.isPlaying { ensemble.restartPlaybackTimer(state: state) }
                            }
                        }
                    }
                }

                HStack(spacing: 12) {
                    SayrPopoverField("Subdivisão", palette: p) {
                        HStack(spacing: 5) {
                            ForEach(EnsembleSubdivision.allCases) { sub in
                                SayrPopoverChip("\(sub.glyph) \(sub.multiplier)×", isActive: ensemble.subdivision == sub, palette: p) {
                                    ensemble.setMetric(subdivision: sub, bpm: state.bpm)
                                    if ensemble.isPlaying { ensemble.restartPlaybackTimer(state: state) }
                                }
                            }
                        }
                    }

                    SayrPopoverField("Nº de Compassos", palette: p) {
                        HStack(spacing: 5) {
                            ForEach([4, 8, 12, 16], id: \.self) { count in
                                SayrPopoverChip("\(count)C", isActive: ensemble.barCount == count, palette: p, accent: p.accentBlue) {
                                    ensemble.setMetric(barCount: count, bpm: state.bpm)
                                }
                            }
                        }
                    }
                }

                SayrPopoverField("Compasso Selecionado (C1–C\(ensemble.barCount))", palette: p) {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 5) {
                            ForEach(ensemble.bars.indices, id: \.self) { idx in
                                let sel = idx == ensemble.selectedBarIndex
                                SayrPopoverChip("C\(idx + 1)", isActive: sel, palette: p) {
                                    ensemble.selectedBarIndex = idx
                                }
                            }
                        }
                    }
                }

                if ensemble.bars.indices.contains(ensemble.selectedBarIndex) {
                    let bar = ensemble.bars[ensemble.selectedBarIndex]
                    HStack(spacing: 10) {
                        SayrPopoverField("Modo (C\(ensemble.selectedBarIndex + 1))", palette: p) {
                            Picker("Modo", selection: Binding(
                                get: { bar.maqamId },
                                set: { newId in
                                    ensemble.pushUndoSnapshot()
                                    ensemble.bars[ensemble.selectedBarIndex].maqamId = newId
                                    let mName = state.allMaqamat.first(where: { $0.id == newId })?.name ?? newId.capitalized
                                    let rName = MicrotonalTheory.pitchClassLabel(forQuarterTone: ensemble.bars[ensemble.selectedBarIndex].rootQ)
                                    ensemble.bars[ensemble.selectedBarIndex].label = "\(mName) \(rName)"
                                    ensemble.autoSave(bpm: state.bpm)
                                }
                            )) {
                                ForEach(state.allMaqamat) { m in
                                    Text(m.name).tag(m.id)
                                }
                            }
                            .labelsHidden()
                            .pickerStyle(.menu)
                        }

                        SayrPopoverField("Tônica", palette: p) {
                            Picker("Tônica", selection: Binding(
                                get: { bar.rootQ },
                                set: { newRoot in
                                    ensemble.pushUndoSnapshot()
                                    ensemble.bars[ensemble.selectedBarIndex].rootQ = newRoot
                                    let mName = state.allMaqamat.first(where: { $0.id == ensemble.bars[ensemble.selectedBarIndex].maqamId })?.name ?? "Modal"
                                    let rName = MicrotonalTheory.pitchClassLabel(forQuarterTone: newRoot)
                                    ensemble.bars[ensemble.selectedBarIndex].label = "\(mName) \(rName)"
                                    ensemble.autoSave(bpm: state.bpm)
                                }
                            )) {
                                ForEach(MicrotonalTheory.roots) { root in
                                    Text(root.label).tag(root.id)
                                }
                            }
                            .labelsHidden()
                            .pickerStyle(.menu)
                        }

                        SayrPopoverField("Seção", palette: p) {
                            Picker("Seção", selection: Binding(
                                get: { bar.section },
                                set: { newSec in
                                    ensemble.pushUndoSnapshot()
                                    ensemble.bars[ensemble.selectedBarIndex].section = newSec
                                    ensemble.autoSave(bpm: state.bpm)
                                }
                            )) {
                                ForEach(EnsembleSectionLabel.allCases) { sec in
                                    Text(sec.title).tag(sec)
                                }
                            }
                            .labelsHidden()
                            .pickerStyle(.menu)
                        }
                    }
                }

                SayrPopoverField("Intervalo de Loop (Trecho)", palette: p) {
                    HStack(spacing: 8) {
                        SayrPopoverChip(ensemble.loopEnabled ? "Loop Ativo" : "Loop Desligado", isActive: ensemble.loopEnabled, palette: p, accent: p.statusOk) {
                            ensemble.loopEnabled.toggle()
                        }
                        if ensemble.loopEnabled {
                            Stepper("Início: C\(ensemble.loopStartBar + 1)", value: Binding(
                                get: { ensemble.loopStartBar },
                                set: {
                                    ensemble.loopStartBar = max(0, min(ensemble.loopEndBar, $0))
                                }
                            ), in: 0...max(0, ensemble.barCount - 1))
                            .font(.system(size: 10.5, weight: .semibold, design: .monospaced))
                            Stepper("Fim: C\(ensemble.loopEndBar + 1)", value: Binding(
                                get: { ensemble.loopEndBar },
                                set: {
                                    ensemble.loopEndBar = max(ensemble.loopStartBar, min(ensemble.barCount - 1, $0))
                                }
                            ), in: 0...max(0, ensemble.barCount - 1))
                            .font(.system(size: 10.5, weight: .semibold, design: .monospaced))
                        }
                    }
                }

                SayrPopoverField("Sincronizar com o Estúdio Atual", palette: p) {
                    HStack(spacing: 8) {
                        SayrPopoverChip("Aplicar \(state.currentMaqam.name) \(state.currentRoot.label) a C\(ensemble.selectedBarIndex + 1)", isActive: false, palette: p) {
                            guard ensemble.bars.indices.contains(ensemble.selectedBarIndex) else { return }
                            ensemble.pushUndoSnapshot()
                            ensemble.bars[ensemble.selectedBarIndex].maqamId = state.currentMaqam.id
                            ensemble.bars[ensemble.selectedBarIndex].rootQ = state.rootQ
                            ensemble.bars[ensemble.selectedBarIndex].label = "\(state.currentMaqam.name) \(state.currentRoot.label)"
                            ensemble.autoSave(bpm: state.bpm)
                        }
                        SayrPopoverChip("Aplicar a Todos", isActive: false, palette: p, accent: p.accentBlue) {
                            ensemble.pushUndoSnapshot()
                            for idx in ensemble.bars.indices {
                                ensemble.bars[idx].maqamId = state.currentMaqam.id
                                ensemble.bars[idx].rootQ = state.rootQ
                                ensemble.bars[idx].label = "\(state.currentMaqam.name) \(state.currentRoot.label)"
                            }
                            ensemble.autoSave(bpm: state.bpm)
                            state.whisper("\(ensemble.barCount) compassos alinhados em \(state.currentMaqam.name) \(state.currentRoot.label)")
                        }
                    }
                }
            }

        case 2: // Catálogo de Instrumentos, Cofre de Frases & Assistente Modal
            VStack(alignment: .leading, spacing: 12) {
                instrumentPickerBody(palette: p, compact: true)

                Divider().overlay(p.line.opacity(0.4))

                // Personal Phrase Vault (Tier 4 #13)
                SayrPopoverField("Cofre de Motivos & Frases (Carimbar em C\(ensemble.selectedBarIndex + 1))", palette: p) {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 6) {
                            ForEach(ensemble.phraseVault) { phrase in
                                HStack(spacing: 5) {
                                    Button {
                                        if let targetIdx = ensemble.tracks.firstIndex(where: { $0.isPercussion == phrase.isPercussion })
                                            ?? ensemble.tracks.indices.first {
                                            ensemble.stampPhrase(phrase, intoTrackIndex: targetIdx, atBar: ensemble.selectedBarIndex, bpm: state.bpm)
                                            state.whisper("Frase '\(phrase.name)' aplicada em \(ensemble.tracks[targetIdx].displayName) C\(ensemble.selectedBarIndex + 1)")
                                        } else {
                                            state.whisper("Adicione um instrumento antes de aplicar uma frase")
                                        }
                                    } label: {
                                        HStack(spacing: 4) {
                                            Image(systemName: phrase.isPercussion ? "circle.dashed" : "music.note.list")
                                                .font(.system(size: 9))
                                            Text(phrase.name)
                                                .font(.system(size: 10, weight: .semibold))
                                        }
                                        .foregroundStyle(p.ink)
                                    }
                                    .buttonStyle(.plain)

                                    Button {
                                        ensemble.deletePhrase(id: phrase.id)
                                    } label: {
                                        Image(systemName: "xmark")
                                            .font(.system(size: 7.5, weight: .bold))
                                            .foregroundStyle(p.muted.opacity(0.7))
                                    }
                                    .buttonStyle(.plain)
                                }
                                .padding(.horizontal, 9)
                                .padding(.vertical, 5)
                                .background(Capsule().fill(p.control.opacity(0.75)))
                                .overlay(Capsule().stroke(p.line.opacity(0.4), lineWidth: 0.8))
                            }
                        }
                    }
                }
            }

        default: // Andamento, Ensaio Play-Along, Humanização & Exportação Completa
            VStack(alignment: .leading, spacing: 12) {
                SayrPopoverField("Andamento (\(state.bpm) BPM) & Humanização Orgânica (\(Int(ensemble.globalHumanize * 100))%)", palette: p) {
                    Slider(
                        value: Binding(
                            get: { Double(state.bpm) },
                            set: {
                                state.bpm = Int($0.rounded())
                                if ensemble.isPlaying { ensemble.restartPlaybackTimer(state: state) }
                            }
                        ),
                        in: 48...180,
                        step: 1
                    )
                    .tint(p.brass)

                    HStack(spacing: 8) {
                        Text("Humanizar")
                            .font(.system(size: 10, weight: .semibold))
                            .foregroundStyle(p.muted)
                        Slider(value: $ensemble.globalHumanize, in: 0.0...1.0)
                            .tint(p.statusOk)
                        Text("\(Int(ensemble.globalHumanize * 100))%")
                            .font(.system(size: 10, weight: .bold, design: .monospaced))
                            .foregroundStyle(p.ink)
                            .frame(width: 34, alignment: .trailing)
                    }
                }

                // Play-Along / Rehearsal Mode (Tier 4 #14)
                SayrPopoverField("Modo Ensaio / Play-Along (1 Compasso Count-in)", palette: p) {
                    HStack(spacing: 7) {
                        SayrPopoverChip(ensemble.playAlongEnabled ? "Play-Along Ativo" : "Ativar Play-Along", isActive: ensemble.playAlongEnabled, palette: p, accent: p.statusOk) {
                            ensemble.playAlongEnabled.toggle()
                            if ensemble.playAlongEnabled && ensemble.playAlongMutedTrackId == nil {
                                ensemble.playAlongMutedTrackId = ensemble.tracks.first?.id
                            }
                            if ensemble.isPlaying { ensemble.restartPlaybackTimer(state: state) }
                        }
                        ForEach(EnsemblePlayAlongSpeed.allCases) { spd in
                            SayrPopoverChip(spd.label, isActive: ensemble.playAlongSpeed == spd, palette: p) {
                                ensemble.playAlongSpeed = spd
                                if ensemble.isPlaying { ensemble.restartPlaybackTimer(state: state) }
                            }
                        }
                    }
                    if ensemble.playAlongEnabled && !ensemble.tracks.isEmpty {
                        Picker("Silenciar para praticar", selection: Binding(
                            get: { ensemble.playAlongMutedTrackId ?? "" },
                            set: { ensemble.playAlongMutedTrackId = $0.isEmpty ? nil : $0 }
                        )) {
                            Text("Nenhuma (Ouvir todas)").tag("")
                            ForEach(ensemble.tracks) { tr in
                                Text("Mutar: \(tr.displayName)").tag(tr.id)
                            }
                        }
                        .font(.system(size: 10.5))
                    }
                }

                SayrPopoverField("Visualização da Partitura", palette: p) {
                    HStack(spacing: 6) {
                        SayrPopoverChip("Escultórica", isActive: ui.scoreViewMode == .sculpturalScore, palette: p) {
                            ui.scoreViewMode = .sculpturalScore
                        }
                        SayrPopoverChip("Grade Tátil", isActive: ui.scoreViewMode == .tactileGrid, palette: p) {
                            ui.scoreViewMode = .tactileGrid
                        }
                        SayrPopoverChip("Pauta 24-TET", isActive: ui.scoreViewMode == .microtonalStaff, palette: p, accent: p.accentBlue) {
                            ui.scoreViewMode = .microtonalStaff
                        }
                        SayrPopoverChip(ui.showNoteNames ? "Notas" : "Graus", isActive: ui.showNoteNames, palette: p) {
                            ui.showNoteNames.toggle()
                        }
                    }
                }

                // Complete Export Suite (Tier 2 #5 & Tier 4 #15)
                SayrPopoverField("Suíte de Exportação (DAW, Áudio 24-bit & Partitura)", palette: p) {
                    VStack(spacing: 6) {
                        HStack(spacing: 6) {
                            SayrPopoverChip("MIDI 24-TET (.mid)", isActive: false, palette: p, accent: p.brass) {
                                capsule.close()
                                exportEnsembleMIDI()
                            }
                            SayrPopoverChip("WAV 24-bit + Stems", isActive: false, palette: p, accent: p.statusOk) {
                                capsule.close()
                                exportEnsembleWAVStems()
                            }
                        }
                        HStack(spacing: 6) {
                            SayrPopoverChip("MusicXML 4.0", isActive: false, palette: p, accent: p.accentBlue) {
                                capsule.close()
                                exportEnsembleMusicXML()
                            }
                            SayrPopoverChip("Partitura PDF 24-TET", isActive: false, palette: p, accent: p.micro) {
                                capsule.close()
                                exportEnsemblePDF()
                            }
                        }
                        SayrPopoverChip(SayrStrings.t("ensemble.unified_pdf", lang: state.appLanguage), isActive: false, palette: p, accent: p.brass) {
                            capsule.close()
                            exportUnifiedWorkbookPDF()
                        }
                    }
                }
            }
        }
    }

    // MARK: - 1. Hero Open-Air Sculptural Chamber Amphitheater (with 2D Spatial Pan/Depth Drag)

    private func chamberAmphitheaterStage(palette p: SayrPalette, arch: SayrArchitecture) -> some View {
        let spb = max(1, ensemble.stepsPerBar)
        let activeBarIdx = ensemble.currentStep >= 0
            ? min(ensemble.bars.count - 1, ensemble.currentStep / spb)
            : min(ensemble.bars.count - 1, ensemble.selectedBarIndex)
        let activeBar = ensemble.bars.indices.contains(activeBarIdx) ? ensemble.bars[activeBarIdx] : nil
        let stageEnergy = min(1.0, max(Double(state.telemetry.rmsLevel) * 2.4, ensemble.isPlaying ? 0.36 : 0.10))

        return GeometryReader { geo in
            ZStack {
                // 1. Ambient Metal Dream-Matter / Harmonic Field Backdrop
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

                // 2. 60fps Sculptural Chamber Amphitheater + 2D Spatial Drag Medallions
                TimelineView(.animation(minimumInterval: ensemble.isPlaying ? (1.0 / 60.0) : (1.0 / 20.0))) { timeline in
                    let now = timeline.date.timeIntervalSinceReferenceDate
                    Canvas { ctx, size in
                        drawChamberAmphitheater(ctx: &ctx, size: size, now: now, palette: p, activeBar: activeBar)
                    }
                    .drawingGroup()
                    .contentShape(Rectangle())
                    .gesture(
                        DragGesture(minimumDistance: 0)
                            .onChanged { value in
                                handleAmphitheaterDragChanged(value, in: geo.size)
                            }
                            .onEnded { value in
                                handleAmphitheaterDragEnded(value, in: geo.size)
                            }
                    )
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
                                Text("\(ensemble.timeSignature.rawValue) · \(ensemble.barCount) COMPASSOS")
                                    .font(.system(size: 9.0, weight: .semibold, design: .monospaced))
                                    .tracking(1.1)
                                    .foregroundStyle(p.muted)
                                if let armed = ensemble.armedTrack {
                                    HStack(spacing: 4) {
                                        Circle().fill(Color.red).frame(width: 6, height: 6)
                                        Text("REC: \(armed.displayName) (\(ensemble.recordMode.label))")
                                            .font(.system(size: 8.8, weight: .bold, design: .monospaced))
                                            .foregroundStyle(Color.red)
                                    }
                                    .padding(.horizontal, 7)
                                    .padding(.vertical, 2)
                                    .background(Capsule().fill(Color.red.opacity(0.14)))
                                }
                            }
                            Text(ensemble.chamberTitle)
                                .font(.system(size: 16, weight: .semibold, design: .serif))
                                .foregroundStyle(p.ink)
                        }

                        Spacer()

                        HStack(spacing: 8) {
                            if ensemble.countInRemainingSteps > 0 {
                                Text("COUNT-IN: \(ensemble.countInRemainingSteps)")
                                    .font(.system(size: 10.5, weight: .bold, design: .monospaced))
                                    .foregroundStyle(p.ground)
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 5)
                                    .background(Capsule().fill(p.micro))
                            } else if let bar = activeBar {
                                HStack(spacing: 6) {
                                    Circle()
                                        .fill(ensemble.isPlaying ? p.statusOk : p.brass.opacity(0.75))
                                        .frame(width: 6.5, height: 6.5)
                                    let secTag = bar.section != .none ? "[\(bar.section.shortLabel)] " : ""
                                    Text("\(secTag)C\(activeBarIdx + 1)/\(ensemble.barCount) · \(bar.label)")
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
                            .disabled(ensemble.tracks.count >= 8)
                            .opacity(ensemble.tracks.count >= 8 ? 0.45 : 1.0)
                        }
                    }
                    .padding(.horizontal, 18)
                    .padding(.top, 13)

                    Spacer()

                    // Subtle bottom telemetry / spatial drag readout
                    HStack {
                        if let dragId = ui.draggingTrackId,
                           let tr = ensemble.tracks.first(where: { $0.id == dragId }) {
                            let panStr = tr.pan < -0.05 ? String(format: "Esq %.0f%%", abs(tr.pan) * 100)
                                : (tr.pan > 0.05 ? String(format: "Dir %.0f%%", tr.pan * 100) : "Centro")
                            let depthStr = String(format: "Profundidade/Reverb %.0f%%", tr.depth * 100)
                            SayrHoverNoteTooltip(text: "\(tr.displayName) · Pan: \(panStr) · \(depthStr)", palette: p, arch: arch)
                        } else if let hover = ui.hoveredTarget,
                                  let tr = ensemble.tracks.first(where: { $0.id == hover.trackId }) {
                            let info = hoverTelemetryText(track: tr, stepIndex: hover.stepIndex, degree: hover.degree)
                            SayrHoverNoteTooltip(text: info, palette: p, arch: arch)
                        } else if ensemble.tracks.isEmpty {
                            Text("Escolha instrumentos livremente para montar sua câmara acústica 24-TET")
                                .font(.system(size: 11, design: .serif))
                                .italic()
                                .foregroundStyle(p.muted.opacity(0.85))
                        } else {
                            Text("Arraste os medalhões (X = Pan estéreo · Y = Profundidade/Reverb) · Clique para audicionar")
                                .font(.system(size: 10.2))
                                .foregroundStyle(p.muted.opacity(0.75))
                        }
                    }
                    .padding(.bottom, 10)
                }
            }
        }
        .frame(height: 226)
        .clipped()
        .sayrStageWell(palette: p, arch: arch)
    }

    private func amphitheaterVoicePositions(in size: CGSize) -> [CGPoint] {
        let count = ensemble.tracks.count
        guard count > 0 else { return [] }
        let cx = size.width * 0.5
        let cy = size.height * 0.80
        let rxMax = min(size.width * 0.41, 390.0)
        let ryMax = min(size.height * 0.56, 120.0)

        return ensemble.tracks.enumerated().map { _, tr in
            // Radial depth: 0.0 = close to focal rose (0.42x), 1.0 = deep chamber rim (1.00x)
            let depthScale = 0.42 + CGFloat(max(0.0, min(1.0, tr.depth))) * 0.58
            let panNorm = max(-0.96, min(0.96, tr.pan))
            let ang = -0.50 * .pi + panNorm * (0.39 * .pi)
            return CGPoint(
                x: cx + CGFloat(cos(ang)) * rxMax * depthScale,
                y: cy + CGFloat(sin(ang)) * ryMax * depthScale
            )
        }
    }

    private func handleAmphitheaterDragChanged(_ value: DragGesture.Value, in size: CGSize) {
        if ui.draggingTrackId == nil {
            let positions = amphitheaterVoicePositions(in: size)
            for (idx, pt) in positions.enumerated() where idx < ensemble.tracks.count {
                if hypot(value.startLocation.x - pt.x, value.startLocation.y - pt.y) <= 26.0 {
                    ui.draggingTrackId = ensemble.tracks[idx].id
                    break
                }
            }
        }
        guard let trackId = ui.draggingTrackId else { return }
        // Only apply spatial drag if dragged > 4pt so simple taps audition cleanly
        guard hypot(value.translation.width, value.translation.height) > 4.0 else { return }
        let cx = size.width * 0.5
        let cy = size.height * 0.80
        let rxMax = max(80.0, min(size.width * 0.41, 390.0))
        let ryMax = max(50.0, min(size.height * 0.56, 120.0))

        let dx = (value.location.x - cx) / rxMax
        let dy = (cy - value.location.y) / ryMax
        let clampedPan = max(-0.96, min(0.96, Double(dx)))
        let radial = hypot(Double(dx), max(0.15, Double(dy)))
        let mappedDepth = max(0.0, min(1.0, (radial - 0.42) / 0.58))
        ensemble.setTrackSpatialPosition(trackId: trackId, pan: clampedPan, depth: mappedDepth)
    }

    private func handleAmphitheaterDragEnded(_ value: DragGesture.Value, in size: CGSize) {
        defer { ui.draggingTrackId = nil }
        if let dragId = ui.draggingTrackId,
           let tr = ensemble.tracks.first(where: { $0.id == dragId }) {
            if hypot(value.translation.width, value.translation.height) <= 4.0 {
                ensemble.auditionTrack(tr, state: state)
            } else {
                ensemble.autoSave(bpm: state.bpm)
            }
        }
    }

    private func drawChamberAmphitheater(
        ctx: inout GraphicsContext,
        size: CGSize,
        now: TimeInterval,
        palette p: SayrPalette,
        activeBar: TakhtBarIntiqal?
    ) {
        let focal = CGPoint(x: size.width * 0.5, y: size.height * 0.80)
        let rxOuter = min(size.width * 0.42, 405.0)
        let ryOuter = min(size.height * 0.58, 124.0)

        drawEnsembleThemeArt(ctx: &ctx, center: focal, rx: rxOuter, ry: ryOuter, palette: p, now: now)

        for ring in 1...3 {
            let frac = CGFloat(ring) / 3.0
            let rx = rxOuter * frac
            let ry = ryOuter * frac
            var arc = Path()
            arc.addArc(center: focal, radius: 1.0, startAngle: .degrees(192), endAngle: .degrees(348), clockwise: false)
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

        // Central Modal Compass Rose + 60fps Orbital Playhead
        let coreR: CGFloat = ensemble.tracks.isEmpty ? 30.0 : 24.0
        let breathe = CGFloat(sin(now * (ensemble.isPlaying ? 3.2 : 1.1))) * 2.2
        ctx.fill(
            Path(ellipseIn: CGRect(x: focal.x - (coreR * 2.4 + breathe), y: focal.y - (coreR * 2.4 + breathe), width: (coreR * 2.4 + breathe) * 2, height: (coreR * 2.4 + breathe) * 2)),
            with: .radialGradient(
                Gradient(colors: [p.brass.opacity(ensemble.isPlaying ? 0.30 : 0.18), p.luthier.rootGem.opacity(0.06), Color.clear]),
                center: focal,
                startRadius: 4,
                endRadius: coreR * 2.4 + breathe
            )
        )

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

        if ensemble.currentStep >= 0 {
            let stepDuration = max(0.055, (60.0 / Double(max(40, state.bpm))) * ensemble.subdivision.stepQuarterBeats(for: ensemble.timeSignature))
            let stepAge = max(0, min(stepDuration, now - ensemble.lastStepTimestamp))
            let smoothStep = (Double(ensemble.currentStep) + (stepAge / stepDuration)) / Double(max(1, ensemble.totalSteps))
            var prog = Path()
            prog.addArc(center: focal, radius: coreR, startAngle: .degrees(-90), endAngle: .degrees(-90 + min(1.0, smoothStep) * 360.0), clockwise: false)
            ctx.stroke(prog, with: .color(p.brass), style: StrokeStyle(lineWidth: 2.8, lineCap: .round))
        }

        let spb = max(1, ensemble.stepsPerBar)
        let centerTop = ensemble.currentStep >= 0 ? "C\((ensemble.currentStep / spb) + 1)" : ensemble.timeSignature.rawValue
        let centerSub = ensemble.currentStep >= 0 ? "\((ensemble.currentStep % spb) + 1)/\(spb)" : "24-TET"
        ctx.draw(Text(centerTop).font(.system(size: 11.0, weight: .bold, design: .serif)).foregroundStyle(p.ink), at: CGPoint(x: focal.x, y: focal.y - 4.5))
        ctx.draw(Text(centerSub).font(.system(size: 7.4, weight: .bold, design: .monospaced)).foregroundStyle(p.brass), at: CGPoint(x: focal.x, y: focal.y + 7.5))

        // Spatial Instrument Medallions
        let positions = amphitheaterVoicePositions(in: size)
        let hasSolo = ensemble.tracks.contains(where: { $0.solo })

        for (idx, tr) in ensemble.tracks.enumerated() where idx < positions.count {
            let pt = positions[idx]
            let accent = familyAccentColor(for: tr.family, palette: p)
            let isMutedByPlayAlong = ensemble.playAlongEnabled && ensemble.playAlongMutedTrackId == tr.id
            let isAudible = !tr.muted && !isMutedByPlayAlong && (!hasSolo || tr.solo)
            let isHovered = (ui.hoveredTrackId == tr.id || ui.draggingTrackId == tr.id)
            let isArmed = (ensemble.armedTrackId == tr.id)
            let lastHit = ensemble.voiceHitTimestamps[tr.id] ?? 0
            let dt = now - lastHit
            let hitEnergy = (dt >= 0 && dt < 0.72) ? max(0.0, 1.0 - dt / 0.72) : 0.0
            let elastic = (dt >= 0 && dt < 0.36) ? SayrVisualPhysics.elasticHitScale(age: dt, duration: 0.36, peakBoost: 0.22) : 1.0

            // Silk acoustic filament
            var filament = Path()
            filament.move(to: pt)
            filament.addQuadCurve(to: focal, control: CGPoint(x: (pt.x + focal.x) * 0.5, y: min(pt.y, focal.y) + 18))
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

            // Shockwaves on hit
            if hitEnergy > 0.02 && isAudible {
                let t = CGFloat(1.0 - hitEnergy)
                let rWave1 = 20.0 + t * 28.0
                ctx.stroke(
                    Path(ellipseIn: CGRect(x: pt.x - rWave1, y: pt.y - rWave1, width: rWave1 * 2, height: rWave1 * 2)),
                    with: .color(accent.opacity(hitEnergy * 0.80)),
                    lineWidth: 2.0 * (1.0 - t * 0.45)
                )
            }

            let baseR: CGFloat = (isHovered ? 19.5 : 17.5) * elastic
            let mRect = CGRect(x: pt.x - baseR, y: pt.y - baseR, width: baseR * 2, height: baseR * 2)
            ctx.fill(
                Path(ellipseIn: CGRect(x: pt.x - baseR + 1.5, y: pt.y - baseR + 3.5, width: baseR * 2, height: baseR * 2)),
                with: .radialGradient(Gradient(colors: [Color.black.opacity(0.42), Color.clear]), center: CGPoint(x: pt.x + 1.5, y: pt.y + 3.5), startRadius: baseR * 0.2, endRadius: baseR)
            )
            ctx.fill(
                Path(ellipseIn: mRect),
                with: .radialGradient(
                    Gradient(colors: [isAudible ? accent.opacity(0.95) : p.control.opacity(0.80), isAudible ? p.luthier.ebonyDark.opacity(0.90) : p.ground.opacity(0.90)]),
                    center: CGPoint(x: pt.x - baseR * 0.28, y: pt.y - baseR * 0.30),
                    startRadius: 1.5,
                    endRadius: baseR * 1.25
                )
            )
            let ringCol: Color = isArmed ? Color.red : (tr.solo ? p.brass : (isAudible ? p.luthier.rosetteRing.opacity(0.92) : p.line.opacity(0.45)))
            ctx.stroke(Path(ellipseIn: mRect), with: .color(ringCol), lineWidth: (isArmed || tr.solo) ? 2.4 : (isHovered ? 2.0 : 1.45))

            drawFamilyEmblem(ctx: &ctx, family: tr.family, center: pt, radius: baseR * 0.48, color: isAudible ? Color(hex: 0xFFFDF8) : p.muted)

            ctx.draw(
                Text(tr.displayName)
                    .font(.system(size: 10.0, weight: isAudible ? .semibold : .regular))
                    .foregroundStyle(isAudible ? p.ink.opacity(0.92) : p.muted.opacity(0.55)),
                at: CGPoint(x: pt.x, y: pt.y + baseR + 11.5)
            )
        }
    }

    private func drawEnsembleThemeArt(ctx: inout GraphicsContext, center: CGPoint, rx: CGFloat, ry: CGFloat, palette p: SayrPalette, now: TimeInterval) {
        let rot = now * (ensemble.isPlaying ? 0.16 : 0.04)
        let strokeA = p.brass.opacity(p.isLight ? 0.16 : 0.20)
        let strokeB = p.accentBlue.opacity(p.isLight ? 0.12 : 0.16)
        switch p.id {
        case "damascus_oud", "baghdad_cedar", "andalus_sand":
            ctx.stroke(SayrFretboardCanvasHelpers.octagramPath(center: center, outerR: 72, innerR: 52), with: .color(strokeA), lineWidth: 1.0)
        case "isfahan_lapis", "samarqand_teal":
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
            var axes = Path()
            axes.move(to: CGPoint(x: center.x - rx, y: center.y))
            axes.addLine(to: CGPoint(x: center.x + rx, y: center.y))
            axes.move(to: CGPoint(x: center.x, y: center.y - ry * 1.1))
            axes.addLine(to: CGPoint(x: center.x, y: center.y + 24))
            ctx.stroke(axes, with: .color(p.ink.opacity(0.08)), lineWidth: 0.9)
        case "bosphorus_day", "nile_papyrus":
            var wave = Path()
            for i in 0...64 {
                let t = Double(i) / 64.0
                let x = center.x - rx + CGFloat(t) * rx * 2
                let y = center.y - 34 + CGFloat(sin(t * .pi * 6 + now * (ensemble.isPlaying ? 3.2 : 1.0))) * 6.0
                if i == 0 { wave.move(to: CGPoint(x: x, y: y)) } else { wave.addLine(to: CGPoint(x: x, y: y)) }
            }
            ctx.stroke(wave, with: .color(strokeB), lineWidth: 1.1)
        default:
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

    private func drawFamilyEmblem(ctx: inout GraphicsContext, family: EnsembleInstrumentFamily, center: CGPoint, radius r: CGFloat, color: Color) {
        let style = StrokeStyle(lineWidth: 1.45, lineCap: .round, lineJoin: .round)
        switch family {
        case .plucked:
            var body = Path()
            body.addEllipse(in: CGRect(x: center.x - r * 0.72, y: center.y - r * 0.15, width: r * 1.1, height: r * 0.95))
            ctx.stroke(body, with: .color(color), style: style)
            var neck = Path()
            neck.move(to: CGPoint(x: center.x + r * 0.22, y: center.y - r * 0.05))
            neck.addLine(to: CGPoint(x: center.x + r * 0.85, y: center.y - r * 0.78))
            ctx.stroke(neck, with: .color(color), style: style)
        case .bass:
            var clef = Path()
            clef.move(to: CGPoint(x: center.x - r * 0.55, y: center.y - r * 0.25))
            clef.addCurve(to: CGPoint(x: center.x - r * 0.45, y: center.y + r * 0.75), control1: CGPoint(x: center.x + r * 0.55, y: center.y - r * 0.85), control2: CGPoint(x: center.x + r * 0.45, y: center.y + r * 0.30))
            ctx.stroke(clef, with: .color(color), style: style)
            ctx.fill(Path(ellipseIn: CGRect(x: center.x + r * 0.42, y: center.y - r * 0.42, width: 2.4, height: 2.4)), with: .color(color))
            ctx.fill(Path(ellipseIn: CGRect(x: center.x + r * 0.42, y: center.y + r * 0.05, width: 2.4, height: 2.4)), with: .color(color))
        case .windsAndVoice:
            var reed = Path()
            reed.move(to: CGPoint(x: center.x - r * 0.75, y: center.y + r * 0.65))
            reed.addLine(to: CGPoint(x: center.x + r * 0.75, y: center.y - r * 0.65))
            ctx.stroke(reed, with: .color(color), style: style)
            ctx.fill(Path(ellipseIn: CGRect(x: center.x - 1.5, y: center.y - 1.5, width: 3.0, height: 3.0)), with: .color(color))
        case .bowed:
            var str = Path()
            str.move(to: CGPoint(x: center.x, y: center.y - r * 0.82))
            str.addLine(to: CGPoint(x: center.x, y: center.y + r * 0.82))
            ctx.stroke(str, with: .color(color.opacity(0.7)), style: StrokeStyle(lineWidth: 1.1, lineCap: .round))
            var bow = Path()
            bow.move(to: CGPoint(x: center.x - r * 0.82, y: center.y + r * 0.32))
            bow.addQuadCurve(to: CGPoint(x: center.x + r * 0.82, y: center.y - r * 0.32), control: CGPoint(x: center.x, y: center.y - r * 0.55))
            ctx.stroke(bow, with: .color(color), style: style)
        case .keysAndZithers:
            let frame = Path(roundedRect: CGRect(x: center.x - r * 0.82, y: center.y - r * 0.55, width: r * 1.64, height: r * 1.10), cornerRadius: 2.0)
            ctx.stroke(frame, with: .color(color), style: style)
            var keys = Path()
            keys.move(to: CGPoint(x: center.x - r * 0.25, y: center.y - r * 0.55))
            keys.addLine(to: CGPoint(x: center.x - r * 0.25, y: center.y + r * 0.55))
            keys.move(to: CGPoint(x: center.x + r * 0.25, y: center.y - r * 0.55))
            keys.addLine(to: CGPoint(x: center.x + r * 0.25, y: center.y + r * 0.55))
            ctx.stroke(keys, with: .color(color), style: StrokeStyle(lineWidth: 1.1))
        case .percussion:
            ctx.stroke(Path(ellipseIn: CGRect(x: center.x - r * 0.72, y: center.y - r * 0.72, width: r * 1.44, height: r * 1.44)), with: .color(color), style: style)
            ctx.fill(Path(ellipseIn: CGRect(x: center.x - r * 0.26, y: center.y - r * 0.26, width: r * 0.52, height: r * 0.52)), with: .color(color))
        }
    }

    // MARK: - 2. Centered Single-Row Floating Stage Toolbar

    private func ensembleStageToolbar(palette p: SayrPalette, arch: SayrArchitecture) -> some View {
        let strip = HStack(spacing: 6) {
            // Play / Stop
            Button {
                if ensemble.tracks.isEmpty {
                    ui.instrumentPickerOpen = true
                } else {
                    ensemble.togglePlayback(state: state)
                }
            } label: {
                HStack(spacing: 5) {
                    Image(systemName: ensemble.isPlaying ? "stop.fill" : "play.fill")
                        .font(.system(size: 10, weight: .bold))
                    Text(SayrStrings.t(ensemble.isPlaying ? "ensemble.stop" : "ensemble.play", lang: state.appLanguage))
                        .font(.system(size: 10.8, weight: .bold))
                }
                .foregroundStyle(p.ground)
                .padding(.horizontal, 12)
                .padding(.vertical, 5.5)
                .background(Capsule().fill(ensemble.tracks.isEmpty ? p.muted.opacity(0.45) : (ensemble.isPlaying ? p.micro : p.statusOk)))
            }
            .buttonStyle(.plain)

            // Undo / Redo
            HStack(spacing: 3) {
                Button { ensemble.undo() } label: {
                    Image(systemName: "arrow.uturn.backward")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundStyle(ensemble.canUndo ? p.ink : p.muted.opacity(0.35))
                        .frame(width: 22, height: 22)
                        .background(Circle().fill(p.control.opacity(0.75)))
                }
                .buttonStyle(.plain)
                .disabled(!ensemble.canUndo)
                .help("Desfazer")

                Button { ensemble.redo() } label: {
                    Image(systemName: "arrow.uturn.forward")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundStyle(ensemble.canRedo ? p.ink : p.muted.opacity(0.35))
                        .frame(width: 22, height: 22)
                        .background(Circle().fill(p.control.opacity(0.75)))
                }
                .buttonStyle(.plain)
                .disabled(!ensemble.canRedo)
                .help("Refazer")
            }

            // Record Mode (Step / Live)
            SayrStageToolbarPill(
                title: "Rec: \(ensemble.recordMode.label)",
                icon: "record.circle",
                isActive: ensemble.armedTrackId != nil,
                accent: Color.red,
                palette: p,
                arch: arch
            ) {
                ensemble.recordMode = (ensemble.recordMode == .step) ? .live : .step
                state.whisper("Modo de gravação: \(ensemble.recordMode == .step ? "Passo a Passo" : "Tempo Real c/ Count-in")")
            }

            Divider().frame(height: 16).overlay(p.line)

            // 3 Score View Modes: Sculptural / Tactile Grid / Microtonal Staff
            SayrStageToolbarPill(title: "Partitura", icon: "waveform.path", isActive: ui.scoreViewMode == .sculpturalScore, palette: p, arch: arch) {
                withAnimation(.easeInOut(duration: 0.16)) { ui.scoreViewMode = .sculpturalScore }
            }
            SayrStageToolbarPill(title: "Grade", icon: "square.grid.3x2", isActive: ui.scoreViewMode == .tactileGrid, palette: p, arch: arch) {
                withAnimation(.easeInOut(duration: 0.16)) { ui.scoreViewMode = .tactileGrid }
            }
            SayrStageToolbarPill(title: "Pauta 24-TET", icon: "music.note.list", isActive: ui.scoreViewMode == .microtonalStaff, accent: p.accentBlue, palette: p, arch: arch) {
                withAnimation(.easeInOut(duration: 0.16)) { ui.scoreViewMode = .microtonalStaff }
            }

            Divider().frame(height: 16).overlay(p.line)

            // Polyphony Chord Brush + Articulation / Duration / Cents Brush Popover
            SayrStageToolbarPill(
                title: "Acorde",
                icon: "square.stack.3d.up",
                isActive: ensemble.polyphonyBrushEnabled,
                accent: p.statusOk,
                palette: p,
                arch: arch
            ) {
                ensemble.polyphonyBrushEnabled.toggle()
            }

            Button {
                ui.brushPopoverOpen.toggle()
            } label: {
                HStack(spacing: 4) {
                    Image(systemName: "paintbrush.pointed")
                        .font(.system(size: 9.8, weight: .semibold))
                    Text("\(ensemble.activeArticulation.shortLabel) · \(ensemble.activeDurationSteps)×")
                        .font(.system(size: 10.0, weight: .semibold))
                }
                .foregroundStyle(ensemble.activeArticulation != .normal || ensemble.activeDurationSteps > 1 ? p.brass : p.ink.opacity(0.85))
                .padding(.horizontal, 9)
                .padding(.vertical, 5)
                .background(Capsule().fill(p.control.opacity(0.82)))
                .overlay(Capsule().stroke(p.line.opacity(0.42), lineWidth: 0.8))
            }
            .buttonStyle(.plain)
            .popover(isPresented: $ui.brushPopoverOpen, arrowEdge: .bottom) {
                noteBrushPopover(palette: p)
                    .padding(14)
                    .frame(width: 340)
                    .background(p.panel)
                    .preferredColorScheme(p.isLight ? .light : .dark)
            }

            Divider().frame(height: 16).overlay(p.line)

            // Add Instrument Popover
            Button {
                ui.instrumentPickerOpen = true
            } label: {
                HStack(spacing: 4) {
                    Image(systemName: "plus.circle.fill")
                        .font(.system(size: 10.5, weight: .semibold))
                    Text("Voz")
                        .font(.system(size: 10.2, weight: .bold))
                }
                .foregroundStyle(p.brass)
                .padding(.horizontal, 9)
                .padding(.vertical, 5)
                .background(Capsule().fill(p.brass.opacity(0.14)))
                .overlay(Capsule().stroke(p.brass.opacity(0.45), lineWidth: 0.85))
            }
            .buttonStyle(.plain)
            .popover(isPresented: $ui.instrumentPickerOpen, arrowEdge: .bottom) {
                instrumentPickerBody(palette: p, compact: false)
                    .padding(16)
                    .frame(width: 560)
                    .background(p.panel)
                    .preferredColorScheme(p.isLight ? .light : .dark)
            }

            // Drag-and-Drop MIDI Chip directly into DAWs (Logic, Ableton, Reaper)
            HStack(spacing: 4) {
                Image(systemName: "hand.draw")
                    .font(.system(size: 9.5, weight: .semibold))
                Text("DAW MIDI")
                    .font(.system(size: 10, weight: .bold))
            }
            .foregroundStyle(p.accentBlue)
            .padding(.horizontal, 9)
            .padding(.vertical, 5)
            .background(Capsule().fill(p.accentBlue.opacity(0.14)))
            .overlay(Capsule().stroke(p.accentBlue.opacity(0.45), lineWidth: 0.85))
            .help("Arraste diretamente para sua DAW (Logic, Ableton, Reaper)")
            .onDrag {
                if let url = EnsembleExporter.writeTempMIDIForDrag(
                    title: ensemble.chamberTitle,
                    bpm: state.bpm,
                    timeSignature: ensemble.timeSignature,
                    subdivision: ensemble.subdivision,
                    bars: ensemble.bars,
                    tracks: ensemble.tracks,
                    allMaqamat: state.allMaqamat,
                    temperament: state.temperament
                ) {
                    return NSItemProvider(contentsOf: url) ?? NSItemProvider()
                }
                return NSItemProvider()
            }

            // Unified Export Menu
            Menu {
                Button(SayrStrings.t("ensemble.save", lang: state.appLanguage)) { ensemble.saveProjectPanel(state: state) }
                Button(SayrStrings.t("ensemble.open", lang: state.appLanguage)) { ensemble.openProjectPanel(state: state) }
                Button(SayrStrings.t("ensemble.import_xml", lang: state.appLanguage)) { ensemble.importMusicXMLPanel(state: state) }
                Divider()
                Button("Exportar MIDI 24-TET Multitrack (.mid)") { exportEnsembleMIDI() }
                Button("Exportar WAV 24-bit Master + Stems") { exportEnsembleWAVStems() }
                Button("Exportar MusicXML 4.0 (.musicxml)") { exportEnsembleMusicXML() }
                Button("Exportar Partitura Vetorial PDF (.pdf)") { exportEnsemblePDF() }
                Button(SayrStrings.t("ensemble.unified_pdf", lang: state.appLanguage)) { exportUnifiedWorkbookPDF() }
            } label: {
                HStack(spacing: 4) {
                    Image(systemName: "square.and.arrow.up")
                        .font(.system(size: 10, weight: .semibold))
                    Text(SayrStrings.t("ensemble.export", lang: state.appLanguage))
                        .font(.system(size: 10.2, weight: .bold))
                }
                .foregroundStyle(p.ink)
                .padding(.horizontal, 9)
                .padding(.vertical, 5)
                .background(Capsule().fill(p.control.opacity(0.85)))
                .overlay(Capsule().stroke(p.line.opacity(0.45), lineWidth: 0.85))
            }
            .menuStyle(.borderlessButton)
        }
        .padding(.horizontal, 11)
        .padding(.vertical, 6)
        .sayrSmokeGlass(palette: p, cornerRadius: 999, material: .hudWindow, tintOpacity: p.isLight ? 0.60 : 0.46, shadowRadius: 10)

        return ViewThatFits(in: .horizontal) {
            strip.frame(maxWidth: .infinity, alignment: .center)
            ScrollView(.horizontal, showsIndicators: false) {
                strip.padding(.horizontal, 8)
            }
        }
    }

    private func noteBrushPopover(palette p: SayrPalette) -> some View {
        VStack(alignment: .leading, spacing: 11) {
            Text("PINCEL DE EXPRESSÃO & MICRO-AFINAÇÃO")
                .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                .tracking(1.1)
                .foregroundStyle(p.brass)

            SayrPopoverField("Articulação", palette: p) {
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 84), spacing: 5)], spacing: 5) {
                    ForEach(EnsembleArticulation.allCases) { art in
                        SayrPopoverChip(art.shortLabel + (art.glyph.isEmpty ? "" : " \(art.glyph)"), isActive: ensemble.activeArticulation == art, palette: p) {
                            ensemble.activeArticulation = art
                        }
                    }
                }
            }

            SayrPopoverField("Duração (Passos)", palette: p) {
                HStack(spacing: 6) {
                    ForEach([1, 2, 3, 4], id: \.self) { dur in
                        SayrPopoverChip("\(dur)× passo", isActive: ensemble.activeDurationSteps == dur, palette: p, accent: p.accentBlue) {
                            ensemble.activeDurationSteps = dur
                        }
                    }
                }
            }

            SayrPopoverField("Dinâmica / Velocity (\(Int(ensemble.activeVelocity * 100))%)", palette: p) {
                Slider(value: $ensemble.activeVelocity, in: 0.20...1.0)
                    .tint(p.brass)
            }

            SayrPopoverField("Desvio Microtonal / 53-TET (\(String(format: "%+.0f¢", ensemble.activeCentsOffset)))", palette: p) {
                HStack(spacing: 8) {
                    Slider(value: $ensemble.activeCentsOffset, in: -50.0...50.0, step: 2.0)
                        .tint(p.micro)
                    Button("0¢") { ensemble.activeCentsOffset = 0.0 }
                        .buttonStyle(.plain)
                        .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                        .padding(.horizontal, 7)
                        .padding(.vertical, 3)
                        .background(Capsule().fill(p.control))
                        .foregroundStyle(p.ink)
                }
            }
        }
    }

    // MARK: - 3. Architectural Harmonic Horizon Rail (4–16 Bars, Sections & Loop Range)

    private func modulationHorizonRail(palette p: SayrPalette, arch: SayrArchitecture) -> some View {
        let spb = max(1, ensemble.stepsPerBar)
        let activeBar = ensemble.currentStep >= 0 ? (ensemble.currentStep / spb) : -1

        return HStack(spacing: 10) {
            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 5) {
                    Text("HORIZONTE MODAL")
                        .font(.system(size: 8.8, weight: .bold, design: .monospaced))
                        .tracking(1.3)
                        .foregroundStyle(p.brass)
                    if ensemble.loopEnabled {
                        Text("LOOP C\(ensemble.loopStartBar + 1)–C\(ensemble.loopEndBar + 1)")
                            .font(.system(size: 8.0, weight: .bold, design: .monospaced))
                            .foregroundStyle(p.statusOk)
                            .padding(.horizontal, 5)
                            .padding(.vertical, 1.5)
                            .background(Capsule().fill(p.statusOk.opacity(0.16)))
                    }
                }
                Text("\(ensemble.barCount) Compassos · \(ensemble.timeSignature.rawValue) · Clique p/ modular")
                    .font(.system(size: 9.2))
                    .foregroundStyle(p.muted)
            }
            .frame(width: 214, alignment: .leading)

            ScrollView(.horizontal, showsIndicators: ensemble.barCount > 8) {
                HStack(spacing: 5) {
                    ForEach(ensemble.bars.indices, id: \.self) { barIdx in
                        let bar = ensemble.bars[barIdx]
                        let isCurrent = (barIdx == activeBar)
                        let isSelected = (barIdx == ensemble.selectedBarIndex)
                        let inLoop = ensemble.loopEnabled && barIdx >= ensemble.loopStartBar && barIdx <= ensemble.loopEndBar
                        let isModulationPoint = barIdx > 0 && (
                            ensemble.bars[barIdx - 1].maqamId != bar.maqamId || ensemble.bars[barIdx - 1].rootQ != bar.rootQ
                        )

                        Menu {
                            ForEach(quickModulations, id: \.id) { mod in
                                Button("\(mod.name) em \(MicrotonalTheory.pitchClassLabel(forQuarterTone: bar.rootQ))") {
                                    ensemble.pushUndoSnapshot()
                                    ensemble.bars[barIdx].maqamId = mod.id
                                    ensemble.bars[barIdx].label = "\(mod.name) \(MicrotonalTheory.pitchClassLabel(forQuarterTone: bar.rootQ))"
                                    ensemble.selectedBarIndex = barIdx
                                    ensemble.autoSave(bpm: state.bpm)
                                }
                            }
                            Divider()
                            Menu("Rótulo de Seção") {
                                ForEach(EnsembleSectionLabel.allCases) { sec in
                                    Button(sec.title) {
                                        ensemble.pushUndoSnapshot()
                                        ensemble.bars[barIdx].section = sec
                                        ensemble.selectedBarIndex = barIdx
                                        ensemble.autoSave(bpm: state.bpm)
                                    }
                                }
                            }
                            Divider()
                            Button("Definir Início do Loop aqui (C\(barIdx + 1))") {
                                ensemble.loopEnabled = true
                                ensemble.loopStartBar = barIdx
                                if ensemble.loopEndBar < barIdx { ensemble.loopEndBar = barIdx }
                            }
                            Button("Definir Fim do Loop aqui (C\(barIdx + 1))") {
                                ensemble.loopEnabled = true
                                ensemble.loopEndBar = barIdx
                                if ensemble.loopStartBar > barIdx { ensemble.loopStartBar = barIdx }
                            }
                            if ensemble.loopEnabled {
                                Button("Desativar Loop") { ensemble.loopEnabled = false }
                            }
                            Divider()
                            Button("Usar Modo Atual (\(state.currentMaqam.name) \(state.currentRoot.label))") {
                                ensemble.pushUndoSnapshot()
                                ensemble.bars[barIdx].maqamId = state.currentMaqam.id
                                ensemble.bars[barIdx].rootQ = state.rootQ
                                ensemble.bars[barIdx].label = "\(state.currentMaqam.name) \(state.currentRoot.label)"
                                ensemble.selectedBarIndex = barIdx
                                ensemble.autoSave(bpm: state.bpm)
                            }
                        } label: {
                            VStack(spacing: 2.5) {
                                HStack(spacing: 3) {
                                    if bar.section != .none {
                                        Text(bar.section.shortLabel)
                                            .font(.system(size: 7.5, weight: .bold, design: .monospaced))
                                            .foregroundStyle(isCurrent ? p.ground : p.accentBlue)
                                            .padding(.horizontal, 3.5)
                                            .padding(.vertical, 1)
                                            .background(Capsule().fill((isCurrent ? p.ground : p.accentBlue).opacity(0.16)))
                                    }
                                    if isModulationPoint {
                                        Text("✦")
                                            .font(.system(size: 8.2, weight: .bold))
                                            .foregroundStyle(isCurrent ? p.ground : p.micro)
                                    }
                                    Text("C\(barIdx + 1)")
                                        .font(.system(size: 8.5, weight: .bold, design: .monospaced))
                                        .foregroundStyle(isCurrent ? p.ground : p.brass)
                                }
                                Text(bar.label)
                                    .font(.system(size: 9.6, weight: .semibold))
                                    .foregroundStyle(isCurrent ? p.ground : p.ink)
                                    .lineLimit(1)
                            }
                            .frame(minWidth: ensemble.barCount > 8 ? 82 : 76, maxWidth: .infinity)
                            .padding(.vertical, 6.5)
                            .padding(.horizontal, 4)
                            .background(
                                RoundedRectangle(cornerRadius: arch.controlRadius, style: .continuous)
                                    .fill(
                                        isCurrent
                                            ? p.brass
                                            : (inLoop
                                                ? p.statusOk.opacity(p.isLight ? 0.12 : 0.15)
                                                : (isModulationPoint
                                                    ? p.micro.opacity(p.isLight ? 0.11 : 0.14)
                                                    : p.ink.opacity(p.isLight ? 0.040 : 0.060)))
                                    )
                            )
                            .overlay(
                                RoundedRectangle(cornerRadius: arch.controlRadius, style: .continuous)
                                    .stroke(
                                        isCurrent
                                            ? p.brass
                                            : (inLoop
                                                ? p.statusOk.opacity(0.55)
                                                : (isModulationPoint
                                                    ? p.micro.opacity(0.45)
                                                    : (isSelected ? p.brass.opacity(0.45) : p.line.opacity(0.28)))),
                                        lineWidth: (isCurrent || inLoop) ? 1.2 : 0.85
                                    )
                            )
                        }
                        .menuStyle(.borderlessButton)
                    }
                }
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 9)
        .sayrSmokeGlass(palette: p, cornerRadius: arch.cardRadius, material: .hudWindow, tintOpacity: p.isLight ? 0.64 : 0.48)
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
                Text("Nenhum instrumento é imposto. Adicione livremente de 1 a 8 vozes entre 26 timbres acústicos 24-TET, grave direto dos instrumentos da suíte ou inicie por um arranjo curado.")
                    .font(.system(size: 11.5))
                    .foregroundStyle(p.muted)
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: 590)
            }

            LazyVGrid(columns: [GridItem(.adaptive(minimum: 138), spacing: 8)], spacing: 8) {
                ForEach(quickTemplates) { tpl in
                    let accent = familyAccentColor(for: tpl.family, palette: p)
                    Button {
                        if let added = ensemble.addVoice(from: tpl, bpm: state.bpm) {
                            ensemble.auditionTrack(added, state: state)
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
                        .background(RoundedRectangle(cornerRadius: arch.controlRadius + 2, style: .continuous).fill(p.elevated.opacity(p.isLight ? 0.78 : 0.62)))
                        .overlay(RoundedRectangle(cornerRadius: arch.controlRadius + 2, style: .continuous).stroke(accent.opacity(0.32), lineWidth: 0.9))
                    }
                    .buttonStyle(.plain)
                }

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
                    .background(RoundedRectangle(cornerRadius: arch.controlRadius + 2, style: .continuous).fill(p.brass.opacity(p.isLight ? 0.12 : 0.14)))
                    .overlay(RoundedRectangle(cornerRadius: arch.controlRadius + 2, style: .continuous).stroke(p.brass.opacity(0.55), lineWidth: 1.0))
                }
                .buttonStyle(.plain)
            }

            HStack(spacing: 8) {
                Text("OU EXPLORE UM ARRANJO CURADO:")
                    .font(.system(size: 8.8, weight: .bold, design: .monospaced))
                    .tracking(1.0)
                    .foregroundStyle(p.muted)
                ForEach(TakhtArrangementPreset.builtInPresets) { preset in
                    Button {
                        ensemble.loadPreset(preset)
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
        .sayrSmokeGlass(palette: p, cornerRadius: arch.cardRadius + 4, material: .hudWindow, tintOpacity: p.isLight ? 0.66 : 0.48, borderAccent: p.brass.opacity(0.30))
    }
}
