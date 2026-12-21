import AppKit
import Metal
import MetalKit
import SwiftUI

// MARK: - Sayr Visual Physics Helpers (Spring-Damper, Continuous Phase & Particles)

enum SayrVisualPhysics {
    /// Damped elastic bounce scale on percussive impact (returns 1.0 at rest).
    static func elasticHitScale(age: TimeInterval, duration: TimeInterval = 0.34, peakBoost: CGFloat = 0.24) -> CGFloat {
        guard age >= 0, age < duration else { return 1.0 }
        let t = age / duration
        let decay = exp(-5.2 * t)
        let osc = cos(t * .pi * 2.4)
        return max(0.88, 1.0 + peakBoost * CGFloat(decay * osc))
    }

    /// Smooth continuous orbital angle (radians, 12 o'clock = -pi/2) interpolating between steps at 60–120 fps.
    static func continuousOrbitalAngle(
        activeStep: Int,
        totalSteps: Int,
        stepAge: TimeInterval,
        stepDuration: TimeInterval
    ) -> Double {
        let n = max(1, totalSteps)
        let safeStep = max(0, activeStep % n)
        let frac = max(0.0, min(1.0, stepAge / max(0.04, stepDuration)))
        // Ease slightly out of the beat impact for organic hand-drum feel while staying continuous
        let smoothFrac = frac * 0.92 + (1.0 - pow(1.0 - frac, 2.0)) * 0.08
        let continuousStep = Double(safeStep) + smoothFrac
        return (continuousStep / Double(n)) * 2.0 * .pi - .pi * 0.5
    }

    /// Deterministic radial particle burst (used on Melograph ±4¢ emerald lock-in & Call-and-Lock hits).
    struct BurstParticle {
        let dx: CGFloat
        let dy: CGFloat
        let radius: CGFloat
        let opacity: Double
        let isGold: Bool
    }

    static func lockInBurstParticles(age: TimeInterval, count: Int = 14, maxRadius: CGFloat = 58) -> [BurstParticle] {
        guard age >= 0, age < 0.85 else { return [] }
        let t = CGFloat(age / 0.85)
        let easeOut = 1.0 - pow(1.0 - t, 3.0)
        let fade = Double(1.0 - pow(t, 1.4))
        var out: [BurstParticle] = []
        out.reserveCapacity(count)
        for i in 0..<count {
            let fi = Double(i)
            let ang = (fi / Double(count)) * 2.0 * .pi + sin(fi * 3.7) * 0.18
            let speedMult = 0.62 + 0.38 * abs(sin(fi * 2.31))
            let dist = maxRadius * CGFloat(speedMult) * easeOut
            let dx = CGFloat(cos(ang)) * dist
            let dy = CGFloat(sin(ang)) * dist + t * t * 10.0 // subtle gravity drift
            let rad = (2.6 + CGFloat(i % 3) * 0.9) * (1.0 - t * 0.55)
            out.append(BurstParticle(dx: dx, dy: dy, radius: max(0.8, rad), opacity: fade * 0.88, isGold: i % 3 == 0))
        }
        return out
    }

    /// Converts a SwiftUI Color into RGBA SIMD4<Float> for Metal uniform buffers.
    static func rgba(_ color: Color) -> SIMD4<Float> {
        let ns = NSColor(color).usingColorSpace(.sRGB) ?? NSColor.white
        return SIMD4<Float>(
            Float(ns.redComponent),
            Float(ns.greenComponent),
            Float(ns.blueComponent),
            Float(ns.alphaComponent)
        )
    }
}

// MARK: - Sayr Metal GPU Runtime (Runtime MSL Compilation + Safe Fallback)

final class SayrMetalRuntime {
    static let shared = SayrMetalRuntime()

    let device: MTLDevice?
    let commandQueue: MTLCommandQueue?
    let iqaMembranePipeline: MTLRenderPipelineState?
    let spectrogramPipeline: MTLRenderPipelineState?
    let dreamMatterPipeline: MTLRenderPipelineState?
    let dreamHarmonicFieldPipeline: MTLRenderPipelineState?
    let melographProMotionPipeline: MTLRenderPipelineState?

    var isAvailable: Bool {
        device != nil && commandQueue != nil && iqaMembranePipeline != nil && spectrogramPipeline != nil
    }

    var isDreamMatterAvailable: Bool {
        device != nil && commandQueue != nil && dreamMatterPipeline != nil
    }

    var isHarmonicFieldAvailable: Bool {
        device != nil && commandQueue != nil && dreamHarmonicFieldPipeline != nil
    }

    var isProMotionMelographAvailable: Bool {
        device != nil && commandQueue != nil && melographProMotionPipeline != nil
    }

    private init() {
        guard let dev = MTLCreateSystemDefaultDevice(),
              let queue = dev.makeCommandQueue() else {
            self.device = nil
            self.commandQueue = nil
            self.iqaMembranePipeline = nil
            self.spectrogramPipeline = nil
            self.dreamMatterPipeline = nil
            self.dreamHarmonicFieldPipeline = nil
            self.melographProMotionPipeline = nil
            return
        }

        self.device = dev
        self.commandQueue = queue

        let library: MTLLibrary? = {
            if let defLib = dev.makeDefaultLibrary() {
                return defLib
            }
            if let url = Bundle.main.url(forResource: "SayrShaders", withExtension: "metal"),
               let attrs = try? FileManager.default.attributesOfItem(atPath: url.path),
               let size = attrs[.size] as? Int, size <= 1_048_576,
               let source = try? String(contentsOf: url, encoding: .utf8),
               let compiled = try? dev.makeLibrary(source: source, options: nil) {
                return compiled
            }
            return try? dev.makeLibrary(source: SayrMetalRuntime.embeddedFallbackMSL, options: nil)
        }()

        guard let lib = library,
              let vert = lib.makeFunction(name: "sayrFullscreenVertex") else {
            self.iqaMembranePipeline = nil
            self.spectrogramPipeline = nil
            self.dreamMatterPipeline = nil
            self.dreamHarmonicFieldPipeline = nil
            self.melographProMotionPipeline = nil
            return
        }

        self.iqaMembranePipeline = SayrMetalRuntime.makeAlphaPipeline(
            device: dev,
            vertex: vert,
            fragment: lib.makeFunction(name: "iqaMembraneFragment")
        )
        self.spectrogramPipeline = SayrMetalRuntime.makeAlphaPipeline(
            device: dev,
            vertex: vert,
            fragment: lib.makeFunction(name: "melographSpectrogramFragment")
        )
        self.dreamMatterPipeline = SayrMetalRuntime.makeAlphaPipeline(
            device: dev,
            vertex: vert,
            fragment: lib.makeFunction(name: "dreamMatterFragment")
        )
        self.dreamHarmonicFieldPipeline = SayrMetalRuntime.makeAlphaPipeline(
            device: dev,
            vertex: vert,
            fragment: lib.makeFunction(name: "dreamHarmonicFieldFragment")
        )
        self.melographProMotionPipeline = SayrMetalRuntime.makeAlphaPipeline(
            device: dev,
            vertex: vert,
            fragment: lib.makeFunction(name: "melographProMotionFragment")
        )
    }

