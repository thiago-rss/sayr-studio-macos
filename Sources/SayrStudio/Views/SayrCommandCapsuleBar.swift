import Combine
import SwiftUI

// MARK: - Central 4-Selector Command Capsule Controller (ObservableObject, no @State)

public final class SayrCapsuleController: ObservableObject {
    @Published public var openIndex: Int? = nil

    public init() {}

    public func toggle(_ index: Int) {
        withAnimation(.easeOut(duration: 0.16)) {
            openIndex = (openIndex == index) ? nil : index
        }
    }

    public func close() {
        if openIndex != nil {
            withAnimation(.easeOut(duration: 0.14)) {
                openIndex = nil
            }
        }
    }
}

public struct SayrCommandSegment: Identifiable {
    public let id: Int
    public let icon: String
    public let kicker: String
    public let value: String

    public init(id: Int, icon: String, kicker: String, value: String) {
        self.id = id
        self.icon = icon
        self.kicker = kicker
        self.value = value
    }
}

// MARK: - Centered 4-Selector Floating Command Capsule + True Floating Overlay Popover

public struct SayrCommandCapsuleBar<PopoverContent: View>: View {
    public let palette: SayrPalette
    public let architecture: SayrArchitecture
    public let segments: [SayrCommandSegment]
    @ObservedObject public var controller: SayrCapsuleController
    public let popoverContent: (Int) -> PopoverContent

    public init(
        palette: SayrPalette,
        architecture: SayrArchitecture,
        segments: [SayrCommandSegment],
        controller: SayrCapsuleController,
        @ViewBuilder popoverContent: @escaping (Int) -> PopoverContent
    ) {
        self.palette = palette
        self.architecture = architecture
        self.segments = segments
        self.controller = controller
        self.popoverContent = popoverContent
    }

    public var body: some View {
        let p = palette
        let capsuleRadius: CGFloat = architecture == .monolith ? 6 : (architecture == .faceted ? 8 : 999)

        HStack(spacing: 0) {
            ForEach(Array(segments.enumerated()), id: \.element.id) { idx, seg in
                let isOpen = controller.openIndex == seg.id

                Button {
                    controller.toggle(seg.id)
                } label: {
                    HStack(spacing: 8) {
                        Image(systemName: seg.icon)
                            .font(.system(size: 11.5, weight: .semibold))
                            .foregroundStyle(isOpen ? p.ground : p.brass)

                        VStack(alignment: .leading, spacing: 1) {
                            Text(seg.kicker.uppercased())
                                .font(.system(size: 8.5, weight: .bold))
                                .tracking(0.75)
                                .foregroundStyle(isOpen ? p.ground.opacity(0.78) : p.muted)
                            Text(seg.value)
                                .font(.system(size: 11.5, weight: .semibold))
                                .foregroundStyle(isOpen ? p.ground : p.ink)
                                .lineLimit(1)
                        }

                        Spacer(minLength: 4)

                        Image(systemName: isOpen ? "chevron.up" : "chevron.down")
                            .font(.system(size: 9.5, weight: .bold))
                            .foregroundStyle(isOpen ? p.ground.opacity(0.85) : p.muted)
                    }
                    .padding(.horizontal, 14)
                    .padding(.vertical, 7)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(
                        RoundedRectangle(cornerRadius: max(4, capsuleRadius - 4))
                            .fill(isOpen ? p.brass : Color.clear)
                    )
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)

                if idx < segments.count - 1 {
                    Rectangle()
                        .fill(p.line)
                        .frame(width: 1, height: 22)
                        .opacity(controller.openIndex == seg.id || controller.openIndex == segments[idx + 1].id ? 0 : 1)
                }
            }
        }
        .padding(4)
        .background(
            RoundedRectangle(cornerRadius: capsuleRadius)
                .fill(p.elevated.opacity(p.isLight ? 0.96 : 0.92))
        )
        .overlay(
            RoundedRectangle(cornerRadius: capsuleRadius)
                .stroke(p.lineStrong.opacity(0.75), lineWidth: 1)
        )
        .shadow(color: p.stageShadow.opacity(0.45), radius: 12, y: 5)
        .frame(maxWidth: 880)
        .frame(maxWidth: .infinity)
        // True Floating Overlay — NEVER pushes or crushes the staff, stage, or workbench below!
        .overlay(alignment: .top) {
            if let activeIdx = controller.openIndex {
                VStack(alignment: .leading, spacing: 11) {
                    HStack {
                        if let seg = segments.first(where: { $0.id == activeIdx }) {
                            Label(seg.kicker, systemImage: seg.icon)
                                .font(.system(size: 11, weight: .bold))
                                .tracking(0.8)
                                .foregroundStyle(p.brass)
                        }
                        Spacer()
                        Button {
                            controller.close()
                        } label: {
                            HStack(spacing: 4) {
                                Text("Fechar")
                                    .font(.system(size: 10.5, weight: .medium))
                                Image(systemName: "xmark")
                                    .font(.system(size: 9.5, weight: .bold))
                            }
                            .foregroundStyle(p.muted)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                            .background(RoundedRectangle(cornerRadius: 6).fill(p.control))
                        }
                        .buttonStyle(.plain)
                    }

                    popoverContent(activeIdx)
                }
                .padding(14)
                .frame(maxWidth: 740, alignment: .leading)
                .background(
                    RoundedRectangle(cornerRadius: architecture.panelRadius)
                        .fill(p.elevated.opacity(0.98))
                )
                .overlay(
                    RoundedRectangle(cornerRadius: architecture.panelRadius)
                        .stroke(p.brass.opacity(0.55), lineWidth: 1.2)
                )
                .shadow(color: Color.black.opacity(p.isLight ? 0.22 : 0.58), radius: 26, y: 12)
                .offset(y: 52)
                .transition(.opacity.combined(with: .scale(scale: 0.98, anchor: .top)))
                .zIndex(80)
            }
        }
        .zIndex(60)
    }
}

