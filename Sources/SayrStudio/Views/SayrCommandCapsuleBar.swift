import SwiftUI

struct SayrCommandSegment: Identifiable {
    let id: Int
    let icon: String
    let kicker: String
    let value: String
    let popoverWidth: CGFloat
    let popoverMaxHeight: CGFloat

    init(
        id: Int,
        icon: String,
        kicker: String,
        value: String,
        popoverWidth: CGFloat = 540,
        popoverMaxHeight: CGFloat = 520
    ) {
        self.id = id
        self.icon = icon
        self.kicker = kicker
        self.value = value
        self.popoverWidth = popoverWidth
        self.popoverMaxHeight = popoverMaxHeight
    }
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

/// Barra de Comando "Luthier Console": 4 cápsulas arredondadas independentes,
/// com grade responsiva (4 colunas em telas amplas → 2×2 em janelas compactas)
/// e popovers dimensionados por função com rolagem nativa segura.
struct SayrCommandCapsuleBar<PopoverContent: View>: View {
    let palette: SayrPalette
    let architecture: SayrArchitecture
    let segments: [SayrCommandSegment]
    @ObservedObject var controller: SayrCapsuleController
    @ViewBuilder let popoverContent: (Int) -> PopoverContent

    private var cardCorner: CGFloat {
        switch architecture {
        case .fluid: return 22
        case .editorial: return 18
        case .faceted: return 16
        case .monolith: return 15
        }
    }

    private var hairlineColor: Color {
        palette.ink.opacity(palette.isLight ? 0.12 : 0.14)
    }

    @ViewBuilder
    private func capsuleItem(_ seg: SayrCommandSegment, palette p: SayrPalette) -> some View {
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
            HStack(spacing: 10) {
                Group {
                    if let custom = SayrIconKind.fromLegacySymbol(seg.icon) {
                        SayrIcon(
                            custom,
                            size: 16,
                            primary: isOpen ? p.brass : p.ink.opacity(0.90),
                            accent: isOpen ? p.luthier.sadaf : p.brass.opacity(0.88),
                            active: isOpen
                        )
                    } else {
                        Image(systemName: seg.icon)
                            .font(.system(size: 13.5, weight: .semibold))
                            .foregroundStyle(isOpen ? p.brass : p.brass.opacity(0.84))
                    }
                }
                .frame(width: 32, height: 32)
                .background(
                    Circle()
                        .fill(isOpen ? p.brass.opacity(p.isLight ? 0.22 : 0.26) : p.ink.opacity(p.isLight ? 0.06 : 0.08))
                )
                .overlay(
                    Circle()
                        .stroke(isOpen ? p.brass.opacity(0.55) : p.brass.opacity(0.20), lineWidth: 0.9)
                )

                VStack(alignment: .leading, spacing: 2) {
                    Text(seg.kicker.uppercased())
                        .font(.system(size: 9, weight: .bold))
                        .tracking(1.15)
                        .foregroundStyle(isOpen ? p.brass : p.muted.opacity(0.92))
                        .lineLimit(1)

                    Text(seg.value)
                        .font(.system(size: 13.5, weight: .semibold, design: .serif))
                        .foregroundStyle(p.ink)
                        .lineLimit(1)
                        .truncationMode(.tail)
                }

                Spacer(minLength: 4)

                Image(systemName: isOpen ? "chevron.up" : "chevron.down")
                    .font(.system(size: 9.5, weight: .bold))
                    .foregroundStyle(isOpen ? p.brass : p.muted.opacity(0.75))
                    .padding(.trailing, 2)
            }
            .padding(.horizontal, 13)
            .padding(.vertical, 9)
            .frame(maxWidth: .infinity, minHeight: 52, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: cardCorner, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: isOpen
                                ? [p.brass.opacity(p.isLight ? 0.20 : 0.24), p.panel.opacity(p.isLight ? 0.88 : 0.72)]
                                : [p.panel.opacity(p.isLight ? 0.78 : 0.62), p.ground.opacity(p.isLight ? 0.66 : 0.56)],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
            )
            .overlay(
                RoundedRectangle(cornerRadius: cardCorner, style: .continuous)
                    .stroke(
                        LinearGradient(
                            colors: isOpen
                                ? [p.brass.opacity(0.75), p.brass.opacity(0.32)]
                                : [p.brass.opacity(p.isLight ? 0.30 : 0.28), p.ink.opacity(p.isLight ? 0.10 : 0.12)],
                            startPoint: .top,
                            endPoint: .bottom
                        ),
                        lineWidth: isOpen ? 1.2 : 0.95
                    )
            )
            .shadow(
                color: Color.black.opacity(p.isLight ? 0.06 : 0.26),
                radius: isOpen ? 14 : 9,
                y: isOpen ? 5 : 3
            )
            .contentShape(RoundedRectangle(cornerRadius: cardCorner, style: .continuous))
        }
        .buttonStyle(.plain)
        .popover(isPresented: isPresentedBinding, arrowEdge: .bottom) {
            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 9) {
                    Image(systemName: seg.icon)
                        .font(.system(size: 13.5, weight: .semibold))
                        .foregroundStyle(p.brass)

                    Text(seg.kicker)
                        .font(.system(size: 15.5, weight: .semibold, design: .serif))
                        .foregroundStyle(p.ink)
                        .lineLimit(1)

                    Spacer(minLength: 8)

                    Button {
                        controller.close()
                    } label: {
                        Image(systemName: "xmark")
                            .font(.system(size: 10.5, weight: .bold))
                            .foregroundStyle(p.muted)
                            .frame(width: 26, height: 26)
                            .background(Circle().fill(p.ink.opacity(p.isLight ? 0.07 : 0.10)))
                            .overlay(Circle().stroke(hairlineColor, lineWidth: 0.85))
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

                ViewThatFits(in: .vertical) {
                    popoverContent(seg.id)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .fixedSize(horizontal: false, vertical: true)

                    ScrollView(.vertical, showsIndicators: true) {
                        popoverContent(seg.id)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(.trailing, 6)
                    }
                    .frame(height: seg.popoverMaxHeight)
                }
                .frame(maxWidth: .infinity, maxHeight: seg.popoverMaxHeight, alignment: .topLeading)
            }
            .padding(.horizontal, 18)
            .padding(.vertical, 15)
            .frame(width: seg.popoverWidth, alignment: .topLeading)
            .fixedSize(horizontal: false, vertical: true)
            .background(p.ground.opacity(p.isLight ? 0.97 : 0.95))
            .preferredColorScheme(p.isLight ? .light : .dark)
        }
    }