    private static func makeAlphaPipeline(
        device: MTLDevice,
        vertex: MTLFunction,
        fragment: MTLFunction?
    ) -> MTLRenderPipelineState? {
        guard let fragment else { return nil }
        let desc = MTLRenderPipelineDescriptor()
        desc.vertexFunction = vertex
        desc.fragmentFunction = fragment
        desc.colorAttachments[0].pixelFormat = .bgra8Unorm
        desc.colorAttachments[0].isBlendingEnabled = true
        desc.colorAttachments[0].rgbBlendOperation = .add
        desc.colorAttachments[0].alphaBlendOperation = .add
        desc.colorAttachments[0].sourceRGBBlendFactor = .sourceAlpha
        desc.colorAttachments[0].destinationRGBBlendFactor = .oneMinusSourceAlpha
        desc.colorAttachments[0].sourceAlphaBlendFactor = .one
        desc.colorAttachments[0].destinationAlphaBlendFactor = .oneMinusSourceAlpha
        return try? device.makeRenderPipelineState(descriptor: desc)
    }

    /// Minimal self-contained MSL fallback if SayrShaders.metal is not found in Bundle.main (e.g. direct binary launch).
    private static let embeddedFallbackMSL = """
    #include <metal_stdlib>
    using namespace metal;
    struct SayrVertexOut { float4 position [[position]]; float2 uv; };
    vertex SayrVertexOut sayrFullscreenVertex(uint vid [[vertex_id]]) {
        float2 positions[3] = { float2(-1.0, -1.0), float2(3.0, -1.0), float2(-1.0, 3.0) };
        SayrVertexOut out;
        out.position = float4(positions[vid], 0.0, 1.0);
        out.uv = positions[vid] * 0.5 + 0.5;
        return out;
    }
    struct IqaMembraneUniforms {
        float time; float hitAge; float riqqAge; float hitKind;
        float fillGlow; float isLight; float pad0; float pad1;
        float4 baseColor; float4 rimColor; float4 dumColor;
        float4 takColor; float4 kaColor; float4 riqqColor;
    };
    fragment float4 iqaMembraneFragment(SayrVertexOut in [[stage_in]], constant IqaMembraneUniforms &u [[buffer(0)]]) {
        float2 p = in.uv * 2.0 - 1.0;
        float r = length(p);
        if (r > 1.0) return float4(0.0);
        float alpha = smoothstep(1.0, 0.94, r);
        float3 col = mix(u.baseColor.rgb * 0.84, u.baseColor.rgb * 1.08, 1.0 - r * r * 0.35);
        float age = max(0.0, u.hitAge);
        if (age < 1.0 && u.hitKind < 2.5) {
            float env = exp(-age * 4.5);
            float wave = sin(r * 15.0 - age * 26.0) * 0.5 + 0.5;
            float3 hc = (u.hitKind < 0.5) ? u.dumColor.rgb : ((u.hitKind < 1.5) ? u.takColor.rgb : u.kaColor.rgb);
            col = mix(col, hc, env * wave * 0.42);
        }
        if (u.fillGlow > 0.01) {
            col += u.kaColor.rgb * smoothstep(0.55, 0.95, r) * u.fillGlow * 0.35;
        }
        return float4(col, alpha * 0.95);
    }
    struct SpectrogramUniforms {
        float time; float isLight; float intensity; float pad0;
        float4 lowColor; float4 midColor; float4 highColor; float4 coreColor;
    };
    fragment float4 melographSpectrogramFragment(SayrVertexOut in [[stage_in]], texture2d<float, access::sample> specTex [[texture(0)]], constant SpectrogramUniforms &u [[buffer(0)]]) {
        constexpr sampler linSampler(coord::normalized, address::clamp_to_edge, filter::linear);
        float mag = specTex.sample(linSampler, float2(in.uv.x, 1.0 - in.uv.y)).r;
        float e = pow(clamp(mag, 0.0, 1.0), 0.8) * u.intensity;
        if (e < 0.02) return float4(0.0);
        float3 col = mix(u.lowColor.rgb, mix(u.midColor.rgb, u.highColor.rgb, smoothstep(0.35, 0.85, e)), smoothstep(0.0, 0.65, e));
        return float4(col, clamp(e * 0.40, 0.0, 0.48));
    }
    struct DreamMatterUniforms {
        float time; float energy; float isLight; float pad0;
        float2 lightPos; float2 pad1;
        float4 deepColor; float4 accentColor; float4 pearlColor; float4 microColor;
    };
    fragment float4 dreamMatterFragment(SayrVertexOut in [[stage_in]], constant DreamMatterUniforms &u [[buffer(0)]]) {
        float2 uv = in.uv;
        float d = length((uv - 0.5) * float2(1.9, 2.05));
        if (d > 1.05) return float4(0.0);
        float mask = smoothstep(1.02, 0.24, d);
        float2 lp = float2(u.lightPos.x, 1.0 - u.lightPos.y);
        float spot = exp(-dot(uv - lp, uv - lp) * 6.0);
        float wave = sin(uv.x * 8.0 + u.time * 0.45) * cos(uv.y * 6.0 - u.time * 0.32) * 0.5 + 0.5;
        float3 col = mix(u.deepColor.rgb, u.accentColor.rgb, wave * 0.55) + u.pearlColor.rgb * spot * 0.32;
        return float4(col, mask * clamp((u.isLight > 0.5 ? 0.20 : 0.30) + spot * 0.16 + u.energy * 0.12, 0.0, 0.50));
    }
    struct HarmonicFieldUniforms {
        float time; float energy; float atmosphereId; float nodalOverlay;
        float2 lightPos; float2 pad0;
        float4 primaryColor; float4 secondaryColor; float4 highlightColor; float4 nodalColor;
    };
    fragment float4 dreamHarmonicFieldFragment(SayrVertexOut in [[stage_in]], constant HarmonicFieldUniforms &u [[buffer(0)]]) {
        float2 uv = in.uv;
        float d = length((uv - 0.5) * float2(1.85, 2.0));
        if (d > 1.08) return float4(0.0);
        float mask = smoothstep(1.04, 0.22, d);
        float2 lp = float2(u.lightPos.x, 1.0 - u.lightPos.y);
        float spot = exp(-dot(uv - lp, uv - lp) * 5.5);
        float w = sin(uv.x * (7.0 + u.atmosphereId * 1.5) + u.time * 0.48) * cos(uv.y * 5.5 - u.time * 0.35) * 0.5 + 0.5;
        float3 col = mix(u.primaryColor.rgb, u.secondaryColor.rgb, w * 0.55) + u.highlightColor.rgb * spot * (0.28 + u.energy * 0.24);
        if (u.nodalOverlay > 0.05) {
            float n1 = exp(-pow((uv.x - 0.50) * 34.0, 2.0));
            float n2 = exp(-pow((uv.x - 0.333) * 40.0, 2.0)) + exp(-pow((uv.x - 0.667) * 40.0, 2.0));
            col += u.nodalColor.rgb * (n1 * 0.5 + n2 * 0.35) * u.nodalOverlay;
        }
        return float4(col, mask * clamp(0.24 + spot * 0.18 + u.energy * 0.18, 0.0, 0.56));
    }
    struct ProMotionMelographUniforms {
        float time; float isLight; float pitchNormY; float centLockGlow;
        float energy; float pad0; float pad1; float pad2;
        float4 lowColor; float4 midColor; float4 highColor; float4 ribbonColor; float4 lockColor;
    };
    fragment float4 melographProMotionFragment(SayrVertexOut in [[stage_in]], texture2d<float, access::sample> specTex [[texture(0)]], constant ProMotionMelographUniforms &u [[buffer(0)]]) {
        constexpr sampler linSampler(coord::normalized, address::clamp_to_edge, filter::linear);
        float mag = specTex.sample(linSampler, float2(in.uv.x, 1.0 - in.uv.y)).r;
        float e = pow(clamp(mag, 0.0, 1.0), 0.78) * (0.9 + u.energy * 0.35);
        float3 col = mix(u.lowColor.rgb, mix(u.midColor.rgb, u.highColor.rgb, smoothstep(0.35, 0.85, e)), smoothstep(0.0, 0.65, e));
        float alpha = clamp(e * 0.44, 0.0, 0.52);
        if (u.pitchNormY >= 0.0 && u.pitchNormY <= 1.0) {
            float dy = abs(in.uv.y - u.pitchNormY);
            float rib = exp(-dy * dy * 3600.0);
            col += mix(u.ribbonColor.rgb, u.lockColor.rgb, clamp(u.centLockGlow, 0.0, 1.0)) * rib;
            alpha = clamp(alpha + rib * 0.9, 0.0, 0.96);
        }
        return float4(col, alpha);
    }
    """
}

