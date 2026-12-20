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

    let quickModulations: [(id: String, name: String)] = [
        ("bayati", "Bayati"),
        ("rast", "Rast"),
        ("hijaz", "Hijaz"),
        ("nahawand", "Nahawand"),
        ("kurd", "Kurd"),
        ("saba", "Saba"),
        ("sikah", "Sikah"),
        ("ajam", "Ajam")
    ]

    let quickAddTemplateIds: [String] = [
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
    func ensemblePopoverContent(index: Int, palette p: SayrPalette) -> some View {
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
                                ensemble.loadPreset(preset, autoPlayWith: state)
                                state.whisper("Sayr Ensemble: \(preset.title) · Reproduzindo")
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

}
