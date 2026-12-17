import SwiftUI

struct SanctuaryHomeView: View {
    @ObservedObject var state: StudioState

    var body: some View {
        let p = state.palette
        let arch = state.architecture
        let hw = state.audioHardware

        GeometryReader { geo in
            let w = geo.size.width
            let colCount = w >= 1100 ? 5 : (w >= 760 ? 3 : 2)
            let cols = Array(repeating: GridItem(.flexible(), spacing: 14), count: colCount)

            ScrollView {
                VStack(spacing: 24) {
                    VStack(spacing: 10) {
                        HStack(spacing: 8) {
                            Text("SAYR AUDIO LABS · LUTHIERIA DIGITAL & ACÚSTICA MICROTONAL")
                                .font(.system(size: 10, weight: .bold))
                                .tracking(1.8)
                                .foregroundStyle(p.brass)
                        }

                        Text("Sayr Studio")
                            .font(.system(size: 34, weight: .semibold, design: .serif))
                            .tracking(arch.titleTracking)
                            .foregroundStyle(p.ink)

                        Text("Suíte nativa em SwiftUI, Metal 60fps e SayrDSP Core (C++20 + Accelerate vDSP) com 16 paletas WCAG, 4 arquiteturas e 14 dossiês interativos.")
                            .font(.system(size: 13))
                            .foregroundStyle(p.muted)
                            .multilineTextAlignment(.center)
                            .frame(maxWidth: 640)

                        HStack(spacing: 10) {
                            statusPill(icon: "cpu", text: "SayrDSP C++20 · vDSP IR", color: p.brass, palette: p)
                            statusPill(icon: "waveform", text: String(format: "%.1f kHz · %.1f ms", hw.sampleRate / 1000.0, hw.latencyMs), color: p.micro, palette: p)
                            statusPill(icon: "music.note", text: "Maqam \(state.currentMaqam.name) (\(state.currentRoot.label))", color: p.accentBlue, palette: p)
                        }
                        .padding(.top, 2)
                    }
                    .padding(.top, 18)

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
                                    .background(Capsule().fill(p.panel.opacity(0.92)))
                                    .overlay(Capsule().stroke(p.lineStrong, lineWidth: 1))
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }

                    // Quick Triggers: Study Dossiers + Theme Gallery
                    HStack(spacing: 12) {
                        Button {
                            state.studyDrawerOpen = true
                        } label: {
                            Label("Explorar 14 Dossiês de Estudo (⌘J)", systemImage: "book.closed.fill")
                                .font(.system(size: 12, weight: .semibold))
                                .padding(.horizontal, 15)
                                .padding(.vertical, 9)
                                .background(RoundedRectangle(cornerRadius: arch.cardRadius).fill(p.elevated))
                                .overlay(RoundedRectangle(cornerRadius: arch.cardRadius).stroke(p.accentBlue.opacity(0.45), lineWidth: 1))
                                .foregroundStyle(p.ink)
                        }
                        .buttonStyle(.plain)

                        Button {
                            state.themeGalleryOpen = true
                        } label: {
                            Label("Galeria de 16 Paletas & 4 Arquiteturas (⌘⇧T)", systemImage: "paintpalette.fill")
                                .font(.system(size: 12, weight: .semibold))
                                .padding(.horizontal, 15)
                                .padding(.vertical, 9)
                                .background(RoundedRectangle(cornerRadius: arch.cardRadius).fill(p.elevated))
                                .overlay(RoundedRectangle(cornerRadius: arch.cardRadius).stroke(p.brass.opacity(0.45), lineWidth: 1))
                                .foregroundStyle(p.ink)
                        }
                        .buttonStyle(.plain)
                    }
                    .padding(.bottom, 18)
                }
                .padding(.horizontal, 26)
                .padding(.vertical, 16)
                .frame(minHeight: geo.size.height)
            }
        }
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
        .background(Capsule().fill(p.panel.opacity(0.90)))
        .overlay(Capsule().stroke(color.opacity(0.40), lineWidth: 1))
    }

    private func studioCard(_ portal: PortalKind, palette p: SayrPalette, arch: SayrArchitecture) -> some View {
        let r = arch.cardRadius
        return VStack(spacing: 11) {
            HStack {
                Text(portal.numeral)
                    .font(.system(size: 10.5, weight: .bold, design: .monospaced))
                    .foregroundStyle(p.brass)
                Spacer()
                Image(systemName: portal.sfSymbol)
                    .font(.system(size: 15, weight: .medium))
                    .foregroundStyle(p.brass)
            }

            VStack(alignment: .leading, spacing: 5) {
                Text(portal.title)
                    .font(.system(size: 16, weight: .semibold, design: .serif))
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
                .background(RoundedRectangle(cornerRadius: arch.controlRadius == 999 ? 16 : arch.controlRadius).fill(p.brass))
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
                .background(RoundedRectangle(cornerRadius: arch.controlRadius == 999 ? 16 : arch.controlRadius).fill(p.elevated))
                .overlay(RoundedRectangle(cornerRadius: arch.controlRadius == 999 ? 16 : arch.controlRadius).stroke(p.line, lineWidth: 1))
                .foregroundStyle(p.ink)
                .buttonStyle(.plain)
            }
            .padding(.top, 2)
        }
        .padding(16)
        .frame(maxWidth: .infinity)
        .background(RoundedRectangle(cornerRadius: r).fill(p.panel.opacity(0.92)))
        .overlay(RoundedRectangle(cornerRadius: r).stroke(p.lineStrong, lineWidth: 1))
        .shadow(color: p.stageShadow.opacity(0.45), radius: 12, y: 5)
        .onTapGesture {
            state.enterPortal(portal)
        }
    }
}
