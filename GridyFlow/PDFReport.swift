//
//  PDFReport.swift
//  GridyFlow
//
//  Builds a clean, multi-section PDF report for a ceiling using Core Graphics
//  (no external libraries, iOS 14 compatible). Returns a temp file URL that is
//  shared through the system share sheet so export is always user-initiated.
//

import UIKit

enum CeilingPDF {

    static func build(_ c: Ceiling, currency: String, sections: Set<String>) -> URL? {
        let pageW: CGFloat = 612, pageH: CGFloat = 792
        let margin: CGFloat = 44
        let bounds = CGRect(x: 0, y: 0, width: pageW, height: pageH)
        let renderer = UIGraphicsPDFRenderer(bounds: bounds)
        let sol = GridEngine.solve(c)
        let buy = GridEngine.tilesToBuy(c)
        let metres = GridEngine.gridMetres(c)

        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("GridyFlow-\(safe(c.title)).pdf")

        let navy = UIColor(hex: "0E1A2D")
        let blue = UIColor(hex: "4DA3F0")
        let orange = UIColor(hex: "F77A1C")
        let ink = UIColor(hex: "102A4A")
        let muted = UIColor(hex: "44587A")

        do {
            try renderer.writePDF(to: url) { ctx in
                ctx.beginPage()
                var y: CGFloat = margin

                // Header band
                navy.setFill()
                ctx.cgContext.fill(CGRect(x: 0, y: 0, width: pageW, height: 96))
                drawText("Gridy Flow", at: CGPoint(x: margin, y: 26), font: .systemFont(ofSize: 26, weight: .heavy), color: .white)
                drawText("Suspended Ceiling Report", at: CGPoint(x: margin, y: 60), font: .systemFont(ofSize: 13, weight: .semibold), color: UIColor(hex: "F4C32C"))
                let df = DateFormatter(); df.dateFormat = "d MMM yyyy"
                drawRight(df.string(from: Date()), rightX: pageW - margin, y: 40, font: .systemFont(ofSize: 12, weight: .medium), color: .white, width: 200)
                y = 120

                // Ceiling title
                drawText(c.title, at: CGPoint(x: margin, y: y), font: .systemFont(ofSize: 20, weight: .bold), color: ink); y += 28
                drawText("Status: \(c.status.label)   ·   Priority: \(c.priority.label)", at: CGPoint(x: margin, y: y), font: .systemFont(ofSize: 12, weight: .regular), color: muted); y += 28

                // Grid diagram
                let diagram = CGRect(x: margin, y: y, width: pageW - margin * 2, height: 200)
                drawGrid(ctx.cgContext, rect: diagram, sol: sol, c: c, blue: blue, orange: orange)
                y += 220

                if sections.contains("Dimensions") {
                    y = section("Dimensions & Drop", y, margin: margin, color: orange, ink: ink)
                    y = kv("Room", "\(Int(c.lengthMM)) × \(Int(c.widthMM)) mm", y, margin, pageW, ink, muted)
                    y = kv("Floor area", String(format: "%.2f m²", sol.areaM2), y, margin, pageW, ink, muted)
                    y = kv("Drop below deck", "\(Int(c.dropMM)) mm", y, margin, pageW, ink, muted)
                    y = kv("Plenum clearance", GridEngine.clearanceOK(c) ? "OK" : "Too shallow", y, margin, pageW, ink, muted)
                }
                if sections.contains("Tiles") {
                    y = section("Tiles & Cuts", y, margin: margin, color: orange, ink: ink)
                    y = kv("Module", c.tileSize.w == c.tileSize.h ? "\(Int(c.tileSize.w))×\(Int(c.tileSize.h))" : "\(Int(c.tileSize.w))×\(Int(c.tileSize.h))", y, margin, pageW, ink, muted)
                    y = kv("Full tiles", "\(buy.full)", y, margin, pageW, ink, muted)
                    y = kv("Cut / border tiles", "\(buy.cut)", y, margin, pageW, ink, muted)
                    y = kv("Tiles to buy (incl. \(Int(c.wastePercent))% waste)", "\(buy.buy)", y, margin, pageW, ink, muted)
                    y = kv("Equal borders", sol.hasSlivers ? "No — slivers present" : "Yes", y, margin, pageW, ink, muted)
                }
                if sections.contains("Hangers") {
                    y = section("Grid & Suspension", y, margin: margin, color: orange, ink: ink)
                    y = kv("Main runners", String(format: "%.1f m", metres.mainM), y, margin, pageW, ink, muted)
                    y = kv("Cross tees", String(format: "%.1f m", metres.crossM), y, margin, pageW, ink, muted)
                    y = kv("Hanger wires", "\(sol.hangerCount) @ \(Int(c.wireSpacingMM)) mm", y, margin, pageW, ink, muted)
                    y = kv("Perimeter angle", String(format: "%.1f m", sol.perimeterMM / 1000), y, margin, pageW, ink, muted)
                }
                if sections.contains("Cost") {
                    let total = c.costGrid + c.costTiles + c.costHangers + c.costLight
                    y = section("Cost Estimate", y, margin: margin, color: orange, ink: ink)
                    y = kv("Grid", "\(currency)\(Int(c.costGrid))", y, margin, pageW, ink, muted)
                    y = kv("Tiles", "\(currency)\(Int(c.costTiles))", y, margin, pageW, ink, muted)
                    y = kv("Hangers & angle", "\(currency)\(Int(c.costHangers))", y, margin, pageW, ink, muted)
                    y = kv("Lights & fittings", "\(currency)\(Int(c.costLight))", y, margin, pageW, ink, muted)
                    y = kv("Total + 10% reserve", "\(currency)\(String(format: "%.2f", total * 1.1))", y, margin, pageW, ink, muted)
                }
                if sections.contains("Fittings") && !c.fittings.isEmpty {
                    if y > pageH - 120 { ctx.beginPage(); y = margin }
                    y = section("Fittings", y, margin: margin, color: orange, ink: ink)
                    for f in c.fittings {
                        y = kv(f.kind.label, "Row \(f.row + 1), Col \(f.col + 1)", y, margin, pageW, ink, muted)
                        if y > pageH - margin { ctx.beginPage(); y = margin }
                    }
                }

                // Footer
                drawText("Generated by Gridy Flow · Estimates only — verify on site.",
                         at: CGPoint(x: margin, y: pageH - 32),
                         font: .systemFont(ofSize: 10, weight: .regular), color: muted)
            }
            return url
        } catch {
            return nil
        }
    }