// MARK: - Fase 2: Reactive Metal Drum-Head Membrane View (Roda do Iqa')

private struct IqaMembraneUniformsSwift {
    var time: Float
    var hitAge: Float
    var riqqAge: Float
    var hitKind: Float
    var fillGlow: Float
    var isLight: Float
    var pad0: Float = 0
    var pad1: Float = 0
    var baseColor: SIMD4<Float>
    var rimColor: SIMD4<Float>
    var dumColor: SIMD4<Float>
    var takColor: SIMD4<Float>
    var kaColor: SIMD4<Float>
    var riqqColor: SIMD4<Float>
}

struct SayrIqaMembraneMetalView: NSViewRepresentable {
    var hitAt: TimeInterval
    var riqqAt: TimeInterval
    var hitKind: IqaBeatKind
    var fillActive: Bool
    var palette: SayrPalette

    func makeCoordinator() -> Coordinator {
        Coordinator()
    }

    func makeNSView(context: Context) -> MTKView {
        let view = MTKView(frame: .zero, device: SayrMetalRuntime.shared.device)
        view.colorPixelFormat = .bgra8Unorm
        view.clearColor = MTLClearColor(red: 0, green: 0, blue: 0, alpha: 0)
        view.layer?.isOpaque = false
        view.preferredFramesPerSecond = 60
        view.enableSetNeedsDisplay = false
        view.isPaused = false
        view.delegate = context.coordinator
        context.coordinator.update(hitAt: hitAt, riqqAt: riqqAt, hitKind: hitKind, fillActive: fillActive, palette: palette)
        return view
    }

    func updateNSView(_ nsView: MTKView, context: Context) {
        context.coordinator.update(hitAt: hitAt, riqqAt: riqqAt, hitKind: hitKind, fillActive: fillActive, palette: palette)
    }

    final class Coordinator: NSObject, MTKViewDelegate {
        private var hitAt: TimeInterval = 0
        private var riqqAt: TimeInterval = 0
        private var hitKind: Float = 3.0
        private var fillTarget: Float = 0.0
        private var fillCurrent: Float = 0.0
        private var isLight: Float = 0.0
        private var baseCol = SIMD4<Float>(0.15, 0.13, 0.11, 1)
        private var rimCol = SIMD4<Float>(0.82, 0.68, 0.42, 1)
        private var dumCol = SIMD4<Float>(0.85, 0.34, 0.25, 1)
        private var takCol = SIMD4<Float>(0.36, 0.72, 0.88, 1)
        private var kaCol = SIMD4<Float>(0.90, 0.76, 0.42, 1)
        private var riqqCol = SIMD4<Float>(0.45, 0.76, 0.96, 1)

        func update(hitAt: TimeInterval, riqqAt: TimeInterval, hitKind: IqaBeatKind, fillActive: Bool, palette: SayrPalette) {
            self.hitAt = hitAt
            self.riqqAt = riqqAt
            switch hitKind {
            case .dum: self.hitKind = 0.0
            case .tak: self.hitKind = 1.0
            case .ka: self.hitKind = 2.0
            case .rest: self.hitKind = 3.0
            }
            self.fillTarget = fillActive ? 1.0 : 0.0
            self.isLight = palette.isLight ? 1.0 : 0.0
            self.baseCol = SayrVisualPhysics.rgba(palette.elevated)
            self.rimCol = SayrVisualPhysics.rgba(palette.brass)
            self.dumCol = SayrVisualPhysics.rgba(palette.luthier.rootGem)
            self.takCol = SayrVisualPhysics.rgba(palette.micro)
            self.kaCol = SayrVisualPhysics.rgba(palette.brass)
            self.riqqCol = SayrVisualPhysics.rgba(palette.accentBlue)
        }

        func mtkView(_ view: MTKView, drawableSizeWillChange size: CGSize) {}

        func draw(in view: MTKView) {
            guard let queue = SayrMetalRuntime.shared.commandQueue,
                  let pipeline = SayrMetalRuntime.shared.iqaMembranePipeline,
                  let rpd = view.currentRenderPassDescriptor,
                  let drawable = view.currentDrawable,
                  let cmd = queue.makeCommandBuffer(),
                  let enc = cmd.makeRenderCommandEncoder(descriptor: rpd) else {
                return
            }

            let now = Date().timeIntervalSinceReferenceDate
            fillCurrent += (fillTarget - fillCurrent) * 0.12

            var uniforms = IqaMembraneUniformsSwift(
                time: Float(now.truncatingRemainder(dividingBy: 3600.0)),
                hitAge: Float(max(0.0, min(5.0, now - hitAt))),
                riqqAge: Float(max(0.0, min(5.0, now - riqqAt))),
                hitKind: hitKind,
                fillGlow: fillCurrent,
                isLight: isLight,
                baseColor: baseCol,
                rimColor: rimCol,
                dumColor: dumCol,
                takColor: takCol,
                kaColor: kaCol,
                riqqColor: riqqCol
            )

            enc.setRenderPipelineState(pipeline)
            enc.setFragmentBytes(&uniforms, length: MemoryLayout<IqaMembraneUniformsSwift>.stride, index: 0)
            enc.drawPrimitives(type: .triangle, vertexStart: 0, vertexCount: 3)
            enc.endEncoding()
            cmd.present(drawable)
            cmd.commit()
        }
    }
}

// MARK: - Fase 3: Fluid GPU Harmonic Spectrogram View (Melograph)

private struct SpectrogramUniformsSwift {
    var time: Float
    var isLight: Float
    var intensity: Float
    var pad0: Float = 0
    var lowColor: SIMD4<Float>
    var midColor: SIMD4<Float>
    var highColor: SIMD4<Float>
    var coreColor: SIMD4<Float>
}

struct SayrSpectrogramMetalView: NSViewRepresentable {
    var history: [[Float]]
    var palette: SayrPalette

    func makeCoordinator() -> Coordinator {
        Coordinator()
    }

    func makeNSView(context: Context) -> MTKView {
        let view = MTKView(frame: .zero, device: SayrMetalRuntime.shared.device)
        view.colorPixelFormat = .bgra8Unorm
        view.clearColor = MTLClearColor(red: 0, green: 0, blue: 0, alpha: 0)
        view.layer?.isOpaque = false
        view.enableSetNeedsDisplay = true
        view.isPaused = true
        view.delegate = context.coordinator
        context.coordinator.update(history: history, palette: palette, view: view)
        return view
    }

