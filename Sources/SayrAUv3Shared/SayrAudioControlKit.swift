import AppKit
import SwiftUI

// MARK: - Sayr Boutique Audio Control Kit
// 100% custom non-skeuomorphic audio controls (Rotary Arc Knobs, Luminous Ribbon Faders,
// Glass Toggle Pills, Glass Segmented Bars, Glass Menu Pickers, Glass Steppers, Action Pills).
// Designed for zero @State usage so CommandLineTools swiftc compiles cleanly without SwiftUIMacros.

// MARK: - Native AppKit Mouse-Tracking Pads (Immune to ScrollView & AUv3 NSRemoteView Drag Cancellation)

final class SayrAppKitKnobPadNSView: NSView {
    var getValue: () -> Double = { 0 }
    var setValue: (Double) -> Void = { _ in }
    var onReset: (() -> Void)? = nil
    var range: ClosedRange<Double> = 0...1
    var isDisabled: Bool = false

    private var dragStartY: CGFloat = 0
    private var dragStartValue: Double = 0
    private var isDragging: Bool = false

    override var isOpaque: Bool { false }
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
    override var acceptsFirstResponder: Bool { true }

    override func mouseDown(with event: NSEvent) {
        guard !isDisabled else { return }
        window?.makeFirstResponder(self)
        if event.clickCount == 2 {
            isDragging = false
            onReset?()
            return
        }
        isDragging = true
        dragStartY = event.locationInWindow.y
        dragStartValue = getValue()
    }

    override func mouseDragged(with event: NSEvent) {
        guard !isDisabled, isDragging else { return }
        let dy = Double(event.locationInWindow.y - dragStartY)
        let sensitivity: Double = event.modifierFlags.contains(.shift) ? 360.0 : 125.0
        let span = range.upperBound - range.lowerBound
        let next = max(range.lowerBound, min(range.upperBound, dragStartValue + (dy / sensitivity) * span))
        setValue(next)
    }

    override func mouseUp(with event: NSEvent) {
        isDragging = false
    }
}

private struct SayrAppKitKnobMousePad: NSViewRepresentable {
    @Binding var value: Double
    let range: ClosedRange<Double>
    let defaultValue: Double?
    let disabled: Bool

    func makeNSView(context: Context) -> SayrAppKitKnobPadNSView {
        let v = SayrAppKitKnobPadNSView()
        configure(v)
        return v
    }

    func updateNSView(_ nsView: SayrAppKitKnobPadNSView, context: Context) {
        configure(nsView)
    }

    private func configure(_ v: SayrAppKitKnobPadNSView) {
        v.range = range
        v.isDisabled = disabled
        v.getValue = { value }
        v.setValue = { newVal in value = newVal }
        v.onReset = {
            guard let def = defaultValue else { return }
            value = max(range.lowerBound, min(range.upperBound, def))
        }
    }
}

final class SayrAppKitFaderPadNSView: NSView {
    var setValue: (Double) -> Void = { _ in }
    var range: ClosedRange<Double> = 0...1
    var isDisabled: Bool = false

    override var isOpaque: Bool { false }
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
    override var acceptsFirstResponder: Bool { true }

    private func apply(event: NSEvent) {
        guard !isDisabled else { return }
        let local = convert(event.locationInWindow, from: nil)
        let w = max(1.0, Double(bounds.width))
        let u = max(0.0, min(1.0, Double(local.x) / w))
        setValue(range.lowerBound + u * (range.upperBound - range.lowerBound))
    }

    override func mouseDown(with event: NSEvent) {
        window?.makeFirstResponder(self)
        apply(event: event)
    }

    override func mouseDragged(with event: NSEvent) {
        apply(event: event)
    }
}

private struct SayrAppKitFaderMousePad: NSViewRepresentable {
    @Binding var value: Double
    let range: ClosedRange<Double>
    let disabled: Bool

