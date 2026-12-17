import SwiftUI

private final class DossierTrainingState: ObservableObject {
    @Published var quizActive: Bool = false
    @Published var targetStepQ: Int? = nil
    @Published var lastGuessedStepQ: Int? = nil
    @Published var lastGuessCorrect: Bool? = nil
    @Published var streak: Int = 0
    @Published var totalHits: Int = 0
}

struct StudyDossiersView: View {
    @ObservedObject var state: StudioState
    @StateObject private var train = DossierTrainingState()

    var body: some View {
        let p = state.palette
        let dossier = state.selectedDossier
        let hairline = p.ink.opacity(p.isLight ? 0.10 : 0.13)
        let dossierMaqam = state.allMaqamat.first { $0.id == dossier.maqamId } ?? state.currentMaqam
        let rootName = MicrotonalTheory.roots.first { $0.id == dossier.rootQ }?.label ?? "C"

        ZStack {
            Color.black.opacity(p.isLight ? 0.28 : 0.60)
                .ignoresSafeArea()
                .onTapGesture { state.studyDrawerOpen = false }

            VStack(spacing: 0) {
                // Header Bar (Smoke & Mirrors Native Glass)
                HStack(alignment: .center, spacing: 12) {
                    SayrBrandMedallionView(palette: p, size: 32)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("DOSSIÊS DE ESTUDO & TREINO AUDITIVO · 24-TET")
                            .font(.system(size: 9.5, weight: .bold))
                            .tracking(1.7)
                            .foregroundStyle(p.brass)
                        Text("Biblioteca Curatorial de Maqam, Tetracordes, Ritmos & Fusão")
                            .font(.system(size: 19, weight: .medium, design: .serif))
                            .foregroundStyle(p.ink)
                    }

                    Spacer()

                    Button {
                        state.playSayrPreview()
                    } label: {
                        Label("Ouvir Escala Atual", systemImage: "play.fill")
                            .font(.system(size: 11, weight: .semibold))
                            .padding(.horizontal, 12)
                            .padding(.vertical, 6)
                            .background(Capsule().fill(p.brass.opacity(p.isLight ? 0.18 : 0.22)))
                            .overlay(Capsule().stroke(p.brass.opacity(0.48), lineWidth: 0.85))
                            .foregroundStyle(p.brass)
                    }
                    .buttonStyle(.plain)

                    Button {
                        state.studyDrawerOpen = false
                    } label: {
                        Image(systemName: "xmark")
                            .font(.system(size: 11, weight: .bold))
                            .foregroundStyle(p.muted)
                            .frame(width: 30, height: 30)
                            .background(Circle().fill(p.ink.opacity(p.isLight ? 0.06 : 0.09)))
                            .overlay(Circle().stroke(hairline, lineWidth: 0.8))
                    }
                    .buttonStyle(.plain)
                    .help("Fechar dossiês (⌘J)")
                }
                .padding(.horizontal, 22)
                .padding(.vertical, 15)
                .overlay(alignment: .bottom) {
                    Rectangle()
                        .fill(LinearGradient(colors: [Color.clear, hairline, Color.clear], startPoint: .leading, endPoint: .trailing))
                        .frame(height: 1)
                }

                // Chapter Filter Pills
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 6) {
                        ForEach(StudyDossierLibrary.chapters, id: \.self) { chap in
                            let active = state.studyChapterFilter == chap
                            Button {
                                state.studyChapterFilter = chap
                                if let first = state.filteredDossiers.first,
                                   !state.filteredDossiers.contains(where: { $0.id == state.selectedDossierId }) {
                                    state.selectedDossierId = first.id
                                    resetQuiz()
                                }
                            } label: {
                                Text(chap)
                                    .font(.system(size: 11, weight: active ? .semibold : .medium))
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 5.5)
                                    .background(Capsule().fill(active ? p.brass.opacity(p.isLight ? 0.20 : 0.24) : p.ink.opacity(p.isLight ? 0.05 : 0.07)))
                                    .overlay(Capsule().stroke(active ? p.brass.opacity(0.55) : hairline, lineWidth: 0.85))
                                    .foregroundStyle(active ? p.brass : p.ink)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.horizontal, 22)
                    .padding(.vertical, 10)
                }
                .overlay(alignment: .bottom) {
                    Rectangle().fill(hairline).frame(height: 0.8)
                }

                // Split Master-Detail Body
                HStack(spacing: 0) {
                    // Left Dossier Index
                    ScrollView {
                        VStack(alignment: .leading, spacing: 7) {
                            ForEach(state.filteredDossiers) { item in
                                let selected = item.id == dossier.id
                                Button {
                                    state.selectedDossierId = item.id
                                    resetQuiz()
                                } label: {
                                    VStack(alignment: .leading, spacing: 3) {
                                        Text(item.chapter.uppercased())
                                            .font(.system(size: 8.5, weight: .bold, design: .monospaced))
                                            .foregroundStyle(selected ? p.brass : p.muted)
                                        Text(item.title)
                                            .font(.system(size: 13, weight: .semibold, design: .serif))
                                            .foregroundStyle(p.ink)
                                            .lineLimit(2)
                                        Text(item.subtitle)
                                            .font(.system(size: 10.5))
                                            .foregroundStyle(p.muted)
                                            .lineLimit(2)
                                    }
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    .padding(11)
                                    .background(
                                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                                            .fill(selected ? p.brass.opacity(p.isLight ? 0.14 : 0.18) : Color.clear)
                                    )
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                                            .stroke(selected ? p.brass.opacity(0.45) : Color.clear, lineWidth: 0.9)
                                    )
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        .padding(12)
                    }
                    .frame(width: 286)
                    .background(p.ground.opacity(p.isLight ? 0.25 : 0.26))
                    .overlay(alignment: .trailing) {
                        Rectangle().fill(hairline).frame(width: 0.8)
                    }

                    // Right Editorial Reading & Interactive Training Pane
                    ScrollView {
                        VStack(alignment: .leading, spacing: 15) {
                            VStack(alignment: .leading, spacing: 5) {
                                Text(dossier.chapter.uppercased())
                                    .font(.system(size: 9.5, weight: .bold))
                                    .tracking(1.5)
                                    .foregroundStyle(p.brass)

                                Text(dossier.title)
                                    .font(.system(size: 25, weight: .medium, design: .serif))
                                    .foregroundStyle(p.ink)

                                Text(dossier.subtitle)
                                    .font(.system(size: 13.5, design: .serif))
                                    .italic()
                                    .foregroundStyle(p.muted)
                            }

                            // Tags
                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack(spacing: 6) {
                                    ForEach(dossier.tags, id: \.self) { tag in
                                        Text(tag)
                                            .font(.system(size: 10, weight: .semibold, design: .monospaced))
                                            .foregroundStyle(p.brass)
                                            .padding(.horizontal, 9)
                                            .padding(.vertical, 4)
                                            .background(Capsule().fill(p.brass.opacity(0.13)))
                                            .overlay(Capsule().stroke(p.brass.opacity(0.32), lineWidth: 0.8))
                                    }
                                }
                            }

                            // Interactive Training Lab ("Laboratório de Treino do Dossiê")
                            dossierTrainingLab(dossier: dossier, maqam: dossierMaqam, rootName: rootName, palette: p, hairline: hairline)

                            // Editorial Dossier Blocks
                            dossierCard(label: "ESTRUTURA & PERCURSO MELÓDICO", accent: p.brass, bodyText: dossier.structure, palette: p, hairline: hairline)
                            dossierCard(label: "TEMPERAMENTO & ENTONAÇÃO VIVA", accent: p.micro, bodyText: dossier.temperament, palette: p, hairline: hairline)
                            dossierCard(label: "ARMADILHA CLÁSSICA A EVITAR", accent: p.statusWarn, bodyText: dossier.pitfall, palette: p, hairline: hairline)

                            // Repertoire References
                            VStack(alignment: .leading, spacing: 8) {
                                Text("REPERTÓRIO DE REFERÊNCIA")
                                    .font(.system(size: 9.5, weight: .bold))
                                    .tracking(1.4)
                                    .foregroundStyle(p.accentBlue)

                                ForEach(dossier.repertoire) { ref in
                                    VStack(alignment: .leading, spacing: 4) {
                                        HStack {
                                            Text(ref.piece)
                                                .font(.system(size: 13.5, weight: .semibold, design: .serif))
                                                .foregroundStyle(p.ink)
                                            Text("— \(ref.artist)")
                                                .font(.system(size: 12, design: .serif))
                                                .italic()
                                                .foregroundStyle(p.muted)
                                        }
                                        Text(ref.listenFor)
                                            .font(.system(size: 12))
                                            .lineSpacing(2.5)
                                            .foregroundStyle(p.ink.opacity(0.88))
                                            .fixedSize(horizontal: false, vertical: true)
                                    }
                                    .padding(13)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(p.ink.opacity(p.isLight ? 0.04 : 0.05)))
                                    .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(hairline, lineWidth: 0.8))
                                }
                            }
                        }
                        .padding(22)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                }
            }
            .frame(maxWidth: 990, maxHeight: 690)
            .sayrSmokeGlass(palette: p, cornerRadius: 26, material: .hudWindow, tintOpacity: p.isLight ? 0.78 : 0.72, borderAccent: p.brass.opacity(0.30), shadowRadius: 36)
            .padding(24)
        }
    }

    // MARK: - Interactive Ear & Studio Practice Lab inside each Dossier

    private func dossierTrainingLab(
        dossier: StudyDossier,
        maqam: MaqamDefinition,
        rootName: String,
        palette p: SayrPalette,
        hairline: Color
    ) -> some View {
        let baseQ = 120 + dossier.rootQ

        return VStack(alignment: .leading, spacing: 11) {
            HStack(spacing: 8) {
                Image(systemName: "ear.and.waveform")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(p.brass)
                Text("LABORATÓRIO DE TREINO · \(maqam.name.uppercased()) (\(rootName)) · \(dossier.bpm) BPM")
                    .font(.system(size: 9.5, weight: .bold))
                    .tracking(1.3)
                    .foregroundStyle(p.brass)
                Spacer()
                if train.streak > 0 {
                    Text("Sequência: \(train.streak) · Acertos: \(train.totalHits)")
                        .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                        .foregroundStyle(p.statusOk)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background(Capsule().fill(p.statusOk.opacity(0.14)))
                }
            }

            // Primary Practice CTAs
            HStack(spacing: 8) {
                Button {
                    state.applyDossier(dossier, playPreview: true)
                } label: {
                    Label("Aplicar & Ouvir", systemImage: "play.circle.fill")
                        .font(.system(size: 11.5, weight: .semibold))
                        .padding(.horizontal, 13)
                        .padding(.vertical, 7)
                        .background(Capsule().fill(p.brass.opacity(p.isLight ? 0.22 : 0.26)))
                        .overlay(Capsule().stroke(p.brass.opacity(0.55), lineWidth: 0.9))
                        .foregroundStyle(p.ink)
                }
                .buttonStyle(.plain)

                Button {
                    state.applyDossier(dossier, playPreview: false)
                    if !state.droneEnabled { state.toggleDrone() }
                    if !state.transportRunning { state.toggleTransport() }
                    state.whisper("Treino ativo: Drone 3:2 + \(state.currentIqa.name) (\(dossier.bpm) BPM)")
                } label: {
                    Label("Praticar com Drone + Ritmo", systemImage: "metronome")
                        .font(.system(size: 11, weight: .medium))
                        .padding(.horizontal, 12)
                        .padding(.vertical, 7)
                        .background(Capsule().fill(p.ink.opacity(p.isLight ? 0.05 : 0.07)))
                        .overlay(Capsule().stroke(hairline, lineWidth: 0.85))
                        .foregroundStyle(p.ink)
                }
                .buttonStyle(.plain)

                Button {
                    state.applyDossier(dossier, playPreview: false)
                    state.activePortal = .oud
                    state.mirrorPortal = .melograph
                    state.mirrorOpen = true
                    state.inSanctuary = false
                    state.studyDrawerOpen = false
                } label: {
                    Label("Treinar no Melograph", systemImage: "waveform.path.ecg")
                        .font(.system(size: 11, weight: .medium))
                        .padding(.horizontal, 12)
                        .padding(.vertical, 7)
                        .background(Capsule().fill(p.accentBlue.opacity(0.14)))
                        .overlay(Capsule().stroke(p.accentBlue.opacity(0.42), lineWidth: 0.85))
                        .foregroundStyle(p.accentBlue)
                }
                .buttonStyle(.plain)

                Spacer()

                Button {
                    startEarChallenge(maqam: maqam, baseQ: baseQ)
                } label: {
                    Label(train.quizActive ? "Repetir Nota" : "Testar Ouvido", systemImage: "ear.fill")
                        .font(.system(size: 11, weight: .semibold))
                        .padding(.horizontal, 12)
                        .padding(.vertical, 7)
                        .background(Capsule().fill(p.micro.opacity(0.18)))
                        .overlay(Capsule().stroke(p.micro.opacity(0.50), lineWidth: 0.85))
                        .foregroundStyle(p.micro)
                }
                .buttonStyle(.plain)
            }

            // Interactive Degree Pills (Click to listen OR answer Ear Training challenge)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 6) {
                    ForEach(Array(maqam.steps24.enumerated()), id: \.offset) { idx, step in
                        let noteQ = baseQ + step
                        let noteLbl = MicrotonalTheory.pitchClassLabel(forQuarterTone: noteQ)
                        let isMicro = step % 2 != 0
                        let isGuessed = train.lastGuessedStepQ == step
                        let badgeColor: Color = {
                            if isGuessed, let ok = train.lastGuessCorrect {
                                return ok ? p.statusOk : p.statusDanger
                            }
                            if step == 0 { return p.luthier.rootGem }
                            if isMicro { return p.luthier.microGem }
                            return p.ink.opacity(p.isLight ? 0.06 : 0.08)
                        }()

                        Button {
                            handleDegreeTap(stepQ: step, noteQ: noteQ, maqam: maqam, baseQ: baseQ)
                        } label: {
                            VStack(spacing: 2) {
                                Text(noteLbl)
                                    .font(.system(size: 11.5, weight: .bold))
                                Text("\(idx + 1)º · \(step * 50)¢")
                                    .font(.system(size: 8.5, design: .monospaced))
                                    .opacity(0.84)
                            }
                            .padding(.horizontal, 11)
                            .padding(.vertical, 6)
                            .background(Capsule().fill(badgeColor))
                            .overlay(Capsule().stroke((step == 0 || isMicro || isGuessed) ? Color.white.opacity(0.25) : hairline, lineWidth: 0.85))
                            .foregroundStyle((step == 0 || isMicro || isGuessed) ? Color(hex: 0xFFFDF8) : p.ink)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }

            if train.quizActive {
                HStack(spacing: 8) {
                    if let ok = train.lastGuessCorrect {
                        Text(ok ? "Acertou! Clique em “Repetir Nota” ou aguarde o próximo grau." : "Tente novamente — ouça a tônica e compare com a nota sorteada.")
                            .font(.system(size: 11, weight: .medium))
                            .foregroundStyle(ok ? p.statusOk : p.statusWarn)
                    } else {
                        Text("Desafio ativo: clique no grau acima correspondente à nota tocada após a tônica.")
                            .font(.system(size: 11, weight: .medium))
                            .foregroundStyle(p.muted)
                    }
                    Spacer()
                    Button("Encerrar Treino") {
                        resetQuiz()
                    }
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundStyle(p.muted)
                    .buttonStyle(.plain)
                }
            }
        }
        .padding(14)
        .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(p.brass.opacity(p.isLight ? 0.07 : 0.08)))
        .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(p.brass.opacity(0.28), lineWidth: 0.9))
    }

    private func startEarChallenge(maqam: MaqamDefinition, baseQ: Int) {
        if !train.quizActive || train.targetStepQ == nil {
            let candidates = maqam.steps24.filter { $0 > 0 }
            train.targetStepQ = candidates.randomElement() ?? maqam.steps24.last ?? 14
            train.quizActive = true
            train.lastGuessedStepQ = nil
            train.lastGuessCorrect = nil
        }
        guard let target = train.targetStepQ else { return }
        // Play reference tonic, then target degree
        state.playNote(quarterTone: baseQ, velocity: 0.72, recordToMotif: false)
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.42) {
            state.playNote(quarterTone: baseQ + target, velocity: 0.90, recordToMotif: false)
        }
    }

    private func handleDegreeTap(stepQ: Int, noteQ: Int, maqam: MaqamDefinition, baseQ: Int) {
        state.playNote(quarterTone: noteQ, velocity: 0.85, recordToMotif: false)
        guard train.quizActive, let target = train.targetStepQ else { return }
        train.lastGuessedStepQ = stepQ
        if stepQ == target {
            train.lastGuessCorrect = true
            train.streak += 1
            train.totalHits += 1
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.85) {
                guard train.quizActive else { return }
                let candidates = maqam.steps24.filter { $0 > 0 && $0 != target }
                train.targetStepQ = candidates.randomElement() ?? target
                train.lastGuessedStepQ = nil
                train.lastGuessCorrect = nil
                startEarChallenge(maqam: maqam, baseQ: baseQ)
            }
        } else {
            train.lastGuessCorrect = false
            train.streak = 0
        }
    }

    private func resetQuiz() {
        train.quizActive = false
        train.targetStepQ = nil
        train.lastGuessedStepQ = nil
        train.lastGuessCorrect = nil
    }

    private func dossierCard(label: String, accent: Color, bodyText: String, palette p: SayrPalette, hairline: Color) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(label)
                .font(.system(size: 9.5, weight: .bold))
                .tracking(1.4)
                .foregroundStyle(accent)
            Text(bodyText)
                .font(.system(size: 13))
                .lineSpacing(3.5)
                .foregroundStyle(p.ink.opacity(0.92))
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 15, style: .continuous).fill(p.ink.opacity(p.isLight ? 0.04 : 0.05)))
        .overlay(RoundedRectangle(cornerRadius: 15, style: .continuous).stroke(hairline, lineWidth: 0.8))
    }
}
