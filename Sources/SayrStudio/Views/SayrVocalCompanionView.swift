import SwiftUI

private final class VocalCompanionUIState: ObservableObject {
    @Published var subTab: Int = 0 // 0 = Prática & Vocalizes, 1 = Teoria Vocal Microtonal
}

/// Companion de Afinação Vocal 24-TET + Base Teórica de Canto Microtonal.
/// Substitui o uso do piano físico para vocalizes e prática de entonação em múltiplos registros vocais.
struct SayrVocalCompanionView: View {
    @ObservedObject var state: StudioState
    var compact: Bool = false
    @StateObject private var ui = VocalCompanionUIState()

    var body: some View {
        let p = state.palette
        let reg = state.vocalRegister
        let entity = state.activeEntity
        let alignedRootQ = reg.octaveAlignedRootQ(rootQ: state.rootQ)
        let alignedRootLabel = MicrotonalTheory.noteLabel(forQuarterTone: alignedRootQ)
        let verdict = SayrVocalCompanionEngine.analyzePhrase(
            samples: state.offlineAnalysis?.samples ?? state.pitchHistory,
            entity: entity,
            rootQ: state.rootQ
        )

        VStack(alignment: .leading, spacing: 10) {
            // Header + 2-Tab Switcher
            HStack(spacing: 8) {
                Image(systemName: "waveform.and.mic")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundStyle(p.brass)
                Text(SayrStrings.t("vocal.title", lang: state.appLanguage))
                    .font(.system(size: 11, weight: .bold, design: .monospaced))
                    .foregroundStyle(p.brass)
                Spacer()
                HStack(spacing: 3) {
                    subTabPill(SayrStrings.t("vocal.tab.practice", lang: state.appLanguage), active: ui.subTab == 0, palette: p) {
                        ui.subTab = 0
                    }
                    subTabPill(SayrStrings.t("vocal.tab.theory", lang: state.appLanguage), active: ui.subTab == 1, palette: p) {
                        ui.subTab = 1
                    }
                }
            }

            if ui.subTab == 0 {
                ScrollView(.vertical, showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 10) {
                        // 1. Vocal Register Selector (6 physiological registers)
                        VStack(alignment: .leading, spacing: 5) {
                            HStack {
                                Text(SayrStrings.t("vocal.register", lang: state.appLanguage).uppercased())
                                    .font(.system(size: 8.5, weight: .bold, design: .monospaced))
                                    .tracking(1.0)
                                    .foregroundStyle(p.muted)
                                Spacer()
                                Text("\(reg.rangeLabel) · Passaggio \(reg.passaggioLabel)")
                                    .font(.system(size: 9, weight: .semibold, design: .monospaced))
                                    .foregroundStyle(p.micro)
                            }

                            LazyVGrid(columns: [GridItem(.adaptive(minimum: compact ? 86 : 98), spacing: 5)], spacing: 5) {
                                ForEach(VocalRegister.allCases) { r in
                                    let active = state.vocalRegister == r
                                    Button {
                                        state.vocalRegister = r
                                        state.whisper("Registro vocal: \(r.label) (\(r.rangeLabel))")
                                    } label: {
                                        VStack(spacing: 1) {
                                            Text(r.shortLabel)
                                                .font(.system(size: 10, weight: active ? .bold : .semibold))
                                                .foregroundStyle(active ? p.ground : p.ink)
                                            Text(r.rangeLabel)
                                                .font(.system(size: 8, design: .monospaced))
                                                .foregroundStyle(active ? p.ground.opacity(0.85) : p.muted)
                                        }
                                        .frame(maxWidth: .infinity)
                                        .padding(.vertical, 5)
                                        .background(RoundedRectangle(cornerRadius: 7).fill(active ? p.brass : p.elevated))
                                        .overlay(RoundedRectangle(cornerRadius: 7).stroke(active ? p.brass : p.line, lineWidth: 0.9))
                                    }
                                    .buttonStyle(.plain)
                                }
                            }

                            Text(reg.voiceDescription)
                                .font(.system(size: 10))
                                .foregroundStyle(p.muted)
                                .fixedSize(horizontal: false, vertical: true)
                        }

                        // 2. Piano-Free 24-TET Vocalize Selector & Player
                        VStack(alignment: .leading, spacing: 6) {
                            HStack {
                                Text(SayrStrings.t("vocal.exercises", lang: state.appLanguage).uppercased())
                                    .font(.system(size: 8.5, weight: .bold, design: .monospaced))
                                    .tracking(1.0)
                                    .foregroundStyle(p.muted)
                                Spacer()
                                Text("Tônica na voz: \(alignedRootLabel)")
                                    .font(.system(size: 9, weight: .bold, design: .monospaced))
                                    .foregroundStyle(p.brass)
                            }

                            LazyVGrid(columns: [GridItem(.adaptive(minimum: compact ? 92 : 112), spacing: 5)], spacing: 5) {
                                ForEach(VocalExerciseKind.allCases) { kind in
                                    let sel = state.vocalExerciseKind == kind
                                    Button {
                                        state.vocalExerciseKind = kind
                                    } label: {
                                        Text(kind.shortLabel)
                                            .font(.system(size: 10, weight: sel ? .bold : .medium))
                                            .foregroundStyle(sel ? p.brass : p.ink)
                                            .frame(maxWidth: .infinity)
                                            .padding(.vertical, 5.5)
                                            .background(Capsule().fill(sel ? p.brass.opacity(0.18) : p.control))
                                            .overlay(Capsule().stroke(sel ? p.brass.opacity(0.65) : p.line, lineWidth: 0.9))
                                    }
                                    .buttonStyle(.plain)
                                }
                            }

                            Text(state.vocalExerciseKind.subtitle)
                                .font(.system(size: 10))
                                .foregroundStyle(p.muted)
                                .fixedSize(horizontal: false, vertical: true)

                            HStack(spacing: 6) {
                                Button {
                                    state.playVocalExercise()
                                } label: {
                                    Label(SayrStrings.t("vocal.play_ref", lang: state.appLanguage), systemImage: "play.fill")
                                        .font(.system(size: 10.5, weight: .bold))
                                        .foregroundStyle(p.ground)
                                        .padding(.horizontal, 11)
                                        .padding(.vertical, 6)
                                        .background(Capsule().fill(p.brass))
                                }
                                .buttonStyle(.plain)

                                Button {
                                    state.toggleDrone()
                                } label: {
                                    Label(state.droneEnabled ? "Drone ON" : "Drone 3:2", systemImage: "waveform")
                                        .font(.system(size: 10, weight: .semibold))
                                        .foregroundStyle(state.droneEnabled ? p.statusOk : p.ink)
                                        .padding(.horizontal, 9)
                                        .padding(.vertical, 6)
                                        .background(Capsule().fill(state.droneEnabled ? p.statusOk.opacity(0.16) : p.control))
                                        .overlay(Capsule().stroke(state.droneEnabled ? p.statusOk.opacity(0.55) : p.line, lineWidth: 0.9))
                                }
                                .buttonStyle(.plain)

                                Button {
                                    if !state.micListening { state.toggleMic() }
                                    if state.activePortal != .melograph { state.enterPortal(.melograph) }
                                } label: {
                                    Label(state.micListening ? "Ouvindo" : "Cantar", systemImage: state.micListening ? "mic.fill" : "mic")
                                        .font(.system(size: 10, weight: .semibold))
                                        .foregroundStyle(state.micListening ? p.statusDanger : p.ink)
                                        .padding(.horizontal, 9)
                                        .padding(.vertical, 6)
                                        .background(Capsule().fill(state.micListening ? p.statusDanger.opacity(0.16) : p.control))
                                        .overlay(Capsule().stroke(state.micListening ? p.statusDanger.opacity(0.55) : p.line, lineWidth: 0.9))
                                }
                                .buttonStyle(.plain)
                            }
                        }

                        // 3. Actionable Per-Degree Intonation Verdict
                        VStack(alignment: .leading, spacing: 5) {
                            HStack {
                                Text("VEREDITO DE ENTONAÇÃO")
                                    .font(.system(size: 8.5, weight: .bold, design: .monospaced))
                                    .tracking(1.0)
                                    .foregroundStyle(p.muted)
                                Spacer()
                                if verdict.totalSamples > 0 {
                                    Text("\(verdict.accuracyPct)% em ±15¢")
                                        .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                                        .foregroundStyle(verdict.accuracyPct >= 75 ? p.statusOk : p.brass)
                                }
                            }

                            Text(verdict.headline)
                                .font(.system(size: 11, weight: .semibold))
                                .foregroundStyle(p.ink)

                            Text(verdict.actionableTip)
                                .font(.system(size: 10))
                                .foregroundStyle(p.muted)
                                .fixedSize(horizontal: false, vertical: true)

                            if !verdict.degreeBreakdown.isEmpty {
                                HStack(spacing: 5) {
                                    ForEach(verdict.degreeBreakdown) { deg in
                                        let ok = abs(deg.avgCents) <= 15.0
                                        let col = ok ? p.statusOk : (abs(deg.avgCents) <= 28.0 ? p.brass : p.micro)
                                        VStack(spacing: 1) {
                                            Text(deg.noteLabel)
                                                .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                                                .foregroundStyle(p.ink)
                                            Text(String(format: "%+.0f¢", deg.avgCents))
                                                .font(.system(size: 8.5, weight: .semibold, design: .monospaced))
                                                .foregroundStyle(col)
                                        }
                                        .padding(.horizontal, 7)
                                        .padding(.vertical, 3.5)
                                        .background(RoundedRectangle(cornerRadius: 6).fill(col.opacity(0.12)))
                                        .overlay(RoundedRectangle(cornerRadius: 6).stroke(col.opacity(0.40), lineWidth: 0.8))
                                    }
                                }
                            }
                        }
                        .padding(9)
                        .background(RoundedRectangle(cornerRadius: 10).fill(p.elevated.opacity(0.75)))
                        .overlay(RoundedRectangle(cornerRadius: 10).stroke(p.line.opacity(0.75), lineWidth: 0.8))
                    }
                }
            } else {
                // Sub-tab 1: Base Teórica de Canto Microtonal (6 Capítulos)
                let activeChapter = VocalMicrotonalLibrary.chapter(id: state.vocalActiveChapterId)
                ScrollView(.vertical, showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 8) {
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 5) {
                                ForEach(VocalMicrotonalLibrary.chapters) { ch in
                                    let active = ch.id == activeChapter.id
                                    Button {
                                        state.vocalActiveChapterId = ch.id
                                    } label: {
                                        Text("\(ch.number). \(ch.title.components(separatedBy: " ").prefix(2).joined(separator: " "))")
                                            .font(.system(size: 9.5, weight: active ? .bold : .medium))
                                            .foregroundStyle(active ? p.ground : p.ink)
                                            .padding(.horizontal, 9)
                                            .padding(.vertical, 4.5)
                                            .background(Capsule().fill(active ? p.brass : p.control))
                                            .overlay(Capsule().stroke(active ? p.brass : p.line, lineWidth: 0.8))
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                        }

                        VStack(alignment: .leading, spacing: 6) {
                            Text("CAPÍTULO \(activeChapter.number) · CANTO MICROTONAL")
                                .font(.system(size: 8.5, weight: .bold, design: .monospaced))
                                .tracking(1.1)
                                .foregroundStyle(p.brass)

                            Text(activeChapter.title)
                                .font(.system(size: 13.5, weight: .semibold, design: .serif))
                                .foregroundStyle(p.ink)

                            Text(activeChapter.subtitle)
                                .font(.system(size: 10.5, weight: .medium))
                                .italic()
                                .foregroundStyle(p.muted)

                            Text(activeChapter.summary)
                                .font(.system(size: 11))
                                .foregroundStyle(p.ink.opacity(0.92))
                                .fixedSize(horizontal: false, vertical: true)

                            VStack(alignment: .leading, spacing: 4) {
                                ForEach(activeChapter.keyTakeaways, id: \.self) { point in
                                    HStack(alignment: .top, spacing: 6) {
                                        Circle().fill(p.brass).frame(width: 4.5, height: 4.5).padding(.top, 5)
                                        Text(point)
                                            .font(.system(size: 10.5))
                                            .foregroundStyle(p.ink.opacity(0.88))
                                            .fixedSize(horizontal: false, vertical: true)
                                    }
                                }
                            }
                            .padding(.top, 2)

                            HStack(spacing: 6) {
                                Image(systemName: "lightbulb.fill")
                                    .font(.system(size: 10))
                                    .foregroundStyle(p.micro)
                                Text(activeChapter.recommendedTip)
                                    .font(.system(size: 10))
                                    .foregroundStyle(p.muted)
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                            .padding(8)
                            .background(RoundedRectangle(cornerRadius: 8).fill(p.micro.opacity(0.10)))

                            Button {
                                state.entityMode = .maqam
                                state.maqamId = activeChapter.recommendedMaqamId
                                state.vocalExerciseKind = activeChapter.practiceDrill
                                state.persistPrefs()
                                state.playVocalExercise()
                            } label: {
                                Label("Praticar Capítulo (\(activeChapter.practiceDrill.shortLabel))", systemImage: "play.fill")
                                    .font(.system(size: 10.5, weight: .bold))
                                    .foregroundStyle(p.ground)
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 6)
                                    .background(Capsule().fill(p.brass))
                            }
                            .buttonStyle(.plain)
                            .padding(.top, 2)
                        }
                        .padding(10)
                        .background(RoundedRectangle(cornerRadius: 10).fill(p.elevated.opacity(0.75)))
                        .overlay(RoundedRectangle(cornerRadius: 10).stroke(p.line.opacity(0.75), lineWidth: 0.8))
                    }
                }
            }
        }
    }

    private func subTabPill(_ title: String, active: Bool, palette p: SayrPalette, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 9.5, weight: active ? .bold : .medium))
                .foregroundStyle(active ? p.ground : p.muted)
                .padding(.horizontal, 8)
                .padding(.vertical, 3.5)
                .background(Capsule().fill(active ? p.brass : p.control))
        }
        .buttonStyle(.plain)
    }
}