    func makeNSView(context: Context) -> SayrAppKitFaderPadNSView {
        let v = SayrAppKitFaderPadNSView()
        configure(v)
        return v
    }

    func updateNSView(_ nsView: SayrAppKitFaderPadNSView, context: Context) {
        configure(nsView)
    }

    private func configure(_ v: SayrAppKitFaderPadNSView) {
        v.range = range
        v.isDisabled = disabled
        v.setValue = { newVal in value = newVal }
    }
}

// MARK: - 1. Sculptural Rotary Arc Knob (Native AppKit Vertical Drag + Double-Click Reset)

struct SayrSculpturalKnob: View {
    let label: String
    @Binding var value: Double
    let range: ClosedRange<Double>
    var defaultValue: Double? = nil
    var accent: Color = SayrVisualPalette.brass
    var bipolar: Bool = false
    var format: String = "%.0f%%"
    var displayScale: Double = 100.0
    var size: CGFloat = 52
    var disabled: Bool = false

    init(
        label: String,
        value: Binding<Double>,
        range: ClosedRange<Double>,
        defaultValue: Double? = nil,
        accent: Color = SayrVisualPalette.brass,
        bipolar: Bool = false,
        format: String = "%.0f%%",
        displayScale: Double = 100.0,
        size: CGFloat = 52,
        disabled: Bool = false
    ) {
        self.label = label
        self._value = value
        self.range = range
        self.defaultValue = defaultValue
        self.accent = accent
        self.bipolar = bipolar
        self.format = format
        self.displayScale = displayScale
        self.size = size
        self.disabled = disabled
    }

    init(
        label: String,
        floatValue: Binding<Float>,
        range: ClosedRange<Float>,
        defaultValue: Float? = nil,
        accent: Color = SayrVisualPalette.brass,
        bipolar: Bool = false,
        format: String = "%.0f%%",
        displayScale: Double = 100.0,
        size: CGFloat = 52,
        disabled: Bool = false
    ) {
        self.label = label
        self._value = Binding<Double>(
            get: { Double(floatValue.wrappedValue) },
            set: { floatValue.wrappedValue = Float($0) }
        )
        self.range = Double(range.lowerBound)...Double(range.upperBound)
        self.defaultValue = defaultValue.map { Double($0) }
        self.accent = accent
        self.bipolar = bipolar
        self.format = format
        self.displayScale = displayScale
        self.size = size
        self.disabled = disabled
    }

    private var normalized: Double {
        let span = max(0.00001, range.upperBound - range.lowerBound)
        return max(0.0, min(1.0, (value - range.lowerBound) / span))
    }

