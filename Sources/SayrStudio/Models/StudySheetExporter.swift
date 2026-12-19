import AppKit
import CoreGraphics
import Foundation
import SwiftUI

/// Native Vector PDF Study Sheet & High-Res PNG Exporter (Onda B)
public enum StudySheetExporter {

    /// Generates a print-ready A4 Vector PDF study sheet for the active Maqam, Ajnas, 24-TET intervals, and Iqa'
    public static func renderVectorPDF(
        maqam: MaqamDefinition,
        root: RootNote,
        a4Hz: Double,
        iqa: IqaPattern,
        temperament: TemperamentProfile,
        modulationTarget: MaqamDefinition?
    ) -> Data? {
        let pageW: CGFloat = 595.28
        let pageH: CGFloat = 841.89
        var mediaBox = CGRect(x: 0, y: 0, width: pageW, height: pageH)

        let pdfData = NSMutableData()
        guard let consumer = CGDataConsumer(data: pdfData as CFMutableData),
              let ctx = CGContext(consumer: consumer, mediaBox: &mediaBox, nil) else {
            return nil
        }

        drawMaqamStudyPage(
            into: ctx,
            mediaBox: mediaBox,
            maqam: maqam,
            root: root,
            a4Hz: a4Hz,
            iqa: iqa,
            temperament: temperament,
            modulationTarget: modulationTarget
        )
        ctx.closePDF()
        return pdfData as Data
    }

    /// Generates a Unified Printable Study Workbook PDF combining Page 1 (A4 Portrait 24-TET Maqam Study Sheet)
    /// and Page 2+ (A4 Landscape Sayr Ensemble 24-TET Staff Score when tracks exist).
    public static func renderUnifiedWorkbookPDF(
        maqam: MaqamDefinition,
        root: RootNote,
        a4Hz: Double,
        iqa: IqaPattern,
        temperament: TemperamentProfile,
        modulationTarget: MaqamDefinition?,
        ensembleTitle: String,
        bpm: Int,
        timeSignature: EnsembleTimeSignature,
        subdivision: EnsembleSubdivision,
        bars: [TakhtBarIntiqal],
        tracks: [TakhtTrack],
        allMaqamat: [MaqamDefinition]
    ) -> Data? {
        let pageW: CGFloat = 595.28
        let pageH: CGFloat = 841.89
        var mediaBox = CGRect(x: 0, y: 0, width: pageW, height: pageH)

        let pdfData = NSMutableData()
        guard let consumer = CGDataConsumer(data: pdfData as CFMutableData),
              let ctx = CGContext(consumer: consumer, mediaBox: &mediaBox, nil) else {
            return nil
        }

        drawMaqamStudyPage(
            into: ctx,
            mediaBox: mediaBox,
            maqam: maqam,
            root: root,
            a4Hz: a4Hz,
            iqa: iqa,
            temperament: temperament,
            modulationTarget: modulationTarget
        )

        if !tracks.isEmpty && !bars.isEmpty {
            EnsembleExporter.drawMicrotonalStaffPages(
                into: ctx,
                title: ensembleTitle,
                bpm: bpm,
                timeSignature: timeSignature,
                subdivision: subdivision,
                bars: bars,
                tracks: tracks,
                allMaqamat: allMaqamat
            )
        }

        ctx.closePDF()
        return pdfData as Data
    }

