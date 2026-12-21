#include <metal_stdlib>
using namespace metal;

struct SayrVertexOut {
    float4 position [[position]];
    float2 uv;
};

// Fullscreen triangle (3 vertices, zero vertex buffer overhead)
vertex SayrVertexOut sayrFullscreenVertex(uint vid [[vertex_id]]) {
    float2 positions[3] = {
        float2(-1.0, -1.0),
        float2( 3.0, -1.0),
        float2(-1.0,  3.0)
    };
    SayrVertexOut out;
    out.position = float4(positions[vid], 0.0, 1.0);
    out.uv = positions[vid] * 0.5 + 0.5;
    return out;
}

// MARK: - Fase 2: Reactive Drum-Head Membrane Shader (Roda do Iqa')

struct IqaMembraneUniforms {
    float time;
    float hitAge;      // seconds since last Dum/Tak/Ka hit
    float riqqAge;     // seconds since last Riqq shimmer
    float hitKind;     // 0 = Dum, 1 = Tak, 2 = Ka, 3 = Rest
    float fillGlow;    // 0..1 Auto-Fill anticipation glow
    float isLight;     // 1.0 if light theme, 0.0 if dark
    float pad0;
    float pad1;
    float4 baseColor;
    float4 rimColor;
    float4 dumColor;
    float4 takColor;
    float4 kaColor;
    float4 riqqColor;
};

static float sayrHash21(float2 p) {
    p = fract(p * float2(123.34, 456.21));
    p += dot(p, p + 45.32);
    return fract(p.x * p.y);
}

static float sayrValueNoise(float2 p) {
    float2 i = floor(p);
    float2 f = fract(p);
    float2 u = f * f * (3.0 - 2.0 * f);
    float a = sayrHash21(i);
    float b = sayrHash21(i + float2(1.0, 0.0));
    float c = sayrHash21(i + float2(0.0, 1.0));
    float d = sayrHash21(i + float2(1.0, 1.0));
    return mix(mix(a, b, u.x), mix(c, d, u.x), u.y);
}

