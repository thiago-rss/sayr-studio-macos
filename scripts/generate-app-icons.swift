import AppKit
import CoreGraphics
import Foundation

func savePNG(_ image: CGImage, to url: URL) {
    guard let dest = CGImageDestinationCreateWithURL(url as CFURL, "public.png" as CFString, 1, nil) else {
        fatalError("Failed to create PNG destination: \(url.path)")
    }
    CGImageDestinationAddImage(dest, image, nil)
    CGImageDestinationFinalize(dest)
}

func makeContext(size: Int) -> CGContext {
    let cs = CGColorSpaceCreateDeviceRGB()
    guard let ctx = CGContext(
        data: nil,
        width: size,
        height: size,
        bitsPerComponent: 8,
        bytesPerRow: 0,
        space: cs,
        bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
    ) else {
        fatalError("Failed to create CGContext")
    }
    ctx.setAllowsAntialiasing(true)
    ctx.setShouldAntialias(true)
    ctx.interpolationQuality = .high
    return ctx
}

func cgColor(_ r: CGFloat, _ g: CGFloat, _ b: CGFloat, _ a: CGFloat = 1.0) -> CGColor {
    CGColor(colorSpace: CGColorSpaceCreateDeviceRGB(), components: [r, g, b, a])!
}

func addRoundedRect(_ ctx: CGContext, rect: CGRect, radius: CGFloat) {
    let path = CGPath(roundedRect: rect, cornerWidth: radius, cornerHeight: radius, transform: nil)
    ctx.addPath(path)
}

// MARK: - 1. Sayr Dream Suite Official Icon (1:1 from app-sayr-dream-suite/assets/icon.svg)

