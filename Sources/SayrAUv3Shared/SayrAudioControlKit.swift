import AppKit
import SwiftUI

// MARK: - Sayr Boutique Audio Control Kit ("Illuminated Manuscript & Observatory Craft")
// 100% custom non-skeuomorphic audio controls inspired by Sayr Web Instrumentarium & Dream Suite:
// - SayrManuscriptType (Baskerville / Baskerville-Italic calligraphic serif + tabular numerals)
// - SayrChamferedShape (octagonal beveled sigil geometry)
// - Orbital Moire Rotary Dials (SayrSculpturalKnob)
// - Liquid Filament Sliders with brass vernier ticks (SayrLuminousFader)
// - Astronomical Eclipse Toggles (SayrGlassTogglePill)
// - Magnetic Dichroic Prism Selectors (SayrGlassSegmentedBar)
// - Manuscript Foil Pickers, Sigil Chamfered Buttons, Vernier Steppers, Tezhip Console Trays
// Zero @State usage so CommandLineTools swiftc compiles cleanly without SwiftUIMacros.

// MARK: - Calligraphic / Editorial Typography

enum SayrManuscriptType {
    static let goldThread = Color(red: 0.875, green: 0.722, blue: 0.424) // #DFB86C

    static func display(_ size: CGFloat, italic: Bool = false) -> Font {
        .custom(italic ? "Baskerville-SemiBoldItalic" : "Baskerville-SemiBold", size: size)
    }

    static func editorial(_ size: CGFloat, italic: Bool = false) -> Font {
        .custom(italic ? "Baskerville-Italic" : "Baskerville", size: size)
    }

    static func kicker(_ size: CGFloat = 8.5) -> Font {
        .system(size: size, weight: .semibold, design: .default)
    }

    static func numeral(_ size: CGFloat = 9.5) -> Font {
        .system(size: size, weight: .medium, design: .monospaced)
    }
}

// MARK: - Chamfered Sigil Geometry (Matches suite-styles.css Beveled Buttons & Frames)

struct SayrChamferedShape: InsettableShape {
    var chamfer: CGFloat = 5.5
    var insetAmount: CGFloat = 0

    func inset(by amount: CGFloat) -> SayrChamferedShape {
        var copy = self
        copy.insetAmount += amount
        return copy
    }

    func path(in rect: CGRect) -> Path {
        let r = rect.insetBy(dx: insetAmount, dy: insetAmount)
        let c = min(chamfer, min(r.width, r.height) * 0.35)
        var p = Path()
        p.move(to: CGPoint(x: r.minX + c, y: r.minY))
        p.addLine(to: CGPoint(x: r.maxX - c * 0.45, y: r.minY))
        p.addLine(to: CGPoint(x: r.maxX, y: r.minY + c * 0.45))
        p.addLine(to: CGPoint(x: r.maxX, y: r.maxY - c))
        p.addLine(to: CGPoint(x: r.maxX - c, y: r.maxY))
        p.addLine(to: CGPoint(x: r.minX + c * 0.45, y: r.maxY))
        p.addLine(to: CGPoint(x: r.minX, y: r.maxY - c * 0.45))
        p.addLine(to: CGPoint(x: r.minX, y: r.minY + c))
        p.closeSubpath()
        return p
    }
}

// MARK: - Delicate Top Crown Purfling Line (Tezhip / Luthiery Filigree)

struct SayrCrownPurflingBar: View {
    var accent: Color = SayrManuscriptType.goldThread
    var secondary: Color = SayrVisualPalette.micro

    var body: some View {
        Rectangle()
            .fill(
                LinearGradient(
                    colors: [
                        .clear,
                        accent.opacity(0.65),
                        secondary.opacity(0.55),
                        accent.opacity(0.65),
                        .clear
                    ],
                    startPoint: .leading,
                    endPoint: .trailing
                )
            )
            .frame(height: 1.2)
            .padding(.horizontal, 18)
    }
}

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

// MARK: - 1. Orbital Moire Rotary Dial (Fine-Line Astrolabe Craft + Native AppKit Drag)

