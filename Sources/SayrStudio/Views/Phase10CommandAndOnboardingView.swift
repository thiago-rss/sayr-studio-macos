import SwiftUI

/// Phase 10A: Unified Command Palette & Quick-Start Onboarding Sheet (zero @State macros, zero emojis).
public struct SayrCommandPaletteSheetView: View {
    @ObservedObject var state: StudioState

    public init(state: StudioState) {
        self.state = state
    }

    public var body: some View {
        let p = state.palette
        let actions = state.filteredCommandPaletteActions()

        VStack(alignment: .leading, spacing: 14) {
            headerBar(p: p)
            onboardingProfilesSection(p: p)
            searchBar(p: p)
            actionsList(actions: actions, p: p)
        }
        .padding(18)
        .frame(width: 640)
        .background(p.ground)
    }

    private func headerBar(p: SayrPalette) -> some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text("CENTRAL DE COMANDOS & PERFIS RÁPIDOS")
                    .font(.system(size: 13, weight: .bold, design: .monospaced))
                    .foregroundStyle(p.brass)
                Text("Acesso direto aos módulos de áudio, FX, AUv3, Looper, MIDI Learn e Preset Vault")
                    .font(.system(size: 11))
                    .foregroundStyle(p.ink.opacity(0.65))
            }
            Spacer()
            Button("Fechar") {
                state.showCommandPaletteSheet = false
            }
            .buttonStyle(.bordered)
            .controlSize(.small)
        }
    }

    private func onboardingProfilesSection(p: SayrPalette) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("PERFIL DE INÍCIO RÁPIDO")
                .font(.system(size: 10, weight: .bold, design: .monospaced))
                .foregroundStyle(p.ink.opacity(0.60))

            HStack(spacing: 8) {
                ForEach(SayrUserProfilePreset.allCases) { profile in
                    let isSelected = state.activeUserProfile == profile
                    Button {
                        state.applyUserProfile(profile)
                    } label: {
                        VStack(alignment: .leading, spacing: 3) {
                            Text(profile.rawValue)
                                .font(.system(size: 11, weight: .semibold))
                                .foregroundStyle(isSelected ? p.brass : p.ink)
                            Text(profile.subtitle)
                                .font(.system(size: 9.5))
                                .foregroundStyle(p.ink.opacity(0.62))
                                .lineLimit(2)
                                .multilineTextAlignment(.leading)
                        }
                        .padding(9)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(RoundedRectangle(cornerRadius: 8).fill(isSelected ? p.brass.opacity(0.14) : p.panel))
                        .overlay(
                            RoundedRectangle(cornerRadius: 8)
                                .stroke(isSelected ? p.brass.opacity(0.65) : p.line, lineWidth: 1)
                        )
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    private func searchBar(p: SayrPalette) -> some View {
        HStack(spacing: 8) {
            Image(systemName: "magnifyingglass")
                .foregroundStyle(p.ink.opacity(0.55))
            TextField("Buscar ferramenta, efeito, perfil ou ação...", text: $state.commandPaletteQuery)
                .textFieldStyle(.plain)
                .font(.system(size: 12.5))
            if !state.commandPaletteQuery.isEmpty {
                Button("Limpar") {
                    state.commandPaletteQuery = ""
                }
                .buttonStyle(.plain)
                .font(.system(size: 10.5))
                .foregroundStyle(p.brass)
            }
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 8)
        .background(RoundedRectangle(cornerRadius: 8).fill(p.panel))
        .overlay(RoundedRectangle(cornerRadius: 8).stroke(p.line, lineWidth: 1))
    }

    private func actionsList(actions: [SayrCommandAction], p: SayrPalette) -> some View {
        ScrollView {
            LazyVStack(spacing: 6) {
                ForEach(actions) { action in
                    Button {
                        state.executeCommandAction(action)
                    } label: {
                        HStack(spacing: 10) {
                            VStack(alignment: .leading, spacing: 2) {
                                HStack(spacing: 6) {
                                    Text(action.title)
                                        .font(.system(size: 12, weight: .semibold))
                                        .foregroundStyle(p.ink)
                                    Text(action.category.uppercased())
                                        .font(.system(size: 8.5, weight: .bold, design: .monospaced))
                                        .foregroundStyle(p.brass)
                                        .padding(.horizontal, 5)
                                        .padding(.vertical, 2)
                                        .background(Capsule().fill(p.brass.opacity(0.14)))
                                }
                                Text(action.detail)
                                    .font(.system(size: 10.5))
                                    .foregroundStyle(p.ink.opacity(0.62))
                                    .lineLimit(1)
                            }
                            Spacer()
                            if !action.shortcutHint.isEmpty {
                                Text(action.shortcutHint)
                                    .font(.system(size: 9.5, weight: .medium, design: .monospaced))
                                    .foregroundStyle(p.ink.opacity(0.55))
                                    .padding(.horizontal, 6)
                                    .padding(.vertical, 3)
                                    .background(RoundedRectangle(cornerRadius: 5).fill(p.ink.opacity(0.08)))
                            }
                        }
                        .padding(.horizontal, 10)
                        .padding(.vertical, 8)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(RoundedRectangle(cornerRadius: 8).fill(p.panel))
                        .overlay(RoundedRectangle(cornerRadius: 8).stroke(p.line, lineWidth: 1))
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .frame(minHeight: 240, maxHeight: 340)
    }
}
