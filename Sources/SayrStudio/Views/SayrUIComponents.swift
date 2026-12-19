import SwiftUI

// MARK: - Reusable Component Kit & Hierarchical Primitives (Sayr Studio)

/// Collapsible hierarchical section for the scrollable Studio sidebar.
public struct SayrSidebarSection<Content: View>: View {
    public let title: String
    public let expanded: Bool
    public let isCollapsedRail: Bool
    public let palette: SayrPalette
    public let onToggle: () -> Void
    @ViewBuilder public let content: () -> Content

    public init(
        title: String,
        expanded: Bool,
        isCollapsedRail: Bool,
        palette: SayrPalette,
        onToggle: @escaping () -> Void,
        @ViewBuilder content: @escaping () -> Content
    ) {
        self.title = title
        self.expanded = expanded
        self.isCollapsedRail = isCollapsedRail
        self.palette = palette
        self.onToggle = onToggle
        self.content = content
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 3) {
            if !isCollapsedRail {
                Button(action: onToggle) {
                    HStack(spacing: 6) {
                        Text(title.uppercased())
                            .font(.system(size: 9, weight: .bold))
                            .tracking(1.3)
                            .foregroundStyle(palette.muted.opacity(0.82))
                        Spacer(minLength: 4)
                        Image(systemName: expanded ? "chevron.down" : "chevron.right")
                            .font(.system(size: 8.5, weight: .semibold))
                            .foregroundStyle(palette.muted.opacity(0.65))
                    }
                    .padding(.horizontal, 10)
                    .padding(.top, 6)
                    .padding(.bottom, 2)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            } else {
                Rectangle()
                    .fill(palette.line)
                    .frame(height: 0.7)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
            }

            if expanded || isCollapsedRail {
                VStack(spacing: 3) {
                    content()
                }
            }
        }
    }
}

/// Uniform sidebar navigation row with optional status dot, numeral badge, and active accent indicator.
public struct SayrSidebarNavRow: View {
    public let icon: String
    public let sayrIcon: SayrIconKind?
    public let title: String
    public let badge: String?
    public let isActive: Bool
    public let accent: Color
    public let isExpandedRail: Bool
    public let palette: SayrPalette
    public let arch: SayrArchitecture
    public let action: () -> Void

    public init(
        icon: String,
        sayrIcon: SayrIconKind? = nil,
        title: String,
        badge: String? = nil,
        isActive: Bool = false,
        accent: Color,
        isExpandedRail: Bool,
        palette: SayrPalette,
        arch: SayrArchitecture,
        action: @escaping () -> Void
    ) {
        self.icon = icon
        self.sayrIcon = sayrIcon
        self.title = title
        self.badge = badge
        self.isActive = isActive
        self.accent = accent
        self.isExpandedRail = isExpandedRail
        self.palette = palette
        self.arch = arch
        self.action = action
    }

    public var body: some View {
        Button(action: action) {
            HStack(spacing: 9) {
                if let custom = sayrIcon ?? SayrIconKind.fromLegacySymbol(icon) {
                    SayrIcon(
                        custom,
                        size: 15,
                        primary: isActive ? accent : palette.ink.opacity(0.76),
                        accent: isActive ? palette.luthier.sadaf : accent.opacity(0.78),
                        active: isActive
                    )
                    .frame(width: 20, alignment: .center)
                } else {
                    Image(systemName: icon)
                        .font(.system(size: 12.5, weight: isActive ? .semibold : .regular))
                        .foregroundStyle(isActive ? accent : palette.muted)
                        .frame(width: 20, alignment: .center)
                }

                if isExpandedRail {
                    Text(title)
                        .font(.system(size: 12, weight: isActive ? .semibold : .medium))
                        .foregroundStyle(isActive ? palette.ink : palette.ink.opacity(0.84))
                        .lineLimit(1)
                    Spacer(minLength: 4)
                    if let badge, !badge.isEmpty {
                        Text(badge)
                            .font(.system(size: 9, weight: .bold, design: .monospaced))
                            .foregroundStyle(isActive ? accent : palette.muted)
                            .padding(.horizontal, 5)
                            .padding(.vertical, 1.5)
                            .background(
                                Capsule()
                                    .fill(isActive ? accent.opacity(0.16) : palette.control.opacity(0.7))
                            )
                    }
                }
            }
            .padding(.horizontal, isExpandedRail ? 10 : 6)
            .padding(.vertical, 7)
            .frame(maxWidth: .infinity, alignment: isExpandedRail ? .leading : .center)
            .background(
                RoundedRectangle(cornerRadius: min(10, arch.cardRadius), style: .continuous)
                    .fill(isActive ? accent.opacity(0.14) : Color.clear)
            )
            .overlay(
                RoundedRectangle(cornerRadius: min(10, arch.cardRadius), style: .continuous)
                    .stroke(isActive ? accent.opacity(0.42) : Color.clear, lineWidth: 1)
            )
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .help(title)
    }
}

/// Unified toolbar toggle/action pill for Oud, FretLab, MicroLab and stage controls.
public struct SayrStageToolbarPill: View {
    public let title: String
    public let icon: String?
    public let isActive: Bool
    public let accent: Color
    public let palette: SayrPalette
    public let arch: SayrArchitecture
    public let action: () -> Void