func renderDreamSuiteIcon(size: Int) -> CGImage {
    let ctx = makeContext(size: size)
    let s = CGFloat(size)
    let cx = s * 0.5
    let cy = s * 0.5

    // macOS Squircle container
    let inset = s * 0.04
    let rect = CGRect(x: inset, y: inset, width: s - inset * 2, height: s - inset * 2)
    addRoundedRect(ctx, rect: rect, radius: s * 0.22)
    ctx.clip()

    // Abyssal Dichroic background gradient
    let bgGrad = CGGradient(
        colorsSpace: CGColorSpaceCreateDeviceRGB(),
        colors: [cgColor(0.039, 0.047, 0.086), cgColor(0.016, 0.020, 0.039)] as CFArray,
        locations: [0.0, 1.0]
    )!
    ctx.drawRadialGradient(bgGrad, startCenter: CGPoint(x: cx, y: cy), startRadius: s * 0.05, endCenter: CGPoint(x: cx, y: cy), endRadius: s * 0.56, options: .drawsAfterEndLocation)

    // Soft dichroic nebula glow
    let auraGrad = CGGradient(
        colorsSpace: CGColorSpaceCreateDeviceRGB(),
        colors: [cgColor(0.212, 0.961, 0.882, 0.16), cgColor(0.706, 0.486, 1.0, 0.10), cgColor(1.0, 0.310, 0.545, 0.0)] as CFArray,
        locations: [0.0, 0.5, 1.0]
    )!
    ctx.drawRadialGradient(auraGrad, startCenter: CGPoint(x: cx, y: cy), startRadius: s * 0.04, endCenter: CGPoint(x: cx, y: cy), endRadius: s * 0.44, options: [])

    // 3 Concentric dashed orbital rings (cyan -> violet -> coral)
    let rings: [(r: CGFloat, dash: [CGFloat], w: CGFloat, col: CGColor)] = [
        (s * 0.375, [s * 0.048, s * 0.028], s * 0.014, cgColor(0.32, 0.78, 0.96, 0.72)),
        (s * 0.305, [s * 0.018, s * 0.024], s * 0.011, cgColor(0.212, 0.961, 0.882, 0.65)),
        (s * 0.240, [s * 0.034, s * 0.022], s * 0.010, cgColor(0.706, 0.486, 1.0, 0.70))
    ]
    for ring in rings {
        ctx.saveGState()
        ctx.setLineDash(phase: 0, lengths: ring.dash)
        ctx.setLineCap(.round)
        ctx.setLineWidth(ring.w)
        ctx.setStrokeColor(ring.col)
        ctx.addEllipse(in: CGRect(x: cx - ring.r, y: cy - ring.r, width: ring.r * 2, height: ring.r * 2))
        ctx.strokePath()
        ctx.restoreGState()
    }

    // 4-point Dichroic Observatory Star
    let outer = s * 0.355
    let inner = s * 0.125
    let star = CGMutablePath()
    star.move(to: CGPoint(x: cx, y: cy + outer))
    star.addLine(to: CGPoint(x: cx + inner, y: cy + inner))
    star.addLine(to: CGPoint(x: cx + outer, y: cy))
    star.addLine(to: CGPoint(x: cx + inner, y: cy - inner))
    star.addLine(to: CGPoint(x: cx, y: cy - outer))
    star.addLine(to: CGPoint(x: cx - inner, y: cy - inner))
    star.addLine(to: CGPoint(x: cx - outer, y: cy))
    star.addLine(to: CGPoint(x: cx - inner, y: cy + inner))
    star.closeSubpath()

    ctx.saveGState()
    ctx.addPath(star)
    ctx.clip()
    let starGrad = CGGradient(
        colorsSpace: CGColorSpaceCreateDeviceRGB(),
        colors: [
            cgColor(0.212, 0.961, 0.882, 0.92),
            cgColor(0.580, 0.450, 0.960, 0.90),
            cgColor(1.000, 0.360, 0.560, 0.90)
        ] as CFArray,
        locations: [0.0, 0.52, 1.0]
    )!
    ctx.drawLinearGradient(starGrad, start: CGPoint(x: cx - outer, y: cy + outer), end: CGPoint(x: cx + outer, y: cy - outer), options: [])
    ctx.restoreGState()

    // Central Obsidian Sanctuary Ring + Sayr Gold Thread (#DFB86C)
    let coreR = s * 0.115
    ctx.setFillColor(cgColor(0.024, 0.027, 0.055))
    ctx.fillEllipse(in: CGRect(x: cx - coreR, y: cy - coreR, width: coreR * 2, height: coreR * 2))
    ctx.setStrokeColor(cgColor(0.875, 0.722, 0.424))
    ctx.setLineWidth(s * 0.022)
    ctx.strokeEllipse(in: CGRect(x: cx - coreR, y: cy - coreR, width: coreR * 2, height: coreR * 2))

    let dotR = s * 0.040
    ctx.setFillColor(cgColor(0.875, 0.722, 0.424))
    ctx.fillEllipse(in: CGRect(x: cx - dotR, y: cy - dotR, width: dotR * 2, height: dotR * 2))

    // Subtle specular glass border on squircle
    addRoundedRect(ctx, rect: rect.insetBy(dx: s * 0.006, dy: s * 0.006), radius: s * 0.215)
    ctx.setStrokeColor(cgColor(0.212, 0.961, 0.882, 0.35))
    ctx.setLineWidth(s * 0.012)
    ctx.strokePath()

    return ctx.makeImage()!
}

// MARK: - 2. Sayr Production Hub Official Icon (Damasco Brand Octagon + 24-TET Microtonal Orbital Ring)