fragment float4 iqaMembraneFragment(
    SayrVertexOut in [[stage_in]],
    constant IqaMembraneUniforms &u [[buffer(0)]]
) {
    // Centered disk coordinates [-1, 1]
    float2 p = in.uv * 2.0 - 1.0;
    float r = length(p);
    if (r > 1.0) {
        return float4(0.0);
    }

    float edgeAlpha = smoothstep(1.0, 0.94, r);
    float angle = atan2(p.y, p.x);

    // Subtle organic parchment / goatskin membrane micro-grain
    float grain = sayrValueNoise(p * 11.0 + float2(3.1, 7.4)) * 0.65
                + sayrValueNoise(p * 27.0) * 0.35;
    float radialDome = 1.0 - r * r * 0.36;

    // Base warm membrane shading with top-left directional luthiery highlight
    float2 lightDir = normalize(float2(-0.55, 0.65));
    float specSpot = pow(max(0.0, 1.0 - length(p - lightDir * 0.38)), 2.8);
    float3 col = mix(u.baseColor.rgb * 0.78, u.baseColor.rgb * 1.12, radialDome);
    col += (grain - 0.5) * (u.isLight > 0.5 ? 0.045 : 0.055);
    col += u.rimColor.rgb * specSpot * (u.isLight > 0.5 ? 0.14 : 0.18);

    // Drum-head standing wave physics (Dum = deep center dome, Tak = crisp rim ring, Ka = radial spark)
    float age = max(0.0, u.hitAge);
    if (age < 1.15 && u.hitKind < 2.5) {
        float env = exp(-age * (u.hitKind < 0.5 ? 3.8 : 6.2));
        if (u.hitKind < 0.5) {
            // DUM: low-frequency center-outward radial wave (J0-like)
            float wave = sin(r * 14.0 - age * 26.0) * exp(-r * 1.35);
            float crest = smoothstep(0.08, 0.85, wave * 0.5 + 0.5);
            float coreBloom = exp(-r * r * 3.2) * env;
            col = mix(col, u.dumColor.rgb, env * (0.28 * crest + 0.34 * coreBloom));
            col += u.dumColor.rgb * pow(max(0.0, wave), 2.0) * env * 0.38;
        } else if (u.hitKind < 1.5) {
            // TAK: crisp inward rim-mode ring + harmonic overtone
            float rimDist = abs(r - (0.86 - age * 0.55));
            float ring = exp(-rimDist * rimDist * 55.0) * env;
            float rimGlow = smoothstep(0.58, 0.96, r) * env * 0.42;
            float ripple = sin((1.0 - r) * 24.0 - age * 38.0) * 0.5 + 0.5;
            col = mix(col, u.takColor.rgb, clamp(ring * 0.65 + rimGlow * ripple, 0.0, 0.78));
            col += float3(1.0, 0.98, 0.94) * ring * 0.22;
        } else {
            // KA: crisp 4-fold azimuthal ornament spark
            float starWave = pow(max(0.0, cos(angle * 4.0 + age * 8.0)), 4.0);
            float band = exp(-pow(r - (0.35 + age * 0.9), 2.0) * 32.0);
            float spark = (0.45 + 0.55 * starWave) * band * env;
            col += u.kaColor.rgb * spark * 0.72;
        }
    }

    // Riqq metallic jingle shimmer along the outer collar
    float rAge = max(0.0, u.riqqAge);
    if (rAge < 0.75) {
        float rEnv = exp(-rAge * 5.8);
        float jingles = pow(max(0.0, sin(angle * 10.0 + u.time * 18.0)), 6.0);
        float collar = smoothstep(0.68, 0.94, r) * smoothstep(1.0, 0.92, r);
        col += u.riqqColor.rgb * collar * (0.35 + 0.65 * jingles) * rEnv * 0.75;
    }

    // Auto-Fill anticipation aura (final 2 steps of every 4th cycle)
    if (u.fillGlow > 0.01) {
        float pulse = 0.55 + 0.45 * sin(u.time * 12.0);
        float rimBand = smoothstep(0.55, 0.96, r);
        col += u.kaColor.rgb * rimBand * u.fillGlow * pulse * 0.42;
    }

    // Subtle brass bevel vignette at disk boundary
    float rimBevel = smoothstep(0.84, 0.98, r);
    col = mix(col, u.rimColor.rgb * 0.85, rimBevel * 0.32);

    return float4(col, edgeAlpha * 0.96);
}

// MARK: - Fase 3: Fluid GPU Harmonic Spectrogram Shader (Melograph)

struct SpectrogramUniforms {
    float time;
    float isLight;
    float intensity;
    float pad0;
    float4 lowColor;
    float4 midColor;
    float4 highColor;
    float4 coreColor;
};