    public init(
        title: String,
        icon: String? = nil,
        isActive: Bool,
        accent: Color? = nil,
        palette: SayrPalette,
        arch: SayrArchitecture,
        action: @escaping () -> Void
    ) {
        self.title = title
        self.icon = icon
        self.isActive = isActive
        self.accent = accent ?? palette.brass
        self.palette = palette
        self.arch = arch
        self.action = action
    }

    public var body: some View {
        Button(action: action) {
            HStack(spacing: 5) {
                if let icon {
                    if let custom = SayrIconKind.fromLegacySymbol(icon) {
                        SayrIcon(
                            custom,
                            size: 12.5,
                            primary: isActive ? accent : palette.muted,
                            accent: isActive ? palette.luthier.sadaf : accent.opacity(0.72),
                            active: isActive
                        )
                    } else {
                        Image(systemName: icon)
                            .font(.system(size: 10, weight: .semibold))
                    }
                }
                Text(title)
                    .font(.system(size: 10.5, weight: .semibold))
                    .lineLimit(1)
            }
            .foregroundStyle(isActive ? accent : palette.muted)
            .padding(.horizontal, 9)
            .padding(.vertical, 4.5)
            .background(
                RoundedRectangle(cornerRadius: arch.controlRadius, style: .continuous)
                    .fill(isActive ? accent.opacity(0.16) : palette.control.opacity(0.85))
            )
            .overlay(
                RoundedRectangle(cornerRadius: arch.controlRadius, style: .continuous)
                    .stroke(isActive ? accent.opacity(0.55) : palette.line, lineWidth: 0.9)
            )
        }
        .buttonStyle(.plain)
    }
}

/// Shared bottom workbench vertical drag-resize handle.
public struct SayrWorkbenchResizeHandle: View {
    public let palette: SayrPalette
    public let onDragDelta: (CGFloat) -> Void

    public init(palette: SayrPalette, onDragDelta: @escaping (CGFloat) -> Void) {
        self.palette = palette
        self.onDragDelta = onDragDelta
    }

    public var body: some View {
        ZStack {
            Rectangle().fill(Color.clear).frame(height: 10)
            Capsule()
                .fill(palette.lineStrong)
                .frame(width: 44, height: 3)
        }
        .contentShape(Rectangle())
        .gesture(
            DragGesture(minimumDistance: 1)
                .onChanged { val in
                    onDragDelta(val.translation.height)
                }
        )
        .onHover { hovering in
            if hovering {
                NSCursor.resizeUpDown.push()
            } else {
                NSCursor.pop()
            }
        }
    }
}

/// Shared floating hover note telemetry tooltip for fretboard & oud neck.
public struct SayrHoverNoteTooltip: View {
    public let text: String
    public let palette: SayrPalette
    public let arch: SayrArchitecture

    public init(text: String, palette: SayrPalette, arch: SayrArchitecture) {
        self.text = text
        self.palette = palette
        self.arch = arch
    }

