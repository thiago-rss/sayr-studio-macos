import Foundation

// MARK: - Luthier String Tension Engine (1:1 Port of Web FretLab tensionEngine.js)
// Physics: T_lbs = UW * (2 * L_in * f_Hz)^2 / g   (g = 386.0886 in/s²)

public enum LuthierStringMaterial: String, CaseIterable, Identifiable, Codable {
    case nickelPlated = "nickel_plated"
    case pureNickel = "pure_nickel"
    case stainless = "stainless"
    case bronzeHybrid = "bronze_hybrid"

    public var id: String { rawValue }

    public var label: String {
        switch self {
        case .nickelPlated: return "Aço Niquelado (Padrão)"
        case .pureNickel: return "Níquel Puro (Vintage)"
        case .stainless: return "Aço Inox (Brilhante)"
        case .bronzeHybrid: return "Bronze 80/20 (Acústico)"
        }
    }

    public var woundMultiplier: Double {
        switch self {
        case .nickelPlated: return 1.000
        case .pureNickel: return 1.035
        case .stainless: return 0.985
        case .bronzeHybrid: return 1.045
        }
    }
}

public struct LuthierScalePreset: Identifiable, Hashable {
    public let id: String
    public let label: String
    public let trebleIn: Double
    public let bassIn: Double
    public let isMultiScale: Bool
}

public struct LuthierGaugePack: Identifiable, Hashable {
    public let id: String
    public let label: String
    public let stringCount: Int
    /// Gauges in inches, ordered treble-to-bass (index 0 = 1ª corda aguda)
    public let gauges: [Double]
}

public enum LuthierFeelBand: String, CaseIterable {
    case floppy = "Frouxa"
    case light = "Leve"
    case balanced = "Equilibrada"
    case firm = "Firme"
    case tight = "Tensa"

    public var advice: String {
        switch self {
        case .floppy: return "Risco de trastejamento e desafinação no ataque"
        case .light: return "Bends fáceis, toque macio"
        case .balanced: return "Zona ideal de conforto e estabilidade"
        case .firm: return "Ataque definido e bom sustento em graves"
        case .tight: return "Alta tensão — avalie calibre menor ou escala mais curta"
        }
    }
}

public struct LuthierStringResult: Identifiable {
    public let id: Int
    public let stringNumber: Int // 1 = aguda .. N = grave
    public let noteLabel: String
    public let freqHz: Double
    public let gaugeIn: Double
    public let isWound: Bool
    public let scaleIn: Double
    public let tensionLbs: Double
    public let tensionKg: Double
    public let feel: LuthierFeelBand
}

public struct LuthierSetupAnalysis {
    public let strings: [LuthierStringResult]
    public let totalLbs: Double
    public let totalKg: Double
    public let avgLbs: Double
    public let minLbs: Double
    public let maxLbs: Double
    public let spreadLbs: Double
    public let balanceScore: Int
    public let overallFeel: LuthierFeelBand
}

public enum LuthierTrussRodSeverity: String {
    case minimal = "Mínimo"
    case slight = "Leve"
    case significant = "Significativo"
}

public struct LuthierComparisonDelta {
    public let perStringDeltaLbs: [Double]
    public let totalDeltaLbs: Double
    public let totalDeltaKg: Double
    public let avgDeltaLbs: Double
    public let balanceDelta: Int
    public let trussSeverity: LuthierTrussRodSeverity
    public let trussGuidance: String
}

public enum LuthierTensionEngine {
    public static let gravityInS2: Double = 386.0886
    public static let lbsToKg: Double = 0.45359237
    public static let inToMm: Double = 25.4
    public static let plainSteelK: Double = 0.22274