    var body: some View {
        let norm = normalized
        let activeAccent = disabled ? SayrVisualPalette.muted.opacity(0.45) : accent
        VStack(spacing: 4) {
            ZStack {
                Canvas { g, sz in
                    let cx = sz.width * 0.5
                    let cy = sz.height * 0.5
                    let outerR = min(sz.width, sz.height) * 0.44
                    let capR = outerR * 0.70

                    // 270-degree sweep: from 135 deg (bottom-left) to 405 deg (bottom-right)
                    let startDeg = 135.0
                    let sweepDeg = 270.0
                    let currentDeg = startDeg + norm * sweepDeg

                    // Recessed dark track arc
                    var track = Path()
                    track.addArc(
                        center: CGPoint(x: cx, y: cy),
                        radius: outerR,
                        startAngle: .degrees(startDeg),
                        endAngle: .degrees(startDeg + sweepDeg),
                        clockwise: false
                    )
                    g.stroke(
                        track,
                        with: .color(Color.white.opacity(0.11)),
                        style: StrokeStyle(lineWidth: 3.4, lineCap: .round)
                    )

                    // Subtle tick dots around perimeter (5 reference ticks)
                    for idx in 0..<5 {
                        let deg = startDeg + Double(idx) * (sweepDeg / 4.0)
                        let rad = deg * Double.pi / 180.0
                        let tickR = outerR + 3.6
                        let tx = cx + cos(rad) * tickR
                        let ty = cy + sin(rad) * tickR
                        let isCenter = bipolar && idx == 2
                        let dotR: CGFloat = isCenter ? 1.5 : 1.0
                        g.fill(
                            Path(ellipseIn: CGRect(x: tx - dotR, y: ty - dotR, width: dotR * 2, height: dotR * 2)),
                            with: .color(isCenter ? activeAccent.opacity(0.75) : Color.white.opacity(0.20))
                        )
                    }

                    // Active luminous value arc
                    let arcStartDeg: Double = bipolar ? (startDeg + sweepDeg * 0.5) : startDeg
                    let arcEndDeg: Double = currentDeg
                    if abs(arcEndDeg - arcStartDeg) > 0.5 {
                        var activeArc = Path()
                        activeArc.addArc(
                            center: CGPoint(x: cx, y: cy),
                            radius: outerR,
                            startAngle: .degrees(min(arcStartDeg, arcEndDeg)),
                            endAngle: .degrees(max(arcStartDeg, arcEndDeg)),
                            clockwise: false
                        )
                        g.stroke(
                            activeArc,
                            with: .color(activeAccent.opacity(0.28)),
                            style: StrokeStyle(lineWidth: 6.8, lineCap: .round)
                        )
                        g.stroke(
                            activeArc,
                            with: .color(activeAccent),
                            style: StrokeStyle(lineWidth: 3.2, lineCap: .round)
                        )
                    }

                    // Sculptural obsidian glass dial cap
                    let capRect = CGRect(x: cx - capR, y: cy - capR, width: capR * 2, height: capR * 2)
                    g.fill(
                        Path(ellipseIn: capRect),
                        with: .radialGradient(
                            Gradient(colors: [
                                Color(red: 0.17, green: 0.155, blue: 0.145),
                                Color(red: 0.06, green: 0.055, blue: 0.065)
                            ]),
                            center: CGPoint(x: cx - capR * 0.25, y: cy - capR * 0.30),
                            startRadius: 1,
                            endRadius: capR * 1.35
                        )
                    )
                    g.stroke(
                        Path(ellipseIn: capRect),
                        with: .linearGradient(
                            Gradient(colors: [Color.white.opacity(0.28), activeAccent.opacity(0.22), Color.black.opacity(0.6)]),
                            startPoint: CGPoint(x: cx, y: cy - capR),
                            endPoint: CGPoint(x: cx, y: cy + capR)
                        ),
                        lineWidth: 1.0
                    )

                    // Pointer needle + luminous jewel tip
                    let rad = currentDeg * Double.pi / 180.0
                    var needle = Path()
                    needle.move(to: CGPoint(x: cx + cos(rad) * capR * 0.22, y: cy + sin(rad) * capR * 0.22))
                    needle.addLine(to: CGPoint(x: cx + cos(rad) * capR * 0.80, y: cy + sin(rad) * capR * 0.80))
                    g.stroke(
                        needle,
                        with: .color(activeAccent),
                        style: StrokeStyle(lineWidth: 2.0, lineCap: .round)
                    )
                    let tipX = cx + cos(rad) * capR * 0.80
                    let tipY = cy + sin(rad) * capR * 0.80
                    g.fill(
                        Path(ellipseIn: CGRect(x: tipX - 2.2, y: tipY - 2.2, width: 4.4, height: 4.4)),
                        with: .color(Color.white.opacity(disabled ? 0.3 : 0.92))
                    )
                }
                .allowsHitTesting(false)

                SayrAppKitKnobMousePad(
                    value: $value,
                    range: range,
                    defaultValue: defaultValue,
                    disabled: disabled
                )
            }
            .frame(width: size, height: size)

            Text(label.uppercased())
                .font(.system(size: 8.2, weight: .bold, design: .monospaced))
                .tracking(0.4)
                .foregroundStyle(disabled ? SayrVisualPalette.muted.opacity(0.45) : SayrVisualPalette.muted)
                .lineLimit(1)

            Text(String(format: format, value * displayScale))
                .font(.system(size: 9.2, weight: .bold, design: .monospaced))
                .foregroundStyle(disabled ? SayrVisualPalette.muted.opacity(0.45) : SayrVisualPalette.ink)
                .lineLimit(1)
        }
        .frame(minWidth: size + 24, maxWidth: .infinity)
        .padding(.vertical, 4)
        .padding(.horizontal, 2)
    }
}