    public var body: some View {
        HStack(spacing: 6) {
            Circle()
                .fill(palette.brass)
                .frame(width: 6, height: 6)
            Text(text)
                .font(.system(size: 10.5, weight: .semibold, design: .monospaced))
                .foregroundStyle(palette.ink)
                .lineLimit(1)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 4)
        .background(
            RoundedRectangle(cornerRadius: arch.badgeRadius, style: .continuous)
                .fill(palette.elevated.opacity(0.95))
        )
        .overlay(
            RoundedRectangle(cornerRadius: arch.badgeRadius, style: .continuous)
                .stroke(palette.brass.opacity(0.55), lineWidth: 1)
        )
        .shadow(color: palette.stageShadow.opacity(0.45), radius: 6, y: 2)
    }
}

/// Secondary geometric role glyph so Colorblind mode never relies on hue alone.
public enum SayrDegreeGlyphKind {
    case root      // Diamond
    case ghammaz   // Rounded square
    case micro     // Triangle
    case standard  // Circle
    case modulation // Ring
}

public struct SayrLegendBadge: View {
    public let color: Color
    public let label: String
    public let glyph: SayrDegreeGlyphKind
    public let colorblindActive: Bool
    public let palette: SayrPalette

    public init(
        color: Color,
        label: String,
        glyph: SayrDegreeGlyphKind = .standard,
        colorblindActive: Bool = false,
        palette: SayrPalette
    ) {
        self.color = color
        self.label = label
        self.glyph = glyph
        self.colorblindActive = colorblindActive
        self.palette = palette
    }

    public var body: some View {
        HStack(spacing: 4) {
            glyphMark
                .frame(width: 8, height: 8)
            Text(label)
                .font(.system(size: 10, weight: .medium))
                .foregroundStyle(palette.muted)
        }
    }

    @ViewBuilder
    private var glyphMark: some View {
        if colorblindActive {
            switch glyph {
            case .root:
                Rectangle().fill(color).rotationEffect(.degrees(45)).scaleEffect(0.8)
            case .ghammaz:
                RoundedRectangle(cornerRadius: 1.5).fill(color)
            case .micro:
                Path { p in
                    p.move(to: CGPoint(x: 4, y: 0.5))
                    p.addLine(to: CGPoint(x: 7.5, y: 7.5))
                    p.addLine(to: CGPoint(x: 0.5, y: 7.5))
                    p.closeSubpath()
                }.fill(color)
            case .modulation:
                Circle().stroke(color, lineWidth: 1.8)
            case .standard:
                Circle().fill(color)
            }
        } else {
            if glyph == .modulation {
                Circle().stroke(color, lineWidth: 1.8)
            } else {
                Circle().fill(color)
            }
        }
    }
}

/// Shared interactive cadence step progression bar.
public struct SayrCadenceStepBar: View {
    public let cadence: CadenceDefinition
    public let activeStepIndex: Int
    public let palette: SayrPalette
    public let arch: SayrArchitecture
    public let onSelectStep: (Int) -> Void
    public let onPlayCadence: () -> Void

    public init(
        cadence: CadenceDefinition,
        activeStepIndex: Int,
        palette: SayrPalette,
        arch: SayrArchitecture,
        onSelectStep: @escaping (Int) -> Void,
        onPlayCadence: @escaping () -> Void
    ) {
        self.cadence = cadence
        self.activeStepIndex = activeStepIndex
        self.palette = palette
        self.arch = arch
        self.onSelectStep = onSelectStep
        self.onPlayCadence = onPlayCadence
    }