func renderProductionHubIcon(size: Int) -> CGImage {
    let ctx = makeContext(size: size)
    let s = CGFloat(size)
    let cx = s * 0.5
    let cy = s * 0.5

    let inset = s * 0.04
    let rect = CGRect(x: inset, y: inset, width: s - inset * 2, height: s - inset * 2)
    addRoundedRect(ctx, rect: rect, radius: s * 0.22)
    ctx.clip()

    // Official Damasco ground gradient (#110E0B -> #1C150F)
    let bgGrad = CGGradient(
        colorsSpace: CGColorSpaceCreateDeviceRGB(),
        colors: [cgColor(0.145, 0.114, 0.082), cgColor(0.055, 0.043, 0.035)] as CFArray,
        locations: [0.0, 1.0]
    )!
    ctx.drawRadialGradient(bgGrad, startCenter: CGPoint(x: cx, y: cy + s * 0.08), startRadius: s * 0.05, endCenter: CGPoint(x: cx, y: cy), endRadius: s * 0.56, options: .drawsAfterEndLocation)

    // 24-TET Microtonal Orbital Ring (distinguishes Hub as Microtonal Master)
    let ringR = s * 0.395
    ctx.setStrokeColor(cgColor(0.875, 0.722, 0.424, 0.22))
    ctx.setLineWidth(s * 0.007)
    ctx.strokeEllipse(in: CGRect(x: cx - ringR, y: cy - ringR, width: ringR * 2, height: ringR * 2))

    for q in 0..<24 {
        let a = CGFloat(q) / 24.0 * 2.0 * .pi
        let isQuarter = (q % 2 != 0)
        let r0 = ringR - (isQuarter ? s * 0.012 : s * 0.022)
        let r1 = ringR + (isQuarter ? s * 0.012 : s * 0.022)
        ctx.setStrokeColor(isQuarter ? cgColor(0.784, 0.639, 0.871, 0.62) : cgColor(0.875, 0.722, 0.424, 0.52))
        ctx.setLineWidth(isQuarter ? s * 0.007 : s * 0.010)
        ctx.beginPath()
        ctx.move(to: CGPoint(x: cx + cos(a) * r0, y: cy + sin(a) * r0))
        ctx.addLine(to: CGPoint(x: cx + cos(a) * r1, y: cy + sin(a) * r1))
        ctx.strokePath()
    }

    // Official Sayr Audio Labs Brass Octagon (from sayr-audio-labs/assets/icon.svg)
    let octR = s * 0.295
    let oct = CGMutablePath()
    for i in 0..<8 {
        let a = CGFloat(i) * (.pi / 4.0) + (.pi / 8.0)
        let pt = CGPoint(x: cx + cos(a) * octR, y: cy + sin(a) * octR)
        if i == 0 { oct.move(to: pt) } else { oct.addLine(to: pt) }
    }
    oct.closeSubpath()

    ctx.saveGState()
    ctx.addPath(oct)
    ctx.setFillColor(cgColor(0.082, 0.067, 0.051, 0.92))
    ctx.fillPath()
    ctx.addPath(oct)
    ctx.setStrokeColor(cgColor(0.875, 0.722, 0.424))
    ctx.setLineWidth(s * 0.040)
    ctx.setLineJoin(.round)
    ctx.strokePath()
    ctx.restoreGState()

    // Iconic Ivory Sine Wave inside the Octagon
    let wave = CGMutablePath()
    let wSpan = s * 0.34
    let wAmp = s * 0.115
    for step in 0...64 {
        let u = CGFloat(step) / 64.0
        let x = cx - wSpan * 0.5 + u * wSpan
        let y = cy + sin(u * 2.0 * .pi) * wAmp
        if step == 0 { wave.move(to: CGPoint(x: x, y: y)) } else { wave.addLine(to: CGPoint(x: x, y: y)) }
    }
    ctx.saveGState()
    ctx.addPath(wave)
    ctx.setStrokeColor(cgColor(0.949, 0.918, 0.875))
    ctx.setLineWidth(s * 0.044)
    ctx.setLineCap(.round)
    ctx.strokePath()
    ctx.restoreGState()

    // Specular brass border on squircle
    addRoundedRect(ctx, rect: rect.insetBy(dx: s * 0.006, dy: s * 0.006), radius: s * 0.215)
    ctx.setStrokeColor(cgColor(0.875, 0.722, 0.424, 0.40))
    ctx.setLineWidth(s * 0.012)
    ctx.strokePath()

    return ctx.makeImage()!
}

// MARK: - 3. Individual 256px Motor Emblems for Dream Suite UI

