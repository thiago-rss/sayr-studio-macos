import SwiftUI

/// Overlay flutuante compacto do Iqa' Studio exibido sobre outros estúdios
/// (Oud, FretLab, MicroLab, Melograph) quando `state.iqaOverlayMode == .compact`.
/// Quando desativado (`.off`), os controles e o botão Play/Stop ficam contidos
/// dentro da caixa "Timbre & Efeitos" de cada estúdio.
public struct SayrFloatingIqaOverlayView: View {
    @ObservedObject var state: StudioState

    public init(state: StudioState) {
        self.state = state
    }

    public var body: some View {
        let p = state.palette
        if state.activePortal == .iqa || state.iqaOverlayMode != .compact {
            EmptyView()
        } else {
            compactBar(p: p)
        }
    }

    private func compactBar(p: SayrPalette) -> some View {
        HStack(spacing: 9) {
            // Play / Stop real da bateria eletrônica / Iqa'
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
            .help(state.transportRunning ? "Parar bateria / Iqa'" : "Tocar bateria / Iqa'")

            // Seletor rápido de ciclo rítmico por região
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

            // Mini LEDs de pulso sincronizados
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

            // BPM - / valor / +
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

            // Kit Percussivo rápido (16 kits)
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

            // Seletor On/Off da DrumLab acoplada
            Toggle(isOn: Binding(
                get: { state.drumLabCoupled },
                set: {
                    state.drumLabCoupled = $0
                    state.persistPrefs()
                }
            )) {
                Text("DrumLab")
                    .font(.system(size: 10, weight: .bold, design: .monospaced))
                    .foregroundStyle(state.drumLabCoupled ? p.accentBlue : p.muted)
            }
            .toggleStyle(.switch)
            .controlSize(.mini)
            .help("Ligar ou desligar a bateria DrumLab acoplada")

            // Abrir Iqa' Studio completo
            Button {
                state.openIqaStudioFromOverlay()
            } label: {
                Image(systemName: "arrow.up.right.square")
                    .font(.system(size: 12))
                    .foregroundStyle(p.brass)
            }
            .buttonStyle(.plain)
            .help("Abrir Iqa' Studio completo")

            // Recolher overlay para dentro de Timbre & Efeitos
            Button {
                state.iqaOverlayMode = .off
                state.persistPrefs()
            } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 9.5, weight: .bold))
                    .foregroundStyle(p.muted)
            }
            .buttonStyle(.plain)
            .help("Recolher barra compacta para Timbre & Efeitos")
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 7)
        .background(p.elevated.opacity(0.96), in: Capsule())
        .overlay(Capsule().stroke(state.transportRunning ? p.brass.opacity(0.65) : p.line, lineWidth: 1.2))
        .shadow(color: .black.opacity(0.24), radius: 12, y: 4)
    }
}