struct SayrSculpturalKnob: View {
    let label: String
    @Binding var value: Double
    let range: ClosedRange<Double>
    var defaultValue: Double? = nil
    var accent: Color = SayrVisualPalette.brass
    var bipolar: Bool = false
    var format: String = "%.0f%%"
    var displayScale: Double = 100.0
    var size: CGFloat = 54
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
        size: CGFloat = 54,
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
        size: CGFloat = 54,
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
        let activeAccent = disabled ? SayrVisualPalette.muted.opacity(0.40) : accent
        let gold = disabled ? SayrVisualPalette.muted.opacity(0.35) : SayrManuscriptType.goldThread
        VStack(spacing: 4) {
            ZStack {
                Canvas { g, sz in
                    let cx = sz.width * 0.5
                    let cy = sz.height * 0.5
                    let outerR = min(sz.width, sz.height) * 0.43
                    let moireR = outerR * 0.74
                    let coreR = outerR * 0.44

                    let startDeg = 135.0
                    let sweepDeg = 270.0
                    let currentDeg = startDeg + norm * sweepDeg

                    // 1. Hairline astrolabe outer bezel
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
                        with: .color(Color.white.opacity(0.14)),
                        style: StrokeStyle(lineWidth: 1.2, lineCap: .round)
                    )

                    // 2. Engraved fine vernier ticks (13 delicate graduations)
                    for idx in 0..<13 {
                        let deg = startDeg + Double(idx) * (sweepDeg / 12.0)
                        let rad = deg * Double.pi / 180.0
                        let isMajor = (idx % 3 == 0)
                        let isCenter = bipolar && idx == 6
                        let r0 = outerR + 1.5
                        let r1 = outerR + (isCenter ? 4.4 : (isMajor ? 3.5 : 2.3))
                        var tick = Path()
                        tick.move(to: CGPoint(x: cx + cos(rad) * r0, y: cy + sin(rad) * r0))
                        tick.addLine(to: CGPoint(x: cx + cos(rad) * r1, y: cy + sin(rad) * r1))
                        g.stroke(
                            tick,
                            with: .color(isCenter ? gold.opacity(0.85) : Color.white.opacity(isMajor ? 0.28 : 0.13)),
                            lineWidth: isCenter ? 1.1 : 0.7
                        )
                    }

                    // 3. Counter-rotating inner orbital moire ring (subtle dashed amethyst/gold)
                    let counterAngle = (1.0 - norm) * 240.0
                    var innerOrbit = Path()
                    innerOrbit.addArc(
                        center: CGPoint(x: cx, y: cy),
                        radius: moireR,
                        startAngle: .degrees(counterAngle),
                        endAngle: .degrees(counterAngle + 280.0),
                        clockwise: false
                    )
                    g.stroke(
                        innerOrbit,
                        with: .color(gold.opacity(0.32)),
                        style: StrokeStyle(lineWidth: 0.85, lineCap: .round, dash: [3.2, 3.2])
                    )

                    // 4. Fine luminous value arc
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
                            with: .color(activeAccent.opacity(0.24)),
                            style: StrokeStyle(lineWidth: 4.5, lineCap: .round)
                        )
                        g.stroke(
                            activeArc,
                            with: .color(activeAccent),
                            style: StrokeStyle(lineWidth: 1.75, lineCap: .round)
                        )
                    }

                    // 5. Obsidian jewel core ringed in antique brass
                    let coreRect = CGRect(x: cx - coreR, y: cy - coreR, width: coreR * 2, height: coreR * 2)
                    g.fill(
                        Path(ellipseIn: coreRect),
                        with: .radialGradient(
                            Gradient(colors: [
                                Color(red: 0.14, green: 0.13, blue: 0.14),
                                Color(red: 0.04, green: 0.04, blue: 0.055)
                            ]),
                            center: CGPoint(x: cx - coreR * 0.25, y: cy - coreR * 0.28),
                            startRadius: 0.5,
                            endRadius: coreR * 1.4
                        )
                    )
                    g.stroke(
                        Path(ellipseIn: coreRect),
                        with: .color(gold.opacity(0.62)),
                        lineWidth: 0.9
                    )