// MARK: - 2. Luminous Horizontal Ribbon Fader (Direct Click & Drag)

struct SayrLuminousFader: View {
    let label: String
    @Binding var value: Double
    let range: ClosedRange<Double>
    var accent: Color = SayrVisualPalette.brass
    var format: String = "%.0f%%"
    var displayScale: Double = 100.0
    var labelWidth: CGFloat = 132
    var disabled: Bool = false

    init(
        label: String,
        value: Binding<Double>,
        range: ClosedRange<Double>,
        accent: Color = SayrVisualPalette.brass,
        format: String = "%.0f%%",
        displayScale: Double = 100.0,
        labelWidth: CGFloat = 132,
        disabled: Bool = false
    ) {
        self.label = label
        self._value = value
        self.range = range
        self.accent = accent
        self.format = format
        self.displayScale = displayScale
        self.labelWidth = labelWidth
        self.disabled = disabled
    }

    init(
        label: String,
        floatValue: Binding<Float>,
        range: ClosedRange<Float>,
        accent: Color = SayrVisualPalette.brass,
        format: String = "%.0f%%",
        displayScale: Double = 100.0,
        labelWidth: CGFloat = 132,
        disabled: Bool = false
    ) {
        self.label = label
        self._value = Binding<Double>(
            get: { Double(floatValue.wrappedValue) },
            set: { floatValue.wrappedValue = Float($0) }
        )
        self.range = Double(range.lowerBound)...Double(range.upperBound)
        self.accent = accent
        self.format = format
        self.displayScale = displayScale
        self.labelWidth = labelWidth
        self.disabled = disabled
    }

    private var norm: Double {
        let span = max(0.00001, range.upperBound - range.lowerBound)
        return max(0.0, min(1.0, (value - range.lowerBound) / span))
    }

    var body: some View {
        let activeColor = disabled ? SayrVisualPalette.muted.opacity(0.4) : accent
        HStack(spacing: 8) {
            if !label.isEmpty && labelWidth > 0 {
                Text(label.uppercased())
                    .font(.system(size: 8.5, weight: .bold, design: .monospaced))
                    .foregroundStyle(disabled ? SayrVisualPalette.muted.opacity(0.5) : SayrVisualPalette.muted)
                    .frame(width: labelWidth, alignment: .leading)
                    .lineLimit(1)
            }

            GeometryReader { geo in
                let w = max(20, geo.size.width)
                let fillW = CGFloat(norm) * w
                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(Color.black.opacity(0.48))
                        .frame(height: 7)
                        .overlay(Capsule().stroke(Color.white.opacity(0.10), lineWidth: 0.8))

                    Capsule()
                        .fill(
                            LinearGradient(
                                colors: [activeColor.opacity(0.45), activeColor],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                        .frame(width: max(6, fillW), height: 7)

                    // Specular jewel thumb
                    RoundedRectangle(cornerRadius: 3, style: .continuous)
                        .fill(Color.white.opacity(disabled ? 0.35 : 0.94))
                        .frame(width: 5, height: 15)
                        .shadow(color: activeColor.opacity(0.75), radius: 4)
                        .offset(x: max(0, min(w - 5, fillW - 2.5)))
                }
                .allowsHitTesting(false)
                .frame(height: 18)
                .overlay(
                    SayrAppKitFaderMousePad(value: $value, range: range, disabled: disabled)
                )
            }
            .frame(height: 18)

            Text(String(format: format, value * displayScale))
                .font(.system(size: 9.2, weight: .bold, design: .monospaced))
                .foregroundStyle(disabled ? SayrVisualPalette.muted.opacity(0.5) : activeColor)
                .frame(width: 56, alignment: .trailing)
        }
    }
}

// MARK: - 3. Sculptural Glass Toggle Pill (Replaces Stock macOS Switch)

struct SayrGlassTogglePill: View {
    let label: String
    @Binding var isOn: Bool
    var accent: Color = SayrVisualPalette.brass
    var icon: String? = nil