    public static let scalePresets: [LuthierScalePreset] = [
        LuthierScalePreset(id: "24.0", label: "24.0\" (Jaguar / Mustang)", trebleIn: 24.0, bassIn: 24.0, isMultiScale: false),
        LuthierScalePreset(id: "24.75", label: "24.75\" (Les Paul / SG)", trebleIn: 24.75, bassIn: 24.75, isMultiScale: false),
        LuthierScalePreset(id: "25.0", label: "25.0\" (PRS)", trebleIn: 25.0, bassIn: 25.0, isMultiScale: false),
        LuthierScalePreset(id: "25.5", label: "25.5\" (Strat / Superstrat)", trebleIn: 25.5, bassIn: 25.5, isMultiScale: false),
        LuthierScalePreset(id: "26.5", label: "26.5\" (7-Cordas Padrão)", trebleIn: 26.5, bassIn: 26.5, isMultiScale: false),
        LuthierScalePreset(id: "27.0", label: "27.0\" (Barítono)", trebleIn: 27.0, bassIn: 27.0, isMultiScale: false),
        LuthierScalePreset(id: "28.0", label: "28.0\" (8-Cordas / Barítono Longo)", trebleIn: 28.0, bassIn: 28.0, isMultiScale: false),
        LuthierScalePreset(id: "30.0", label: "30.0\" (Bass VI)", trebleIn: 30.0, bassIn: 30.0, isMultiScale: false),
        LuthierScalePreset(id: "ms_255_265", label: "Multi-Scale 25.5\" – 26.5\"", trebleIn: 25.5, bassIn: 26.5, isMultiScale: true),
        LuthierScalePreset(id: "ms_255_270", label: "Multi-Scale 25.5\" – 27.0\"", trebleIn: 25.5, bassIn: 27.0, isMultiScale: true),
        LuthierScalePreset(id: "ms_255_280", label: "Multi-Scale 25.5\" – 28.0\"", trebleIn: 25.5, bassIn: 28.0, isMultiScale: true)
    ]

    public static let commercialGauges: [Double] = [
        0.008, 0.0085, 0.009, 0.0095, 0.010, 0.0105, 0.011, 0.0115, 0.012, 0.013, 0.0135, 0.014, 0.015, 0.016, 0.017,
        0.018, 0.019, 0.020, 0.021, 0.022, 0.024, 0.026, 0.028, 0.030, 0.032, 0.034, 0.036, 0.038, 0.040, 0.042,
        0.044, 0.046, 0.048, 0.050, 0.052, 0.054, 0.056, 0.058, 0.059, 0.060, 0.062, 0.064, 0.066, 0.068, 0.070,
        0.072, 0.074, 0.076, 0.080, 0.084, 0.090
    ]

    public static let gaugePacks: [LuthierGaugePack] = [
        // 6-String (8 packs)
        LuthierGaugePack(id: "6_09_42", label: ".009 – .042 (Super Light)", stringCount: 6, gauges: [0.009, 0.011, 0.016, 0.024, 0.032, 0.042]),
        LuthierGaugePack(id: "6_09_46", label: ".009 – .046 (Hybrid)", stringCount: 6, gauges: [0.009, 0.011, 0.016, 0.026, 0.036, 0.046]),
        LuthierGaugePack(id: "6_10_46", label: ".010 – .046 (Regular Light)", stringCount: 6, gauges: [0.010, 0.013, 0.017, 0.026, 0.036, 0.046]),
        LuthierGaugePack(id: "6_10_52", label: ".010 – .052 (Light Top / Heavy Bottom)", stringCount: 6, gauges: [0.010, 0.013, 0.017, 0.030, 0.042, 0.052]),
        LuthierGaugePack(id: "6_11_49", label: ".011 – .049 (Medium)", stringCount: 6, gauges: [0.011, 0.014, 0.018, 0.028, 0.038, 0.049]),
        LuthierGaugePack(id: "6_11_54", label: ".011 – .054 (Beefy / Drop C)", stringCount: 6, gauges: [0.011, 0.015, 0.022, 0.030, 0.042, 0.054]),
        LuthierGaugePack(id: "6_12_56", label: ".012 – .056 (Heavy / C Standard)", stringCount: 6, gauges: [0.012, 0.016, 0.024, 0.032, 0.044, 0.056]),
        LuthierGaugePack(id: "6_13_62", label: ".013 – .062 (Baritone / B Standard)", stringCount: 6, gauges: [0.013, 0.017, 0.026, 0.036, 0.046, 0.062]),
        // 7-String (4 packs)
        LuthierGaugePack(id: "7_09_54", label: ".009 – .054 (7c Super Light)", stringCount: 7, gauges: [0.009, 0.011, 0.016, 0.024, 0.032, 0.042, 0.054]),
        LuthierGaugePack(id: "7_10_59", label: ".010 – .059 (7c Regular)", stringCount: 7, gauges: [0.010, 0.013, 0.017, 0.026, 0.036, 0.046, 0.059]),
        LuthierGaugePack(id: "7_10_62", label: ".010 – .062 (7c Drop A)", stringCount: 7, gauges: [0.010, 0.013, 0.017, 0.026, 0.036, 0.046, 0.062]),
        LuthierGaugePack(id: "7_11_64", label: ".011 – .064 (7c Heavy)", stringCount: 7, gauges: [0.011, 0.014, 0.018, 0.028, 0.038, 0.050, 0.064]),
        // 8-String (4 packs)
        LuthierGaugePack(id: "8_09_74", label: ".009 – .074 (8c Light)", stringCount: 8, gauges: [0.009, 0.011, 0.016, 0.024, 0.032, 0.042, 0.054, 0.074]),
        LuthierGaugePack(id: "8_10_74", label: ".010 – .074 (8c Regular)", stringCount: 8, gauges: [0.010, 0.013, 0.017, 0.026, 0.036, 0.046, 0.059, 0.074]),
        LuthierGaugePack(id: "8_10_80", label: ".010 – .080 (8c Drop E)", stringCount: 8, gauges: [0.010, 0.013, 0.017, 0.026, 0.036, 0.046, 0.060, 0.080]),
        LuthierGaugePack(id: "8_11_84", label: ".011 – .084 (8c Heavy)", stringCount: 8, gauges: [0.011, 0.014, 0.018, 0.028, 0.038, 0.050, 0.064, 0.084])
    ]

