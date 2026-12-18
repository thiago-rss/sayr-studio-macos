import SwiftUI

/// Overlay flutuante do Iqa' Studio exibido sobre outros estúdios (Oud, FretLab, MicroLab, Melograph).
/// Suporta 3 estados em `state.iqaOverlayMode`:
/// - `.off`: oculto completamente
/// - `.compact`: barra flutuante minimalista com Play/Stop, ciclo atual, BPM, kit percussivo, DrumLab e atalho ao Iqa' Studio
/// - `.hidden`: pílula discreta com indicador pulsante de batida/BPM para reabrir em 1 clique
public struct SayrFloatingIqaOverlayView: View {
    @ObservedObject var state: StudioState

    public init(state: StudioState) {
        self.state = state
    }

    public var body: some View {
        let p = state.palette
        if state.activePortal == .iqa || state.iqaOverlayMode == .off {
            EmptyView()
        } else if state.iqaOverlayMode == .hidden {
            hiddenIndicatorPill(p: p)
        } else {
            compactBar(p: p)
        }
    }

    private func hiddenIndicatorPill(p: SayrPalette) -> some View {
        HStack(spacing: 6) {
            Circle()
                .fill(state.transportRunning ? (state.lastDrumHitKind == .dum ? p.brass : p.accentBlue) : p.muted.opacity(0.55))
                .frame(width: 7, height: 7)
            Button {
                state.toggleTransport()
            } label: {
                Image(systemName: state.transportRunning ? "stop.fill" : "play.fill")
                    .font(.system(size: 9.5, weight: .bold))
                    .foregroundStyle(state.transportRunning ? p.brass : p.ink)
            }
            .buttonStyle(.plain)
            .help(state.transportRunning ? "Parar Iqa'" : "Tocar Iqa'")

            Button {
                state.iqaOverlayMode = .compact
                state.persistPrefs()
            } label: {
                HStack(spacing: 4) {
                    Text(state.currentIqa.name.components(separatedBy: " ").first ?? "Iqa'")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundStyle(p.ink)
                    Text("\(state.bpm)")
                        .font(.system(size: 10, weight: .bold, design: .monospaced))
                        .foregroundStyle(p.brass)
                    if state.drumLabCoupled {
                        Text("DRUM")
                            .font(.system(size: 8.5, weight: .bold, design: .monospaced))
                            .padding(.horizontal, 4)
                            .padding(.vertical, 1)
                            .background(p.accentBlue.opacity(0.22), in: Capsule())
                            .foregroundStyle(p.accentBlue)
                    }
                    Image(systemName: "chevron.up")
                        .font(.system(size: 8.5, weight: .bold))
                        .foregroundStyle(p.muted)
                }
            }
            .buttonStyle(.plain)
            .help("Expandir barra compacta do Iqa' Studio")
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(p.elevated.opacity(0.95), in: Capsule())
        .overlay(Capsule().stroke(state.transportRunning ? p.brass.opacity(0.7) : p.line, lineWidth: 1))
        .shadow(color: .black.opacity(0.22), radius: 8, y: 3)
    }

    private func compactBar(p: SayrPalette) -> some View {
        HStack(spacing: 9) {
            Button {
                state.toggleTransport()
            } label: {
                Image(systemName: state.transportRunning ? "stop.fill" : "play.fill")
                    .font(.system(size: 11, weight: .bold))
                    .frame(width: 26, height: 26)
                    .background(state.transportRunning ? p.brass : p.panel, in: Circle())
                    .foregroundStyle(state.transportRunning ? p.ground : p.ink)
                    .overlay(Circle().stroke(state.transportRunning ? p.brass : p.line, lineWidth: 1))
            }
            .buttonStyle(.plain)

            Menu {
                ForEach(MicrotonalTheory.culturalRegions.filter { $0.id != "all" }) { region in
                    let items = MicrotonalTheory.iqaPatterns.filter { $0.region == region.id }
                    if !items.isEmpty {
                        Menu(region.label) {
                            ForEach(items) { pat in
                                Button {
                                    state.selectIqa(pat.id)
                                } label: {
                                    Text("\(pat.name) · \(pat.defaultBpm) BPM")
                                }
                            }
                        }
                    }
                }
            } label: {
                HStack(spacing: 4) {
                    SayrIcon(.iqa, size: 13, palette: p, active: state.transportRunning)
                    Text(state.currentIqa.name)
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(p.ink)
                        .lineLimit(1)
                    Image(systemName: "chevron.down")
                        .font(.system(size: 8.5, weight: .bold))
                        .foregroundStyle(p.muted)
                }
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .background(p.panel.opacity(0.75), in: RoundedRectangle(cornerRadius: 6))
                .overlay(RoundedRectangle(cornerRadius: 6).stroke(p.line, lineWidth: 1))
            }
            .menuStyle(.borderlessButton)
            .fixedSize()

            HStack(spacing: 2.5) {
                ForEach(0..<min(state.activeIqaBeats.count, 12), id: \.self) { idx in
                    let beat = state.activeIqaBeats[idx]
                    let isNow = state.transportRunning && (state.currentIqaStep % max(1, state.activeIqaBeats.count) == idx)
                    Circle()
                        .fill(
                            isNow ? p.brass :
                            (beat == .dum ? p.brass.opacity(0.55) :
                             beat == .tak ? p.accentBlue.opacity(0.55) :
                             beat == .ka ? p.ink.opacity(0.35) : p.line.opacity(0.45))
                        )
                        .frame(width: isNow ? 7 : 5, height: isNow ? 7 : 5)
                }
            }

            HStack(spacing: 3) {
                Button {
                    state.bpm = max(40, state.bpm - 4)
                    state.rescheduleTransportIfRunning()
                    state.persistPrefs()
                } label: {
                    Image(systemName: "minus")
                        .font(.system(size: 9, weight: .bold))
                        .frame(width: 18, height: 18)
                        .background(p.panel, in: Circle())
                }
                .buttonStyle(.plain)

                Text("\(state.bpm) BPM")
                    .font(.system(size: 10.5, weight: .bold, design: .monospaced))
                    .foregroundStyle(p.brass)
                    .frame(minWidth: 52)

                Button {
                    state.bpm = min(220, state.bpm + 4)
                    state.rescheduleTransportIfRunning()
                    state.persistPrefs()
                } label: {
                    Image(systemName: "plus")
                        .font(.system(size: 9, weight: .bold))
                        .frame(width: 18, height: 18)
                        .background(p.panel, in: Circle())
                }
                .buttonStyle(.plain)
            }

            Menu {
                ForEach(PercussionKitProfile.allCases) { kit in
                    Button {
                        state.percussionKit = kit
                        state.persistPrefs()
                    } label: {
                        Text(kit.label)
                    }
                }
            } label: {
                Text(state.percussionKit.shortLabel)
                    .font(.system(size: 10, weight: .semibold, design: .monospaced))
                    .foregroundStyle(p.ink)
                    .padding(.horizontal, 7)
                    .padding(.vertical, 4)
                    .background(p.panel.opacity(0.75), in: RoundedRectangle(cornerRadius: 6))
                    .overlay(RoundedRectangle(cornerRadius: 6).stroke(p.line, lineWidth: 1))
            }
            .menuStyle(.borderlessButton)
            .fixedSize()

            Button {
                state.drumLabCoupled.toggle()
                state.persistPrefs()
            } label: {
                Text("DrumLab")
                    .font(.system(size: 10, weight: .bold, design: .monospaced))
                    .padding(.horizontal, 7)
                    .padding(.vertical, 4)
                    .background(state.drumLabCoupled ? p.accentBlue.opacity(0.22) : p.panel.opacity(0.65), in: Capsule())
                    .foregroundStyle(state.drumLabCoupled ? p.accentBlue : p.muted)
                    .overlay(Capsule().stroke(state.drumLabCoupled ? p.accentBlue : p.line, lineWidth: 1))
            }
            .buttonStyle(.plain)
            .help("Acoplar bateria DrumLab ao ciclo rítmico")

            Button {
                state.openIqaStudioFromOverlay()
            } label: {
                Image(systemName: "arrow.up.right.square")
                    .font(.system(size: 12))
                    .foregroundStyle(p.brass)
            }
            .buttonStyle(.plain)
            .help("Abrir Iqa' Studio completo")

            Button {
                state.iqaOverlayMode = .hidden
                state.persistPrefs()
            } label: {
                Image(systemName: "chevron.down")
                    .font(.system(size: 10, weight: .bold))
                    .foregroundStyle(p.muted)
            }
            .buttonStyle(.plain)
            .help("Recolher para indicador discreto")

            Button {
                state.iqaOverlayMode = .off
                state.persistPrefs()
            } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 9.5, weight: .bold))
                    .foregroundStyle(p.muted)
            }
            .buttonStyle(.plain)
            .help("Fechar barra flutuante do Iqa'")
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 7)
        .background(p.elevated.opacity(0.96), in: Capsule())
        .overlay(Capsule().stroke(state.transportRunning ? p.brass.opacity(0.65) : p.line, lineWidth: 1.2))
        .shadow(color: .black.opacity(0.24), radius: 12, y: 4)
    }
}