                    // 6. Hairline ivory/gold calligraphic pointer + pinpoint jewel
                    let rad = currentDeg * Double.pi / 180.0
                    var needle = Path()
                    needle.move(to: CGPoint(x: cx + cos(rad) * (coreR * 0.35), y: cy + sin(rad) * (coreR * 0.35)))
                    needle.addLine(to: CGPoint(x: cx + cos(rad) * (outerR * 0.92), y: cy + sin(rad) * (outerR * 0.92)))
                    g.stroke(
                        needle,
                        with: .color(Color.white.opacity(disabled ? 0.30 : 0.88)),
                        style: StrokeStyle(lineWidth: 1.15, lineCap: .round)
                    )
                    let tipX = cx + cos(rad) * (outerR * 0.92)
                    let tipY = cy + sin(rad) * (outerR * 0.92)
                    g.fill(
                        Path(ellipseIn: CGRect(x: tipX - 1.9, y: tipY - 1.9, width: 3.8, height: 3.8)),
                        with: .color(activeAccent)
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

            Text(label)
                .font(SayrManuscriptType.editorial(10.5, italic: true))
                .foregroundStyle(disabled ? SayrVisualPalette.muted.opacity(0.45) : SayrVisualPalette.muted)
                .lineLimit(1)

            Text(String(format: format, value * displayScale))
                .font(SayrManuscriptType.numeral(9.0))
                .foregroundStyle(disabled ? SayrVisualPalette.muted.opacity(0.45) : SayrVisualPalette.ink.opacity(0.92))
                .lineLimit(1)
        }
        .frame(minWidth: size + 24, maxWidth: .infinity)
        .padding(.vertical, 3)
        .padding(.horizontal, 2)
    }
}

// MARK: - 2. Liquid Filament Slider with Brass Vernier Ticks (Direct Click & Drag)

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
        let gold = disabled ? SayrVisualPalette.muted.opacity(0.35) : SayrManuscriptType.goldThread
        HStack(spacing: 10) {
            if !label.isEmpty && labelWidth > 0 {
                Text(label)
                    .font(SayrManuscriptType.editorial(11, italic: true))
                    .foregroundStyle(disabled ? SayrVisualPalette.muted.opacity(0.5) : SayrVisualPalette.muted)
                    .frame(width: labelWidth, alignment: .leading)
                    .lineLimit(1)
            }

            GeometryReader { geo in
                let w = max(20, geo.size.width)
                let fillW = CGFloat(norm) * w
                Canvas { g, sz in
                    let midY = sz.height * 0.5
                    let padX: CGFloat = 5
                    let trackW = max(8, sz.width - padX * 2)
                    let thumbX = padX + CGFloat(norm) * trackW

                    // Vernier hairline graduations beneath filament
                    for i in 0...4 {
                        let tx = padX + (CGFloat(i) / 4.0) * trackW
                        var tPath = Path()
                        tPath.move(to: CGPoint(x: tx, y: midY + 4.0))
                        tPath.addLine(to: CGPoint(x: tx, y: midY + (i == 2 ? 7.5 : 6.0)))
                        g.stroke(tPath, with: .color(gold.opacity(i == 2 ? 0.45 : 0.22)), lineWidth: 0.7)
                    }

                    // Recessed hairline slot
                    var slot = Path()
                    slot.move(to: CGPoint(x: padX, y: midY))
                    slot.addLine(to: CGPoint(x: padX + trackW, y: midY))
                    g.stroke(slot, with: .color(Color.white.opacity(0.14)), style: StrokeStyle(lineWidth: 2.0, lineCap: .round))

                    // Liquid filament glow + core
                    if fillW > 1 {
                        var fil = Path()
                        fil.move(to: CGPoint(x: padX, y: midY))
                        fil.addLine(to: CGPoint(x: thumbX, y: midY))
                        g.stroke(fil, with: .color(activeColor.opacity(0.26)), style: StrokeStyle(lineWidth: 5.5, lineCap: .round))
                        g.stroke(
                            fil,
                            with: .linearGradient(
                                Gradient(colors: [gold.opacity(0.75), activeColor]),
                                startPoint: CGPoint(x: padX, y: midY),
                                endPoint: CGPoint(x: thumbX, y: midY)
                            ),
                            style: StrokeStyle(lineWidth: 2.0, lineCap: .round)
                        )
                    }

                    // Ringed obsidian-and-gold jewel thumb
                    let r: CGFloat = 5.0
                    let thumbRect = CGRect(x: thumbX - r, y: midY - r, width: r * 2, height: r * 2)
                    g.fill(Path(ellipseIn: thumbRect), with: .color(Color(red: 0.05, green: 0.05, blue: 0.07)))
                    g.stroke(Path(ellipseIn: thumbRect), with: .color(gold.opacity(0.92)), lineWidth: 1.2)
                    let coreR: CGFloat = 1.6
                    g.fill(
                        Path(ellipseIn: CGRect(x: thumbX - coreR, y: midY - coreR, width: coreR * 2, height: coreR * 2)),
                        with: .color(Color.white.opacity(disabled ? 0.35 : 0.94))
                    )
                }
                .allowsHitTesting(false)
                .frame(height: 18)
                .overlay(
                    SayrAppKitFaderMousePad(value: $value, range: range, disabled: disabled)
                )
            }
            .frame(height: 18)

            Text(String(format: format, value * displayScale))
                .font(SayrManuscriptType.numeral(9.2))
                .foregroundStyle(disabled ? SayrVisualPalette.muted.opacity(0.5) : activeColor.opacity(0.95))
                .frame(width: 56, alignment: .trailing)
        }
    }
}