    /// Calibrated 35-point Nickel-Plated Steel Wound Unit-Weight table (lb/in) from Web tensionEngine.js
    private static let woundUWTable: [(gauge: Double, uw: Double)] = [
        (0.017, 0.0000555), (0.018, 0.0000607), (0.019, 0.0000668), (0.020, 0.0000733),
        (0.021, 0.0000800), (0.022, 0.0000880), (0.024, 0.0001053), (0.026, 0.0001233),
        (0.028, 0.0001432), (0.030, 0.0001638), (0.032, 0.0001875), (0.034, 0.0002116),
        (0.036, 0.0002371), (0.038, 0.0002636), (0.040, 0.0002930), (0.042, 0.0003217),
        (0.044, 0.0003534), (0.046, 0.0003857), (0.048, 0.0004210), (0.049, 0.0004385),
        (0.050, 0.0004565), (0.052, 0.0004930), (0.054, 0.0005318), (0.056, 0.0005720),
        (0.058, 0.0006140), (0.059, 0.0006345), (0.060, 0.0006560), (0.062, 0.0007000),
        (0.064, 0.0007450), (0.068, 0.0008400), (0.070, 0.0008880), (0.074, 0.0009900),
        (0.080, 0.0011420), (0.084, 0.0012380), (0.090, 0.0013880)
    ]

    public static func packs(forStringCount count: Int) -> [LuthierGaugePack] {
        gaugePacks.filter { $0.stringCount == count }
    }

    public static func defaultPack(forStringCount count: Int) -> LuthierGaugePack {
        let fallback = LuthierGaugePack(id: "6_10_46_fallback", label: ".010–.046 Padrão", stringCount: 6, gauges: [0.010, 0.013, 0.017, 0.026, 0.036, 0.046])
        switch count {
        case 8: return gaugePacks.first { $0.id == "8_10_74" } ?? gaugePacks.last ?? fallback
        case 7: return gaugePacks.first { $0.id == "7_10_59" } ?? gaugePacks.first ?? fallback
        default: return gaugePacks.first { $0.id == "6_10_46" } ?? gaugePacks.first ?? fallback
        }
    }