fragment float4 melographSpectrogramFragment(
    SayrVertexOut in [[stage_in]],
    texture2d<float, access::sample> specTex [[texture(0)]],
    constant SpectrogramUniforms &u [[buffer(0)]]
) {
    constexpr sampler linSampler(coord::normalized, address::clamp_to_edge, filter::linear);

    // Smooth 5-tap soft bilinear gather for fluid watercolor-like harmonic ribbons
    float2 uv = float2(in.uv.x, 1.0 - in.uv.y);
    float2 texel = float2(1.0 / 120.0, 1.0 / 32.0);

    float c0 = specTex.sample(linSampler, uv).r;
    float cL = specTex.sample(linSampler, uv - float2(texel.x * 0.8, 0.0)).r;
    float cR = specTex.sample(linSampler, uv + float2(texel.x * 0.8, 0.0)).r;
    float cD = specTex.sample(linSampler, uv - float2(0.0, texel.y * 0.6)).r;
    float cU = specTex.sample(linSampler, uv + float2(0.0, texel.y * 0.6)).r;

    float mag = clamp(c0 * 0.52 + (cL + cR) * 0.14 + (cD + cU) * 0.10, 0.0, 1.0);
    // Gentle perceptual gamma lift
    float energy = pow(mag, 0.78) * u.intensity;

    if (energy < 0.018) {
        return float4(0.0);
    }

    // Multi-stop luthiery harmonic gradient: sapphire/cobalt -> saffron/micro -> burnished brass -> incandescent ivory
    float3 col;
    if (energy < 0.35) {
        col = mix(u.lowColor.rgb * 0.55, u.lowColor.rgb, energy / 0.35);
    } else if (energy < 0.68) {
        col = mix(u.lowColor.rgb, u.midColor.rgb, (energy - 0.35) / 0.33);
    } else if (energy < 0.90) {
        col = mix(u.midColor.rgb, u.highColor.rgb, (energy - 0.68) / 0.22);
    } else {
        col = mix(u.highColor.rgb, u.coreColor.rgb, (energy - 0.90) / 0.10);
    }

    // Subtle edge feathering so the spectrogram blends seamlessly into the optical sanctuary
    float edgeX = smoothstep(0.0, 0.04, in.uv.x) * smoothstep(1.0, 0.96, in.uv.x);
    float edgeY = smoothstep(0.0, 0.06, in.uv.y) * smoothstep(1.0, 0.94, in.uv.y);
    float alpha = clamp(energy * (u.isLight > 0.5 ? 0.34 : 0.44), 0.0, 0.52) * edgeX * edgeY;

    return float4(col, alpha);
}

// MARK: - Fase 4A: Dream-Matter Ethereal Nebula & Iridescent Silk Shader

struct DreamMatterUniforms {
    float time;
    float energy;      // 0..1 audio RMS + string resonance breathing
    float isLight;     // 1.0 light theme, 0.0 dark theme
    float pad0;
    float2 lightPos;   // normalized [0..1] cursor / harmonic spotlight
    float2 pad1;
    float4 deepColor;
    float4 accentColor;
    float4 pearlColor;
    float4 microColor;
};

static float sayrFbm(float2 p) {
    float v = 0.0;
    float a = 0.52;
    float2x2 rot = float2x2(0.80, -0.60, 0.60, 0.80);
    for (int i = 0; i < 4; i++) {
        v += a * sayrValueNoise(p);
        p = rot * p * 2.02 + float2(1.7, 3.1);
        a *= 0.50;
    }
    return v;
}

fragment float4 dreamMatterFragment(
    SayrVertexOut in [[stage_in]],
    constant DreamMatterUniforms &u [[buffer(0)]]
) {
    float2 uv = in.uv;
    float2 centered = (uv - 0.5) * float2(1.92, 2.08);
    float dist = length(centered);
    if (dist > 1.05) {
        return float4(0.0);
    }

    float auraMask = smoothstep(1.02, 0.24, dist);
    float t = u.time * 0.14;
    float e = clamp(u.energy, 0.0, 1.0);

    // Two-stage domain-warped liquid silk currents
    float2 p = uv * float2(3.2, 2.2);
    float2 q = float2(
        sayrFbm(p + float2(t * 0.8, -t * 0.4)),
        sayrFbm(p + float2(4.2 - t * 0.5, 2.7 + t * 0.6))
    );
    float2 r = float2(
        sayrFbm(p + 1.85 * q + float2(1.4, 6.2) + t * 0.35),
        sayrFbm(p + 1.85 * q + float2(5.1, 2.4) - t * 0.28)
    );
    float silk = sayrFbm(p + 1.65 * r);

    // Iridescent pearlescent caustic following cursor / active focus
    float2 lp = float2(u.lightPos.x, 1.0 - u.lightPos.y);
    float dLight = length((uv - lp) * float2(1.35, 1.0));
    float pearlSpot = exp(-dLight * dLight * 5.8);
    float iridPhase = sin(silk * 9.0 + dLight * 6.5 - u.time * 0.7) * 0.5 + 0.5;

    // Harmonic silk bands
    float vein = pow(clamp(1.0 - abs(silk - 0.52) * 3.8, 0.0, 1.0), 2.2);
    float breath = 0.75 + 0.25 * sin(u.time * 1.35) + e * 0.65;

    float3 col = mix(u.deepColor.rgb, u.accentColor.rgb, clamp(silk * 0.58 + vein * 0.32, 0.0, 1.0));
    col = mix(col, u.microColor.rgb, clamp(q.x * vein * 0.42 + e * 0.16, 0.0, 0.65));
    col += mix(u.pearlColor.rgb, u.accentColor.rgb, iridPhase) * pearlSpot * (0.28 + 0.24 * breath);
    col += u.pearlColor.rgb * vein * (0.14 + 0.16 * e);

    float baseAlpha = u.isLight > 0.5 ? 0.22 : 0.34;
    float alpha = auraMask * clamp(baseAlpha + pearlSpot * 0.16 + e * 0.14, 0.0, 0.56);
    return float4(col, alpha);
}

