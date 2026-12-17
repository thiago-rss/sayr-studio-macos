import SwiftUI

/// Galeria de 16 Paletas & 4 Arquiteturas — Smoke & Mirrors (1:1 Web `#theme-picker-popover`)
/// Barra segmentada de 4 arquiteturas + duas grades atmosféricas 2×4 (8 Noturnas + 8 Diurnas)
/// onde cada card traz seu próprio foco radial, emblema circular, título serifado e 3 swatches.
struct ThemeGalleryView: View {
    @ObservedObject var state: StudioState

    var body: some View {
        let p = state.palette
        let arch = state.architecture
        let hairline = p.ink.opacity(p.isLight ? 0.11 : 0.14)
        let fourCols = Array(repeating: GridItem(.flexible(), spacing: 11), count: 4)

        ZStack {
            Color.black.opacity(p.isLight ? 0.30 : 0.62)
                .ignoresSafeArea()
                .onTapGesture { state.themeGalleryOpen = false }

            VStack(alignment: .leading, spacing: 15) {
                // Header
                HStack(alignment: .center, spacing: 12) {
                    SayrBrandMedallionView(palette: p, size: 34)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("GALERIA DE ATMOSFERAS · 16 TEMAS × 4 ARQUITETURAS")
                            .font(.system(size: 9.5, weight: .bold))
                            .tracking(1.7)
                            .foregroundStyle(p.brass)
                        Text("Ateliê Visual & Arquitetura Estrutural")
                            .font(.system(size: 20, weight: .medium, design: .serif))
                            .foregroundStyle(p.ink)
                    }

                    Spacer()

                    Button {
                        state.themeGalleryOpen = false
                    } label: {
                        Image(systemName: "xmark")
                            .font(.system(size: 11, weight: .bold))
                            .foregroundStyle(p.muted)
                            .frame(width: 30, height: 30)
                            .background(Circle().fill(p.ink.opacity(p.isLight ? 0.06 : 0.09)))
                            .overlay(Circle().stroke(hairline, lineWidth: 0.8))
                    }
                    .buttonStyle(.plain)
                    .help("Fechar galeria (Esc)")
                }

                // 4-Architecture Equal-Column Segmented Bar (1:1 Web .arch-segmented-bar)
                HStack(spacing: 6) {
                    ForEach(SayrArchitecture.allCases) { item in
                        let selected = state.architecture == item
                        Button {
                            state.selectArchitecture(item)
                        } label: {
                            VStack(spacing: 2) {
                                Text(item.label)
                                    .font(.system(size: 12, weight: selected ? .bold : .medium, design: .serif))
                                Text(item.subtitle)
                                    .font(.system(size: 9))
                                    .opacity(selected ? 0.88 : 0.68)
                                    .lineLimit(1)
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 8)
                            .padding(.horizontal, 8)
                            .background(
                                RoundedRectangle(cornerRadius: 12, style: .continuous)
                                    .fill(selected ? p.brass.opacity(p.isLight ? 0.20 : 0.24) : Color.clear)
                            )
                            .overlay(
                                RoundedRectangle(cornerRadius: 12, style: .continuous)
                                    .stroke(selected ? p.brass.opacity(0.58) : Color.clear, lineWidth: 0.9)
                            )
                            .foregroundStyle(selected ? p.brass : p.ink)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(4)
                .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(p.ink.opacity(p.isLight ? 0.05 : 0.07)))
                .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(hairline, lineWidth: 0.8))

                // 2×4 Dark + 2×4 Light Atmospheric Cards
                ScrollView {
                    VStack(alignment: .leading, spacing: 16) {
                        sectionHeader(title: "8 ATMOSFERAS NOTURNAS", palette: p)
                        LazyVGrid(columns: fourCols, spacing: 11) {
                            ForEach(SayrPalette.darkThemes) { theme in
                                atmosphericThemeCard(theme, arch: arch)
                            }
                        }

                        sectionHeader(title: "8 ATMOSFERAS DIURNAS", palette: p)
                        LazyVGrid(columns: fourCols, spacing: 11) {
                            ForEach(SayrPalette.lightThemes) { theme in
                                atmosphericThemeCard(theme, arch: arch)
                            }
                        }
                    }
                    .padding(.vertical, 2)
                }
            }
            .padding(22)
            .frame(maxWidth: 940, maxHeight: 680)
            .background(
                RoundedRectangle(cornerRadius: 26, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [
                                p.isLight ? Color.white.opacity(0.94) : p.panel.opacity(0.94),
                                p.isLight ? p.panel.opacity(0.92) : p.ground.opacity(0.95)
                            ],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
            )
            .overlay(
                RoundedRectangle(cornerRadius: 26, style: .continuous)
                    .stroke(p.brass.opacity(0.28), lineWidth: 0.9)
            )
            .shadow(color: Color.black.opacity(p.isLight ? 0.18 : 0.62), radius: 36, y: 18)
            .padding(24)
        }
    }

    private func sectionHeader(title: String, palette p: SayrPalette) -> some View {
        Text(title)
            .font(.system(size: 9.5, weight: .bold))
            .tracking(1.6)
            .foregroundStyle(p.brass.opacity(0.88))
    }

    private func atmosphericThemeCard(_ theme: SayrPalette, arch: SayrArchitecture) -> some View {
        let isActive = state.paletteId == theme.id
        let cardR: CGFloat = arch == .monolith ? 10 : 18

        return Button {
            state.selectPalette(theme.id)
        } label: {
            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 8) {
                    // Circular Emblem Badge (32×32)
                    SayrBrandMedallionView(palette: theme, size: 30)
                        .shadow(color: theme.brass.opacity(0.32), radius: 6)

                    Spacer()

                    // 3 Color Swatches
                    HStack(spacing: 4) {
                        ForEach(Array(theme.swatches.prefix(3).enumerated()), id: \.offset) { _, swatch in
                            Circle()
                                .fill(swatch)
                                .frame(width: 9.5, height: 9.5)
                                .overlay(Circle().stroke(theme.ink.opacity(0.24), lineWidth: 0.6))
                        }
                    }

                    if isActive {
                        Image(systemName: "checkmark.circle.fill")
                            .font(.system(size: 13))
                            .foregroundStyle(theme.brass)
                    }
                }

                Text(theme.name)
                    .font(.system(size: 13.5, weight: .semibold, design: .serif))
                    .foregroundStyle(theme.ink)
                    .lineLimit(1)

                Text(theme.subtitle)
                    .font(.system(size: 10))
                    .foregroundStyle(theme.muted)
                    .lineLimit(2)
                    .fixedSize(horizontal: false, vertical: true)

                HStack(spacing: 5) {
                    Text(theme.ornamentTag)
                        .font(.system(size: 8.5, weight: .semibold, design: .monospaced))
                        .foregroundStyle(theme.brass)
                        .lineLimit(1)
                    Spacer()
                    Text(theme.material.labelPt)
                        .font(.system(size: 8.5, design: .monospaced))
                        .foregroundStyle(theme.muted.opacity(0.85))
                        .lineLimit(1)
                }
            }
            .padding(12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                ZStack {
                    LinearGradient(
                        colors: [theme.panel, theme.ground],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                    RadialGradient(
                        colors: [theme.brass.opacity(theme.isLight ? 0.16 : 0.22), Color.clear],
                        center: .topLeading,
                        startRadius: 4,
                        endRadius: 110
                    )
                }
                .clipShape(RoundedRectangle(cornerRadius: cardR, style: .continuous))
            )
            .overlay(
                RoundedRectangle(cornerRadius: cardR, style: .continuous)
                    .stroke(isActive ? theme.brass : theme.ink.opacity(theme.isLight ? 0.12 : 0.14), lineWidth: isActive ? 1.8 : 0.85)
            )
            .shadow(color: Color.black.opacity(isActive ? 0.24 : 0.12), radius: isActive ? 12 : 6, y: 4)
        }
        .buttonStyle(.plain)
    }
}