    var body: some View {
        let p = palette
        SayrAdaptiveCapsuleGridLayout(minColumnWidth: 168, horizontalSpacing: 10, verticalSpacing: 9) {
            ForEach(segments) { seg in
                capsuleItem(seg, palette: p)
            }
        }
        .frame(maxWidth: .infinity)
    }
}

/// Layout determinístico de grade adaptativa para a barra de comando superior.
/// Substitui `ViewThatFits(in: .horizontal) + LazyVGrid`, eliminando colapsos e
/// desalinhamentos durante a troca dinâmica de temas e arquiteturas.
private struct SayrAdaptiveCapsuleGridLayout: Layout {
    let minColumnWidth: CGFloat
    let horizontalSpacing: CGFloat
    let verticalSpacing: CGFloat

    private func columnCount(for width: CGFloat, itemCount: Int) -> Int {
        guard itemCount > 1 else { return 1 }
        let fullRowWidth = minColumnWidth * CGFloat(itemCount) + horizontalSpacing * CGFloat(itemCount - 1)
        if width >= fullRowWidth { return itemCount }
        let twoColWidth = minColumnWidth * 2 + horizontalSpacing
        if width >= twoColWidth { return 2 }
        return 1
    }

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let count = subviews.count
        guard count > 0 else { return .zero }

        let fallbackWidth = minColumnWidth * CGFloat(count) + horizontalSpacing * CGFloat(count - 1)
        let availableWidth = max(minColumnWidth, proposal.width ?? fallbackWidth)
        let cols = columnCount(for: availableWidth, itemCount: count)
        let colWidth = max(1, (availableWidth - horizontalSpacing * CGFloat(cols - 1)) / CGFloat(cols))
        let rows = (count + cols - 1) / cols

        var totalHeight: CGFloat = 0
        for row in 0..<rows {
            var rowHeight: CGFloat = 0
            let start = row * cols
            let end = min(count, start + cols)
            for idx in start..<end {
                let measured = subviews[idx].sizeThatFits(ProposedViewSize(width: colWidth, height: nil))
                rowHeight = max(rowHeight, measured.height)
            }
            totalHeight += rowHeight
            if row < rows - 1 {
                totalHeight += verticalSpacing
            }
        }
        return CGSize(width: availableWidth, height: totalHeight)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let count = subviews.count
        guard count > 0 else { return }

        let cols = columnCount(for: bounds.width, itemCount: count)
        let colWidth = max(1, (bounds.width - horizontalSpacing * CGFloat(cols - 1)) / CGFloat(cols))
        let rows = (count + cols - 1) / cols

        var y = bounds.minY
        for row in 0..<rows {
            let start = row * cols
            let end = min(count, start + cols)
            var rowHeight: CGFloat = 0
            for idx in start..<end {
                let measured = subviews[idx].sizeThatFits(ProposedViewSize(width: colWidth, height: nil))
                rowHeight = max(rowHeight, measured.height)
            }
            for idx in start..<end {
                let col = idx - start
                let x = bounds.minX + CGFloat(col) * (colWidth + horizontalSpacing)
                subviews[idx].place(
                    at: CGPoint(x: x, y: y),
                    anchor: .topLeading,
                    proposal: ProposedViewSize(width: colWidth, height: rowHeight)
                )
            }
            y += rowHeight + verticalSpacing
        }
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
        VStack(alignment: .leading, spacing: 6) {
            Text(title.uppercased())
                .font(.system(size: 9, weight: .bold))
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
                .font(.system(size: 11.5, weight: isActive ? .semibold : .medium))
                .padding(.horizontal, 11.5)
                .padding(.vertical, 6)
                .background(
                    Capsule()
                        .fill(isActive ? tint.opacity(palette.isLight ? 0.18 : 0.24) : palette.ink.opacity(palette.isLight ? 0.05 : 0.07))
                )
                .overlay(
                    Capsule()
                        .stroke(isActive ? tint.opacity(0.65) : palette.ink.opacity(0.11), lineWidth: 0.9)
                )
                .foregroundStyle(isActive ? tint : palette.ink)
        }
        .buttonStyle(.plain)
    }
}