// MARK: - Fase 5: Dream Harmonic Field & Atmosphere Material Shader

struct HarmonicFieldUniforms {
    float time;
    float energy;         // 0..1 audio RMS & resonance energy
    float atmosphereId;   // 0=Obsidiana&Ouro, 1=VidroSoprado, 2=CedroEtereo, 3=NevoaDeSeda
    float nodalOverlay;   // 0..1 harmonic nodal interference lines
    float2 lightPos;      // normalized [0..1] focal light / cursor
    float2 pad0;
    float4 primaryColor;
    float4 secondaryColor;
    float4 highlightColor;
    float4 nodalColor;
};

fragment float4 dreamHarmonicFieldFragment(
    SayrVertexOut in [[stage_in]],
    constant HarmonicFieldUniforms &u [[buffer(0)]]
) {
    float2 uv = in.uv;
    float2 centered = (uv - 0.5) * float2(1.9, 2.05);
    float r = length(centered);
    if (r > 1.08) {
        return float4(0.0);
    }

    float mask = smoothstep(1.06, 0.20, r);
    float t = u.time * 0.18;
    float e = clamp(u.energy, 0.0, 1.0);

    // Chladni-inspired harmonic nodal interference field modulated by atmosphere
    float freqA = (u.atmosphereId < 0.5) ? 5.0 : (u.atmosphereId < 1.5 ? 7.0 : (u.atmosphereId < 2.5 ? 4.0 : 6.0));
    float freqB = (u.atmosphereId < 0.5) ? 3.0 : (u.atmosphereId < 1.5 ? 5.0 : (u.atmosphereId < 2.5 ? 6.0 : 4.0));
    float2 c = (uv - 0.5) * 3.14159265;
    float chladni = cos(freqA * c.x + t * 0.6) * cos(freqB * c.y - t * 0.4)
                  - cos(freqB * c.x - t * 0.5) * cos(freqA * c.y + t * 0.35);
    float nodalLine = exp(-abs(chladni) * (10.0 - e * 3.2));

    // Organic turbulence tailored to atmosphere material
    float warpScale = (u.atmosphereId > 2.5) ? 2.4 : 3.6;
    float field = sayrFbm(uv * warpScale + float2(t * 0.55, -t * 0.35));
    float caustic = pow(clamp(1.0 - abs(field - 0.50) * 3.2, 0.0, 1.0), 2.4);

    // Cursor / risha specular caustic
    float2 lp = float2(u.lightPos.x, 1.0 - u.lightPos.y);
    float dLight = length((uv - lp) * float2(1.3, 1.0));
    float spot = exp(-dLight * dLight * 5.2);

    float3 col = mix(u.primaryColor.rgb, u.secondaryColor.rgb, clamp(field * 0.65 + caustic * 0.35, 0.0, 1.0));
    col += u.highlightColor.rgb * (spot * (0.28 + 0.25 * e) + caustic * (0.14 + 0.16 * e));
    col += u.nodalColor.rgb * nodalLine * clamp(u.nodalOverlay, 0.0, 1.0) * (0.32 + 0.38 * e);

    float alpha = mask * clamp(0.24 + spot * 0.18 + e * 0.16 + nodalLine * u.nodalOverlay * 0.14, 0.0, 0.62);
    return float4(col, alpha);
}