    var body: some View {
        Button {
            isOn.toggle()
        } label: {
            HStack(spacing: 6) {
                Circle()
                    .fill(isOn ? accent : Color.white.opacity(0.22))
                    .frame(width: 6, height: 6)
                    .shadow(color: isOn ? accent.opacity(0.85) : .clear, radius: 4)
                if let icon {
                    Image(systemName: icon)
                        .font(.system(size: 9.5, weight: .semibold))
                        .foregroundStyle(isOn ? accent : SayrVisualPalette.muted)
                }
                Text(label.uppercased())
                    .font(.system(size: 8.8, weight: .bold, design: .monospaced))
                    .tracking(0.35)
                    .foregroundStyle(isOn ? SayrVisualPalette.ink : SayrVisualPalette.muted)
                    .lineLimit(1)
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 5.5)
            .background(
                Capsule().fill(isOn ? accent.opacity(0.18) : Color.black.opacity(0.34))
            )
            .overlay(
                Capsule().stroke(isOn ? accent.opacity(0.70) : Color.white.opacity(0.12), lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
    }
}

// MARK: - 4. Sculptural Glass Segmented Bar (Replaces Stock macOS Segmented Picker)

struct SayrGlassSegmentedBar: View {
    let options: [String]
    @Binding var selection: Int
    var accent: Color = SayrVisualPalette.brass

    var body: some View {
        HStack(spacing: 3) {
            ForEach(Array(options.enumerated()), id: \.offset) { idx, title in
                let active = (selection == idx)
                Button {
                    selection = idx
                } label: {
                    Text(title.uppercased())
                        .font(.system(size: 8.8, weight: .bold, design: .monospaced))
                        .tracking(0.35)
                        .foregroundStyle(active ? SayrVisualPalette.ink : SayrVisualPalette.muted)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5.5)
                        .frame(maxWidth: .infinity)
                        .background(
                            RoundedRectangle(cornerRadius: 7, style: .continuous)
                                .fill(active ? accent.opacity(0.24) : Color.clear)
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 7, style: .continuous)
                                .stroke(active ? accent.opacity(0.72) : Color.clear, lineWidth: 1)
                        )
                }
                .buttonStyle(.plain)
            }
        }
        .padding(3)
        .background(Color.black.opacity(0.38), in: RoundedRectangle(cornerRadius: 9, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 9, style: .continuous).stroke(Color.white.opacity(0.11), lineWidth: 1))
    }
}

// MARK: - 5. Sculptural Glass Menu Picker (Replaces Stock macOS Grey Dropdown)

struct SayrGlassMenuPicker: View {
    let caption: String?
    let options: [String]
    @Binding var selection: Int
    var accent: Color = SayrVisualPalette.brass
    var maxWidth: CGFloat? = nil

    private var currentTitle: String {
        guard !options.isEmpty else { return "--" }
        return options[max(0, min(options.count - 1, selection))]
    }