func renderMotorBadge(size: Int, kind: String) -> CGImage {
    let ctx = makeContext(size: size)
    let s = CGFloat(size)
    let cx = s * 0.5
    let cy = s * 0.5

    let col: CGColor = {
        switch kind {
        case "tape": return cgColor(1.0, 0.620, 0.290)
        case "kinetix": return cgColor(0.212, 0.961, 0.882)
        case "body": return cgColor(0.706, 0.486, 1.0)
        default: return cgColor(1.0, 0.310, 0.545)
        }
    }()

    addRoundedRect(ctx, rect: CGRect(x: s * 0.06, y: s * 0.06, width: s * 0.88, height: s * 0.88), radius: s * 0.24)
    ctx.setFillColor(cgColor(0.04, 0.045, 0.085))
    ctx.fillPath()
    addRoundedRect(ctx, rect: CGRect(x: s * 0.06, y: s * 0.06, width: s * 0.88, height: s * 0.88), radius: s * 0.24)
    ctx.setStrokeColor(col)
    ctx.setLineWidth(s * 0.03)
    ctx.strokePath()

    ctx.setStrokeColor(col)
    ctx.setLineWidth(s * 0.042)
    ctx.setLineCap(.round)
    ctx.setLineJoin(.round)

    switch kind {
    case "tape":
        let r = s * 0.28
        ctx.strokeEllipse(in: CGRect(x: cx - r, y: cy - r, width: r * 2, height: r * 2))
        let r2 = s * 0.11
        ctx.strokeEllipse(in: CGRect(x: cx - r2, y: cy - r2, width: r2 * 2, height: r2 * 2))
        ctx.setFillColor(cgColor(0.875, 0.722, 0.424))
        ctx.fillEllipse(in: CGRect(x: cx + r - s * 0.055, y: cy - s * 0.055, width: s * 0.11, height: s * 0.11))
    case "kinetix":
        ctx.saveGState()
        ctx.translateBy(x: cx, y: cy)
        ctx.rotate(by: -0.45)
        ctx.strokeEllipse(in: CGRect(x: -s * 0.32, y: -s * 0.15, width: s * 0.64, height: s * 0.30))
        ctx.restoreGState()
        ctx.setFillColor(cgColor(0.875, 0.722, 0.424))
        ctx.fillEllipse(in: CGRect(x: cx - s * 0.08, y: cy - s * 0.08, width: s * 0.16, height: s * 0.16))
    case "body":
        let r = s * 0.30
        let hex = CGMutablePath()
        for k in 0..<6 {
            let a = CGFloat(k) * (.pi / 3.0) + (.pi / 6.0)
            let p = CGPoint(x: cx + cos(a) * r, y: cy + sin(a) * r)
            if k == 0 { hex.move(to: p) } else { hex.addLine(to: p) }
        }
        hex.closeSubpath()
        ctx.addPath(hex)
        ctx.strokePath()
        ctx.beginPath()
        ctx.move(to: CGPoint(x: cx, y: cy - r))
        ctx.addLine(to: CGPoint(x: cx, y: cy + r))
        ctx.strokePath()
    default:
        let tri = CGMutablePath()
        tri.move(to: CGPoint(x: cx, y: cy + s * 0.28))
        tri.addLine(to: CGPoint(x: cx + s * 0.30, y: cy - s * 0.24))
        tri.addLine(to: CGPoint(x: cx - s * 0.30, y: cy - s * 0.24))
        tri.closeSubpath()
        ctx.addPath(tri)
        ctx.strokePath()
    }
    return ctx.makeImage()!
}

let root = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)
let resDir = root.appendingPathComponent("Resources")
let visDir = resDir.appendingPathComponent("VisualAssets")
try FileManager.default.createDirectory(at: visDir, withIntermediateDirectories: true)

// Save 1024px master PNGs
savePNG(renderDreamSuiteIcon(size: 1024), to: resDir.appendingPathComponent("DreamSuiteIcon-1024.png"))
savePNG(renderProductionHubIcon(size: 1024), to: resDir.appendingPathComponent("ProductionHubIcon-1024.png"))
savePNG(renderDreamSuiteIcon(size: 256), to: visDir.appendingPathComponent("dream-suite-emblem.png"))
savePNG(renderProductionHubIcon(size: 256), to: visDir.appendingPathComponent("production-hub-emblem.png"))

for kind in ["tape", "kinetix", "body", "optic"] {
    savePNG(renderMotorBadge(size: 256, kind: kind), to: visDir.appendingPathComponent("\(kind)-icon.png"))
}

// Build .iconset folders for iconutil
func writeIconset(name: String, renderer: (Int) -> CGImage) throws {
    let dir = resDir.appendingPathComponent("\(name).iconset")
    try? FileManager.default.removeItem(at: dir)
    try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
    let specs: [(String, Int)] = [
        ("icon_16x16.png", 16), ("icon_16x16@2x.png", 32),
        ("icon_32x32.png", 32), ("icon_32x32@2x.png", 64),
        ("icon_128x128.png", 128), ("icon_128x128@2x.png", 256),
        ("icon_256x256.png", 256), ("icon_256x256@2x.png", 512),
        ("icon_512x512.png", 512), ("icon_512x512@2x.png", 1024)
    ]
    for (fname, px) in specs {
        savePNG(renderer(px), to: dir.appendingPathComponent(fname))
    }
}

try writeIconset(name: "DreamSuiteIcon", renderer: renderDreamSuiteIcon)
try writeIconset(name: "ProductionHubIcon", renderer: renderProductionHubIcon)
print("ICONS_GENERATED_OK")