// MARK: - 3. Astronomical Eclipse Toggle (Matches Dream Suite Web Eclipse Control)

struct SayrGlassTogglePill: View {
    let label: String
    @Binding var isOn: Bool
    var accent: Color = SayrVisualPalette.brass
    var icon: String? = nil

    var body: some View {
        let shape = SayrChamferedShape(chamfer: 5.0)
        Button {
            isOn.toggle()
        } label: {
            HStack(spacing: 7) {
                // Miniature astronomical eclipse icon
                Canvas { g, sz in
                    let cx = sz.width * 0.5
                    let cy = sz.height * 0.5
                    let r = min(sz.width, sz.height) * 0.42
                    let coronaRect = CGRect(x: cx - r, y: cy - r, width: r * 2, height: r * 2)
                    if isOn {
                        g.fill(Path(ellipseIn: coronaRect.insetBy(dx: -1.2, dy: -1.2)), with: .color(accent.opacity(0.24)))
                        g.fill(Path(ellipseIn: coronaRect), with: .color(accent))
                        let moonShift = r * 0.52
                        let moonRect = CGRect(x: cx - r - moonShift, y: cy - r * 0.85, width: r * 1.7, height: r * 1.7)
                        g.fill(Path(ellipseIn: moonRect), with: .color(Color(red: 0.06, green: 0.055, blue: 0.07)))
                    } else {
                        g.stroke(Path(ellipseIn: coronaRect), with: .color(Color.white.opacity(0.28)), lineWidth: 1.0)
                        g.fill(Path(ellipseIn: coronaRect.insetBy(dx: 1.5, dy: 1.5)), with: .color(Color.black.opacity(0.55)))
                    }
                }
                .frame(width: 13, height: 13)

                if let icon {
                    Image(systemName: icon)
                        .font(.system(size: 9.5, weight: .medium))
                        .foregroundStyle(isOn ? accent : SayrVisualPalette.muted.opacity(0.75))
                }
                Text(label)
                    .font(SayrManuscriptType.editorial(11, italic: false))
                    .foregroundStyle(isOn ? SayrVisualPalette.ink : SayrVisualPalette.muted)
                    .lineLimit(1)
            }
            .padding(.horizontal, 11)
            .padding(.vertical, 5.5)
            .background(
                shape.fill(isOn ? accent.opacity(0.13) : Color.black.opacity(0.28))
            )
            .overlay(
                shape.stroke(isOn ? SayrManuscriptType.goldThread.opacity(0.68) : Color.white.opacity(0.12), lineWidth: 0.85)
            )
        }
        .buttonStyle(.plain)
    }
}

// MARK: - 4. Magnetic Dichroic Prism Selector (Replaces Stock Segmented Control)

struct SayrGlassSegmentedBar: View {
    let options: [String]
    @Binding var selection: Int
    var accent: Color = SayrVisualPalette.brass