    // MARK: - Drawing helpers

    private static func section(_ title: String, _ y: CGFloat, margin: CGFloat, color: UIColor, ink: UIColor) -> CGFloat {
        var yy = y + 8
        color.setFill()
        UIBezierPath(roundedRect: CGRect(x: margin, y: yy + 4, width: 4, height: 16), cornerRadius: 2).fill()
        drawText(title, at: CGPoint(x: margin + 12, y: yy), font: .systemFont(ofSize: 15, weight: .bold), color: ink)
        yy += 26
        return yy
    }

    private static func kv(_ k: String, _ v: String, _ y: CGFloat, _ margin: CGFloat, _ pageW: CGFloat, _ ink: UIColor, _ muted: UIColor) -> CGFloat {
        drawText(k, at: CGPoint(x: margin + 12, y: y), font: .systemFont(ofSize: 12, weight: .regular), color: muted)
        drawRight(v, rightX: pageW - margin, y: y, font: .systemFont(ofSize: 12, weight: .semibold), color: ink, width: 260)
        return y + 20
    }

    private static func drawText(_ s: String, at p: CGPoint, font: UIFont, color: UIColor) {
        let attrs: [NSAttributedString.Key: Any] = [.font: font, .foregroundColor: color]
        s.draw(at: p, withAttributes: attrs)
    }

    private static func drawRight(_ s: String, rightX: CGFloat, y: CGFloat, font: UIFont, color: UIColor, width: CGFloat) {
        let attrs: [NSAttributedString.Key: Any] = [.font: font, .foregroundColor: color]
        let size = (s as NSString).size(withAttributes: attrs)
        s.draw(at: CGPoint(x: rightX - min(size.width, width), y: y), withAttributes: attrs)
    }

    private static func drawGrid(_ ctx: CGContext, rect: CGRect, sol: GridSolution, c: Ceiling, blue: UIColor, orange: UIColor) {
        UIColor(hex: "E7F0FB").setFill()
        UIBezierPath(roundedRect: rect, cornerRadius: 8).fill()

        let pad: CGFloat = 12
        let avail = rect.insetBy(dx: pad, dy: pad)
        let scale = min(avail.width / CGFloat(max(sol.lengthMM, 1)), avail.height / CGFloat(max(sol.widthMM, 1)))
        let w = CGFloat(sol.lengthMM) * scale
        let h = CGFloat(sol.widthMM) * scale
        let ox = rect.midX - w / 2
        let oy = rect.midY - h / 2

        // tiles
        UIColor(hex: "DCE8F6").setFill()
        UIBezierPath(rect: CGRect(x: ox, y: oy, width: w, height: h)).fill()

        // grid lines
        ctx.setStrokeColor(blue.cgColor)
        ctx.setLineWidth(0.7)
        for x in sol.xAxis.cellEdges {
            let px = ox + CGFloat(x) * scale
            ctx.move(to: CGPoint(x: px, y: oy)); ctx.addLine(to: CGPoint(x: px, y: oy + h))
        }
        for yv in sol.yAxis.cellEdges {
            let py = oy + CGFloat(yv) * scale
            ctx.move(to: CGPoint(x: ox, y: py)); ctx.addLine(to: CGPoint(x: ox + w, y: py))
        }
        ctx.strokePath()

        // perimeter
        ctx.setLineWidth(2)
        ctx.stroke(CGRect(x: ox, y: oy, width: w, height: h))

        // fittings
        orange.setFill()
        let xs = sol.xAxis.cellEdges, ys = sol.yAxis.cellEdges
        for f in c.fittings where f.col >= 0 && f.col < xs.count - 1 && f.row >= 0 && f.row < ys.count - 1 {
            let fx = ox + CGFloat(xs[f.col]) * scale
            let fy = oy + CGFloat(ys[f.row]) * scale
            let fw = CGFloat(xs[f.col + 1] - xs[f.col]) * scale
            let fh = CGFloat(ys[f.row + 1] - ys[f.row]) * scale
            UIBezierPath(roundedRect: CGRect(x: fx + 2, y: fy + 2, width: max(fw - 4, 2), height: max(fh - 4, 2)), cornerRadius: 2).fill()
        }
    }

    private static func safe(_ s: String) -> String {
        let allowed = CharacterSet.alphanumerics
        return String(s.unicodeScalars.map { allowed.contains($0) ? Character($0) : "-" }).prefix(40).description
    }
}
