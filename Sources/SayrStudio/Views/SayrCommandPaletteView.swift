import SwiftUI

// MARK: - Isolated High-Frequency VU Meter Subview (Observing StudioTelemetry Only)

struct SayrTelemetryMeterPill: View {
    @ObservedObject var telemetry: StudioTelemetry
    let palette: SayrPalette

    var body: some View {
        SayrLiveLevelMeterView(peak: telemetry.peakLevel, rms: telemetry.rmsLevel, palette: palette)
            .accessibilityLabel("Medidor de nível de áudio")
            .accessibilityValue("\(Int(telemetry.peakLevel * 100)) por cento")
    }
}

// MARK: - Global ⌘K Command Palette

private final class CommandPaletteUIState: ObservableObject {
    @Published var query: String = ""
}

private struct PaletteActionItem: Identifiable {
    let id: String
    let category: String
    let title: String
    let subtitle: String
    let icon: String
    let execute: () -> Void
}

struct SayrCommandPaletteView: View {
    @ObservedObject var state: StudioState
    @Binding var isPresented: Bool
    @StateObject private var ui = CommandPaletteUIState()

    private func buildResults() -> [PaletteActionItem] {
        let q = ui.query.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        var items: [PaletteActionItem] = []

        // 1. Studios
        for portal in PortalKind.allCases {
            let sfIcon: String = {
                switch portal {
                case .oud: return "guitars"
                case .fretlab: return "music.note.list"
                case .microlab: return "dial.medium"
                case .melograph: return "waveform.path.ecg"
                case .iqa: return "metronome"
                }
            }()
            items.append(PaletteActionItem(
                id: "portal_\(portal.rawValue)",
                category: "Estúdio",
                title: portal.title,
                subtitle: "Abrir \(portal.title)",
                icon: sfIcon,
                execute: { state.enterPortal(portal) }
            ))
        }

        // 2. Quick Actions
        items.append(PaletteActionItem(
            id: "act_play_iqa", category: "Ação",
            title: state.transportRunning ? "Parar Iqa' / Bateria" : "Tocar Iqa' / Bateria",
            subtitle: "\(state.currentIqa.name) · \(state.bpm) BPM",
            icon: state.transportRunning ? "stop.fill" : "play.fill",
            execute: { state.toggleTransport() }
        ))
        items.append(PaletteActionItem(
            id: "act_backing", category: "Ação",
            title: state.modalBackingTrackEnabled ? "Desativar Backing Track Modal" : "Ativar Backing Track Modal 24-TET",
            subtitle: "Iqa' + Baixo Modal (Qarar ↔ Ghammaz)",
            icon: "music.quarternote.3",
            execute: { state.modalBackingTrackEnabled.toggle(); state.whisper(state.modalBackingTrackEnabled ? "Backing Track Modal ativado" : "Backing Track Modal desativado") }
        ))
        items.append(PaletteActionItem(
            id: "act_companion", category: "Ação",
            title: state.smartCompanionEnabled ? "Desativar Acompanhador Inteligente" : "Ativar Acompanhador Inteligente (Auto-Jins)",
            subtitle: "Melograph detecta modulações e atualiza braço/drone",
            icon: "sparkles",
            execute: { state.smartCompanionEnabled.toggle(); state.whisper(state.smartCompanionEnabled ? "Acompanhador Inteligente ativado" : "Acompanhador Inteligente desativado") }
        ))

        items.append(PaletteActionItem(
            id: "act_wav", category: "Exportar",
            title: "Exportar Escala/Maqam em WAV Offline",
            subtitle: "Renderização estéreo 48 kHz pelo SayrDSPKernel",
            icon: "waveform.badge.plus",
            execute: { state.exportActiveScaleWAV() }
        ))
        items.append(PaletteActionItem(
            id: "act_field", category: "Exportar",
            title: "Exportar Relatório de Campo (Field Report PDF)",
            subtitle: "Métricas consolidadas de entonação e ritmo",
            icon: "doc.richtext",
            execute: { state.exportSessionFieldReportPDF() }
        ))
        items.append(PaletteActionItem(
            id: "act_icloud", category: "Sistema",
            title: "Sincronizar Sessão com iCloud",
            subtitle: "Salva Maqam, ritmo, tema e lições concluídas",
            icon: "icloud.and.arrow.up",
            execute: { state.syncToiCloud() }
        ))

        // 3. Maqamat
        for m in MicrotonalTheory.maqamat {
            items.append(PaletteActionItem(
                id: "maqam_\(m.id)", category: "Maqam",
                title: m.name,
                subtitle: "\(m.ajnas) · \(m.arabicName)",
                icon: "tuningfork",
                execute: {
                    state.pushMelodicUndoSnapshot()
                    state.entityMode = .maqam
                    state.maqamId = m.id
                    state.persistPrefs()
                }
            ))
        }

        // 4. Iqa'at (84+)
        for iqa in MicrotonalTheory.iqaPatterns {
            items.append(PaletteActionItem(
                id: "iqa_\(iqa.id)", category: "Iqa'",
                title: "\(iqa.name) (\(iqa.meterLabel))",
                subtitle: iqa.region,
                icon: "circle.dashed.inset.filled",
                execute: { state.selectIqa(iqa.id) }
            ))
        }

        // 5. 16 Percussion Kits
        for kit in PercussionKitProfile.allCases {
            items.append(PaletteActionItem(
                id: "kit_\(kit.rawValue)", category: "Kit Percussivo",
                title: kit.label,
                subtitle: kit.category.label,
                icon: "metronome",
                execute: {
                    state.percussionKit = kit
                    state.persistPrefs()
                }
            ))
        }

        // 6. 16 Themes
        for pal in SayrPalette.all {
            items.append(PaletteActionItem(
                id: "theme_\(pal.id)", category: "Tema",
                title: pal.name,
                subtitle: pal.isLight ? "Tema Claro" : "Tema Escuro",
                icon: "paintpalette",
                execute: {
                    state.paletteId = pal.id
                    state.persistPrefs()
                }
            ))
        }

        if q.isEmpty {
            return Array(items.prefix(16))
        }
        return Array(items.filter {
            $0.title.lowercased().contains(q)
                || $0.subtitle.lowercased().contains(q)
                || $0.category.lowercased().contains(q)
        }.prefix(24))
    }

