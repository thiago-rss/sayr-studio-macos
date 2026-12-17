import AppKit
import SwiftUI

@main
struct SayrStudioApp: App {
    private let state = StudioState()

    init() {
        NSApplication.shared.setActivationPolicy(.regular)
    }

    var body: some Scene {
        WindowGroup("Sayr Studio") {
            SanctuaryShellView(state: state)
                .frame(minWidth: 720, minHeight: 540)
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

                Button("Importar Mapeamento (.kbm)...") {
                    state.importKbmPanel()
                }

                Button("Exportar Mapeamento (.kbm)...") {
                    state.exportKbmPanel()
                }

                Divider()

                Button("Exportar Folha de Estudo (PDF Vetorial)...") {
                    state.exportVectorPDFPanel()
                }
                .keyboardShortcut("e", modifiers: [.command, .shift])

                Button("Exportar Captura PNG (Alta Resolução)...") {
                    state.exportSnapshotPNGPanel()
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

            CommandMenu("Estúdios") {
                Button("Tela Inicial") {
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

                Button("Dossiês de Estudo Interativos") {
                    state.studyDrawerOpen.toggle()
                }
                .keyboardShortcut("j", modifiers: .command)

                Button("Alternar Tela Dividida") {
                    state.toggleMirror()
                }
                .keyboardShortcut("m", modifiers: [.command, .shift])

                Button("Expandir / Recolher Barra Lateral") {
                    withAnimation(.easeInOut(duration: 0.2)) {
                        state.railExpanded.toggle()
                    }
                }
                .keyboardShortcut("\\", modifiers: .command)

                Button("Paleta de Comandos") {
                    state.commandMirrorOpen.toggle()
                }
                .keyboardShortcut("k", modifiers: .command)
            }

            CommandMenu("Áudio & Visual") {
                Button(state.transportRunning ? "Pausar Transporte" : "Iniciar Transporte Sync") {
                    state.toggleTransport()
                }
                .keyboardShortcut(.space, modifiers: [])

                Button("Ouvir Jins / Sayr Atual") {
                    state.playSayrPreview()
                }
                .keyboardShortcut("p", modifiers: [.command, .shift])

                Button(state.droneEnabled ? "Desligar Drone 3:2" : "Ligar Drone 3:2") {
                    state.toggleDrone()
                }
                .keyboardShortcut("d", modifiers: [.command, .shift])

                Button("Abrir Mini-Mixer & EQ Master") {
                    state.mixerSheetOpen.toggle()
                }
                .keyboardShortcut("x", modifiers: [.command, .shift])

                Button("Carregar Impulse Response (.wav)...") {
                    state.loadCustomIRPanel()
                }

                Button("Silenciar Tudo (Panic)") {
                    state.panicStopAll()
                }
                .keyboardShortcut(.escape, modifiers: [])

                Divider()

                Button("Galeria de 16 Paletas & 4 Arquiteturas") {
                    state.themeGalleryOpen.toggle()
                }
                .keyboardShortcut("t", modifiers: [.command, .shift])

                Button("Próxima Paleta WCAG") {
                    state.cyclePalette()
                }
                .keyboardShortcut("t", modifiers: [.command, .option])
            }
        }
    }
}
