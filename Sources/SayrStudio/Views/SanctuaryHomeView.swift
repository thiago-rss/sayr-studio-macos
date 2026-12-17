import SwiftUI

struct SanctuaryHomeView: View {
    @ObservedObject var state: StudioState

    var body: some View {
        let p = state.palette
        let arch = state.architecture

        GeometryReader { geo in
            let w = geo.size.width
            let colCount = w >= 1100 ? 5 : (w >= 760 ? 3 : 2)
            let cols = Array(repeating: GridItem(.flexible(), spacing: 14), count: colCount)

            ScrollView {
                VStack(spacing: 22) {
                    VStack(spacing: 8) {
                        TimelineView(.animation(minimumInterval: 1.0 / 30.0)) { tl in
                            let angle = (tl.date.timeIntervalSinceReferenceDate * 8.5).truncatingRemainder(dividingBy: 360.0)
                            ZStack {
                                Circle()
                                    .stroke(p.brass.opacity(0.48), style: StrokeStyle(lineWidth: 1.2, dash: [4, 4]))
                                    .frame(width: 72, height: 72)
                                Circle()
                                    .stroke(p.micro.opacity(0.45), lineWidth: 1)
                                    .frame(width: 52, height: 52)
                                Circle()
                                    .stroke(p.brass.opacity(0.8), lineWidth: 1.3)
                                    .frame(width: 30, height: 30)
                                Circle()
                                    .fill(p.brass)
                                    .frame(width: 6, height: 6)
                            }
                            .rotationEffect(.degrees(angle))
                        }

                        Text("SAYR AUDIO LABS · ATELIÊ ACÚSTICO & ALTA LUTHIERIA DIGITAL")
                            .font(.system(size: 10, weight: .bold))
                            .tracking(2.0)
                            .foregroundStyle(p.brass)

                        Text("Sayr Studio")
                            .font(.system(size: 32, weight: .semibold, design: .serif))
                            .tracking(arch.titleTracking)
                            .foregroundStyle(p.ink)

                        Text("Instrumentário nativo em SwiftUI, Metal 60fps e CoreAudio 24-TET com 16 paletas WCAG, 4 arquiteturas e dossiês interativos.")
                            .font(.system(size: 13))
                            .foregroundStyle(p.muted)
                            .multilineTextAlignment(.center)
                            .frame(maxWidth: 620)
                    }
                    .padding(.top, 12)

                    LazyVGrid(columns: cols, spacing: 14) {
                        ForEach(PortalKind.allCases) { portal in
                            portalCard(portal, palette: p, arch: arch)
                        }
                    }

                    // 4 One-Click Mirror Rituals
                    VStack(spacing: 10) {
                        Text("RITUAIS EM ESPELHO · 1 CLIQUE")
                            .font(.system(size: 10, weight: .bold))
                            .tracking(1.8)
                            .foregroundStyle(p.muted)

                        HStack(spacing: 10) {
                            ForEach(MirrorRitual.presets) { ritual in
                                Button {
                                    state.launchRitual(ritual)
                                } label: {
                                    HStack(spacing: 6) {
                                        Text(ritual.code)
                                            .font(.system(size: 10, weight: .bold, design: .monospaced))
                                            .foregroundStyle(p.micro)
                                        Text(ritual.title)
                                            .font(.system(size: 12, weight: .semibold))
                                            .foregroundStyle(p.ink)
                                    }
                                    .padding(.horizontal, 14)
                                    .padding(.vertical, 8)
                                    .background(Capsule().fill(p.panel.opacity(0.88)))
                                    .overlay(Capsule().stroke(p.micro.opacity(0.38), lineWidth: 1))
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }

                    // Quick Curatorial Triggers: 16 Themes + 14 Interactive Study Dossiers
                    HStack(spacing: 12) {
                        Button {
                            state.studyDrawerOpen = true
                        } label: {
                            Label("Explorar 14 Dossiês de Estudo (⌘J)", systemImage: "book.closed.fill")
                                .font(.system(size: 12, weight: .semibold))
                                .padding(.horizontal, 14)
                                .padding(.vertical, 8)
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
                                .padding(.horizontal, 14)
                                .padding(.vertical, 8)
                                .background(RoundedRectangle(cornerRadius: arch.cardRadius).fill(p.elevated))
                                .overlay(RoundedRectangle(cornerRadius: arch.cardRadius).stroke(p.brass.opacity(0.45), lineWidth: 1))
                                .foregroundStyle(p.ink)
                        }
                        .buttonStyle(.plain)
                    }
                    .padding(.bottom, 16)
                }
                .padding(.horizontal, 24)
                .padding(.vertical, 16)
                .frame(minHeight: geo.size.height)
            }
        }
    }

    private func portalCard(_ portal: PortalKind, palette p: SayrPalette, arch: SayrArchitecture) -> some View {
        let topR: CGFloat = arch == .monolith ? 6 : (arch == .faceted ? 14 : 42)
        let botR: CGFloat = arch.cardRadius

        return VStack(spacing: 10) {
            Text(portal.numeral)
                .font(.system(size: 11, weight: .bold, design: .serif))
                .tracking(2.0)
                .foregroundStyle(p.brass)

            ZStack {
                Circle()
                    .fill(p.brass.opacity(0.14))
                    .frame(width: 46, height: 46)
                Circle()
                    .stroke(p.brass.opacity(0.55), lineWidth: 1)
                    .frame(width: 46, height: 46)
                Image(systemName: portal.sfSymbol)
                    .font(.system(size: 19, weight: .medium))
                    .foregroundStyle(p.brass)
            }

            Text(portal.title)
                .font(.system(size: 15.5, weight: .semibold, design: .serif))
                .foregroundStyle(p.ink)
                .multilineTextAlignment(.center)

            Text(portal.subtitle)
                .font(.system(size: 11.5))
                .foregroundStyle(p.muted)
                .multilineTextAlignment(.center)
                .lineLimit(3)
                .frame(minHeight: 42)

            HStack(spacing: 6) {
                Button("Entrar") {
                    state.enterPortal(portal)
                }
                .font(.system(size: 11.5, weight: .bold))
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(RoundedRectangle(cornerRadius: arch.controlRadius == 999 ? 16 : arch.controlRadius).fill(p.brass))
                .foregroundStyle(p.ground)
                .buttonStyle(.plain)

                Button("Espelho") {
                    let primary = state.activePortal == portal ? (portal == .oud ? .melograph : .oud) : state.activePortal
                    state.activePortal = primary
                    state.mirrorPortal = portal
                    state.mirrorOpen = true
                    state.inSanctuary = false
                }
                .font(.system(size: 11.5, weight: .semibold))
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .background(RoundedRectangle(cornerRadius: arch.controlRadius == 999 ? 16 : arch.controlRadius).fill(p.elevated))
                .overlay(RoundedRectangle(cornerRadius: arch.controlRadius == 999 ? 16 : arch.controlRadius).stroke(p.line, lineWidth: 1))
                .foregroundStyle(p.ink)
                .buttonStyle(.plain)
            }
            .padding(.top, 4)
        }
        .padding(.vertical, 18)
        .padding(.horizontal, 14)
        .frame(maxWidth: .infinity)
        .background(
            UnevenRoundedRectangle(
                topLeadingRadius: topR,
                bottomLeadingRadius: botR,
                bottomTrailingRadius: botR,
                topTrailingRadius: topR
            )
            .fill(p.panel.opacity(0.88))
        )
        .overlay(
            UnevenRoundedRectangle(
                topLeadingRadius: topR,
                bottomLeadingRadius: botR,
                bottomTrailingRadius: botR,
                topTrailingRadius: topR
            )
            .stroke(p.brass.opacity(0.32), lineWidth: 1)
        )
        .onTapGesture {
            state.enterPortal(portal)
        }
    }
}
