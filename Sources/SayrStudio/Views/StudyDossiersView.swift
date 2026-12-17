import SwiftUI

struct StudyDossiersView: View {
    @ObservedObject var state: StudioState

    var body: some View {
        let p = state.palette
        let arch = state.architecture
        let dossier = state.selectedDossier

        ZStack {
            Color.black.opacity(p.isLight ? 0.34 : 0.62)
                .ignoresSafeArea()
                .onTapGesture { state.studyDrawerOpen = false }

            VStack(spacing: 0) {
                // Header Bar
                HStack(alignment: .center, spacing: 12) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("DOSSIÊS DE ESTUDO INTERATIVOS · 24-TET")
                            .font(.system(size: 10, weight: .bold))
                            .tracking(1.6)
                            .foregroundStyle(p.brass)
                        Text("Biblioteca Curatorial de Maqam, Ajnas, Iqa'at & Fusão")
                            .font(.system(size: 19, weight: .semibold, design: .serif))
                            .foregroundStyle(p.ink)
                    }

                    Spacer()

                    Button("Ouvir Jins Atual") {
                        state.playSayrPreview()
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.small)

                    Button("Fechar (⌘J)") {
                        state.studyDrawerOpen = false
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.small)
                }
                .padding(.horizontal, 20)
                .padding(.vertical, 14)
                .background(p.elevated.opacity(0.92))
                .overlay(alignment: .bottom) {
                    Rectangle().fill(p.line).frame(height: 1)
                }

                // Chapter Filter Pills
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 6) {
                        ForEach(StudyDossierLibrary.chapters, id: \.self) { chap in
                            let active = state.studyChapterFilter == chap
                            Button {
                                state.studyChapterFilter = chap
                                if let first = state.filteredDossiers.first,
                                   !state.filteredDossiers.contains(where: { $0.id == state.selectedDossierId }) {
                                    state.selectedDossierId = first.id
                                }
                            } label: {
                                Text(chap)
                                    .font(.system(size: 11, weight: active ? .bold : .medium))
                                    .padding(.horizontal, 11)
                                    .padding(.vertical, 5)
                                    .background(Capsule().fill(active ? p.brass : p.elevated))
                                    .overlay(Capsule().stroke(active ? p.brass : p.line, lineWidth: 1))
                                    .foregroundStyle(active ? p.ground : p.ink)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.horizontal, 20)
                    .padding(.vertical, 10)
                }
                .background(p.panel.opacity(0.95))
                .overlay(alignment: .bottom) {
                    Rectangle().fill(p.line).frame(height: 1)
                }

                // Split Master-Detail Body
                HStack(spacing: 0) {
                    // Left Dossier Index
                    ScrollView {
                        VStack(alignment: .leading, spacing: 6) {
                            ForEach(state.filteredDossiers) { item in
                                let selected = item.id == dossier.id
                                Button {
                                    state.selectedDossierId = item.id
                                } label: {
                                    VStack(alignment: .leading, spacing: 3) {
                                        Text(item.chapter.uppercased())
                                            .font(.system(size: 8.5, weight: .bold, design: .monospaced))
                                            .foregroundStyle(selected ? p.brass : p.muted)
                                        Text(item.title)
                                            .font(.system(size: 12.5, weight: .semibold, design: .serif))
                                            .foregroundStyle(p.ink)
                                            .lineLimit(2)
                                        Text(item.subtitle)
                                            .font(.system(size: 10.5))
                                            .foregroundStyle(p.muted)
                                            .lineLimit(2)
                                    }
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    .padding(10)
                                    .background(
                                        RoundedRectangle(cornerRadius: arch.cardRadius)
                                            .fill(selected ? p.brass.opacity(0.16) : p.elevated.opacity(0.65))
                                    )
                                    .overlay(
                                        RoundedRectangle(cornerRadius: arch.cardRadius)
                                            .stroke(selected ? p.brass.opacity(0.75) : p.line, lineWidth: 1)
                                    )
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        .padding(12)
                    }
                    .frame(width: 285)
                    .background(p.ground.opacity(0.55))
                    .overlay(alignment: .trailing) {
                        Rectangle().fill(p.line).frame(width: 1)
                    }

                    // Right Editorial Reading Pane
                    ScrollView {
                        VStack(alignment: .leading, spacing: 14) {
                            VStack(alignment: .leading, spacing: 6) {
                                Text(dossier.chapter.uppercased())
                                    .font(.system(size: 10, weight: .bold))
                                    .tracking(1.4)
                                    .foregroundStyle(p.brass)

                                Text(dossier.title)
                                    .font(.system(size: 24, weight: .semibold, design: .serif))
                                    .foregroundStyle(p.ink)

                                Text(dossier.subtitle)
                                    .font(.system(size: 13.5, design: .serif))
                                    .foregroundStyle(p.muted)
                            }

                            // Tags
                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack(spacing: 6) {
                                    ForEach(dossier.tags, id: \.self) { tag in
                                        Text(tag)
                                            .font(.system(size: 10.5, weight: .semibold, design: .monospaced))
                                            .foregroundStyle(p.brass)
                                            .padding(.horizontal, 9)
                                            .padding(.vertical, 4)
                                            .background(Capsule().fill(p.brass.opacity(0.14)))
                                            .overlay(Capsule().stroke(p.brass.opacity(0.35), lineWidth: 0.9))
                                    }
                                }
                            }

                            // Primary Interactive CTA
                            HStack(spacing: 10) {
                                Button {
                                    state.applyDossier(dossier, playPreview: true)
                                } label: {
                                    Label("Aplicar ao Estúdio + Ouvir Jins", systemImage: "play.circle.fill")
                                        .font(.system(size: 12.5, weight: .bold))
                                        .padding(.horizontal, 14)
                                        .padding(.vertical, 8)
                                        .background(RoundedRectangle(cornerRadius: arch.controlRadius == 999 ? 20 : arch.controlRadius).fill(p.brass))
                                        .foregroundStyle(p.ground)
                                }
                                .buttonStyle(.plain)

                                Button {
                                    state.applyDossier(dossier, playPreview: false)
                                } label: {
                                    Text("Apenas Carregar Preset")
                                        .font(.system(size: 12, weight: .semibold))
                                        .padding(.horizontal, 12)
                                        .padding(.vertical, 8)
                                        .background(RoundedRectangle(cornerRadius: arch.controlRadius == 999 ? 20 : arch.controlRadius).fill(p.elevated))
                                        .overlay(RoundedRectangle(cornerRadius: arch.controlRadius == 999 ? 20 : arch.controlRadius).stroke(p.lineStrong, lineWidth: 1))
                                        .foregroundStyle(p.ink)
                                }
                                .buttonStyle(.plain)

                                Spacer()

                                let maqamName = MicrotonalTheory.maqamat.first { $0.id == dossier.maqamId }?.name ?? dossier.maqamId
                                let rootName = MicrotonalTheory.roots.first { $0.id == dossier.rootQ }?.label ?? "C"
                                Text("\(maqamName) (\(rootName)) · \(dossier.bpm) BPM")
                                    .font(.system(size: 11, weight: .semibold, design: .monospaced))
                                    .foregroundStyle(p.muted)
                            }

                            // Editorial Dossier Blocks
                            dossierCard(
                                label: "ESTRUTURA & SAYR",
                                accent: p.brass,
                                bodyText: dossier.structure,
                                palette: p,
                                arch: arch
                            )

                            dossierCard(
                                label: "TEMPERAMENTO & ENTONAÇÃO VIVA",
                                accent: p.micro,
                                bodyText: dossier.temperament,
                                palette: p,
                                arch: arch
                            )

                            dossierCard(
                                label: "ARMADILHA CLÁSSICA A EVITAR",
                                accent: p.statusWarn,
                                bodyText: dossier.pitfall,
                                palette: p,
                                arch: arch
                            )

                            // Repertoire References
                            VStack(alignment: .leading, spacing: 8) {
                                Text("REPERTÓRIO DE REFERÊNCIA")
                                    .font(.system(size: 10, weight: .bold))
                                    .tracking(1.3)
                                    .foregroundStyle(p.accentBlue)

                                ForEach(dossier.repertoire) { ref in
                                    VStack(alignment: .leading, spacing: 4) {
                                        HStack {
                                            Text(ref.piece)
                                                .font(.system(size: 13, weight: .bold, design: .serif))
                                                .foregroundStyle(p.ink)
                                            Text("— \(ref.artist)")
                                                .font(.system(size: 12, design: .serif))
                                                .foregroundStyle(p.muted)
                                        }
                                        Text(ref.listenFor)
                                            .font(.system(size: 12))
                                            .foregroundStyle(p.ink.opacity(0.88))
                                            .fixedSize(horizontal: false, vertical: true)
                                    }
                                    .padding(12)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    .background(RoundedRectangle(cornerRadius: arch.cardRadius).fill(p.elevated.opacity(0.82)))
                                    .overlay(RoundedRectangle(cornerRadius: arch.cardRadius).stroke(p.accentBlue.opacity(0.32), lineWidth: 1))
                                }
                            }
                        }
                        .padding(20)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(p.panel.opacity(0.95))
                }
            }
            .frame(maxWidth: 960, maxHeight: 660)
            .clipShape(RoundedRectangle(cornerRadius: arch.panelRadius))
            .overlay(
                RoundedRectangle(cornerRadius: arch.panelRadius)
                    .stroke(p.brass.opacity(0.48), lineWidth: 1.2)
            )
            .shadow(color: p.stageShadow, radius: 34, y: 16)
            .padding(24)
        }
    }

    private func dossierCard(label: String, accent: Color, bodyText: String, palette p: SayrPalette, arch: SayrArchitecture) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(label)
                .font(.system(size: 10, weight: .bold))
                .tracking(1.3)
                .foregroundStyle(accent)
            Text(bodyText)
                .font(.system(size: 13))
                .lineSpacing(3.5)
                .foregroundStyle(p.ink.opacity(0.92))
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(13)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: arch.cardRadius).fill(p.elevated.opacity(0.80)))
        .overlay(RoundedRectangle(cornerRadius: arch.cardRadius).stroke(accent.opacity(0.28), lineWidth: 1))
    }
}