    private static func drawMaqamStudyPage(
        into ctx: CGContext,
        mediaBox: CGRect,
        maqam: MaqamDefinition,
        root: RootNote,
        a4Hz: Double,
        iqa: IqaPattern,
        temperament: TemperamentProfile,
        modulationTarget: MaqamDefinition?
    ) {
        let pageW = mediaBox.width
        let pageH = mediaBox.height
        let pageInfo: CFDictionary = [
            kCGPDFContextMediaBox as String: NSValue(rect: NSRect(origin: mediaBox.origin, size: mediaBox.size))
        ] as CFDictionary
        ctx.beginPDFPage(pageInfo)
        let nsCtx = NSGraphicsContext(cgContext: ctx, flipped: false)
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = nsCtx

        // Background parchment fill
        NSColor(calibratedRed: 0.97, green: 0.95, blue: 0.91, alpha: 1.0).setFill()
        NSBezierPath(rect: mediaBox).fill()

        // Outer architectural brass frame
        let frameRect = CGRect(x: 28, y: 28, width: pageW - 56, height: pageH - 56)
        NSColor(calibratedRed: 0.56, green: 0.38, blue: 0.12, alpha: 0.85).setStroke()
        let outerPath = NSBezierPath(rect: frameRect)
        outerPath.lineWidth = 1.5
        outerPath.stroke()

        let innerFrame = frameRect.insetBy(dx: 5, dy: 5)
        NSColor(calibratedRed: 0.56, green: 0.38, blue: 0.12, alpha: 0.35).setStroke()
        let innerPath = NSBezierPath(rect: innerFrame)
        innerPath.lineWidth = 0.7
        innerPath.stroke()

        let ink = NSColor(calibratedRed: 0.13, green: 0.10, blue: 0.08, alpha: 1.0)
        let muted = NSColor(calibratedRed: 0.36, green: 0.30, blue: 0.24, alpha: 1.0)
        let brass = NSColor(calibratedRed: 0.54, green: 0.34, blue: 0.08, alpha: 1.0)
        let plum = NSColor(calibratedRed: 0.42, green: 0.20, blue: 0.54, alpha: 1.0)

        func drawText(_ text: String, x: CGFloat, y: CGFloat, size: CGFloat, bold: Bool = false, serif: Bool = false, color: NSColor = ink) {
            let font: NSFont
            if serif {
                font = NSFont(name: bold ? "Georgia-Bold" : "Georgia", size: size) ?? NSFont.systemFont(ofSize: size, weight: bold ? .bold : .regular)
            } else {
                font = NSFont.systemFont(ofSize: size, weight: bold ? .bold : .regular)
            }
            let attrs: [NSAttributedString.Key: Any] = [.font: font, .foregroundColor: color]
            (text as NSString).draw(at: NSPoint(x: x, y: y), withAttributes: attrs)
        }

        // Header
        drawText("SAYR STUDIO · FOLHA DE ESTUDO MICROTONAL 24-TET", x: 48, y: pageH - 68, size: 9.5, bold: true, color: brass)
        drawText("Maqam \(maqam.name)  (\(maqam.arabicName))", x: 48, y: pageH - 104, size: 24, bold: true, serif: true, color: ink)
        drawText("Tônica (Qarar): \(root.label)  ·  Referência: A4 = \(String(format: "%.1f Hz", a4Hz))  ·  Escola: \(temperament.name)", x: 48, y: pageH - 126, size: 11, color: muted)

        brass.withAlphaComponent(0.45).setStroke()
        let rule1 = NSBezierPath()
        rule1.move(to: NSPoint(x: 48, y: pageH - 140))
        rule1.line(to: NSPoint(x: pageW - 48, y: pageH - 140))
        rule1.lineWidth = 1.0
        rule1.stroke()

        // Character & Structure
        drawText("CARÁTER & ESTRUTURA MODAL", x: 48, y: pageH - 166, size: 10, bold: true, color: brass)
        drawText("Caráter: \(maqam.character)", x: 48, y: pageH - 186, size: 11.5, color: ink)
        drawText("Ajnas (Tetracordes): \(maqam.ajnas)", x: 48, y: pageH - 206, size: 11.5, color: ink)
        let ghammazStep = maqam.emphasisSteps.sorted().first { $0 >= 10 } ?? (maqam.steps24.count > 4 ? maqam.steps24[4] : 14)
        drawText("Ghammaz (Pivô Modal): +\(ghammazStep) quartos de tom (\(ghammazStep * 50) cents)", x: 48, y: pageH - 226, size: 11.5, color: ink)

        // 24-TET Degrees Table
        drawText("GRAUS DA ESCALA (24-TET & FREQUÊNCIAS EXATAS)", x: 48, y: pageH - 266, size: 10, bold: true, color: brass)

        let baseQ = 96 + root.id
        var rowY = pageH - 294
        drawText("Grau", x: 52, y: rowY, size: 9.5, bold: true, color: muted)
        drawText("Nota", x: 112, y: rowY, size: 9.5, bold: true, color: muted)
        drawText("24-TET", x: 192, y: rowY, size: 9.5, bold: true, color: muted)
        drawText("Cents", x: 272, y: rowY, size: 9.5, bold: true, color: muted)
        drawText("Frequência", x: 352, y: rowY, size: 9.5, bold: true, color: muted)
        drawText("Função Modal", x: 446, y: rowY, size: 9.5, bold: true, color: muted)

        rowY -= 8
        muted.withAlphaComponent(0.3).setStroke()
        let thRule = NSBezierPath()
        thRule.move(to: NSPoint(x: 48, y: rowY))
        thRule.line(to: NSPoint(x: pageW - 48, y: rowY))
        thRule.stroke()

        rowY -= 20
        for (idx, step) in (maqam.steps24 + [24]).enumerated() {
            let absQ = baseQ + step
            let label = MicrotonalTheory.noteLabel(forQuarterTone: absQ)
            let cents = Double(step) * 50.0 + temperament.centsOffset(forRelativeQ: step)
            let hz = MicrotonalTheory.frequencyHz(forQuarterTone: Double(absQ), rootQ: root.id, temperament: temperament, a4Hz: a4Hz)
            let role: String
            let rowColor: NSColor
            if step == 0 {
                role = "Qarar (Tônica)"
                rowColor = NSColor(calibratedRed: 0.72, green: 0.16, blue: 0.16, alpha: 1.0)
            } else if step == 24 {
                role = "Jawab (Oitava)"
                rowColor = NSColor(calibratedRed: 0.72, green: 0.16, blue: 0.16, alpha: 1.0)
            } else if step == ghammazStep {
                role = "Ghammaz (Pivô)"
                rowColor = brass
            } else if step % 2 == 1 {
                role = "Quarto de Tom"
                rowColor = plum
            } else {
                role = "Grau Diatônico"
                rowColor = ink
            }

            if idx % 2 == 0 {
                NSColor(calibratedRed: 0.54, green: 0.34, blue: 0.08, alpha: 0.05).setFill()
                NSBezierPath(rect: CGRect(x: 48, y: rowY - 5, width: pageW - 96, height: 19)).fill()
            }

            drawText("\(idx + 1)º", x: 52, y: rowY, size: 10.5, bold: step == 0 || step == ghammazStep, color: rowColor)
            drawText(label, x: 112, y: rowY, size: 10.5, bold: true, color: rowColor)
            drawText("+\(step)q", x: 192, y: rowY, size: 10.5, color: ink)
            drawText(String(format: "%.1f¢", cents), x: 272, y: rowY, size: 10.5, color: ink)
            drawText(String(format: "%.2f Hz", hz), x: 352, y: rowY, size: 10.5, color: ink)
            drawText(role, x: 446, y: rowY, size: 10.0, bold: step == 0 || step == ghammazStep, color: rowColor)
            rowY -= 21
        }

        // Vector 24-TET Linear Interval Strip Diagram
        let stripY = rowY - 34
        drawText("DIAGRAMA LINEAR 24-TET (0 → 1200 CENTS)", x: 48, y: stripY + 34, size: 10, bold: true, color: brass)
        let stripRect = CGRect(x: 48, y: stripY - 12, width: pageW - 96, height: 34)
        NSColor(calibratedRed: 0.14, green: 0.11, blue: 0.09, alpha: 1.0).setFill()
        NSBezierPath(roundedRect: stripRect, xRadius: 6, yRadius: 6).fill()

        for q in 0...24 {
            let x = stripRect.minX + 14 + (CGFloat(q) / 24.0) * (stripRect.width - 28)
            NSColor.white.withAlphaComponent(q % 2 == 0 ? 0.25 : 0.10).setStroke()
            let tick = NSBezierPath()
            tick.move(to: NSPoint(x: x, y: stripRect.minY + 4))
            tick.line(to: NSPoint(x: x, y: stripRect.maxY - 4))
            tick.stroke()

            if maqam.steps24.contains(q) || q == 24 {
                let isRoot = (q == 0 || q == 24)
                let isGhammaz = (q == ghammazStep)
                let isMicro = (q % 2 == 1)
                let dotColor = isRoot
                    ? NSColor(calibratedRed: 0.85, green: 0.24, blue: 0.24, alpha: 1.0)
                    : (isGhammaz ? NSColor(calibratedRed: 0.88, green: 0.68, blue: 0.28, alpha: 1.0)
                       : (isMicro ? NSColor(calibratedRed: 0.78, green: 0.56, blue: 0.90, alpha: 1.0)
                          : NSColor(calibratedRed: 0.45, green: 0.66, blue: 0.86, alpha: 1.0)))
                dotColor.setFill()
                let r: CGFloat = isRoot ? 6.5 : 5.2
                NSBezierPath(ovalIn: CGRect(x: x - r, y: stripRect.midY - r, width: r * 2, height: r * 2)).fill()
            }
        }

        // Intiqal Modulation & Iqa' Section
        var botY = stripY - 48
        if let mod = modulationTarget {
            let primarySet = Set(maqam.steps24)
            let modSet = Set(mod.steps24)
            let pivots = primarySet.intersection(modSet).sorted()
            let altered = modSet.subtracting(primarySet).sorted()
            drawText("MODULAÇÃO (INTIQAL): \(maqam.name) → \(mod.name)", x: 48, y: botY, size: 10, bold: true, color: plum)
            drawText("Notas Pivô (\(pivots.count)): \(pivots.map { MicrotonalTheory.noteLabel(forQuarterTone: baseQ + $0) }.joined(separator: ", "))", x: 48, y: botY - 18, size: 10.5, color: ink)
            drawText("Notas Alteradas (\(altered.count)): \(altered.map { MicrotonalTheory.noteLabel(forQuarterTone: baseQ + $0) }.joined(separator: ", "))", x: 48, y: botY - 36, size: 10.5, color: plum)
            botY -= 66
        }

        drawText("CICLO RÍTMICO ATIVO (IQA'): \(iqa.name) · \(iqa.meterLabel)", x: 48, y: botY, size: 10, bold: true, color: brass)
        let beatSeq = iqa.beats.map { b -> String in
            switch b {
            case .dum: return "DUM"
            case .tak: return "TAK"
            case .ka: return "ka"
            case .rest: return "·"
            }
        }.joined(separator: "  ")
        drawText("Esqueleto (Asl): \(beatSeq)", x: 48, y: botY - 20, size: 11.5, bold: true, color: ink)

        // Footer
        drawText("Gerado nativamente pelo Sayr Studio macOS (v39.0) · Motor CoreAudio C++20 + Accelerate vDSP", x: 48, y: 46, size: 8.5, color: muted)

        NSGraphicsContext.restoreGraphicsState()
        ctx.endPDFPage()
    }

