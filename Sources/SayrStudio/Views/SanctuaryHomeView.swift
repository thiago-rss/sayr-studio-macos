import SwiftUI

private final class HomeUIState: ObservableObject {
    @Published var hoveredPortal: PortalKind? = nil
}

struct SanctuaryHomeView: View {
    @ObservedObject var state: StudioState
    @StateObject private var ui = HomeUIState()

    var body: some View {
        let p = state.palette
        let arch = state.architecture
        let hw = state.audioHardware

        GeometryReader { geo in
            let w = geo.size.width
            let colCount = w >= 1100 ? 5 : (w >= 760 ? 3 : 2)
            let cols = Array(repeating: GridItem(.flexible(), spacing: 14), count: colCount)

            ScrollView {
                VStack(spacing: 22) {
                    // Hero Stage Well (1:1 .portal-hero with floating astrolabe rosette & brass purfling crown)
                    VStack(spacing: 12) {
                        SayrBrandMedallionView(palette: p, size: 54, animateFloat: true)

                        Text("SAYR AUDIO LABS · LUTHIERIA DIGITAL & ACÚSTICA MICROTONAL")
                            .font(.system(size: 10, weight: .bold))
                            .tracking(1.8)
                            .foregroundStyle(p.brass)

                        Text("Sayr Studio")
                            .font(.system(size: 36, weight: .semibold, design: arch.headingDesign))
                            .tracking(arch.titleTracking)
                            .foregroundStyle(p.ink)

                        Text("Suíte nativa em SwiftUI, Metal 60fps e SayrDSP Core (C++20 + Accelerate vDSP) com 16 paletas WCAG, 16 formas abstratas de instrumentos, menu central de 4 seletores e 14 dossiês interativos.")
                            .font(.system(size: 13))
                            .foregroundStyle(p.muted)
                            .multilineTextAlignment(.center)
                            .frame(maxWidth: 660)

                        HStack(spacing: 8) {
                            statusPill(icon: "cpu", text: "SayrDSP C++20 · \(state.customIRTaps)t IR", color: p.brass, palette: p)
                            statusPill(icon: "waveform", text: String(format: "%.1f kHz · %.1f ms", hw.sampleRate / 1000.0, hw.latencyMs), color: p.micro, palette: p)
                            statusPill(icon: "music.note", text: "Maqam \(state.currentMaqam.name) (\(state.currentRoot.label))", color: p.accentBlue, palette: p)
                            statusPill(icon: "paintpalette", text: "\(p.name) · \(arch.label) · \(p.material.labelPt)", color: p.statusOk, palette: p)
                        }
                        .padding(.top, 2)
                    }
                    .padding(.vertical, 24)
                    .padding(.horizontal, 24)
                    .frame(maxWidth: .infinity)
                    .sayrStageWell(palette: p, arch: arch)

                    // 5 Studio Cards (1:1 .portal-studio-card with top purfling inlay & architecture geometry)
                    LazyVGrid(columns: cols, spacing: 14) {
                        ForEach(PortalKind.allCases) { portal in
                            studioCard(portal, palette: p, arch: arch)
                        }
                    }

                    // 4 One-Click Split-Screen Presets
                    VStack(spacing: 10) {
                        Text("FLUXOS EM TELA DIVIDIDA · 1 CLIQUE")
                            .font(.system(size: 10, weight: .bold))
                            .tracking(1.6)
                            .foregroundStyle(p.muted)

                        HStack(spacing: 10) {
                            ForEach(MirrorRitual.presets) { preset in
                                Button {
                                    state.launchRitual(preset)
                                } label: {
                                    HStack(spacing: 6) {
                                        Text(preset.code)
                                            .font(.system(size: 10, weight: .bold, design: .monospaced))
                                            .foregroundStyle(p.micro)
                                        Text(preset.title)
                                            .font(.system(size: 12, weight: .semibold))
                                            .foregroundStyle(p.ink)
                                    }
                                    .padding(.horizontal, 14)
                                    .padding(.vertical, 8)
                                    .background(RoundedRectangle(cornerRadius: arch.controlRadius == 999 ? 20 : arch.controlRadius).fill(p.panel.opacity(0.92)))
                                    .overlay(RoundedRectangle(cornerRadius: arch.controlRadius == 999 ? 20 : arch.controlRadius).stroke(p.brass.opacity(0.38), lineWidth: 1))
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }

                    // Quick Triggers: Study Dossiers + Theme Gallery + Mixer + PDF Export
                    HStack(spacing: 10) {
                        quickActionBtn(title: "14 Dossiês de Estudo (⌘J)", icon: "book.closed.fill", accent: p.accentBlue, palette: p, arch: arch) {
                            state.studyDrawerOpen = true
                        }
                        quickActionBtn(title: "16 Paletas & 4 Arquiteturas (⌘⇧T)", icon: "paintpalette.fill", accent: p.brass, palette: p, arch: arch) {
                            state.themeGalleryOpen = true
                        }
                        quickActionBtn(title: "Mixer, EQ & IR Externo (⌘⇧X)", icon: "slider.vertical.3", accent: p.statusOk, palette: p, arch: arch) {
                            state.mixerSheetOpen = true
                        }
                        quickActionBtn(title: "Folha PDF Vetorial (⌘⇧E)", icon: "doc.richtext", accent: p.micro, palette: p, arch: arch) {
                            state.exportVectorPDFPanel()
                        }
                    }
                    .padding(.bottom, 16)
                }
                .padding(.horizontal, 26)
                .padding(.vertical, 18)
                .frame(minHeight: geo.size.height)
            }
        }
    }

    private func quickActionBtn(title: String, icon: String, accent: Color, palette p: SayrPalette, arch: SayrArchitecture, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Label(title, systemImage: icon)
                .font(.system(size: 11.5, weight: .semibold))
                .padding(.horizontal, 13)
                .padding(.vertical, 9)
                .foregroundStyle(p.ink)
                .sayrCardSurface(palette: p, arch: arch, highlighted: false, showPurfling: false)
                .overlay(alignment: .bottom) {
                    Rectangle().fill(accent.opacity(0.55)).frame(height: 1.5).padding(.horizontal, 14)
                }
        }
        .buttonStyle(.plain)
    }

    private func statusPill(icon: String, text: String, color: Color, palette p: SayrPalette) -> some View {
        HStack(spacing: 5) {
            Image(systemName: icon)
                .font(.system(size: 10, weight: .semibold))
                .foregroundStyle(color)
            Text(text)
                .font(.system(size: 10.5, weight: .semibold, design: .monospaced))
                .foregroundStyle(p.ink)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 4)
        .background(Capsule().fill(p.ground.opacity(0.65)))
        .overlay(Capsule().stroke(color.opacity(0.45), lineWidth: 1))
    }

    private func studioCard(_ portal: PortalKind, palette p: SayrPalette, arch: SayrArchitecture) -> some View {
        let isHovered = ui.hoveredPortal == portal
        let btnR: CGFloat = arch.controlRadius == 999 ? 16 : arch.controlRadius

        return VStack(spacing: 11) {
            HStack {
                Text(portal.numeral)
                    .font(.system(size: 10.5, weight: .bold, design: .monospaced))
                    .foregroundStyle(p.brass)
                Spacer()
                Image(systemName: portal.sfSymbol)
                    .font(.system(size: 14, weight: .medium))
                    .foregroundStyle(p.brass)
                    .frame(width: 30, height: 30)
                    .background(Circle().fill(p.ground.opacity(0.55)))
                    .overlay(Circle().stroke(p.brass.opacity(0.50), lineWidth: 1))
                    .shadow(color: p.brass.opacity(isHovered ? 0.42 : 0.18), radius: 8)
            }

            VStack(alignment: .leading, spacing: 5) {
                Text(portal.title)
                    .font(.system(size: 16, weight: .semibold, design: arch.headingDesign))
                    .foregroundStyle(p.ink)
                    .frame(maxWidth: .infinity, alignment: .leading)

                Text(portal.subtitle)
                    .font(.system(size: 11.5))
                    .foregroundStyle(p.muted)
                    .lineLimit(3)
                    .frame(maxWidth: .infinity, minHeight: 46, alignment: .topLeading)
            }

            HStack(spacing: 6) {
                Button("Abrir") {
                    state.enterPortal(portal)
                }
                .font(.system(size: 11.5, weight: .bold))
                .frame(maxWidth: .infinity)
                .padding(.vertical, 6)
                .background(RoundedRectangle(cornerRadius: btnR).fill(p.brass))
                .foregroundStyle(p.ground)
                .buttonStyle(.plain)

                Button("Dividir") {
                    let primary = state.activePortal == portal ? (portal == .oud ? .melograph : .oud) : state.activePortal
                    state.activePortal = primary
                    state.mirrorPortal = portal
                    state.mirrorOpen = true
                    state.inSanctuary = false
                }
                .font(.system(size: 11.5, weight: .semibold))
                .padding(.horizontal, 11)
                .padding(.vertical, 6)
                .background(RoundedRectangle(cornerRadius: btnR).fill(p.elevated))
                .overlay(RoundedRectangle(cornerRadius: btnR).stroke(p.line, lineWidth: 1))
                .foregroundStyle(p.ink)
                .buttonStyle(.plain)
            }
            .padding(.top, 2)
        }
        .padding(16)
        .frame(maxWidth: .infinity)
        .sayrCardSurface(palette: p, arch: arch, highlighted: isHovered, showPurfling: true)
        .offset(y: isHovered ? -2 : 0)
        .animation(.easeOut(duration: 0.18), value: isHovered)
        .onHover { hovering in ui.hoveredPortal = hovering ? portal : nil }
        .onTapGesture {
            state.enterPortal(portal)
        }
    }
}