    var body: some View {
        Menu {
            ForEach(Array(options.enumerated()), id: \.offset) { idx, title in
                Button {
                    selection = idx
                } label: {
                    if idx == selection {
                        Label(title, systemImage: "checkmark")
                    } else {
                        Text(title)
                    }
                }
            }
        } label: {
            HStack(spacing: 6) {
                if let caption, !caption.isEmpty {
                    Text(caption.uppercased())
                        .font(.system(size: 7.8, weight: .bold, design: .monospaced))
                        .foregroundStyle(accent.opacity(0.88))
                }
                Text(currentTitle)
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundStyle(SayrVisualPalette.ink)
                    .lineLimit(1)
                Spacer(minLength: 4)
                Image(systemName: "chevron.down")
                    .font(.system(size: 8.5, weight: .bold))
                    .foregroundStyle(accent)
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 5.5)
            .frame(maxWidth: maxWidth ?? .infinity)
            .background(
                LinearGradient(
                    colors: [Color.white.opacity(0.07), Color.black.opacity(0.38)],
                    startPoint: .top,
                    endPoint: .bottom
                ),
                in: RoundedRectangle(cornerRadius: 8, style: .continuous)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .stroke(accent.opacity(0.35), lineWidth: 1)
            )
        }
        .menuStyle(.borderlessButton)
        .fixedSize(horizontal: maxWidth == nil ? false : true, vertical: true)
    }
}

// MARK: - 6. Sculptural Glass Action Button (Replaces Stock macOS Bordered Buttons)

struct SayrGlassActionButton: View {
    let title: String
    var icon: String? = nil
    var accent: Color = SayrVisualPalette.brass
    var prominent: Bool = false
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 5) {
                if let icon {
                    Image(systemName: icon)
                        .font(.system(size: 9.5, weight: .bold))
                }
                Text(title.uppercased())
                    .font(.system(size: 8.8, weight: .bold, design: .monospaced))
                    .tracking(0.35)
                    .lineLimit(1)
            }
            .foregroundStyle(prominent ? Color(red: 0.06, green: 0.05, blue: 0.04) : SayrVisualPalette.ink)
            .padding(.horizontal, 11)
            .padding(.vertical, 5.5)
            .background(
                Capsule().fill(
                    prominent
                        ? LinearGradient(colors: [accent, accent.opacity(0.82)], startPoint: .topLeading, endPoint: .bottomTrailing)
                        : LinearGradient(colors: [Color.white.opacity(0.08), Color.black.opacity(0.35)], startPoint: .top, endPoint: .bottom)
                )
            )
            .overlay(
                Capsule().stroke(prominent ? accent : accent.opacity(0.40), lineWidth: 1)
            )
            .shadow(color: prominent ? accent.opacity(0.28) : Color.black.opacity(0.25), radius: 5, y: 1)
        }
        .buttonStyle(.plain)
    }
}

// MARK: - 7. Sculptural Glass Stepper Pill

struct SayrGlassStepper: View {
    let caption: String
    @Binding var value: Int
    let range: ClosedRange<Int>
    var suffix: String = ""
    var accent: Color = SayrVisualPalette.brass