    public var body: some View {
        HStack(spacing: 6) {
            Text("Cadência:")
                .font(.system(size: 10, weight: .bold))
                .foregroundStyle(palette.muted)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 5) {
                    ForEach(Array(cadence.steps.enumerated()), id: \.offset) { idx, st in
                        let isCur = idx == activeStepIndex
                        Button {
                            onSelectStep(idx)
                        } label: {
                            HStack(spacing: 4) {
                                Text(st.roman)
                                    .font(.system(size: 10.5, weight: .bold, design: .serif))
                                Text("· \(st.role)")
                                    .font(.system(size: 9.5))
                                    .lineLimit(1)
                            }
                            .foregroundStyle(isCur ? palette.ground : palette.ink)
                            .padding(.horizontal, 9)
                            .padding(.vertical, 4)
                            .background(
                                RoundedRectangle(cornerRadius: arch.controlRadius, style: .continuous)
                                    .fill(isCur ? palette.brass : palette.control)
                            )
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            Button(action: onPlayCadence) {
                Label("Tocar", systemImage: "play.fill")
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundStyle(palette.brass)
                    .padding(.horizontal, 9)
                    .padding(.vertical, 4)
                    .background(Capsule().fill(palette.brass.opacity(0.14)))
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(
            RoundedRectangle(cornerRadius: arch.cardRadius, style: .continuous)
                .fill(palette.panel.opacity(0.86))
        )
        .overlay(
            RoundedRectangle(cornerRadius: arch.cardRadius, style: .continuous)
                .stroke(palette.line, lineWidth: 1)
        )
    }
}

/// Shared Canvas helper for unified Atelier note jewels, 4-point star inlays, ghost dots & colorblind shapes.
public enum SayrFretboardCanvasHelpers {
    public static func degreeMarkerPath(
        center: CGPoint,
        radius: CGFloat,
        isRoot: Bool,
        isGhammaz: Bool,
        isMicro: Bool,
        colorblindActive: Bool
    ) -> Path {
        guard colorblindActive else {
            return Path(ellipseIn: CGRect(x: center.x - radius, y: center.y - radius, width: radius * 2, height: radius * 2))
        }
        if isRoot {
            let r = radius * 1.16
            var p = Path()
            p.move(to: CGPoint(x: center.x, y: center.y - r))
            p.addLine(to: CGPoint(x: center.x + r, y: center.y))
            p.addLine(to: CGPoint(x: center.x, y: center.y + r))
            p.addLine(to: CGPoint(x: center.x - r, y: center.y))
            p.closeSubpath()
            return p
        } else if isGhammaz {
            let r = radius * 0.96
            return Path(roundedRect: CGRect(x: center.x - r, y: center.y - r, width: r * 2, height: r * 2), cornerRadius: r * 0.35)
        } else if isMicro {
            let r = radius * 1.18
            var p = Path()
            p.move(to: CGPoint(x: center.x, y: center.y - r))
            p.addLine(to: CGPoint(x: center.x + r * 0.95, y: center.y + r * 0.78))
            p.addLine(to: CGPoint(x: center.x - r * 0.95, y: center.y + r * 0.78))
            p.closeSubpath()
            return p
        }
        return Path(ellipseIn: CGRect(x: center.x - radius, y: center.y - radius, width: radius * 2, height: radius * 2))
    }

    public static func octagonPath(center: CGPoint, radius: CGFloat) -> Path {
        var path = Path()
        for i in 0..<8 {
            let angle = (Double(i) * .pi / 4.0) + (.pi / 8.0)
            let pt = CGPoint(x: center.x + CGFloat(cos(angle)) * radius, y: center.y + CGFloat(sin(angle)) * radius)
            if i == 0 { path.move(to: pt) } else { path.addLine(to: pt) }
        }
        path.closeSubpath()
        return path
    }

    public static func octagramPath(center: CGPoint, outerR: CGFloat, innerR: CGFloat) -> Path {
        var path = Path()
        for i in 0..<16 {
            let angle = Double(i) * (.pi / 8.0)
            let r = (i % 2 == 0) ? outerR : innerR
            let pt = CGPoint(x: center.x + CGFloat(cos(angle)) * r, y: center.y + CGFloat(sin(angle)) * r)
            if i == 0 { path.move(to: pt) } else { path.addLine(to: pt) }
        }
        path.closeSubpath()
        return path
    }

    /// 4-point diamond star inlay matching the Web Oud Visualizer & FretLab top ruler stars.
    public static func drawFourPointStar(
        ctx: inout GraphicsContext,
        center: CGPoint,
        outerR: CGFloat,
        innerR: CGFloat,
        color: Color
    ) {
        var path = Path()
        for i in 0..<8 {
            let angle = Double(i) * (.pi / 4.0) - (.pi / 2.0)
            let r = (i % 2 == 0) ? outerR : innerR
            let pt = CGPoint(x: center.x + CGFloat(cos(angle)) * r, y: center.y + CGFloat(sin(angle)) * r)
            if i == 0 { path.move(to: pt) } else { path.addLine(to: pt) }
        }
        path.closeSubpath()
        ctx.fill(path, with: .color(color))
    }

    /// Subtle translucent ghost dot for scale notes outside the active hand position / box.
    public static func drawGhostDot(
        ctx: inout GraphicsContext,
        center: CGPoint,
        isRoot: Bool,
        isGhammaz: Bool,
        isMicro: Bool,
        luth: LuthierColors,
        scale: CGFloat = 1.0
    ) {
        let r: CGFloat = (isRoot ? 5.0 : (isGhammaz ? 4.2 : 3.6)) * scale
        let col: Color = isRoot ? luth.rootGem : (isMicro ? luth.microGem : (isGhammaz ? luth.ghammazGem : luth.sadaf))
        let rect = CGRect(x: center.x - r, y: center.y - r, width: r * 2, height: r * 2)
        ctx.fill(Path(ellipseIn: rect), with: .color(col.opacity(isRoot ? 0.56 : 0.36)))
        ctx.stroke(Path(ellipseIn: rect), with: .color(Color.white.opacity(0.18)), lineWidth: 0.7)
    }

    /// Unified Atelier marquetry cabochon jewel used identically by both Oud Visualizer and Sayr FretLab.
    public static func drawAtelierNoteJewel(
        ctx: inout GraphicsContext,
        center: CGPoint,
        isRoot: Bool,
        isGhammaz: Bool,
        isMicro: Bool,
        isOpen: Bool,
        colorblindActive: Bool,
        luth: LuthierColors,
        scale: CGFloat = 1.0
    ) {
        // Grounded contact shadow beneath every cabochon jewel
        let sR: CGFloat = (isRoot ? 16.5 : (isMicro ? 16.0 : (isGhammaz ? 15.0 : 13.0))) * scale
        ctx.fill(
            Path(ellipseIn: CGRect(x: center.x - sR + 1.4, y: center.y - sR + 2.8, width: sR * 2, height: sR * 2)),
            with: .radialGradient(
                Gradient(colors: [Color.black.opacity(0.46), Color.clear]),
                center: CGPoint(x: center.x + 1.4, y: center.y + 2.8),
                startRadius: sR * 0.25,
                endRadius: sR
            )
        )

        if colorblindActive {
            let baseR: CGFloat = (isRoot ? 15.0 : (isMicro ? 15.4 : (isGhammaz ? 14.0 : 12.0))) * scale
            let cbPath = degreeMarkerPath(
                center: center,
                radius: baseR,
                isRoot: isRoot,
                isGhammaz: isGhammaz,
                isMicro: isMicro,
                colorblindActive: true
            )
            let fillA = isRoot ? luth.rootGem : (isMicro ? luth.microGem : (isGhammaz ? luth.ghammazGem : luth.ebonyLight.opacity(0.94)))
            let fillB = isRoot ? luth.rootGemDark : (isMicro ? luth.microGemDark : (isGhammaz ? luth.ghammazGemDark : luth.ebonyDark.opacity(0.96)))
            ctx.fill(
                cbPath,
                with: .radialGradient(
                    Gradient(colors: [fillA, fillB]),
                    center: CGPoint(x: center.x - baseR * 0.25, y: center.y - baseR * 0.25),
                    startRadius: 1.2,
                    endRadius: baseR * 1.25
                )
            )
            ctx.stroke(cbPath, with: .color(isRoot || isGhammaz ? luth.rosetteRing : luth.sadaf.opacity(0.95)), lineWidth: 2.0 * scale)
            return
        }

        if isRoot {
            // Carved Octagon + 4 Cardinal Pearl Studs + Gold Bezel (1:1 Web Oud Visualizer)
            let r: CGFloat = 15.0 * scale
            ctx.fill(octagonPath(center: center, radius: r + 2.4 * scale), with: .color(luth.ebonyDark))
            let gem = octagonPath(center: center, radius: r)
            ctx.fill(
                gem,
                with: .radialGradient(
                    Gradient(colors: [luth.rootGem, luth.rootGemDark]),
                    center: CGPoint(x: center.x - r * 0.28, y: center.y - r * 0.30),
                    startRadius: 1.5,
                    endRadius: r * 1.25
                )
            )
            ctx.stroke(gem, with: .color(luth.rosetteRing), lineWidth: 2.0 * scale)
            // 4 cardinal pearl studs
            let studOffset = r + 1.1 * scale
            let studR: CGFloat = 1.8 * scale
            for (dx, dy) in [(CGFloat(0), -studOffset), (studOffset, CGFloat(0)), (CGFloat(0), studOffset), (-studOffset, CGFloat(0))] {
                let sRect = CGRect(x: center.x + dx - studR, y: center.y + dy - studR, width: studR * 2, height: studR * 2)
                ctx.fill(Path(ellipseIn: sRect), with: .color(luth.sadaf.opacity(0.96)))
            }
            var glint = Path()
            glint.addArc(center: center, radius: r * 0.68, startAngle: .degrees(205), endAngle: .degrees(310), clockwise: false)
            ctx.stroke(glint, with: .color(Color.white.opacity(0.38)), style: StrokeStyle(lineWidth: 1.4 * scale, lineCap: .round))
        } else if isMicro {
            // 8-point Rub el Hizb Octagram Star + Inner Octagonal Filigree
            let r: CGFloat = 15.6 * scale
            let star = octagramPath(center: center, outerR: r, innerR: r * 0.68)
            ctx.fill(
                star,
                with: .radialGradient(
                    Gradient(colors: [luth.microGem, luth.microGemDark]),
                    center: CGPoint(x: center.x - r * 0.25, y: center.y - r * 0.28),
                    startRadius: 1.5,
                    endRadius: r * 1.20
                )
            )
            ctx.stroke(star, with: .color(luth.sadaf.opacity(0.94)), lineWidth: 1.5 * scale)
            ctx.stroke(octagonPath(center: center, radius: r * 0.62), with: .color(Color.white.opacity(0.26)), lineWidth: 0.8 * scale)
        } else if isGhammaz {
            // Gold-Bezeled Medallion + Inner Engraved Ring
            let r: CGFloat = 14.0 * scale
            let rect = CGRect(x: center.x - r, y: center.y - r, width: r * 2, height: r * 2)
            ctx.fill(
                Path(ellipseIn: rect),
                with: .radialGradient(
                    Gradient(colors: [luth.ghammazGem, luth.ghammazGemDark]),
                    center: CGPoint(x: center.x - r * 0.28, y: center.y - r * 0.30),
                    startRadius: 1.2,
                    endRadius: r * 1.25
                )
            )
            ctx.stroke(Path(ellipseIn: rect), with: .color(luth.rosetteRing), lineWidth: 2.0 * scale)
            let innerR = r * 0.78
            ctx.stroke(
                Path(ellipseIn: CGRect(x: center.x - innerR, y: center.y - innerR, width: innerR * 2, height: innerR * 2)),
                with: .color(Color.white.opacity(0.26)),
                lineWidth: 0.8 * scale
            )
        } else {
            // Dark Ebony Disc + Pale Silver/Sadaf Ring + Inner Brass Groove
            let r: CGFloat = 12.2 * scale
            let rect = CGRect(x: center.x - r, y: center.y - r, width: r * 2, height: r * 2)
            ctx.fill(
                Path(ellipseIn: rect),
                with: .radialGradient(
                    Gradient(colors: [luth.ebonyLight.opacity(0.94), luth.ebonyDark.opacity(0.97)]),
                    center: CGPoint(x: center.x - r * 0.25, y: center.y - r * 0.25),
                    startRadius: 1.0,
                    endRadius: r * 1.2
                )
            )
            ctx.stroke(
                Path(ellipseIn: rect),
                with: .color(luth.sadaf.opacity(0.95)),
                style: isOpen ? StrokeStyle(lineWidth: 2.0 * scale, dash: [4, 3]) : StrokeStyle(lineWidth: 2.0 * scale)
            )
            let grooveR = r * 0.76
            ctx.stroke(
                Path(ellipseIn: CGRect(x: center.x - grooveR, y: center.y - grooveR, width: grooveR * 2, height: grooveR * 2)),
                with: .color(luth.rosetteRing.opacity(0.28)),
                lineWidth: 0.7 * scale
            )
        }
    }

    /// Sculpted open-string nut-saddle jewel seated directly on the nut (`x = vNutX`).
    /// Eliminates duplicate pitch labels beside the headstock by pairing illuminated headstock
    /// tuning jewels with a refined hollow "O" resonance stone and harmonic tail at the nut.
    public static func drawOpenStringNutJewel(
        ctx: inout GraphicsContext,
        center: CGPoint,
        state: SayrOpenStringScaleState,
        colorblindActive: Bool,
        luth: LuthierColors,
        palette p: SayrPalette,
        scale: CGFloat = 1.0,
        rippleProgress: CGFloat? = nil
    ) {
        guard state.scaleActive else { return }

        if !state.inFocus {
            if state.inScale {
                drawGhostDot(
                    ctx: &ctx,
                    center: center,
                    isRoot: state.isRoot,
                    isGhammaz: state.isGhammaz,
                    isMicro: state.isMicro,
                    luth: luth,
                    scale: scale * 0.86
                )
            }
            return
        }

        if !state.inScale && state.isIntiqalTarget {
            let r: CGFloat = 5.8 * scale
            let rect = CGRect(x: center.x - r, y: center.y - r, width: r * 2, height: r * 2)
            ctx.fill(Path(ellipseIn: rect), with: .color(luth.ebonyDark.opacity(0.82)))
            ctx.stroke(
                Path(ellipseIn: rect),
                with: .color(p.accentBlue.opacity(0.92)),
                style: StrokeStyle(lineWidth: 1.7 * scale, dash: [3.2, 2.2])
            )
            return
        }

        guard state.inScale else { return }

        let gemColor = state.accentColor(luth: luth, palette: p)
        let alpha = max(0.32, min(1.0, state.clarityOpacity))

        ctx.drawLayer { layer in
            layer.opacity = alpha

            // Rightward luminous resonance tail projecting from the nut into the open string
            let tailLen: CGFloat = (state.isRoot ? 26.0 : 20.0) * scale
            let tailHalfH: CGFloat = (state.isRoot ? 2.4 : 1.8) * scale
            let tailRect = CGRect(x: center.x + 2.0 * scale, y: center.y - tailHalfH, width: tailLen, height: tailHalfH * 2)
            layer.fill(
                Path(roundedRect: tailRect, cornerRadius: tailHalfH),
                with: .linearGradient(
                    Gradient(colors: [gemColor.opacity(0.62), gemColor.opacity(0.18), Color.clear]),
                    startPoint: CGPoint(x: tailRect.minX, y: center.y),
                    endPoint: CGPoint(x: tailRect.maxX, y: center.y)
                )
            )

            // Expanding pluck ripple ring
            if let prog = rippleProgress, prog >= 0, prog < 1 {
                let rr = (6.8 + prog * 15.0) * scale
                let rRect = CGRect(x: center.x - rr, y: center.y - rr, width: rr * 2, height: rr * 2)
                layer.stroke(
                    Path(ellipseIn: rRect),
                    with: .color(gemColor.opacity(Double(1.0 - prog) * 0.72)),
                    lineWidth: max(0.8, (2.2 - prog * 1.4) * scale)
                )
            }

            // Soft harmonic halo at the nut saddle
            let haloR: CGFloat = (state.isRoot ? 11.5 : 9.5) * scale
            layer.fill(
                Path(ellipseIn: CGRect(x: center.x - haloR, y: center.y - haloR, width: haloR * 2, height: haloR * 2)),
                with: .radialGradient(
                    Gradient(colors: [gemColor.opacity(state.isRoot ? 0.42 : 0.28), Color.clear]),
                    center: center,
                    startRadius: 2.0,
                    endRadius: haloR
                )
            )

            // Optional harmonic role outer indicators
            if state.isSympathetic {
                let sr: CGFloat = 9.2 * scale
                layer.stroke(
                    Path(ellipseIn: CGRect(x: center.x - sr, y: center.y - sr, width: sr * 2, height: sr * 2)),
                    with: .color(p.brass.opacity(0.85)),
                    style: StrokeStyle(lineWidth: 1.2 * scale, dash: [3, 2.5])
                )
            }
            if state.isPivot || state.isVoicingMatch {
                let pr: CGFloat = 8.8 * scale
                layer.stroke(
                    Path(ellipseIn: CGRect(x: center.x - pr, y: center.y - pr, width: pr * 2, height: pr * 2)),
                    with: .color(p.statusOk.opacity(0.95)),
                    lineWidth: 1.8 * scale
                )
            }
            if state.isChordTone {
                let cr: CGFloat = 8.4 * scale
                var dia = Path()
                dia.move(to: CGPoint(x: center.x, y: center.y - cr))
                dia.addLine(to: CGPoint(x: center.x + cr, y: center.y))
                dia.addLine(to: CGPoint(x: center.x, y: center.y + cr))
                dia.addLine(to: CGPoint(x: center.x - cr, y: center.y))
                dia.closeSubpath()
                layer.stroke(dia, with: .color(p.accentBlue.opacity(0.94)), lineWidth: 1.4 * scale)
            }

            // Sculpted hollow nut-saddle bezel ("O" open-string motif elevated to atelier jewelry)
            let outerR: CGFloat = (state.isRoot ? 6.6 : (state.isMicro ? 6.4 : (state.isGhammaz ? 6.1 : 5.5))) * scale
            let outerPath: Path
            if colorblindActive {
                outerPath = degreeMarkerPath(
                    center: center,
                    radius: outerR,
                    isRoot: state.isRoot,
                    isGhammaz: state.isGhammaz,
                    isMicro: state.isMicro,
                    colorblindActive: true
                )
            } else if state.isRoot {
                outerPath = octagonPath(center: center, radius: outerR)
            } else if state.isMicro {
                outerPath = octagramPath(center: center, outerR: outerR * 1.08, innerR: outerR * 0.72)
            } else {
                outerPath = Path(ellipseIn: CGRect(x: center.x - outerR, y: center.y - outerR, width: outerR * 2, height: outerR * 2))
            }

            layer.fill(outerPath, with: .color(gemColor.opacity(0.96)))
            layer.stroke(
                outerPath,
                with: .color(state.isRoot || state.isGhammaz ? luth.rosetteRing : Color.white.opacity(0.65)),
                lineWidth: 1.0 * scale
            )

            // Hollow dark ebony core so it reads unmistakably as an open string ("O") without text clutter
            let holeR: CGFloat = outerR * 0.44
            let holeRect = CGRect(x: center.x - holeR, y: center.y - holeR, width: holeR * 2, height: holeR * 2)
            layer.fill(Path(ellipseIn: holeRect), with: .color(luth.ebonyDark.opacity(0.96)))
            layer.stroke(Path(ellipseIn: holeRect), with: .color(Color.white.opacity(0.32)), lineWidth: 0.65 * scale)
        }
    }
}

/// Unified harmonic state for an open string across Oud Visualizer, Sayr FretLab, and Sayr BassLab.
/// Drives synchronized illumination between the headstock tuning jewel, headstock string filament,
/// and the sculpted hollow nut-saddle jewel.
public struct SayrOpenStringScaleState {
    public let scaleActive: Bool
    public let inScale: Bool
    public let inFocus: Bool
    public let isRoot: Bool
    public let isGhammaz: Bool
    public let isMicro: Bool
    public let isIntiqalTarget: Bool
    public let isPivot: Bool
    public let isChordTone: Bool
    public let isSympathetic: Bool
    public let isVoicingMatch: Bool
    public let badgeText: String?
    public let clarityOpacity: Double

    public init(
        scaleActive: Bool,
        inScale: Bool = false,
        inFocus: Bool = true,
        isRoot: Bool = false,
        isGhammaz: Bool = false,
        isMicro: Bool = false,
        isIntiqalTarget: Bool = false,
        isPivot: Bool = false,
        isChordTone: Bool = false,
        isSympathetic: Bool = false,
        isVoicingMatch: Bool = false,
        badgeText: String? = nil,
        clarityOpacity: Double = 1.0
    ) {
        self.scaleActive = scaleActive
        self.inScale = inScale
        self.inFocus = inFocus
        self.isRoot = isRoot
        self.isGhammaz = isGhammaz
        self.isMicro = isMicro
        self.isIntiqalTarget = isIntiqalTarget
        self.isPivot = isPivot
        self.isChordTone = isChordTone
        self.isSympathetic = isSympathetic
        self.isVoicingMatch = isVoicingMatch
        self.badgeText = badgeText
        self.clarityOpacity = clarityOpacity
    }

    public var isHarmonicallyActive: Bool {
        scaleActive && (inScale || isIntiqalTarget)
    }

    public func accentColor(luth: LuthierColors, palette p: SayrPalette) -> Color {
        if isRoot { return luth.rootGem }
        if isMicro { return luth.microGem }
        if isGhammaz { return luth.ghammazGem }
        if !inScale && isIntiqalTarget { return p.accentBlue }
        return luth.sadaf
    }

    public func accentDarkColor(luth: LuthierColors, palette p: SayrPalette) -> Color {
        if isRoot { return luth.rootGemDark }
        if isMicro { return luth.microGemDark }
        if isGhammaz { return luth.ghammazGemDark }
        if !inScale && isIntiqalTarget { return p.accentBlue.opacity(0.65) }
        return luth.ebonyDark
    }
}