    func updateNSView(_ nsView: MTKView, context: Context) {
        context.coordinator.update(history: history, palette: palette, view: nsView)
    }

    final class Coordinator: NSObject, MTKViewDelegate {
        private let texW = 120
        private let texH = 32
        private var texture: MTLTexture?
        private var pixelBuffer: [Float]
        private var isLight: Float = 0.0
        private var lowCol = SIMD4<Float>(0.24, 0.56, 0.85, 1)
        private var midCol = SIMD4<Float>(0.85, 0.45, 0.28, 1)
        private var highCol = SIMD4<Float>(0.90, 0.74, 0.36, 1)
        private var coreCol = SIMD4<Float>(1.0, 0.98, 0.92, 1)

        override init() {
            self.pixelBuffer = [Float](repeating: 0.0, count: 120 * 32)
            super.init()
            if let dev = SayrMetalRuntime.shared.device {
                let td = MTLTextureDescriptor.texture2DDescriptor(
                    pixelFormat: .r32Float,
                    width: texW,
                    height: texH,
                    mipmapped: false
                )
                td.usage = [.shaderRead]
                self.texture = dev.makeTexture(descriptor: td)
            }
        }

        func update(history: [[Float]], palette: SayrPalette, view: MTKView) {
            self.isLight = palette.isLight ? 1.0 : 0.0
            self.lowCol = SayrVisualPhysics.rgba(palette.accentBlue)
            self.midCol = SayrVisualPhysics.rgba(palette.micro)
            self.highCol = SayrVisualPhysics.rgba(palette.brass)
            self.coreCol = SIMD4<Float>(1.0, 0.985, 0.93, 1.0)

            // Pack latest up to 120 slices × 32 bands into contiguous R32Float buffer
            pixelBuffer.withUnsafeMutableBufferPointer { buf in
                buf.initialize(repeating: 0.0)
                let sliceCount = min(texW, history.count)
                let offset = max(0, history.count - sliceCount)
                let xStart = texW - sliceCount
                for s in 0..<sliceCount {
                    let bands = history[offset + s]
                    let bMax = min(texH, bands.count)
                    let x = xStart + s
                    for b in 0..<bMax {
                        buf[b * texW + x] = max(0.0, min(1.0, bands[b]))
                    }
                }
            }

            if let tex = texture {
                pixelBuffer.withUnsafeBytes { raw in
                    guard let base = raw.baseAddress else { return }
                    tex.replace(
                        region: MTLRegionMake2D(0, 0, texW, texH),
                        mipmapLevel: 0,
                        withBytes: base,
                        bytesPerRow: texW * MemoryLayout<Float>.stride
                    )
                }
            }

            view.setNeedsDisplay(view.bounds)
        }

        func mtkView(_ view: MTKView, drawableSizeWillChange size: CGSize) {
            view.setNeedsDisplay(view.bounds)
        }

        func draw(in view: MTKView) {
            guard let queue = SayrMetalRuntime.shared.commandQueue,
                  let pipeline = SayrMetalRuntime.shared.spectrogramPipeline,
                  let tex = texture,
                  let rpd = view.currentRenderPassDescriptor,
                  let drawable = view.currentDrawable,
                  let cmd = queue.makeCommandBuffer(),
                  let enc = cmd.makeRenderCommandEncoder(descriptor: rpd) else {
                return
            }

            var uniforms = SpectrogramUniformsSwift(
                time: Float(Date().timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: 3600.0)),
                isLight: isLight,
                intensity: 1.15,
                lowColor: lowCol,
                midColor: midCol,
                highColor: highCol,
                coreColor: coreCol
            )

            enc.setRenderPipelineState(pipeline)
            enc.setFragmentTexture(tex, index: 0)
            enc.setFragmentBytes(&uniforms, length: MemoryLayout<SpectrogramUniformsSwift>.stride, index: 0)
            enc.drawPrimitives(type: .triangle, vertexStart: 0, vertexCount: 3)
            enc.endEncoding()
            cmd.present(drawable)
            cmd.commit()
        }
    }
}

// MARK: - Fase 4A: Dream-Matter Ethereal Nebula Metal View (Oud & FretLab Stage Aura)

private struct DreamMatterUniformsSwift {
    var time: Float
    var energy: Float
    var isLight: Float
    var pad0: Float = 0
    var lightPos: SIMD2<Float>
    var pad1: SIMD2<Float> = SIMD2<Float>(0, 0)
    var deepColor: SIMD4<Float>
    var accentColor: SIMD4<Float>
    var pearlColor: SIMD4<Float>
    var microColor: SIMD4<Float>
}

struct SayrDreamMatterMetalView: NSViewRepresentable {
    var normalizedFocus: CGPoint
    var energy: Double
    var palette: SayrPalette

    func makeCoordinator() -> Coordinator {
        Coordinator()
    }

    func makeNSView(context: Context) -> MTKView {
        let view = MTKView(frame: .zero, device: SayrMetalRuntime.shared.device)
        view.colorPixelFormat = .bgra8Unorm
        view.clearColor = MTLClearColor(red: 0, green: 0, blue: 0, alpha: 0)
        view.layer?.isOpaque = false
        view.preferredFramesPerSecond = 60
        view.enableSetNeedsDisplay = false
        view.isPaused = false
        view.delegate = context.coordinator
        context.coordinator.update(focus: normalizedFocus, energy: energy, palette: palette)
        return view
    }

    func updateNSView(_ nsView: MTKView, context: Context) {
        context.coordinator.update(focus: normalizedFocus, energy: energy, palette: palette)
    }

    final class Coordinator: NSObject, MTKViewDelegate {
        private var targetFocus = SIMD2<Float>(0.52, 0.50)
        private var currentFocus = SIMD2<Float>(0.52, 0.50)
        private var targetEnergy: Float = 0.0
        private var currentEnergy: Float = 0.0
        private var isLight: Float = 0.0
        private var deepCol = SIMD4<Float>(0.09, 0.08, 0.12, 1)
        private var accentCol = SIMD4<Float>(0.76, 0.60, 0.34, 1)
        private var pearlCol = SIMD4<Float>(0.96, 0.94, 0.88, 1)
        private var microCol = SIMD4<Float>(0.42, 0.64, 0.88, 1)

        func update(focus: CGPoint, energy: Double, palette: SayrPalette) {
            let fx = Float(max(0.05, min(0.95, focus.x)))
            let fy = Float(max(0.08, min(0.92, focus.y)))
            self.targetFocus = SIMD2<Float>(fx, fy)
            self.targetEnergy = Float(max(0.0, min(1.0, energy)))
            self.isLight = palette.isLight ? 1.0 : 0.0
            self.deepCol = SayrVisualPhysics.rgba(palette.luthier.ebony)
            self.accentCol = SayrVisualPhysics.rgba(palette.brass)
            self.pearlCol = SayrVisualPhysics.rgba(palette.luthier.sadaf)
            self.microCol = SayrVisualPhysics.rgba(palette.accentBlue)
        }

        func mtkView(_ view: MTKView, drawableSizeWillChange size: CGSize) {}