    public static func unitWeightLbPerIn(gaugeIn: Double, isWound: Bool, material: LuthierStringMaterial) -> Double {
        let g = max(0.007, gaugeIn)
        if !isWound {
            return plainSteelK * g * g
        }
        let mult = material.woundMultiplier
        guard let first = woundUWTable.first, let last = woundUWTable.last else {
            return plainSteelK * g * g * 0.85 * mult
        }
        if g <= first.gauge {
            let ratio = g / first.gauge
            return first.uw * ratio * ratio * mult
        }
        if g >= last.gauge {
            let ratio = g / last.gauge
            return last.uw * ratio * ratio * mult
        }
        for i in 0..<(woundUWTable.count - 1) {
            let a = woundUWTable[i]
            let b = woundUWTable[i + 1]
            if g >= a.gauge && g <= b.gauge {
                let t = (g - a.gauge) / max(0.00001, b.gauge - a.gauge)
                let baseUW = a.uw + (b.uw - a.uw) * t
                return baseUW * mult
            }
        }
        return last.uw * mult
    }

    public static func scaleLengthIn(forStringIndex idx: Int, totalStrings: Int, preset: LuthierScalePreset) -> Double {
        guard totalStrings > 1 else { return preset.trebleIn }
        let t = Double(idx) / Double(totalStrings - 1)
        return preset.trebleIn + (preset.bassIn - preset.trebleIn) * t
    }

    public static func tensionLbs(freqHz: Double, scaleIn: Double, gaugeIn: Double, isWound: Bool, material: LuthierStringMaterial) -> Double {
        let uw = unitWeightLbPerIn(gaugeIn: gaugeIn, isWound: isWound, material: material)
        let term = 2.0 * scaleIn * freqHz
        return (uw * term * term) / gravityInS2
    }

    public static func classifyFeel(tensionLbs: Double) -> LuthierFeelBand {
        if tensionLbs < 11.2 { return .floppy }
        if tensionLbs < 14.5 { return .light }
        if tensionLbs <= 19.8 { return .balanced }
        if tensionLbs <= 23.8 { return .firm }
        return .tight
    }

    public static func analyzeSetup(
        tuning: InstrumentTuning,
        gauges: [Double],
        scalePreset: LuthierScalePreset,
        material: LuthierStringMaterial,
        woundThresholdIndex: Int = 3,
        a4Hz: Double = 440.0
    ) -> LuthierSetupAnalysis {
        let n = tuning.openQuarterTones.count
        var results: [LuthierStringResult] = []
        results.reserveCapacity(n)

        for i in 0..<n {
            let openQ = tuning.openQuarterTones[i]
            let freq = MicrotonalTheory.frequencyHz(forQuarterTone: Double(openQ), rootQ: 0, temperament: .tet24, a4Hz: a4Hz)
            let gauge = i < gauges.count ? gauges[i] : 0.010
            let isWound = (i >= woundThresholdIndex) || gauge >= 0.020
            let scaleIn = scaleLengthIn(forStringIndex: i, totalStrings: n, preset: scalePreset)
            let lbs = tensionLbs(freqHz: freq, scaleIn: scaleIn, gaugeIn: gauge, isWound: isWound, material: material)
            results.append(LuthierStringResult(
                id: i,
                stringNumber: i + 1,
                noteLabel: MicrotonalTheory.noteLabel(forQuarterTone: openQ),
                freqHz: freq,
                gaugeIn: gauge,
                isWound: isWound,
                scaleIn: scaleIn,
                tensionLbs: lbs,
                tensionKg: lbs * lbsToKg,
                feel: classifyFeel(tensionLbs: lbs)
            ))
        }

        let totalLbs = results.reduce(0.0) { $0 + $1.tensionLbs }
        let avgLbs = n > 0 ? totalLbs / Double(n) : 0.0
        let minLbs = results.map(\.tensionLbs).min() ?? 0.0
        let maxLbs = results.map(\.tensionLbs).max() ?? 0.0
        let spread = maxLbs - minLbs
        let rawBalance = 100.0 - (spread / max(0.01, avgLbs)) * 95.0
        let balanceScore = max(0, min(100, Int(round(rawBalance))))

        return LuthierSetupAnalysis(
            strings: results,
            totalLbs: totalLbs,
            totalKg: totalLbs * lbsToKg,
            avgLbs: avgLbs,
            minLbs: minLbs,
            maxLbs: maxLbs,
            spreadLbs: spread,
            balanceScore: balanceScore,
            overallFeel: classifyFeel(tensionLbs: avgLbs)
        )
    }

