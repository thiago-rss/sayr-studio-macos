import SwiftUI

struct SayrCommandSegment: Identifiable {
    let id: Int
    let icon: String
    let kicker: String
    let value: String
}

final class SayrCapsuleController: ObservableObject {
    @Published var openIndex: Int? = nil

    func toggle(_ idx: Int) {
        withAnimation(.spring(response: 0.24, dampingFraction: 0.86)) {
            openIndex = (openIndex == idx) ? nil : idx
        }
    }

    func close() {
        withAnimation(.easeOut(duration: 0.16)) {
            openIndex = nil
        }
    }
}

/// Barra de Comando Unificada "Smoke & Mirrors" com NSPopover nativo do macOS.
/// Usar `.popover(isPresented:arrowEdge:.bottom)` em cada segmento garante rolagem
/// nativa 100% fluida com inércia/trackpad, zero recorte por ScrollViews abaixo e
/// fechamento automático com ESC ou clique fora.
struct SayrCommandCapsuleBar<PopoverContent: View>: View {
    let palette: SayrPalette
    let architecture: SayrArchitecture
    let segments: [SayrCommandSegment]
    @ObservedObject var controller: SayrCapsuleController
    @ViewBuilder let popoverContent: (Int) -> PopoverContent

    private var capsuleCorner: CGFloat {
        switch architecture {
        case .fluid: return 999
        case .faceted: return 14
        case .editorial: return 18
        case .monolith: return 8
        }
    }

    private var segCorner: CGFloat {
        switch architecture {
        case .fluid: return 999
        case .faceted: return 10
        case .editorial: return 14
        case .monolith: return 6
        }
    }

    private var hairlineColor: Color {
        palette.ink.opacity(palette.isLight ? 0.11 : 0.13)
    }

    var body: some View {
        let p = palette

        HStack(spacing: 0) {
            ForEach(Array(segments.enumerated()), id: \.element.id) { idx, seg in
                let isOpen = controller.openIndex == seg.id
                let isPresentedBinding = Binding<Bool>(
                    get: { controller.openIndex == seg.id },
                    set: { newValue in
                        if newValue {
                            controller.openIndex = seg.id
                        } else if controller.openIndex == seg.id {
                            controller.openIndex = nil
                        }
                    }
                )

                Button {
                    controller.toggle(seg.id)
                } label: {
                    HStack(spacing: 9) {
                        Group {
                            if let custom = SayrIconKind.fromLegacySymbol(seg.icon) {
                                SayrIcon(
                                    custom,
                                    size: 14.5,
                                    primary: isOpen ? p.brass : p.ink.opacity(0.84),
                                    accent: isOpen ? p.luthier.sadaf : p.brass.opacity(0.84),
                                    active: isOpen
                                )
                            } else {
                                Image(systemName: seg.icon)
                                    .font(.system(size: 12, weight: .medium))
                                    .foregroundStyle(isOpen ? p.brass : p.brass.opacity(0.76))
                            }
                        }
                        .frame(width: 24, height: 24)
                        .background(
                            Circle()
                                .fill(isOpen ? p.brass.opacity(p.isLight ? 0.18 : 0.22) : p.ink.opacity(p.isLight ? 0.04 : 0.06))
                        )

                        VStack(alignment: .leading, spacing: 1) {
                            Text(seg.kicker.uppercased())
                                .font(.system(size: 8.5, weight: .semibold))
                                .tracking(1.3)
                                .foregroundStyle(isOpen ? p.brass : p.muted.opacity(0.88))
                                .lineLimit(1)

                            Text(seg.value)
                                .font(.system(size: 13.5, weight: .semibold, design: .serif))
                                .foregroundStyle(p.ink)
                                .lineLimit(1)
                        }

                        Spacer(minLength: 4)

                        Image(systemName: isOpen ? "chevron.up" : "chevron.down")
                            .font(.system(size: 8.5, weight: .semibold))
                            .foregroundStyle(isOpen ? p.brass : p.muted.opacity(0.65))
                    }
                    .padding(.horizontal, 12)
                    .padding(.vertical, 7)
                    .frame(maxWidth: .infinity, minHeight: 42, alignment: .leading)
                    .background(
                        RoundedRectangle(cornerRadius: segCorner, style: .continuous)
                            .fill(isOpen ? p.brass.opacity(p.isLight ? 0.14 : 0.17) : Color.clear)
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: segCorner, style: .continuous)
                            .stroke(isOpen ? p.brass.opacity(0.42) : Color.clear, lineWidth: 0.9)
                    )
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .popover(isPresented: isPresentedBinding, arrowEdge: .bottom) {
                    VStack(alignment: .leading, spacing: 12) {
                        HStack(spacing: 8) {
                            Image(systemName: seg.icon)
                                .font(.system(size: 12.5, weight: .semibold))
                                .foregroundStyle(p.brass)

                            Text(seg.kicker)
                                .font(.system(size: 15, weight: .semibold, design: .serif))
                                .foregroundStyle(p.ink)

                            Spacer()

                            Button {
                                controller.close()
                            } label: {
                                Image(systemName: "xmark")
                                    .font(.system(size: 10, weight: .bold))
                                    .foregroundStyle(p.muted)
                                    .frame(width: 26, height: 26)
                                    .background(Circle().fill(p.ink.opacity(p.isLight ? 0.06 : 0.09)))
                                    .overlay(Circle().stroke(hairlineColor, lineWidth: 0.8))
                            }
                            .buttonStyle(.plain)
                            .help("Fechar painel")
                        }
                        .padding(.bottom, 8)
                        .overlay(alignment: .bottom) {
                            Rectangle()
                                .fill(
                                    LinearGradient(
                                        colors: [Color.clear, hairlineColor, Color.clear],
                                        startPoint: .leading,
                                        endPoint: .trailing
                                    )
                                )
                                .frame(height: 1)
                        }

                        popoverContent(seg.id)
                    }
                    .padding(.horizontal, 18)
                    .padding(.vertical, 15)
                    .frame(minWidth: 560, idealWidth: 780, maxWidth: 860)
                    .background(p.ground.opacity(p.isLight ? 0.94 : 0.92))
                    .preferredColorScheme(p.isLight ? .light : .dark)
                }

                if idx < segments.count - 1 {
                    Rectangle()
                        .fill(
                            LinearGradient(
                                colors: [Color.clear, hairlineColor, Color.clear],
                                startPoint: .top,
                                endPoint: .bottom
                            )
                        )
                        .frame(width: 1, height: 26)
                }
            }
        }
        .padding(4)
        .sayrSmokeGlass(
            palette: p,
            cornerRadius: capsuleCorner,
            material: .hudWindow,
            tintOpacity: p.isLight ? 0.58 : 0.48,
            shadowRadius: 18
        )
    }
}