    var body: some View {
        HStack(spacing: 6) {
            Text(caption.uppercased())
                .font(.system(size: 8, weight: .bold, design: .monospaced))
                .foregroundStyle(SayrVisualPalette.muted)
            Button {
                if value > range.lowerBound { value -= 1 }
            } label: {
                Image(systemName: "minus")
                    .font(.system(size: 8.5, weight: .bold))
                    .foregroundStyle(value > range.lowerBound ? accent : SayrVisualPalette.muted.opacity(0.35))
                    .frame(width: 18, height: 18)
                    .background(Color.white.opacity(0.06), in: Circle())
            }
            .buttonStyle(.plain)

            Text("\(value)\(suffix)")
                .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                .foregroundStyle(SayrVisualPalette.ink)
                .frame(minWidth: 22)

            Button {
                if value < range.upperBound { value += 1 }
            } label: {
                Image(systemName: "plus")
                    .font(.system(size: 8.5, weight: .bold))
                    .foregroundStyle(value < range.upperBound ? accent : SayrVisualPalette.muted.opacity(0.35))
                    .frame(width: 18, height: 18)
                    .background(Color.white.opacity(0.06), in: Circle())
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .background(Color.black.opacity(0.36), in: Capsule())
        .overlay(Capsule().stroke(accent.opacity(0.30), lineWidth: 1))
    }
}

// MARK: - 8. Sculptural Console Deck Tray (For Knob Banks)

struct SayrConsoleDeck<Content: View>: View {
    let title: String
    var accent: Color = SayrVisualPalette.brass
    var trailingText: String? = nil
    @ViewBuilder var content: () -> Content

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: 12, style: .continuous)
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 6) {
                RoundedRectangle(cornerRadius: 1.5)
                    .fill(accent)
                    .frame(width: 12, height: 2.5)
                Text(title.uppercased())
                    .font(.system(size: 8.5, weight: .bold, design: .monospaced))
                    .tracking(0.8)
                    .foregroundStyle(accent)
                Spacer()
                if let trailingText, !trailingText.isEmpty {
                    Text(trailingText.uppercased())
                        .font(.system(size: 8, weight: .semibold, design: .monospaced))
                        .foregroundStyle(SayrVisualPalette.muted)
                }
            }
            content()
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .background(
            LinearGradient(
                colors: [Color(red: 0.11, green: 0.10, blue: 0.115).opacity(0.84), Color(red: 0.06, green: 0.055, blue: 0.07).opacity(0.82)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            ),
            in: shape
        )
        .overlay(
            shape.strokeBorder(
                LinearGradient(
                    colors: [accent.opacity(0.42), Color.white.opacity(0.08)],
                    startPoint: .top,
                    endPoint: .bottom
                ),
                lineWidth: 1
            )
        )
        .shadow(color: Color.black.opacity(0.32), radius: 6, y: 2)
    }
}

// MARK: - 9. Native AppKit Child-Window AUv3 Host (Fixes SwiftUI NSHostingView Blocking XPC NSRemoteView Input)

final class SayrAUv3ChildWindow: NSWindow {
    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { false }
}

final class SayrAUv3AnchorNSView: NSView {
    var hostedVC: NSViewController? {
        didSet {
            if oldValue !== hostedVC {
                rebuildChildWindowIfNeeded()
            }
        }
    }