// MARK: - Fase 11D: 120 Hz ProMotion GPU Melograph (Spectrogram + Crisp Pitch Ribbon + Cent-Lock Glow)

struct ProMotionMelographUniforms {
    float time;
    float isLight;
    float pitchNormY;     // normalized [0..1] pitch trace height (negative if silent)
    float centLockGlow;   // 0..1 emerald intonation lock-in glow
    float energy;         // 0..1 audio RMS
    float pad0;
    float pad1;
    float pad2;
    float4 lowColor;
    float4 midColor;
    float4 highColor;
    float4 ribbonColor;
    float4 lockColor;
};

fragment float4 melographProMotionFragment(
    SayrVertexOut in [[stage_in]],
    texture2d<float, access::sample> specTex [[texture(0)]],
    constant ProMotionMelographUniforms &u [[buffer(0)]]
) {
    constexpr sampler linSampler(coord::normalized, address::clamp_to_edge, filter::linear);
    float2 uv = float2(in.uv.x, 1.0 - in.uv.y);

    float mag = specTex.sample(linSampler, uv).r;
    float specE = pow(clamp(mag, 0.0, 1.0), 0.76) * (0.92 + u.energy * 0.35);
    float3 col = float3(0.0);
    float alpha = 0.0;

    if (specE > 0.015) {
        if (specE < 0.40) {
            col = mix(u.lowColor.rgb * 0.5, u.lowColor.rgb, specE / 0.40);
        } else if (specE < 0.75) {
            col = mix(u.lowColor.rgb, u.midColor.rgb, (specE - 0.40) / 0.35);
        } else {
            col = mix(u.midColor.rgb, u.highColor.rgb, (specE - 0.75) / 0.25);
        }
        alpha = clamp(specE * (u.isLight > 0.5 ? 0.32 : 0.46), 0.0, 0.54);
    }

    float gridPhase = fract(in.uv.y * 12.0);
    float gridLine = smoothstep(0.035, 0.0, min(gridPhase, 1.0 - gridPhase));
    col += u.highColor.rgb * gridLine * 0.08;
    alpha = max(alpha, gridLine * 0.08);

    if (u.pitchNormY >= 0.0 && u.pitchNormY <= 1.0) {
        float yTrace = u.pitchNormY + sin(in.uv.x * 16.0 - u.time * 4.5) * 0.008 * u.energy;
        float dy = abs(in.uv.y - yTrace);
        float ribbonCore = exp(-dy * dy * 4200.0);
        float ribbonHalo = exp(-dy * dy * 380.0) * 0.55;
        float rightFade = smoothstep(0.05, 0.88, in.uv.x);
        float3 traceCol = mix(u.ribbonColor.rgb, u.lockColor.rgb, clamp(u.centLockGlow, 0.0, 1.0));
        col += traceCol * (ribbonCore * 1.15 + ribbonHalo) * rightFade;
        alpha = clamp(alpha + (ribbonCore * 0.92 + ribbonHalo * 0.45) * rightFade, 0.0, 0.96);

        float dHead = length((in.uv - float2(0.94, u.pitchNormY)) * float2(1.0, 0.55));
        float headGlow = exp(-dHead * dHead * 240.0);
        col += mix(float3(1.0, 0.98, 0.92), u.lockColor.rgb, u.centLockGlow * 0.75) * headGlow;
        alpha = clamp(alpha + headGlow * 0.85, 0.0, 1.0);
    }

    float edgeX = smoothstep(0.0, 0.025, in.uv.x) * smoothstep(1.0, 0.975, in.uv.x);
    float edgeY = smoothstep(0.0, 0.04, in.uv.y) * smoothstep(1.0, 0.96, in.uv.y);
    return float4(col, alpha * edgeX * edgeY);
}
