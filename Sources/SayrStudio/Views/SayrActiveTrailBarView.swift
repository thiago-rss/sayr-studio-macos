import SwiftUI

private final class ActiveTrailBarUIState: ObservableObject {
    @Published var showGoal: Bool = false
}

/// Barra compacta de navegação de trilha `.sayrpack/v3` ativa dentro dos estúdios.
/// Montada no fluxo vertical do `SanctuaryShellView` (zero sobreposição com braços/canvas).
struct SayrActiveTrailBarView: View {
    @ObservedObject var state: StudioState
    @StateObject private var ui = ActiveTrailBarUIState()

    var body: some View {
        if let trail = state.activeTrailPack, !trail.steps.isEmpty {
            let p = state.palette
            let clampedIdx = max(0, min(trail.steps.count - 1, state.activeTrailStepIndex))
            let step = trail.steps[clampedIdx]
            let hairline = p.ink.opacity(p.isLight ? 0.12 : 0.14)

            VStack(alignment: .leading, spacing: 6) {
                HStack(spacing: 10) {
                    // Trail & Step Progress Pill
                    HStack(spacing: 6) {
                        Image(systemName: "point.topleft.down.to.point.bottomright.curvepath")
                            .font(.system(size: 10.5, weight: .bold))
                            .foregroundStyle(p.brass)
                        Text("TRILHA \(clampedIdx + 1)/\(trail.steps.count)")
                            .font(.system(size: 9, weight: .bold, design: .monospaced))
                            .tracking(1.1)
                            .foregroundStyle(p.brass)
                    }
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(Capsule().fill(p.brass.opacity(p.isLight ? 0.14 : 0.18)))
                    .overlay(Capsule().stroke(p.brass.opacity(0.42), lineWidth: 0.8))

                    // Current Step Title
                    VStack(alignment: .leading, spacing: 1) {
                        Text(step.title)
                            .font(.system(size: 11.5, weight: .semibold))
                            .foregroundStyle(p.ink)
                            .lineLimit(1)
                        Text(trail.title)
                            .font(.system(size: 9.5))
                            .foregroundStyle(p.muted)
                            .lineLimit(1)
                    }

                    Spacer(minLength: 8)

                    // Direct Step Pills
                    HStack(spacing: 4) {
                        ForEach(Array(trail.steps.enumerated()), id: \.offset) { idx, item in
                            let isCurrent = idx == clampedIdx
                            Button {
                                state.applyTrailStep(index: idx, openStudio: true)
                            } label: {
                                HStack(spacing: 4) {
                                    Text("\(idx + 1)")
                                        .font(.system(size: 9, weight: .bold, design: .monospaced))
                                    Text(item.studio.uppercased())
                                        .font(.system(size: 8.5, weight: .semibold, design: .monospaced))
                                }
                                .foregroundStyle(isCurrent ? p.ground : p.muted)
                                .padding(.horizontal, 7.5)
                                .padding(.vertical, 4)
                                .background(Capsule().fill(isCurrent ? p.brass : p.ink.opacity(p.isLight ? 0.05 : 0.08)))
                                .overlay(Capsule().stroke(isCurrent ? p.brass : hairline, lineWidth: 0.8))
                            }
                            .buttonStyle(.plain)
                            .help("Etapa \(idx + 1): \(item.title)")
                        }
                    }

                    // Prev / Next Controls
                    HStack(spacing: 4) {
                        Button {
                            state.previousTrailStep()
                        } label: {
                            Image(systemName: "chevron.left")
                                .font(.system(size: 10, weight: .bold))
                                .foregroundStyle(clampedIdx > 0 ? p.ink : p.muted.opacity(0.45))
                                .frame(width: 24, height: 24)
                                .background(Circle().fill(p.ink.opacity(p.isLight ? 0.05 : 0.08)))
                                .overlay(Circle().stroke(hairline, lineWidth: 0.8))
                        }
                        .buttonStyle(.plain)
                        .disabled(clampedIdx == 0)
                        .help("Etapa anterior")

                        Button {
                            state.advanceTrailStep()
                        } label: {
                            HStack(spacing: 4) {
                                Text(clampedIdx + 1 < trail.steps.count ? "Próxima" : "Reiniciar")
                                    .font(.system(size: 10, weight: .semibold))
                                Image(systemName: clampedIdx + 1 < trail.steps.count ? "chevron.right" : "arrow.counterclockwise")
                                    .font(.system(size: 9.5, weight: .bold))
                            }
                            .foregroundStyle(p.ink)
                            .padding(.horizontal, 9)
                            .padding(.vertical, 4.5)
                            .background(Capsule().fill(p.brass.opacity(p.isLight ? 0.20 : 0.24)))
                            .overlay(Capsule().stroke(p.brass.opacity(0.55), lineWidth: 0.85))
                        }
                        .buttonStyle(.plain)
                        .help(clampedIdx + 1 < trail.steps.count ? "Avançar para próxima etapa da trilha" : "Voltar para a Etapa 1")
                    }

                    // Toggle Goal Disclosure
                    if let goal = step.goal, !goal.isEmpty {
                        Button {
                            withAnimation(.easeInOut(duration: 0.16)) {
                                ui.showGoal.toggle()
                            }
                        } label: {
                            Image(systemName: ui.showGoal ? "info.circle.fill" : "info.circle")
                                .font(.system(size: 12, weight: .medium))
                                .foregroundStyle(ui.showGoal ? p.brass : p.muted)
                                .frame(width: 24, height: 24)
                        }
                        .buttonStyle(.plain)
                        .help(ui.showGoal ? "Ocultar objetivo da etapa" : "Ver objetivo da etapa")
                    }

                    // MTS-ESP Sync Indicator (1-click republish)
                    if !state.lastMTSESPStatus.isEmpty {
                        Button {
                            state.publishActiveMaqamToMTSESP(labelOverride: "\(state.currentMaqam.name) · \(step.title)")
                            state.whisper("MTS-ESP sincronizado: \(state.lastMTSESPStatus)")
                        } label: {
                            HStack(spacing: 4) {
                                Image(systemName: "bolt.horizontal.fill")
                                    .font(.system(size: 9, weight: .bold))
                                Text("MTS-ESP")
                                    .font(.system(size: 8.5, weight: .bold, design: .monospaced))
                            }
                            .foregroundStyle(p.statusOk)
                            .padding(.horizontal, 7.5)
                            .padding(.vertical, 4)
                            .background(Capsule().fill(p.statusOk.opacity(0.12)))
                            .overlay(Capsule().stroke(p.statusOk.opacity(0.35), lineWidth: 0.8))
                        }
                        .buttonStyle(.plain)
                        .help("Re-sincronizar tabela microtonal 128 notas no MTS-ESP Master + SharedVault (\(state.lastMTSESPStatus))")
                    }

                    // Dismiss Trail
                    Button {
                        withAnimation(.easeInOut(duration: 0.16)) {
                            state.dismissActiveTrail()
                        }
                    } label: {
                        Image(systemName: "xmark")
                            .font(.system(size: 9.5, weight: .bold))
                            .foregroundStyle(p.muted)
                            .frame(width: 22, height: 22)
                            .background(Circle().fill(p.ink.opacity(p.isLight ? 0.04 : 0.07)))
                    }
                    .buttonStyle(.plain)
                    .help("Encerrar barra de trilha ativa")
                }

                if ui.showGoal, let goal = step.goal, !goal.isEmpty {
                    HStack(spacing: 6) {
                        Text("OBJETIVO:")
                            .font(.system(size: 8.5, weight: .bold, design: .monospaced))
                            .foregroundStyle(p.brass)
                        Text(goal)
                            .font(.system(size: 11))
                            .foregroundStyle(p.muted)
                            .fixedSize(horizontal: false, vertical: true)
                        Spacer(minLength: 0)
                    }
                    .padding(.top, 2)
                }
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 7)
            .sayrSmokeGlass(
                palette: p,
                cornerRadius: 12,
                material: .hudWindow,
                tintOpacity: p.isLight ? 0.56 : 0.50,
                borderAccent: p.brass.opacity(0.32),
                shadowRadius: 8
            )
            .padding(.horizontal, 16)
            .padding(.bottom, 6)
        }
    }
}