    var body: some View {
        let outer = SayrChamferedShape(chamfer: 5.5)
        HStack(spacing: 3) {
            ForEach(Array(options.enumerated()), id: \.offset) { idx, title in
                let active = (selection == idx)
                let cell = SayrChamferedShape(chamfer: 4.0)
                Button {
                    selection = idx
                } label: {
                    VStack(spacing: 0) {
                        Text(title)
                            .font(SayrManuscriptType.editorial(10.8, italic: active))
                            .foregroundStyle(active ? SayrVisualPalette.ink : SayrVisualPalette.muted)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 5)
                            .frame(maxWidth: .infinity)
                    }
                    .background(
                        cell.fill(
                            active
                                ? LinearGradient(
                                    colors: [accent.opacity(0.20), SayrVisualPalette.micro.opacity(0.12)],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                )
                                : LinearGradient(colors: [.clear, .clear], startPoint: .top, endPoint: .bottom)
                        )
                    )
                    .overlay(
                        cell.stroke(active ? SayrManuscriptType.goldThread.opacity(0.65) : .clear, lineWidth: 0.85)
                    )
                }
                .buttonStyle(.plain)
            }
        }
        .padding(3)
        .background(outer.fill(Color.black.opacity(0.32)))
        .overlay(outer.stroke(Color.white.opacity(0.10), lineWidth: 0.8))
    }
}

// MARK: - 5. Manuscript Foil Menu Picker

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
        let shape = SayrChamferedShape(chamfer: 5.0)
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
            HStack(spacing: 7) {
                if let caption, !caption.isEmpty {
                    Text(caption)
                        .font(SayrManuscriptType.editorial(10, italic: true))
                        .foregroundStyle(accent.opacity(0.90))
                }
                Text(currentTitle)
                    .font(.system(size: 10.5, weight: .medium))
                    .foregroundStyle(SayrVisualPalette.ink)
                    .lineLimit(1)
                Spacer(minLength: 4)
                Image(systemName: "chevron.down")
                    .font(.system(size: 8.0, weight: .semibold))
                    .foregroundStyle(SayrManuscriptType.goldThread.opacity(0.85))
            }
            .padding(.horizontal, 11)
            .padding(.vertical, 5.5)
            .frame(maxWidth: maxWidth ?? .infinity)
            .background(
                shape.fill(
                    LinearGradient(
                        colors: [Color.white.opacity(0.05), Color.black.opacity(0.32)],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
            )
            .overlay(
                shape.stroke(SayrManuscriptType.goldThread.opacity(0.32), lineWidth: 0.85)
            )
        }
        .menuStyle(.borderlessButton)
        .fixedSize(horizontal: maxWidth == nil ? false : true, vertical: true)
    }
}

// MARK: - 6. Sigil Chamfered Action Button (Refined Glass Sheen & Gold Hairline)

struct SayrGlassActionButton: View {
    let title: String
    var icon: String? = nil
    var accent: Color = SayrVisualPalette.brass
    var prominent: Bool = false
    let action: () -> Void

