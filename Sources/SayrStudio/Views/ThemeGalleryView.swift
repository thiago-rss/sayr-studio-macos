import SwiftUI

struct ThemeGalleryView: View {
    @ObservedObject var state: StudioState

    var body: some View {
        let p = state.palette
        let arch = state.architecture
        let cols = [GridItem(.adaptive(minimum: 185, maximum: 230), spacing: 10)]

        ZStack {
            Color.black.opacity(p.isLight ? 0.36 : 0.64)
                .ignoresSafeArea()
                .onTapGesture { state.themeGalleryOpen = false }

            VStack(alignment: .leading, spacing: 14) {
                // Header
                HStack(alignment: .center) {
                    SayrBrandMedallionView(palette: p, size: 30)
                    VStack(alignment: .leading, spacing: 3) {
                        Text("GALERIA DE PALETAS & MOTIVOS · WCAG AA/AAA")
                            .font(.system(size: 10, weight: .bold))
                            .tracking(1.6)
                            .foregroundStyle(p.brass)
                        Text("16 Paletas × 16 Motivos Geométricos × 4 Arquiteturas")
                            .font(.system(size: 19, weight: .semibold, design: arch.headingDesign))
                            .foregroundStyle(p.ink)
                    }

                    Spacer()

                    Button("Fechar (Esc)") {
                        state.themeGalleryOpen = false
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.small)
                }

                // 4 Structural Architectures Bar
                HStack(spacing: 8) {
                    Text("ARQUITETURA:")
                        .font(.system(size: 10, weight: .bold))
                        .tracking(1.2)
                        .foregroundStyle(p.muted)

                    ForEach(SayrArchitecture.allCases) { item in
                        let selected = state.architecture == item
                        Button {
                            state.selectArchitecture(item)
                        } label: {
                            VStack(alignment: .leading, spacing: 1) {
                                Text(item.label)
                                    .font(.system(size: 11.5, weight: selected ? .bold : .medium))
                                Text(item.subtitle)
                                    .font(.system(size: 8.5))
                                    .opacity(0.82)
                                    .lineLimit(1)
                            }
                            .padding(.horizontal, 10)
                            .padding(.vertical, 5)
                            .background(
                                RoundedRectangle(cornerRadius: item.controlRadius == 999 ? 16 : item.controlRadius)
                                    .fill(selected ? p.brass : p.elevated)
                            )
                            .overlay(
                                RoundedRectangle(cornerRadius: item.controlRadius == 999 ? 16 : item.controlRadius)
                                    .stroke(selected ? p.brass : p.line, lineWidth: 1)
                            )
                            .foregroundStyle(selected ? p.ground : p.ink)
                        }
                        .buttonStyle(.plain)
                    }

                    Spacer()
                }

                ScrollView {
                    VStack(alignment: .leading, spacing: 14) {
                        sectionHeader(title: "8 PALETAS NOTURNAS · ATELIÊ ESCURO", palette: p)
                        LazyVGrid(columns: cols, spacing: 10) {
                            ForEach(SayrPalette.darkThemes) { theme in
                                themeCard(theme, arch: arch)
                            }
                        }

                        sectionHeader(title: "8 PALETAS DIURNAS · PERGAMINHO & MÁRMORE", palette: p)
                        LazyVGrid(columns: cols, spacing: 10) {
                            ForEach(SayrPalette.lightThemes) { theme in
                                themeCard(theme, arch: arch)
                            }
                        }
                    }
                    .padding(.vertical, 2)
                }
            }
            .padding(20)
            .frame(maxWidth: 920, maxHeight: 660)
            .sayrStageWell(palette: p, arch: arch)
            .padding(24)
        }
    }

    private func sectionHeader(title: String, palette p: SayrPalette) -> some View {
        Text(title)
            .font(.system(size: 10, weight: .bold))
            .tracking(1.4)
            .foregroundStyle(p.brass)
    }

    private func themeCard(_ theme: SayrPalette, arch: SayrArchitecture) -> some View {
        let isActive = state.paletteId == theme.id
        return Button {
            state.selectPalette(theme.id)
        } label: {
            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 4) {
                    RoundedRectangle(cornerRadius: 4)
                        .fill(
                            LinearGradient(
                                colors: [theme.luthier.soundboard, theme.luthier.soundboardEdge],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .frame(width: 28, height: 18)
                        .overlay(RoundedRectangle(cornerRadius: 4).stroke(theme.luthier.rosetteRing.opacity(0.75), lineWidth: 0.8))

                    ForEach(Array(theme.swatches.enumerated()), id: \.offset) { _, swatch in
                        Circle()
                            .fill(swatch)
                            .frame(width: 11, height: 11)
                            .overlay(Circle().stroke(theme.ink.opacity(0.22), lineWidth: 0.7))
                    }

                    Spacer()

                    if isActive {
                        Image(systemName: "checkmark.circle.fill")
                            .font(.system(size: 13))
                            .foregroundStyle(theme.brass)
                    }
                }

                Text(theme.fullTitle)
                    .font(.system(size: 12.5, weight: .semibold, design: arch.headingDesign))
                    .foregroundStyle(theme.ink)
                    .lineLimit(1)

                Text(theme.subtitle)
                    .font(.system(size: 10.5))
                    .foregroundStyle(theme.muted)
                    .lineLimit(2)
                    .fixedSize(horizontal: false, vertical: true)

                HStack(spacing: 5) {
                    Text(theme.ornamentTag.uppercased())
                        .font(.system(size: 8.5, weight: .bold, design: .monospaced))
                        .foregroundStyle(theme.brass)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(Capsule().fill(theme.brass.opacity(0.14)))
                    Text(theme.material.labelPt)
                        .font(.system(size: 8.5, weight: .medium, design: .monospaced))
                        .foregroundStyle(theme.muted)
                    Spacer()
                }
            }
            .padding(11)
            .frame(maxWidth: .infinity, alignment: .leading)
            .sayrCardSurface(palette: theme, arch: arch, highlighted: isActive, showPurfling: true)
        }
        .buttonStyle(.plain)
    }
}
