import AppKit
import SwiftUI

@main
struct SayrStudioApp: App {
    private let state = StudioState()

    init() {
        // Ensure standard macOS app activation even when launched from swift run
        NSApplication.shared.setActivationPolicy(.regular)
    }

    var body: some Scene {
        WindowGroup("Sayr Desktop Studio") {
            SanctuaryShellView(state: state)
                .frame(minWidth: 720, minHeight: 540)
                .preferredColorScheme(.dark)
        }
        .windowStyle(.hiddenTitleBar)
        .defaultSize(width: 1440, height: 900)
        .commands {
            CommandGroup(replacing: .newItem) {
                Button("Abrir .sayrpack ou .scl...") {
                    state.openSayrPackPanel()
                }
                .keyboardShortcut("o", modifiers: .command)

                Button("Salvar .sayrpack...") {
                    state.saveSayrPackPanel()
                }
                .keyboardShortcut("s", modifiers: .command)

                Divider()

                Button("Importar Escala Scala (.scl)...") {
                    state.importScalaPanel()
                }

                Button("Exportar Maqam como Scala (.scl)...") {
                    state.exportScalaPanel()
                }

                Divider()

                Button(state.isRecording ? "Parar Gravação WAV" : "Gravar Sessão PCM WAV") {
                    state.toggleRecording()
                }
                .keyboardShortcut("r", modifiers: .command)

                Button("Exportar Último Take (.wav)...") {
                    state.exportWavPanel()
                }
                .disabled(state.lastTake == nil)
            }

            CommandMenu("Portais") {
                Button("Santuário dos Portais") {
                    state.showSanctuary()
                }
                .keyboardShortcut("0", modifiers: .command)

                Divider()

                ForEach(Array(PortalKind.allCases.enumerated()), id: \.element.id) { idx, portal in
                    Button("\(portal.numeral) · \(portal.title)") {
                        state.enterPortal(portal)
                    }
                    .keyboardShortcut(KeyEquivalent(Character("\(idx + 1)")), modifiers: .command)
                }

                Divider()

                Button("Alternar Modo Espelho") {
                    state.toggleMirror()
                }
                .keyboardShortcut("m", modifiers: [.command, .shift])

                Button("Expandir / Recolher Trilho") {
                    withAnimation(.easeInOut(duration: 0.2)) {
                        state.railExpanded.toggle()
                    }
                }
                .keyboardShortcut("\\", modifiers: .command)

                Button("Espelho de Comandos") {
                    state.commandMirrorOpen.toggle()
                }
                .keyboardShortcut("k", modifiers: .command)
            }

            CommandMenu("Ressonância") {
                Button(state.transportRunning ? "Pausar Transporte" : "Iniciar Transporte Sync") {
                    state.toggleTransport()
                }
                .keyboardShortcut(.space, modifiers: [])

                Button(state.droneEnabled ? "Desligar Drone 3:2" : "Ligar Drone 3:2") {
                    state.toggleDrone()
                }
                .keyboardShortcut("d", modifiers: [.command, .shift])

                Button("Silenciar Tudo (Panic)") {
                    state.panicStopAll()
                }
                .keyboardShortcut(.escape, modifiers: [])

                Divider()

                Button("Alternar Paleta") {
                    state.cyclePalette()
                }
                .keyboardShortcut("t", modifiers: [.command, .shift])
            }
        }
    }
}