        func draw(in view: MTKView) {
            guard let queue = SayrMetalRuntime.shared.commandQueue,
                  let pipeline = SayrMetalRuntime.shared.dreamMatterPipeline,
                  let rpd = view.currentRenderPassDescriptor,
                  let drawable = view.currentDrawable,
                  let cmd = queue.makeCommandBuffer(),
                  let enc = cmd.makeRenderCommandEncoder(descriptor: rpd) else {
                return
            }

            currentFocus += (targetFocus - currentFocus) * 0.10
            currentEnergy += (targetEnergy - currentEnergy) * 0.14

            let now = Date().timeIntervalSinceReferenceDate
            var uniforms = DreamMatterUniformsSwift(
                time: Float(now.truncatingRemainder(dividingBy: 3600.0)),
                energy: currentEnergy,
                isLight: isLight,
                lightPos: currentFocus,
                deepColor: deepCol,
                accentColor: accentCol,
                pearlColor: pearlCol,
                microColor: microCol
            )

            enc.setRenderPipelineState(pipeline)
            enc.setFragmentBytes(&uniforms, length: MemoryLayout<DreamMatterUniformsSwift>.stride, index: 0)
            enc.drawPrimitives(type: .triangle, vertexStart: 0, vertexCount: 3)
            enc.endEncoding()
            cmd.present(drawable)
            cmd.commit()
        }
    }
}

// MARK: - Fase 4B: Dream Harmonic Field Metal View (SoundBodyAtmosphere + Nodal Interference)

private struct HarmonicFieldUniformsSwift {
    var time: Float
    var energy: Float
    var atmosphereId: Float
    var nodalOverlay: Float
    var lightPos: SIMD2<Float>
    var pad0: SIMD2<Float> = SIMD2<Float>(0, 0)
    var primaryColor: SIMD4<Float>
    var secondaryColor: SIMD4<Float>
    var highlightColor: SIMD4<Float>
    var nodalColor: SIMD4<Float>
}

struct SayrDreamFieldMetalView: NSViewRepresentable {
    var atmosphere: SoundBodyAtmosphere
    var nodalOverlay: Bool
    var normalizedFocus: CGPoint
    var energy: Double
    var palette: SayrPalette

    func makeCoordinator() -> Coordinator {
        Coordinator()
    }

    func makeNSView(context: Context) -> MTKView {
        let view = MTKView(frame: .zero, device: SayrMetalRuntime.shared.device)
        view.colorPixelFormat = .bgra8Unorm
        view.clearColor = MTLClearColor(red: 0, green: 0, blue: 0, alpha: 0)
        view.layer?.isOpaque = false
        view.preferredFramesPerSecond = 60
        view.enableSetNeedsDisplay = false
        view.isPaused = false
        view.delegate = context.coordinator
        context.coordinator.update(atmosphere: atmosphere, nodalOverlay: nodalOverlay, focus: normalizedFocus, energy: energy, palette: palette)
        return view
    }

    func updateNSView(_ nsView: MTKView, context: Context) {
        context.coordinator.update(atmosphere: atmosphere, nodalOverlay: nodalOverlay, focus: normalizedFocus, energy: energy, palette: palette)
    }

    final class Coordinator: NSObject, MTKViewDelegate {
        private var targetFocus = SIMD2<Float>(0.52, 0.50)
        private var currentFocus = SIMD2<Float>(0.52, 0.50)
        private var targetEnergy: Float = 0.0
        private var currentEnergy: Float = 0.0
        private var atmosphereId: Float = 0.0
        private var nodalTarget: Float = 0.0
        private var nodalCurrent: Float = 0.0
        private var primaryCol = SIMD4<Float>(0.09, 0.08, 0.12, 1)
        private var secondaryCol = SIMD4<Float>(0.76, 0.60, 0.34, 1)
        private var highlightCol = SIMD4<Float>(0.96, 0.94, 0.88, 1)
        private var nodalCol = SIMD4<Float>(0.42, 0.64, 0.88, 1)

        func update(atmosphere: SoundBodyAtmosphere, nodalOverlay: Bool, focus: CGPoint, energy: Double, palette: SayrPalette) {
            let fx = Float(max(0.05, min(0.95, focus.x)))
            let fy = Float(max(0.08, min(0.92, focus.y)))
            self.targetFocus = SIMD2<Float>(fx, fy)
            self.targetEnergy = Float(max(0.0, min(1.0, energy)))
            let idx = SoundBodyAtmosphere.allCases.firstIndex(of: atmosphere) ?? 0
            self.atmosphereId = Float(idx)
            self.nodalTarget = nodalOverlay ? 1.0 : 0.0
            switch idx {
            case 1: // Vidro Soprado
                self.primaryCol = SayrVisualPhysics.rgba(palette.accentBlue.opacity(0.85))
                self.secondaryCol = SayrVisualPhysics.rgba(palette.luthier.sadaf)
                self.highlightCol = SIMD4<Float>(0.92, 0.98, 1.0, 1.0)
                self.nodalCol = SayrVisualPhysics.rgba(palette.brass)
            case 2: // Cedro Etéreo
                self.primaryCol = SayrVisualPhysics.rgba(palette.luthier.rootGemDark)
                self.secondaryCol = SayrVisualPhysics.rgba(palette.brass)
                self.highlightCol = SIMD4<Float>(1.0, 0.92, 0.76, 1.0)
                self.nodalCol = SayrVisualPhysics.rgba(palette.luthier.sadaf)
            case 3: // Névoa de Seda
                self.primaryCol = SayrVisualPhysics.rgba(palette.luthier.ebonyLight)
                self.secondaryCol = SayrVisualPhysics.rgba(palette.luthier.sadaf)
                self.highlightCol = SIMD4<Float>(0.99, 0.96, 0.92, 1.0)
                self.nodalCol = SayrVisualPhysics.rgba(palette.micro)
            default: // Obsidiana & Ouro
                self.primaryCol = SayrVisualPhysics.rgba(palette.luthier.ebony)
                self.secondaryCol = SayrVisualPhysics.rgba(palette.brass)
                self.highlightCol = SayrVisualPhysics.rgba(palette.luthier.sadaf)
                self.nodalCol = SayrVisualPhysics.rgba(palette.accentBlue)
            }
        }

        func mtkView(_ view: MTKView, drawableSizeWillChange size: CGSize) {}

        func draw(in view: MTKView) {
            guard let queue = SayrMetalRuntime.shared.commandQueue,
                  let pipeline = SayrMetalRuntime.shared.dreamHarmonicFieldPipeline,
                  let rpd = view.currentRenderPassDescriptor,
                  let drawable = view.currentDrawable,
                  let cmd = queue.makeCommandBuffer(),
                  let enc = cmd.makeRenderCommandEncoder(descriptor: rpd) else {
                return
            }

            currentFocus += (targetFocus - currentFocus) * 0.10
            currentEnergy += (targetEnergy - currentEnergy) * 0.14
            nodalCurrent += (nodalTarget - nodalCurrent) * 0.14

            let now = Date().timeIntervalSinceReferenceDate
            var uniforms = HarmonicFieldUniformsSwift(
                time: Float(now.truncatingRemainder(dividingBy: 3600.0)),
                energy: currentEnergy,
                atmosphereId: atmosphereId,
                nodalOverlay: nodalCurrent,
                lightPos: currentFocus,
                primaryColor: primaryCol,
                secondaryColor: secondaryCol,
                highlightColor: highlightCol,
                nodalColor: nodalCol
            )

            enc.setRenderPipelineState(pipeline)
            enc.setFragmentBytes(&uniforms, length: MemoryLayout<HarmonicFieldUniformsSwift>.stride, index: 0)
            enc.drawPrimitives(type: .triangle, vertexStart: 0, vertexCount: 3)
            enc.endEncoding()
            cmd.present(drawable)
            cmd.commit()
        }
    }
}

