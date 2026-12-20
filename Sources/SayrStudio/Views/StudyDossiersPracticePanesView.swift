import SwiftUI
import AppKit

extension StudyDossiersView {
    // MARK: - Tab 2: Coach & Prática (Call & Response + 10m Warmup + A/B Contrast + Ear Quiz)

    func coachPracticePane(_ active: StudyDossier, palette p: SayrPalette, arch: SayrArchitecture) -> some View {
        let maqam = state.allMaqamat.first { $0.id == active.maqamId } ?? MicrotonalTheory.maqamat[0]
        let baseQ = state.playbackBaseOctaveQ(rootQ: active.rootQ) + active.rootQ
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

    func repertoirePane(palette p: SayrPalette, arch: SayrArchitecture) -> some View {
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
                                let absQ = state.playbackBaseOctaveQ(rootQ: piece.rootQ) + piece.rootQ + note.offsetQ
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

    func notebookReviewPane(_ active: StudyDossier, palette p: SayrPalette, arch: SayrArchitecture) -> some View {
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

}