/// Rótulo compacto de seção dentro dos popovers Smoke & Mirrors
struct SayrPopoverField<Content: View>: View {
    let title: String
    let palette: SayrPalette
    @ViewBuilder let content: () -> Content

    init(_ title: String, palette: SayrPalette, @ViewBuilder content: @escaping () -> Content) {
        self.title = title
        self.palette = palette
        self.content = content
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 5) {
            Text(title.uppercased())
                .font(.system(size: 8.5, weight: .bold))
                .tracking(1.1)
                .foregroundStyle(palette.muted)
            content()
        }
    }
}

/// Chip de seleção suave em vidro fumê para seletores de modo
struct SayrPopoverChip: View {
    let label: String
    let isActive: Bool
    let palette: SayrPalette
    let accent: Color?
    let action: () -> Void

    init(_ label: String, isActive: Bool, palette: SayrPalette, accent: Color? = nil, action: @escaping () -> Void) {
        self.label = label
        self.isActive = isActive
        self.palette = palette
        self.accent = accent
        self.action = action
    }

    var body: some View {
        let tint = accent ?? palette.brass
        Button(action: action) {
            Text(label)
                .font(.system(size: 11, weight: isActive ? .semibold : .medium))
                .padding(.horizontal, 11)
                .padding(.vertical, 5.5)
                .background(
                    Capsule()
                        .fill(isActive ? tint.opacity(palette.isLight ? 0.18 : 0.24) : palette.ink.opacity(palette.isLight ? 0.05 : 0.07))
                )
                .overlay(
                    Capsule()
                        .stroke(isActive ? tint.opacity(0.65) : palette.ink.opacity(0.10), lineWidth: 0.9)
                )
                .foregroundStyle(isActive ? tint : palette.ink)
        }
        .buttonStyle(.plain)
    }
}