// MARK: - Fase 11D: 120 Hz ProMotion GPU Melograph Metal View

private struct ProMotionMelographUniformsSwift {
    var time: Float
    var isLight: Float
    var pitchNormY: Float
    var centLockGlow: Float
    var energy: Float
    var pad0: Float = 0
    var pad1: Float = 0
    var pad2: Float = 0
    var lowColor: SIMD4<Float>
    var midColor: SIMD4<Float>
    var highColor: SIMD4<Float>
    var ribbonColor: SIMD4<Float>
    var lockColor: SIMD4<Float>
}

struct SayrProMotionMelographMetalView: NSViewRepresentable {
    var history: [[Float]]
    var pitchNormY: Double
    var centLockGlow: Double
    var energy: Double
    var preferredFPS: Int
    var palette: SayrPalette

    func makeCoordinator() -> Coordinator {
        Coordinator()
    }

    func makeNSView(context: Context) -> MTKView {
        let view = MTKView(frame: .zero, device: SayrMetalRuntime.shared.device)
        view.colorPixelFormat = .bgra8Unorm
        view.clearColor = MTLClearColor(red: 0, green: 0, blue: 0, alpha: 0)
        view.layer?.isOpaque = false
        view.preferredFramesPerSecond = max(60, min(120, preferredFPS))
        view.enableSetNeedsDisplay = false
        view.isPaused = false
        view.delegate = context.coordinator
        context.coordinator.update(history: history, pitchNormY: pitchNormY, centLockGlow: centLockGlow, energy: energy, palette: palette)
        return view
    }

    func updateNSView(_ nsView: MTKView, context: Context) {
        let targetFPS = max(60, min(120, preferredFPS))
        if nsView.preferredFramesPerSecond != targetFPS {
            nsView.preferredFramesPerSecond = targetFPS
        }
        context.coordinator.update(history: history, pitchNormY: pitchNormY, centLockGlow: centLockGlow, energy: energy, palette: palette)
    }

    final class Coordinator: NSObject, MTKViewDelegate {
        private let texW = 120
        private let texH = 32
        private var texture: MTLTexture?
        private var pixelBuffer: [Float]
        private var isLight: Float = 0.0
        private var targetPitchY: Float = -1.0
        private var currentPitchY: Float = -1.0
        private var targetLock: Float = 0.0
        private var currentLock: Float = 0.0
        private var targetEnergy: Float = 0.0
        private var currentEnergy: Float = 0.0
        private var lowCol = SIMD4<Float>(0.24, 0.56, 0.85, 1)
        private var midCol = SIMD4<Float>(0.85, 0.45, 0.28, 1)
        private var highCol = SIMD4<Float>(0.90, 0.74, 0.36, 1)
        private var ribbonCol = SIMD4<Float>(0.94, 0.78, 0.38, 1)
        private var lockCol = SIMD4<Float>(0.24, 0.82, 0.56, 1)

        override init() {
            self.pixelBuffer = [Float](repeating: 0.0, count: 120 * 32)
            super.init()
            if let dev = SayrMetalRuntime.shared.device {
                let td = MTLTextureDescriptor.texture2DDescriptor(
                    pixelFormat: .r32Float,
                    width: texW,
                    height: texH,
                    mipmapped: false
                )
                td.usage = [.shaderRead]
                self.texture = dev.makeTexture(descriptor: td)
            }
        }

        func update(history: [[Float]], pitchNormY: Double, centLockGlow: Double, energy: Double, palette: SayrPalette) {
            self.isLight = palette.isLight ? 1.0 : 0.0
            self.targetPitchY = Float(pitchNormY)
            self.targetLock = Float(max(0.0, min(1.0, centLockGlow)))
            self.targetEnergy = Float(max(0.0, min(1.0, energy)))
            self.lowCol = SayrVisualPhysics.rgba(palette.accentBlue)
            self.midCol = SayrVisualPhysics.rgba(palette.micro)
            self.highCol = SayrVisualPhysics.rgba(palette.brass)
            self.ribbonCol = SayrVisualPhysics.rgba(palette.brass)
            self.lockCol = SayrVisualPhysics.rgba(palette.statusOk)

            pixelBuffer.withUnsafeMutableBufferPointer { buf in
                buf.initialize(repeating: 0.0)
                let sliceCount = min(texW, history.count)
                let offset = max(0, history.count - sliceCount)
                let xStart = texW - sliceCount
                for s in 0..<sliceCount {
                    let bands = history[offset + s]
                    let bMax = min(texH, bands.count)
                    let x = xStart + s
                    for b in 0..<bMax {
                        buf[b * texW + x] = max(0.0, min(1.0, bands[b]))
                    }
                }
            }
            if let tex = texture {
                pixelBuffer.withUnsafeBytes { raw in
                    guard let base = raw.baseAddress else { return }
                    tex.replace(
                        region: MTLRegionMake2D(0, 0, texW, texH),
                        mipmapLevel: 0,
                        withBytes: base,
                        bytesPerRow: texW * MemoryLayout<Float>.stride
                    )
                }
            }
        }

        func mtkView(_ view: MTKView, drawableSizeWillChange size: CGSize) {}

        func draw(in view: MTKView) {
            guard let queue = SayrMetalRuntime.shared.commandQueue,
                  let pipeline = SayrMetalRuntime.shared.melographProMotionPipeline,
                  let tex = texture,
                  let rpd = view.currentRenderPassDescriptor,
                  let drawable = view.currentDrawable,
                  let cmd = queue.makeCommandBuffer(),
                  let enc = cmd.makeRenderCommandEncoder(descriptor: rpd) else {
                return
            }

            if targetPitchY < 0.0 {
                currentPitchY = -1.0
            } else if currentPitchY < 0.0 {
                currentPitchY = targetPitchY
            } else {
                currentPitchY += (targetPitchY - currentPitchY) * 0.25
            }
            currentLock += (targetLock - currentLock) * 0.20
            currentEnergy += (targetEnergy - currentEnergy) * 0.18

            var uniforms = ProMotionMelographUniformsSwift(
                time: Float(Date().timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: 3600.0)),
                isLight: isLight,
                pitchNormY: currentPitchY,
                centLockGlow: currentLock,
                energy: currentEnergy,
                lowColor: lowCol,
                midColor: midCol,
                highColor: highCol,
                ribbonColor: ribbonCol,
                lockColor: lockCol
            )

            enc.setRenderPipelineState(pipeline)
            enc.setFragmentTexture(tex, index: 0)
            enc.setFragmentBytes(&uniforms, length: MemoryLayout<ProMotionMelographUniformsSwift>.stride, index: 0)
            enc.drawPrimitives(type: .triangle, vertexStart: 0, vertexCount: 3)
            enc.endEncoding()
            cmd.present(drawable)
            cmd.commit()
        }
    }
}

// MARK: - Pedagogical Stage Overlay (Fluxo Sayr, Ajnas & Nós Harmônicos)