    private var childWindow: SayrAUv3ChildWindow?
    private weak var attachedParent: NSWindow?
    private var observers: [NSObjectProtocol] = []

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        postsFrameChangedNotifications = true
        postsBoundsChangedNotifications = true
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
        postsFrameChangedNotifications = true
        postsBoundsChangedNotifications = true
    }

    deinit {
        tearDown()
    }

    override func viewWillMove(toWindow newWindow: NSWindow?) {
        if newWindow == nil {
            tearDown()
        }
        super.viewWillMove(toWindow: newWindow)
    }

    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        if window != nil {
            rebuildChildWindowIfNeeded()
            installObservers()
            syncFrame()
        } else {
            tearDown()
        }
    }

    override func layout() {
        super.layout()
        syncFrame()
    }

    override func setFrameSize(_ newSize: NSSize) {
        super.setFrameSize(newSize)
        syncFrame()
    }

    override func setFrameOrigin(_ newOrigin: NSPoint) {
        super.setFrameOrigin(newOrigin)
        syncFrame()
    }

    private func installObservers() {
        removeObservers()
        let nc = NotificationCenter.default
        if let win = window {
            observers.append(nc.addObserver(forName: NSWindow.didResizeNotification, object: win, queue: .main) { [weak self] _ in
                self?.syncFrame()
            })
            observers.append(nc.addObserver(forName: NSWindow.didMoveNotification, object: win, queue: .main) { [weak self] _ in
                self?.syncFrame()
            })
            observers.append(nc.addObserver(forName: NSWindow.didEndLiveResizeNotification, object: win, queue: .main) { [weak self] _ in
                self?.syncFrame()
            })
        }
        observers.append(nc.addObserver(forName: NSView.frameDidChangeNotification, object: self, queue: .main) { [weak self] _ in
            self?.syncFrame()
        })
        if let clipView = enclosingScrollView?.contentView {
            clipView.postsBoundsChangedNotifications = true
            observers.append(nc.addObserver(forName: NSView.boundsDidChangeNotification, object: clipView, queue: .main) { [weak self] _ in
                self?.syncFrame()
            })
        }
    }

    private func removeObservers() {
        let nc = NotificationCenter.default
        for obs in observers {
            nc.removeObserver(obs)
        }
        observers.removeAll()
    }

    private func rebuildChildWindowIfNeeded() {
        guard let parent = window, let vc = hostedVC else {
            tearDown()
            return
        }
        if let existing = childWindow, existing.contentViewController === vc, attachedParent === parent {
            syncFrame()
            return
        }
        tearDown()
        let initialRect = targetScreenRect(in: parent)
        let child = SayrAUv3ChildWindow(
            contentRect: initialRect,
            styleMask: [.borderless],
            backing: .buffered,
            defer: false
        )
        child.isOpaque = false
        child.backgroundColor = .clear
        child.hasShadow = false
        child.isReleasedWhenClosed = false
        child.contentViewController = vc
        if let cv = child.contentView {
            cv.wantsLayer = true
            cv.layer?.cornerRadius = 10
            cv.layer?.masksToBounds = true
        }
        parent.addChildWindow(child, ordered: .above)
        child.setFrame(initialRect, display: true)
        child.orderFront(nil)
        childWindow = child
        attachedParent = parent
        installObservers()
    }

    private func targetScreenRect(in parent: NSWindow) -> NSRect {
        let vis = visibleRect
        let localRect = (vis.width > 20 && vis.height > 20) ? vis : bounds
        let winRect = convert(localRect, to: nil)
        var screenRect = parent.convertToScreen(winRect)
        if screenRect.width < 120 { screenRect.size.width = max(120, bounds.width) }
        if screenRect.height < 120 { screenRect.size.height = max(120, bounds.height) }
        return screenRect
    }

    func syncFrame() {
        guard let parent = window, let child = childWindow else { return }
        let vis = visibleRect
        if vis.width < 24 || vis.height < 24 {
            child.alphaValue = 0.0
            child.ignoresMouseEvents = true
            return
        }
        let rect = targetScreenRect(in: parent)
        child.alphaValue = 1.0
        child.ignoresMouseEvents = false
        if abs(child.frame.origin.x - rect.origin.x) > 0.5 ||
            abs(child.frame.origin.y - rect.origin.y) > 0.5 ||
            abs(child.frame.size.width - rect.size.width) > 0.5 ||
            abs(child.frame.size.height - rect.size.height) > 0.5 {
            child.setFrame(rect, display: true)
        }
    }

    func tearDown() {
        removeObservers()
        if let child = childWindow {
            attachedParent?.removeChildWindow(child)
            child.orderOut(nil)
            child.contentViewController = nil
        }
        childWindow = nil
        attachedParent = nil
    }
}

struct SayrInlineAUv3WindowHost: NSViewRepresentable {
    let viewController: NSViewController

    func makeNSView(context: Context) -> SayrAUv3AnchorNSView {
        let v = SayrAUv3AnchorNSView()
        v.hostedVC = viewController
        return v
    }

    func updateNSView(_ nsView: SayrAUv3AnchorNSView, context: Context) {
        nsView.hostedVC = viewController
        DispatchQueue.main.async {
            nsView.syncFrame()
        }
    }

    static func dismantleNSView(_ nsView: SayrAUv3AnchorNSView, coordinator: ()) {
        nsView.tearDown()
    }
}
