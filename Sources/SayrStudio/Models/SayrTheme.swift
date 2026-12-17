import SwiftUI

public struct SayrPalette: Identifiable, Hashable {
    public let id: String
    public let name: String
    public let ground: Color
    public let panel: Color
    public let elevated: Color
    public let ink: Color
    public let muted: Color
    public let brass: Color
    public let micro: Color
    public let accentBlue: Color
    public let line: Color

    public static let all: [SayrPalette] = [
        SayrPalette(
            id: "baghdad_night",
            name: "Baghdad Night",
            ground: Color(red: 0.067, green: 0.055, blue: 0.043),
            panel: Color(red: 0.105, green: 0.088, blue: 0.071),
            elevated: Color(red: 0.145, green: 0.122, blue: 0.098),
            ink: Color(red: 0.949, green: 0.918, blue: 0.875),
            muted: Color(red: 0.749, green: 0.702, blue: 0.639),
            brass: Color(red: 0.875, green: 0.722, blue: 0.424),
            micro: Color(red: 0.784, green: 0.639, blue: 0.871),
            accentBlue: Color(red: 0.482, green: 0.722, blue: 0.871),
            line: Color.white.opacity(0.13)
        ),
        SayrPalette(
            id: "andalusia_obsidian",
            name: "Andalusia Obsidian",
            ground: Color(red: 0.045, green: 0.058, blue: 0.078),
            panel: Color(red: 0.078, green: 0.098, blue: 0.132),
            elevated: Color(red: 0.115, green: 0.142, blue: 0.188),
            ink: Color(red: 0.935, green: 0.950, blue: 0.975),
            muted: Color(red: 0.670, green: 0.725, blue: 0.805),
            brass: Color(red: 0.918, green: 0.765, blue: 0.455),
            micro: Color(red: 0.560, green: 0.835, blue: 0.760),
            accentBlue: Color(red: 0.495, green: 0.745, blue: 0.960),
            line: Color.white.opacity(0.14)
        ),
        SayrPalette(
            id: "damascus_cedar",
            name: "Damascus Cedar",
            ground: Color(red: 0.092, green: 0.055, blue: 0.048),
            panel: Color(red: 0.138, green: 0.086, blue: 0.074),
            elevated: Color(red: 0.188, green: 0.118, blue: 0.102),
            ink: Color(red: 0.968, green: 0.922, blue: 0.878),
            muted: Color(red: 0.785, green: 0.680, blue: 0.625),
            brass: Color(red: 0.935, green: 0.685, blue: 0.405),
            micro: Color(red: 0.885, green: 0.590, blue: 0.695),
            accentBlue: Color(red: 0.585, green: 0.785, blue: 0.840),
            line: Color.white.opacity(0.14)
        ),
        SayrPalette(
            id: "istanbul_bosphorus",
            name: "Istanbul Bosphorus",
            ground: Color(red: 0.045, green: 0.078, blue: 0.082),
            panel: Color(red: 0.074, green: 0.122, blue: 0.128),
            elevated: Color(red: 0.108, green: 0.168, blue: 0.176),
            ink: Color(red: 0.925, green: 0.962, blue: 0.955),
            muted: Color(red: 0.665, green: 0.765, blue: 0.755),
            brass: Color(red: 0.895, green: 0.760, blue: 0.450),
            micro: Color(red: 0.745, green: 0.685, blue: 0.925),
            accentBlue: Color(red: 0.440, green: 0.840, blue: 0.820),
            line: Color.white.opacity(0.14)
        ),
        SayrPalette(
            id: "cairo_velvet",
            name: "Cairo Velvet",
            ground: Color(red: 0.078, green: 0.052, blue: 0.095),
            panel: Color(red: 0.118, green: 0.082, blue: 0.145),
            elevated: Color(red: 0.162, green: 0.115, blue: 0.198),
            ink: Color(red: 0.955, green: 0.925, blue: 0.975),
            muted: Color(red: 0.745, green: 0.690, blue: 0.800),
            brass: Color(red: 0.915, green: 0.745, blue: 0.455),
            micro: Color(red: 0.875, green: 0.605, blue: 0.865),
            accentBlue: Color(red: 0.560, green: 0.740, blue: 0.945),
            line: Color.white.opacity(0.14)
        )
    ]

    public static func find(_ id: String) -> SayrPalette {
        all.first { $0.id == id } ?? all[0]
    }
}