struct SayrPedagogicalStageOverlayView: View {
    @ObservedObject var state: StudioState
    var palette: SayrPalette

    var body: some View {
        let showAny = state.showSayrFlowOverlay || state.showAjnasHighlightOverlay || state.showHarmonicNodesOverlay
        if showAny {
            let entity = state.activeEntity
            let steps = entity.steps24
            let sayrPath = steps.prefix(8).map { MicrotonalTheory.pitchClassLabel(forQuarterTone: state.rootQ + $0) }.joined(separator: " → ")
            let lowerJins = steps.prefix(4).map { MicrotonalTheory.pitchClassLabel(forQuarterTone: state.rootQ + $0) }.joined(separator: " · ")
            let upperJins = steps.dropFirst(3).prefix(4).map { MicrotonalTheory.pitchClassLabel(forQuarterTone: state.rootQ + $0) }.joined(separator: " · ")

            VStack(alignment: .leading, spacing: 4) {
                if state.showSayrFlowOverlay {
                    HStack(spacing: 6) {
                        Image(systemName: "point.topleft.down.curvedto.point.bottomright.up")
                            .font(.system(size: 9.5, weight: .bold))
                            .foregroundStyle(palette.brass)
                        Text("FLUXO SAYR:")
                            .font(.system(size: 8.5, weight: .heavy, design: .monospaced))
                            .foregroundStyle(palette.brass)
                        Text(sayrPath)
                            .font(.system(size: 9.5, weight: .semibold, design: .monospaced))
                            .foregroundStyle(palette.ink)
                            .lineLimit(1)
                    }
                }
                if state.showAjnasHighlightOverlay {
                    HStack(spacing: 6) {
                        Image(systemName: "square.stack.3d.up.fill")
                            .font(.system(size: 9.5, weight: .bold))
                            .foregroundStyle(palette.micro)
                        Text("AJNAS:")
                            .font(.system(size: 8.5, weight: .heavy, design: .monospaced))
                            .foregroundStyle(palette.micro)
                        Text("Inferior [\(lowerJins)]  ·  Superior [\(upperJins)]")
                            .font(.system(size: 9.2, weight: .semibold, design: .monospaced))
                            .foregroundStyle(palette.ink)
                            .lineLimit(1)
                    }
                }
                if state.showHarmonicNodesOverlay {
                    HStack(spacing: 6) {
                        Image(systemName: "waveform.path.ecg")
                            .font(.system(size: 9.5, weight: .bold))
                            .foregroundStyle(palette.accentBlue)
                        Text("NÓS HARMÔNICOS:")
                            .font(.system(size: 8.5, weight: .heavy, design: .monospaced))
                            .foregroundStyle(palette.accentBlue)
                        Text("1/2 (8ª · 1200¢) · 1/3 (12ª · 702¢) · 1/4 (15ª) · 1/5 (3ª Pura 386¢)")
                            .font(.system(size: 9.0, weight: .medium, design: .monospaced))
                            .foregroundStyle(palette.ink.opacity(0.92))
                            .lineLimit(1)
                    }
                }
            }
            .padding(.horizontal, 11)
            .padding(.vertical, 6)
            .background(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(palette.panel.opacity(palette.isLight ? 0.84 : 0.72))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .stroke(palette.brass.opacity(0.36), lineWidth: 0.9)
            )
            .padding(.top, 10)
            .padding(.leading, 12)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            .allowsHitTesting(false)
        }
    }
}

// MARK: - Fase 4A: Dream-Matter Shared Instrument Primitives (Neck, Strings & Celestial Gems)

enum SayrDreamLuthierPrimitives {
    /// Dream-matter liquid-obsidian silk sheen, flowing harmonic veins, and cursor-reactive pearlescence over a tapered neck.
    static func drawDreamNeckOverlay(
        ctx: inout GraphicsContext,
        neckPath: Path,
        nutX: CGFloat,
        endX: CGFloat,
        nutTop: CGFloat,
        nutBot: CGFloat,
        endTop: CGFloat,
        endBot: CGFloat,
        hoverVirtual: CGPoint?,
        now: TimeInterval,
        energy: Double,
        palette p: SayrPalette,
        showHarmonicVeins: Bool = false
    ) {
        let luth = p.luthier
        let midY = (nutTop + nutBot + endTop + endBot) * 0.25
        let halfSpan = max(endBot - endTop, nutBot - nutTop) * 0.5
        let breath = 0.5 + 0.5 * sin(now * 1.6)

        ctx.drawLayer { layer in
            layer.clip(to: neckPath)

            // 1. Sculpted cylindrical dream-silk curvature
            layer.fill(
                neckPath,
                with: .linearGradient(
                    Gradient(colors: [
                        Color.white.opacity(0.14),
                        luth.rosetteRing.opacity(0.06 + energy * 0.08),
                        Color.clear,
                        Color.black.opacity(0.28)
                    ]),
                    startPoint: CGPoint(x: nutX, y: endTop),
                    endPoint: CGPoint(x: nutX, y: endBot)
                )
            )

            // 2. Optional subtle outer harmonic light veins (disabled by default; never draws central axis line)
            if showHarmonicVeins {
                let drift = CGFloat(sin(now * 0.55) * 28.0)
                for idx in [0, 2] {
                    let f = CGFloat(idx) - 1.0
                    let y0 = midY + f * halfSpan * 0.56
                    let y1 = midY + f * halfSpan * 0.64
                    var vein = Path()
                    vein.move(to: CGPoint(x: nutX - 10, y: y0))
                    vein.addCurve(
                        to: CGPoint(x: endX + 10, y: y1),
                        control1: CGPoint(x: nutX + (endX - nutX) * 0.34 + drift, y: y0 - 14 * f + CGFloat(cos(now * 0.7 + Double(idx)) * 7)),
                        control2: CGPoint(x: nutX + (endX - nutX) * 0.68 - drift, y: y1 + 12 * f - CGFloat(sin(now * 0.6 + Double(idx)) * 7))
                    )
                    let veinColor = (idx == 0) ? p.brass : p.accentBlue
                    layer.stroke(
                        vein,
                        with: .color(veinColor.opacity(0.08 + energy * 0.10)),
                        lineWidth: 1.15
                    )
                }
            }

            // 3. Cursor-reactive iridescent pearlescent spotlight (or gentle resting drift)
            let spotCenter: CGPoint = {
                if let hp = hoverVirtual, hp.x >= nutX - 30 && hp.x <= endX + 30 {
                    return hp
                }
                let idleX = nutX + (endX - nutX) * CGFloat(0.46 + 0.14 * sin(now * 0.45))
                return CGPoint(x: idleX, y: midY - halfSpan * 0.15)
            }()
            let spotR: CGFloat = 155 + CGFloat(energy) * 48
            let spotRect = CGRect(x: spotCenter.x - spotR, y: spotCenter.y - spotR * 0.72, width: spotR * 2, height: spotR * 1.44)
            layer.fill(
                Path(ellipseIn: spotRect),
                with: .radialGradient(
                    Gradient(colors: [
                        luth.sadaf.opacity(0.18 + energy * 0.12),
                        p.brass.opacity(0.09 + breath * 0.04),
                        p.accentBlue.opacity(0.06),
                        Color.clear
                    ]),
                    center: spotCenter,
                    startRadius: 4,
                    endRadius: spotR
                )
            )
        }

        // Luminous ethereal edge rim along upper neck silhouette
        var topRim = Path()
        topRim.move(to: CGPoint(x: nutX, y: nutTop + 0.6))
        topRim.addLine(to: CGPoint(x: endX, y: endTop + 0.6))
        ctx.stroke(topRim, with: .color(luth.sadaf.opacity(0.32 + energy * 0.22)), lineWidth: 1.1)
    }