    /// Generates an A4 Vector PDF Student Progress Report covering completed/mastered lessons, study journal, and YIN/Iqa' analytics (v18.0)
    public static func renderStudentReportPDF(
        journal: PracticeJournal,
        lessonProgress: [String: LessonProgressRecord],
        lessons: [StudyDossier],
        intonationSessions: [IntonationSessionRecord],
        rhythmSessions: [RhythmSessionRecord]
    ) -> Data? {
        let pageW: CGFloat = 595.28
        let pageH: CGFloat = 841.89
        var mediaBox = CGRect(x: 0, y: 0, width: pageW, height: pageH)

        let pdfData = NSMutableData()
        guard let consumer = CGDataConsumer(data: pdfData as CFMutableData),
              let ctx = CGContext(consumer: consumer, mediaBox: &mediaBox, nil) else {
            return nil
        }

        ctx.beginPDFPage(nil)
        let nsCtx = NSGraphicsContext(cgContext: ctx, flipped: false)
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = nsCtx

        NSColor(calibratedRed: 0.97, green: 0.95, blue: 0.91, alpha: 1.0).setFill()
        NSBezierPath(rect: mediaBox).fill()

        let frameRect = CGRect(x: 28, y: 28, width: pageW - 56, height: pageH - 56)
        NSColor(calibratedRed: 0.56, green: 0.38, blue: 0.12, alpha: 0.85).setStroke()
        let outerPath = NSBezierPath(rect: frameRect)
        outerPath.lineWidth = 1.5
        outerPath.stroke()

        let ink = NSColor(calibratedRed: 0.13, green: 0.10, blue: 0.08, alpha: 1.0)
        let muted = NSColor(calibratedRed: 0.36, green: 0.30, blue: 0.24, alpha: 1.0)
        let brass = NSColor(calibratedRed: 0.54, green: 0.34, blue: 0.08, alpha: 1.0)
        let emerald = NSColor(calibratedRed: 0.14, green: 0.48, blue: 0.30, alpha: 1.0)

        func drawText(_ text: String, x: CGFloat, y: CGFloat, size: CGFloat, bold: Bool = false, serif: Bool = false, color: NSColor = ink) {
            let font: NSFont
            if serif {
                font = NSFont(name: bold ? "Georgia-Bold" : "Georgia", size: size) ?? NSFont.systemFont(ofSize: size, weight: bold ? .bold : .regular)
            } else {
                font = NSFont.systemFont(ofSize: size, weight: bold ? .bold : .regular)
            }
            let attrs: [NSAttributedString.Key: Any] = [.font: font, .foregroundColor: color]
            (text as NSString).draw(at: NSPoint(x: x, y: y), withAttributes: attrs)
        }

        let df = DateFormatter()
        df.dateStyle = .medium
        df.timeStyle = .short
        let dateStr = df.string(from: Date())

        let completedCount = lessons.filter { lessonProgress[$0.id]?.completed == true }.count
        let masteredCount = lessons.filter { lessonProgress[$0.id]?.stage == .mastered }.count
        let practicingCount = lessons.filter { lessonProgress[$0.id]?.stage == .practicing }.count

        drawText("SAYR STUDIO · RELATÓRIO DE PROGRESSO DA ACADEMIA 24-TET", x: 48, y: pageH - 68, size: 9.5, bold: true, color: brass)
        drawText("Boletim de Estudos Microtonais", x: 48, y: pageH - 102, size: 22, bold: true, serif: true, color: ink)
        drawText("Emitido em: \(dateStr)  ·  Currículo: \(lessons.count) Lições em 26 Módulos", x: 48, y: pageH - 122, size: 10.5, color: muted)

        brass.withAlphaComponent(0.45).setStroke()
        let rule = NSBezierPath()
        rule.move(to: NSPoint(x: 48, y: pageH - 136))
        rule.line(to: NSPoint(x: pageW - 48, y: pageH - 136))
        rule.lineWidth = 1.0
        rule.stroke()

        // Summary KPI strip
        drawText("RESUMO GERAL DE PRÁTICA", x: 48, y: pageH - 162, size: 10, bold: true, color: brass)
        drawText("Lições concluídas: \(completedCount)/\(lessons.count)  ·  Dominadas: \(masteredCount)  ·  Em prática: \(practicingCount)", x: 48, y: pageH - 182, size: 11.5, bold: true, color: ink)
        drawText("Dias ativos: \(journal.studyDays.count)  ·  Sessões: \(journal.totalSessions)  ·  Tempo total registrado: \(journal.totalMinutes) min", x: 48, y: pageH - 202, size: 11, color: muted)

        // YIN Intonation & Rhythm summary
        let avgYin = intonationSessions.isEmpty
            ? 0
            : Int(round(Double(intonationSessions.reduce(0) { $0 + $1.accuracyPct }) / Double(intonationSessions.count)))
        let avgRhythm = rhythmSessions.isEmpty
            ? 0
            : Int(round(Double(rhythmSessions.reduce(0) { $0 + $1.accuracyPct }) / Double(rhythmSessions.count)))
        drawText("TELEMETRIA ACÚSTICA (YIN & IQA')", x: 48, y: pageH - 238, size: 10, bold: true, color: brass)
        drawText("Sessões de afinação YIN: \(intonationSessions.count) (precisão média: \(avgYin)%)  ·  Sessões de Iqa': \(rhythmSessions.count) (precisão média: \(avgRhythm)%)", x: 48, y: pageH - 258, size: 11, color: ink)

        // Recent / Progressed Lessons Table
        drawText("LIÇÕES EM PROGRESSO OU DOMINADAS", x: 48, y: pageH - 296, size: 10, bold: true, color: brass)
        var rowY = pageH - 320
        let activeLessons = lessons.filter { les in
            guard let rec = lessonProgress[les.id] else { return false }
            return rec.completed || rec.sessions > 0 || !rec.note.isEmpty || rec.stage != .started
        }.prefix(18)

        if activeLessons.isEmpty {
            drawText("Nenhuma lição registrada ainda. Conclua ou pratique lições na Academia para preencher o boletim.", x: 48, y: rowY, size: 10.5, color: muted)
        } else {
            for (idx, les) in activeLessons.enumerated() {
                let rec = lessonProgress[les.id] ?? LessonProgressRecord()
                if idx % 2 == 0 {
                    NSColor(calibratedRed: 0.54, green: 0.34, blue: 0.08, alpha: 0.05).setFill()
                    NSBezierPath(rect: CGRect(x: 48, y: rowY - 5, width: pageW - 96, height: 19)).fill()
                }
                let stageColor = rec.stage == .mastered ? emerald : (rec.stage == .practicing ? brass : muted)
                let titleTrunc = les.title.count > 42 ? String(les.title.prefix(40)) + "…" : les.title
                drawText(titleTrunc, x: 52, y: rowY, size: 10, bold: true, color: ink)
                drawText(rec.stage.labelPt, x: 332, y: rowY, size: 9.5, bold: true, color: stageColor)
                let centsTxt = rec.bestAvgCents.map { String(format: "±%.1f¢", $0) } ?? "—"
                drawText("\(rec.sessions) sess. · \(centsTxt)", x: 432, y: rowY, size: 9.5, color: muted)
                rowY -= 21
                if rowY < 100 { break }
            }
        }

        drawText("Gerado nativamente pelo Sayr Studio macOS (v39.0) · Academia Microtonal 24-TET", x: 48, y: 46, size: 8.5, color: muted)

        NSGraphicsContext.restoreGraphicsState()
        ctx.endPDFPage()
        ctx.closePDF()
        return pdfData as Data
    }

    /// Captures any SwiftUI View at 2x Retina resolution and returns PNG Data
    @MainActor
    public static func renderHighResPNG<V: View>(_ view: V, width: CGFloat = 1280, height: CGFloat = 620) -> Data? {
        let renderer = ImageRenderer(content: view.frame(width: width, height: height))
        renderer.scale = 2.0
        guard let nsImage = renderer.nsImage,
              let tiff = nsImage.tiffRepresentation,
              let rep = NSBitmapImageRep(data: tiff) else {
            return nil
        }
        return rep.representation(using: .png, properties: [:])
    }
}