    var body: some View {
        let p = state.palette
        let results = buildResults()

        VStack(spacing: 0) {
            HStack(spacing: 10) {
                Image(systemName: "magnifyingglass")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(p.brass)
                TextField("Buscar estúdio, Maqam, Iqa', kit, tema ou ação (⌘K)...", text: $ui.query)
                    .textFieldStyle(.plain)
                    .font(.system(size: 14))
                    .foregroundStyle(p.ink)
                Button {
                    isPresented = false
                } label: {
                    Text("ESC")
                        .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                        .padding(.horizontal, 6)
                        .padding(.vertical, 3)
                        .background(RoundedRectangle(cornerRadius: 5).fill(p.elevated))
                        .foregroundStyle(p.muted)
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)

            Divider().overlay(p.line.opacity(0.45))

            ScrollView {
                LazyVStack(spacing: 3) {
                    ForEach(results) { item in
                        Button {
                            item.execute()
                            isPresented = false
                        } label: {
                            HStack(spacing: 10) {
                                Image(systemName: item.icon)
                                    .font(.system(size: 12.5, weight: .semibold))
                                    .foregroundStyle(p.brass)
                                    .frame(width: 22)
                                VStack(alignment: .leading, spacing: 1) {
                                    Text(item.title)
                                        .font(.system(size: 12.5, weight: .semibold))
                                        .foregroundStyle(p.ink)
                                    Text(item.subtitle)
                                        .font(.system(size: 10.5))
                                        .foregroundStyle(p.muted)
                                        .lineLimit(1)
                                }
                                Spacer()
                                Text(item.category.uppercased())
                                    .font(.system(size: 8.5, weight: .bold, design: .monospaced))
                                    .padding(.horizontal, 6)
                                    .padding(.vertical, 2.5)
                                    .background(Capsule().fill(p.elevated))
                                    .foregroundStyle(p.muted)
                            }
                            .padding(.horizontal, 12)
                            .padding(.vertical, 7)
                            .background(RoundedRectangle(cornerRadius: 8).fill(Color.clear))
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("\(item.category): \(item.title)")
                    }
                }
                .padding(8)
            }
            .frame(maxHeight: 340)
        }
        .frame(width: 540)
        .background(p.panel)
        .clipShape(RoundedRectangle(cornerRadius: 14))
        .overlay(RoundedRectangle(cornerRadius: 14).stroke(p.brass.opacity(0.45), lineWidth: 1.1))
        .shadow(color: Color.black.opacity(0.35), radius: 24, y: 10)
    }
}

// MARK: - Isolated Reference Audio Deck (Slowdown 0.5x-1.0x, Loop A-B, Auto-Jins)

struct SayrReferenceAudioDeckView: View {
    @ObservedObject var state: StudioState
    @ObservedObject var ref: SayrReferenceAudioEngine
    let palette: SayrPalette
    let maxWidth: CGFloat

    var body: some View {
        let p = palette
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 8) {
                Label("ÁUDIO DE REFERÊNCIA", systemImage: "waveform.and.magnifyingglass")
                    .font(.system(size: 9.5, weight: .bold))
                    .tracking(1.0)
                    .foregroundStyle(p.brass)
                    .lineLimit(1)

                Spacer(minLength: 6)

                Button {
                    state.smartCompanionEnabled.toggle()
                    state.whisper(state.smartCompanionEnabled ? "Acompanhador Inteligente (Auto-Jins) ativado" : "Acompanhador Inteligente desativado")
                } label: {
                    Label(state.smartCompanionEnabled ? "Auto-Jins Ativo" : "Auto-Jins", systemImage: "sparkles")
                        .font(.system(size: 10, weight: .semibold))
                        .lineLimit(1)
                        .padding(.horizontal, 9)
                        .padding(.vertical, 4)
                        .background(Capsule().fill(state.smartCompanionEnabled ? p.micro.opacity(0.22) : p.ink.opacity(0.06)))
                        .overlay(Capsule().stroke(state.smartCompanionEnabled ? p.micro.opacity(0.6) : p.ink.opacity(0.12), lineWidth: 0.8))
                        .foregroundStyle(state.smartCompanionEnabled ? p.micro : p.muted)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Alternar Acompanhador Inteligente de Modulações")

                if let sug = state.smartCompanionSuggestedMaqam {
                    Text(sug)
                        .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                        .foregroundStyle(p.statusOk)
                        .lineLimit(1)
                }

                Button {
                    state.loadReferenceAudioPanel()
                } label: {
                    Label(ref.loadedFileName ?? "Abrir Áudio...", systemImage: "folder.badge.plus")
                        .font(.system(size: 10, weight: .semibold))
                        .lineLimit(1)
                        .truncationMode(.middle)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 4)
                        .background(Capsule().fill(p.brass.opacity(0.18)))
                        .overlay(Capsule().stroke(p.brass.opacity(0.55), lineWidth: 0.8))
                        .foregroundStyle(p.brass)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Carregar áudio de referência para estudo lento")
            }

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 10) {
                    Button {
                        ref.togglePlay()
                    } label: {
                        Label(ref.isPlaying ? "Pausar" : "Tocar", systemImage: ref.isPlaying ? "pause.fill" : "play.fill")
                            .font(.system(size: 10, weight: .bold))
                            .lineLimit(1)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 4.5)
                            .background(Capsule().fill(ref.loadedFileName != nil ? p.brass : p.ink.opacity(0.10)))
                            .foregroundStyle(ref.loadedFileName != nil ? p.ground : p.muted)
                    }
                    .buttonStyle(.plain)
                    .disabled(ref.loadedFileName == nil)

                    HStack(spacing: 3) {
                        ForEach([0.50, 0.75, 0.85, 1.0], id: \.self) { rate in
                            let sel = abs(ref.playbackRate - rate) < 0.03
                            Button {
                                ref.setRate(rate)
                            } label: {
                                Text(String(format: "%.2gx", rate))
                                    .font(.system(size: 9.5, weight: sel ? .bold : .medium, design: .monospaced))
                                    .lineLimit(1)
                                    .padding(.horizontal, 6.5)
                                    .padding(.vertical, 3)
                                    .background(Capsule().fill(sel ? p.micro.opacity(0.22) : p.ink.opacity(0.05)))
                                    .foregroundStyle(sel ? p.micro : p.ink)
                            }
                            .buttonStyle(.plain)
                        }
                    }

                    Button {
                        ref.loopEnabled.toggle()
                    } label: {
                        Label("Loop A–B", systemImage: "repeat")
                            .font(.system(size: 10, weight: .semibold))
                            .lineLimit(1)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                            .background(Capsule().fill(ref.loopEnabled ? p.accentBlue.opacity(0.22) : p.ink.opacity(0.05)))
                            .overlay(Capsule().stroke(ref.loopEnabled ? p.accentBlue.opacity(0.6) : p.ink.opacity(0.12), lineWidth: 0.8))
                            .foregroundStyle(ref.loopEnabled ? p.accentBlue : p.muted)
                    }
                    .buttonStyle(.plain)

                    if ref.loopEnabled {
                        HStack(spacing: 5) {
                            Text("A \(Int(ref.loopStartFrac * 100))%")
                                .font(.system(size: 9, design: .monospaced))
                                .foregroundStyle(p.muted)
                            Slider(value: Binding(get: { ref.loopStartFrac }, set: { ref.setLoopBounds(startFrac: $0, endFrac: ref.loopEndFrac) }), in: 0.0...0.90)
                                .frame(width: 58)
                                .tint(p.accentBlue)
                            Text("B \(Int(ref.loopEndFrac * 100))%")
                                .font(.system(size: 9, design: .monospaced))
                                .foregroundStyle(p.muted)
                            Slider(value: Binding(get: { ref.loopEndFrac }, set: { ref.setLoopBounds(startFrac: ref.loopStartFrac, endFrac: $0) }), in: 0.10...1.0)
                                .frame(width: 58)
                                .tint(p.accentBlue)
                        }
                    }

                }
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .frame(maxWidth: maxWidth)
        .sayrSmokeGlass(palette: p, cornerRadius: 16, material: .hudWindow, tintOpacity: p.isLight ? 0.68 : 0.58, shadowRadius: 14)
    }
}