    var body: some View {
        let shape = SayrChamferedShape(chamfer: 5.5)
        Button(action: action) {
            HStack(spacing: 6) {
                if let icon {
                    Image(systemName: icon)
                        .font(.system(size: 9.5, weight: .medium))
                        .foregroundStyle(prominent ? accent : SayrVisualPalette.muted)
                }
                Text(title)
                    .font(SayrManuscriptType.editorial(11.2, italic: false))
                    .tracking(0.2)
                    .foregroundStyle(prominent ? SayrVisualPalette.ink : SayrVisualPalette.ink.opacity(0.84))
                    .lineLimit(1)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 5.5)
            .background(
                shape.fill(
                    prominent
                        ? LinearGradient(
                            colors: [accent.opacity(0.22), Color.black.opacity(0.36)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                        : LinearGradient(
                            colors: [Color.white.opacity(0.05), Color.black.opacity(0.28)],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                )
            )
            .overlay(
                shape.stroke(
                    prominent ? SayrManuscriptType.goldThread.opacity(0.75) : Color.white.opacity(0.14),
                    lineWidth: prominent ? 0.95 : 0.8
                )
            )
            .overlay(alignment: .bottom) {
                if prominent {
                    Rectangle()
                        .fill(
                            LinearGradient(
                                colors: [.clear, accent.opacity(0.85), .clear],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                        .frame(height: 1.2)
                        .padding(.horizontal, 10)
                }
            }
        }
        .buttonStyle(.plain)
    }
}

// MARK: - 7. Brass Vernier Stepper

struct SayrGlassStepper: View {
    let caption: String
    @Binding var value: Int
    let range: ClosedRange<Int>
    var suffix: String = ""
    var accent: Color = SayrVisualPalette.brass

    var body: some View {
        let shape = SayrChamferedShape(chamfer: 5.0)
        HStack(spacing: 6) {
            Text(caption)
                .font(SayrManuscriptType.editorial(10, italic: true))
                .foregroundStyle(SayrVisualPalette.muted)
            Button {
                if value > range.lowerBound { value -= 1 }
            } label: {
                Image(systemName: "minus")
                    .font(.system(size: 8, weight: .semibold))
                    .foregroundStyle(value > range.lowerBound ? SayrManuscriptType.goldThread : SayrVisualPalette.muted.opacity(0.3))
                    .frame(width: 17, height: 17)
                    .background(Color.white.opacity(0.04), in: Circle())
                    .overlay(Circle().stroke(Color.white.opacity(0.10), lineWidth: 0.7))
            }
            .buttonStyle(.plain)

            Text("\(value)\(suffix)")
                .font(SayrManuscriptType.numeral(9.5))
                .foregroundStyle(SayrVisualPalette.ink)
                .frame(minWidth: 22)

            Button {
                if value < range.upperBound { value += 1 }
            } label: {
                Image(systemName: "plus")
                    .font(.system(size: 8, weight: .semibold))
                    .foregroundStyle(value < range.upperBound ? SayrManuscriptType.goldThread : SayrVisualPalette.muted.opacity(0.3))
                    .frame(width: 17, height: 17)
                    .background(Color.white.opacity(0.04), in: Circle())
                    .overlay(Circle().stroke(Color.white.opacity(0.10), lineWidth: 0.7))
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 9)
        .padding(.vertical, 4)
        .background(shape.fill(Color.black.opacity(0.30)))
        .overlay(shape.stroke(accent.opacity(0.28), lineWidth: 0.8))
    }
}

// MARK: - 8. Tezhip Illuminated Manuscript Console Deck Tray

struct SayrConsoleDeck<Content: View>: View {
    let title: String
    var accent: Color = SayrVisualPalette.brass
    var trailingText: String? = nil
    @ViewBuilder var content: () -> Content

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: 11, style: .continuous)
        VStack(alignment: .leading, spacing: 9) {
            HStack(spacing: 8) {
                // Miniature brass diamond ornament
                Rectangle()
                    .fill(accent.opacity(0.85))
                    .frame(width: 5, height: 5)
                    .rotationEffect(.degrees(45))
                Text(title)
                    .font(SayrManuscriptType.editorial(11.5, italic: true))
                    .tracking(0.3)
                    .foregroundStyle(accent)
                Spacer()
                if let trailingText, !trailingText.isEmpty {
                    Text(trailingText)
                        .font(SayrManuscriptType.numeral(8.5))
                        .foregroundStyle(SayrVisualPalette.muted)
                }
            }
            content()
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 11)
        .background(
            LinearGradient(
                colors: [
                    Color(red: 0.105, green: 0.095, blue: 0.105).opacity(0.76),
                    Color(red: 0.058, green: 0.052, blue: 0.062).opacity(0.82)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            ),
            in: shape
        )
        .overlay(alignment: .top) {
            SayrCrownPurflingBar(accent: SayrManuscriptType.goldThread, secondary: accent)
        }
        .overlay(
            shape.strokeBorder(SayrManuscriptType.goldThread.opacity(0.28), lineWidth: 0.85)
        )
        .overlay(
            shape
                .inset(by: 3.0)
                .strokeBorder(Color.white.opacity(0.06), lineWidth: 0.65)
        )
        .shadow(color: Color.black.opacity(0.28), radius: 7, y: 2)
    }
}