    public static func recommendBalancedGauges(
        tuning: InstrumentTuning,
        scalePreset: LuthierScalePreset,
        material: LuthierStringMaterial,
        targetLbs: Double = 16.5,
        bassBiasLbs: Double = 1.4,
        woundThresholdIndex: Int = 3,
        a4Hz: Double = 440.0
    ) -> [Double] {
        let n = tuning.openQuarterTones.count
        var recommended: [Double] = []
        recommended.reserveCapacity(n)

        for i in 0..<n {
            let openQ = tuning.openQuarterTones[i]
            let freq = MicrotonalTheory.frequencyHz(forQuarterTone: Double(openQ), rootQ: 0, temperament: .tet24, a4Hz: a4Hz)
            let isWound = i >= woundThresholdIndex
            let scaleIn = scaleLengthIn(forStringIndex: i, totalStrings: n, preset: scalePreset)
            let frac = n > 1 ? Double(i) / Double(n - 1) : 0.0
            let goalLbs = targetLbs + (isWound ? bassBiasLbs * frac : 0.0)

            var bestG = commercialGauges[0]
            var bestErr = Double.greatestFiniteMagnitude
            for g in commercialGauges {
                if !isWound && g > 0.020 { continue }
                if isWound && g < 0.017 { continue }
                let lbs = tensionLbs(freqHz: freq, scaleIn: scaleIn, gaugeIn: g, isWound: isWound, material: material)
                let err = abs(lbs - goalLbs)
                if err < bestErr {
                    bestErr = err
                    bestG = g
                }
            }
            recommended.append(bestG)
        }
        return recommended
    }

    public static func classifyTrussRodDelta(deltaLbs: Double) -> (LuthierTrussRodSeverity, String) {
        let absDelta = abs(deltaLbs)
        if absDelta < 7.5 {
            return (.minimal, "Variação pequena (\(String(format: "%+.1f", deltaLbs)) lbs). Normalmente dispensa ajuste no tensor.")
        } else if absDelta < 18.0 {
            let dir = deltaLbs > 0 ? "apertar levemente (sentido horário)" : "afrouxar levemente (anti-horário)"
            return (.slight, "Variação moderada (\(String(format: "%+.1f", deltaLbs)) lbs). Recomenda-se conferir o relevo do braço e \(dir) 1/8 de volta.")
        } else {
            let dir = deltaLbs > 0 ? "apertar" : "afrouxar"
            return (.significant, "Variação expressiva (\(String(format: "%+.1f", deltaLbs)) lbs). Ajuste o tensor (\(dir) em incrementos de 1/4 de volta), verifique oitavas e altura da ponte.")
        }
    }

    public static func compareSetups(_ a: LuthierSetupAnalysis, _ b: LuthierSetupAnalysis) -> LuthierComparisonDelta {
        let count = min(a.strings.count, b.strings.count)
        let perString = (0..<count).map { b.strings[$0].tensionLbs - a.strings[$0].tensionLbs }
        let totalDelta = b.totalLbs - a.totalLbs
        let (sev, guidance) = classifyTrussRodDelta(deltaLbs: totalDelta)
        return LuthierComparisonDelta(
            perStringDeltaLbs: perString,
            totalDeltaLbs: totalDelta,
            totalDeltaKg: totalDelta * lbsToKg,
            avgDeltaLbs: b.avgLbs - a.avgLbs,
            balanceDelta: b.balanceScore - a.balanceScore,
            trussSeverity: sev,
            trussGuidance: guidance
        )
    }

    public static func formatGauge(_ gaugeIn: Double) -> String {
        let thousandths = gaugeIn * 1000.0
        if abs(thousandths - round(thousandths)) > 0.05 {
            return String(format: ".%04.1f", thousandths)
        }
        return String(format: ".%03.0f", thousandths)
    }
}