// MARK: - Reusable Popover Controls (Clean Web-Parity Form & Dropdown System)

public struct SayrPopoverSection<Content: View>: View {
    public let title: String
    public let palette: SayrPalette
    public let content: () -> Content

    public init(_ title: String, palette: SayrPalette, @ViewBuilder content: @escaping () -> Content) {
        self.title = title
        self.palette = palette
        self.content = content
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 5) {
            Text(title.uppercased())
                .font(.system(size: 9.5, weight: .bold))
                .tracking(0.85)
                .foregroundStyle(palette.muted)
            content()
        }
    }
}

public struct SayrPopoverField<Content: View>: View {
    public let label: String
    public let palette: SayrPalette
    public let content: () -> Content

    public init(_ label: String, palette: SayrPalette, @ViewBuilder content: @escaping () -> Content) {
        self.label = label
        self.palette = palette
        self.content = content
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(label.uppercased())
                .font(.system(size: 9, weight: .bold))
                .tracking(0.8)
                .foregroundStyle(palette.muted)
            content()
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

public struct SayrPopoverChip: View {
    public let title: String
    public let isActive: Bool
    public let palette: SayrPalette
    public let accent: Color?
    public let action: () -> Void

    public init(_ title: String, isActive: Bool, palette: SayrPalette, accent: Color? = nil, action: @escaping () -> Void) {
        self.title = title
        self.isActive = isActive
        self.palette = palette
        self.accent = accent
        self.action = action
    }

    public var body: some View {
        let activeColor = accent ?? palette.brass
        Button(action: action) {
            Text(title)
                .font(.system(size: 11, weight: isActive ? .bold : .medium))
                .foregroundStyle(isActive ? palette.ground : palette.ink)
                .padding(.horizontal, 10)
                .padding(.vertical, 5.5)
                .background(
                    RoundedRectangle(cornerRadius: 7)
                        .fill(isActive ? activeColor : palette.control)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 7)
                        .stroke(isActive ? activeColor : palette.line, lineWidth: 1)
                )
        }
        .buttonStyle(.plain)
    }
}