    /// Multi-harmonic (n=1,2,3) luminous dream-matter string with dynamic shifting caustic shadow & attack spark burst.
    static func drawDreamMultiHarmonicString(
        ctx: inout GraphicsContext,
        xNut: CGFloat,
        yNut: CGFloat,
        xStart: CGFloat,
        yStart: CGFloat,
        xEnd: CGFloat,
        yEnd: CGFloat,
        xAnchor: CGFloat,
        thickness: CGFloat,
        isBass: Bool,
        baseColor: Color,
        dt: TimeInterval,
        amplitude: Double,
        isSympathetic: Bool,
        visualFreq: Double,
        phaseOffset: Double = 0.0,
        drawNodesAndSparks: Bool = true,
        palette p: SayrPalette
    ) {
        let decay = exp(-dt * (isSympathetic ? 1.55 : 2.25))
        let maxAmp: CGFloat = (isBass ? 8.2 : 5.8) * CGFloat(decay * amplitude)

        // Static segment behind fretted / stopped finger
        if xStart > xNut + 1.0 {
            var staticShadow = Path()
            staticShadow.move(to: CGPoint(x: xNut, y: yNut + 2.2))
            staticShadow.addLine(to: CGPoint(x: xStart, y: yStart + 2.2))
            ctx.stroke(staticShadow, with: .color(Color.black.opacity(0.30)), lineWidth: thickness + 0.5)

            var staticSeg = Path()
            staticSeg.move(to: CGPoint(x: xNut, y: yNut))
            staticSeg.addLine(to: CGPoint(x: xStart, y: yStart))
            ctx.stroke(staticSeg, with: .color(baseColor.opacity(0.84)), lineWidth: thickness)
        }

        let p1 = sin(2.0 * .pi * visualFreq * dt + phaseOffset)
        let p2 = sin(2.0 * .pi * (visualFreq * 1.98) * dt + phaseOffset * 1.4 + 0.7)
        let p3 = sin(2.0 * .pi * (visualFreq * 2.95) * dt + phaseOffset * 1.8 + 1.3)
        let h2Weight = isSympathetic ? 0.34 : 0.22 * exp(-dt * 1.8)
        let h3Weight = isSympathetic ? 0.14 : 0.10 * exp(-dt * 2.6)

        var wavePath = Path()
        var shadowPath = Path()
        let steps = 40
        for s in 0...steps {
            let u = CGFloat(s) / CGFloat(steps)
            let px = xStart + (xAnchor - xStart) * u
            let uNeck = (xEnd > xStart + 1) ? min(1.0, (px - xStart) / (xEnd - xStart)) : 1.0
            let baseY = yStart + (yEnd - yStart) * uNeck
            let m1 = sin(.pi * Double(u)) * p1
            let m2 = sin(2.0 * .pi * Double(u)) * p2 * h2Weight
            let m3 = sin(3.0 * .pi * Double(u)) * p3 * h3Weight
            let dy = CGFloat(m1 + m2 + m3) * maxAmp
            let pt = CGPoint(x: px, y: baseY + dy)
            let shPt = CGPoint(x: px + 1.0, y: baseY + 3.0 + dy * 0.45)
            if s == 0 {
                wavePath.move(to: pt)
                shadowPath.move(to: shPt)
            } else {
                wavePath.addLine(to: pt)
                shadowPath.addLine(to: shPt)
            }
        }

        // Dynamic caustic shadow shifting underneath the vibrating filament
        ctx.stroke(shadowPath, with: .color(Color.black.opacity(0.32 * max(0.35, decay))), lineWidth: thickness + 1.0)

        if isSympathetic {
            ctx.stroke(wavePath, with: .color(p.accentBlue.opacity(0.42 * decay)), lineWidth: thickness + 5.2)
            ctx.stroke(wavePath, with: .color(p.luthier.sadaf.opacity(0.28 * decay)), lineWidth: thickness + 2.0)
            ctx.stroke(wavePath, with: .color(baseColor.opacity(0.95)), lineWidth: thickness)
        } else {
            ctx.stroke(wavePath, with: .color(p.brass.opacity(0.46 * decay)), lineWidth: thickness + 6.0)
            ctx.stroke(wavePath, with: .color(p.luthier.sadaf.opacity(0.34 * decay)), lineWidth: thickness + 2.2)
            ctx.stroke(wavePath, with: .color(baseColor), lineWidth: thickness + 0.35)
            ctx.stroke(wavePath, with: .color(Color.white.opacity(0.75 * decay)), lineWidth: max(0.55, thickness * 0.34))
        }

        // Nodal harmonic starlight glints (2nd & 3rd partials) + delicate pluck spark burst
        if drawNodesAndSparks {
            if decay > 0.16 {
                for nodeU in [0.333, 0.50, 0.667] as [CGFloat] {
                    let nx = xStart + (xAnchor - xStart) * nodeU
                    let uNeck = (xEnd > xStart + 1) ? min(1.0, (nx - xStart) / (xEnd - xStart)) : 1.0
                    let ny = yStart + (yEnd - yStart) * uNeck
                    let nr: CGFloat = nodeU == 0.50 ? 3.8 : 2.6
                    let glintCol = nodeU == 0.50 ? p.brass : p.accentBlue
                    ctx.fill(
                        Path(ellipseIn: CGRect(x: nx - nr * 2.1, y: ny - nr * 2.1, width: nr * 4.2, height: nr * 4.2)),
                        with: .radialGradient(Gradient(colors: [glintCol.opacity(0.55 * decay), Color.clear]), center: CGPoint(x: nx, y: ny), startRadius: 0.4, endRadius: nr * 2.1)
                    )
                    ctx.fill(
                        Path(ellipseIn: CGRect(x: nx - nr * 0.6, y: ny - nr * 0.6, width: nr * 1.2, height: nr * 1.2)),
                        with: .color(Color.white.opacity(0.82 * decay))
                    )
                }
            }

            // Delicate stardust attack spark burst on pluck impact (dt < 0.45s)
            if !isSympathetic && dt >= 0 && dt < 0.45 {
                let t = CGFloat(dt / 0.45)
                let ease = 1.0 - pow(1.0 - t, 3.0)
                let fade = Double(1.0 - t)
                for k in 0..<6 {
                    let ang = (Double(k) / 6.0) * 2.0 * .pi + 0.35
                    let rad = (5.0 + CGFloat(k % 2) * 4.5) + ease * 18.0
                    let sx = xStart + CGFloat(cos(ang)) * rad
                    let sy = yStart + CGFloat(sin(ang)) * rad
                    let sr: CGFloat = (1.9 - t * 1.1)
                    if sr > 0.3 {
                        ctx.fill(
                            Path(ellipseIn: CGRect(x: sx - sr, y: sy - sr, width: sr * 2, height: sr * 2)),
                            with: .color((k % 2 == 0 ? Color(hex: 0xFFF7E2) : p.brass).opacity(fade * 0.85))
                        )
                    }
                }
            }
        }
    }
}
