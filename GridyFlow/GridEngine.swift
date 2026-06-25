//
//  GridEngine.swift
//  GridyFlow
//
//  Pure-function grid layout engine: centering, tile/cut counts, runner &
//  cross-tee positions, hanger spacing, perimeter, clearance checks.
//  This is the unique core of the app — real suspended-ceiling math.
//

import Foundation
import CoreGraphics

/// Result of centering one axis.
struct AxisLayout {
    let fullCount: Int       // number of full tiles
    let border: Double       // border tile size at each end (0 if perfectly modular)
    let totalCells: Int      // full + (2 if border>0)
    let cellEdges: [Double]  // positions of every tile edge along the axis (mm), incl 0 and length
    let length: Double
    var hasBorder: Bool { border > 0.5 }
}

struct GridSolution {
    var lengthMM: Double
    var widthMM: Double
    var tileW: Double
    var tileH: Double

    var xAxis: AxisLayout    // along length (uses tile width as module per cell across length)
    var yAxis: AxisLayout    // along width

    var fullTiles: Int
    var cutTiles: Int
    var totalTiles: Int

    var mainRunners: [Double]   // line positions (mm) of main runners across the perpendicular axis
    var runnerDirAlongLength: Bool

    var hangerPoints: [CGPoint] // in mm coordinates
    var hangerCount: Int

    var perimeterMM: Double
    var corners: Int
    var areaM2: Double

    var borderEqual: Bool       // both ends equal (always true with centering)
    var hasSlivers: Bool        // any border tile narrower than module/3
    var sliverSizeMM: Double
}

enum GridEngine {

    /// Center one axis so the two border tiles are equal. When `avoidSlivers`
    /// is on and the natural border would be a thin sliver (< module/2), drop a
    /// full tile so the borders grow to a comfortable size.
    static func layoutAxis(length: Double, module: Double, center: Bool, avoidSlivers: Bool, manualOffset: Double) -> AxisLayout {
        guard module > 1, length > 1 else {
            return AxisLayout(fullCount: 0, border: 0, totalCells: 0, cellEdges: [0, max(length, 0)], length: length)
        }

        if !center {
            // Grid pinned to one wall: full tiles then a single remainder at the far end.
            var n = Int(floor(length / module))
            let rem = length - Double(n) * module
            var edges: [Double] = []
            var x = 0.0
            for _ in 0...n { edges.append(x); x += module }
            if rem > 0.5 { edges.append(length) }
            let cells = n + (rem > 0.5 ? 1 : 0)
            // apply optional manual shift, clamped
            return AxisLayout(fullCount: n, border: rem > 0.5 ? rem : 0,
                              totalCells: cells, cellEdges: edges, length: length)
        }

        var n = Int(floor(length / module))
        var rem = length - Double(n) * module
        var border = rem / 2.0

        if avoidSlivers, border < module / 2.0, n >= 1, border > 0.5 {
            n -= 1
            border = (length - Double(n) * module) / 2.0
        }

        // Build edges
        var edges: [Double] = [0]
        if border > 0.5 {
            edges.append(border)
            var x = border
            for _ in 0..<n { x += module; edges.append(x) }
            edges.append(length)
        } else {
            var x = 0.0
            for _ in 0..<n { x += module; edges.append(x) }
            if abs(x - length) > 0.5 { edges.append(length) }
            border = 0
        }

        // Manual nudge (kept within +/- module/2) just shifts interior lines visually.
        if manualOffset != 0, border > 0.5 {
            let shift = max(min(manualOffset, module / 2), -module / 2)
            edges = edges.map { e -> Double in
                if e <= 0.5 || e >= length - 0.5 { return e }
                return min(max(e + shift, 1), length - 1)
            }
        }

        let cells = n + (border > 0.5 ? 2 : 0)
        return AxisLayout(fullCount: n, border: border, totalCells: cells, cellEdges: edges, length: length)
    }

    static func solve(_ c: Ceiling) -> GridSolution {
        let tile = c.tileSize
        let tileW = tile.w
        let tileH = tile.h

        // Map tile dimension to each room axis. Main runner direction determines
        // which tile dimension runs across each axis, but for cell layout we use
        // tileW across length and tileH across width.
        let xAxis = layoutAxis(length: c.lengthMM, module: tileW,
                               center: c.centerGrid, avoidSlivers: c.avoidSlivers, manualOffset: c.manualOffsetMM)
        let yAxis = layoutAxis(length: c.widthMM, module: tileH,
                               center: c.centerGrid, avoidSlivers: c.avoidSlivers, manualOffset: c.manualOffsetMM)

        let full = max(xAxis.fullCount, 0) * max(yAxis.fullCount, 0)
        let total = max(xAxis.totalCells, 1) * max(yAxis.totalCells, 1)
        let cuts = max(total - full, 0)

        // Main runners: lines spaced at runnerSpacing across the perpendicular axis.
        let alongLength = c.runnerDirection == .alongLength
        let perpLength = alongLength ? c.widthMM : c.lengthMM
        var runners: [Double] = []
        if c.runnerSpacingMM > 1 {
            var x = c.runnerSpacingMM
            while x < perpLength - 1 { runners.append(x); x += c.runnerSpacingMM }
        }

        // Hanger points along each main runner at wire spacing.
        var hangers: [CGPoint] = []
        let runnerLineLength = alongLength ? c.lengthMM : c.widthMM
        if c.wireSpacingMM > 1 {
            // include the runner edges themselves as candidate runner lines too
            var runnerLines = runners
            runnerLines.insert(0, at: 0)
            runnerLines.append(perpLength)
            for rl in runnerLines {
                var d = c.wireSpacingMM / 2
                while d < runnerLineLength {
                    if alongLength { hangers.append(CGPoint(x: d, y: rl)) }
                    else { hangers.append(CGPoint(x: rl, y: d)) }
                    d += c.wireSpacingMM
                }
            }
        }

        let perimeter = 2 * (c.lengthMM + c.widthMM)
        let area = (c.lengthMM / 1000.0) * (c.widthMM / 1000.0)

        let minBorder = min(xAxis.hasBorder ? xAxis.border : tileW,
                            yAxis.hasBorder ? yAxis.border : tileH)
        let module = min(tileW, tileH)
        let slivers = (xAxis.hasBorder && xAxis.border < module / 3) ||
                      (yAxis.hasBorder && yAxis.border < module / 3)

        return GridSolution(
            lengthMM: c.lengthMM, widthMM: c.widthMM,
            tileW: tileW, tileH: tileH,
            xAxis: xAxis, yAxis: yAxis,
            fullTiles: full, cutTiles: cuts, totalTiles: total,
            mainRunners: runners, runnerDirAlongLength: alongLength,
            hangerPoints: hangers, hangerCount: hangers.count,
            perimeterMM: perimeter, corners: 4, areaM2: area,
            borderEqual: c.centerGrid,
            hasSlivers: slivers, sliverSizeMM: slivers ? minBorder : 0
        )
    }

    /// Tiles to purchase including waste %.
    static func tilesToBuy(_ c: Ceiling) -> (full: Int, cut: Int, buy: Int) {
        let s = solve(c)
        let withWaste = Double(s.totalTiles) * (1 + c.wastePercent / 100.0)
        return (s.fullTiles, s.cutTiles, Int(ceil(withWaste)))
    }

    /// Whether the plenum drop is enough for services + light depth.
    static func clearanceOK(_ c: Ceiling) -> Bool {
        c.dropMM >= max(c.minPlenumMM, c.serviceClearanceMM, c.lightDepthMM)
    }

    /// Linear metres of main runners + cross tees (rough but real).
    static func gridMetres(_ c: Ceiling) -> (mainM: Double, crossM: Double) {
        let s = solve(c)
        let alongLength = s.runnerDirAlongLength
        let runnerCount = s.mainRunners.count + 2 // include edges
        let mainLen = (alongLength ? c.lengthMM : c.widthMM) * Double(runnerCount) / 1000.0
        // cross tees fill the rest
        let crossLines = (alongLength ? s.xAxis.cellEdges.count : s.yAxis.cellEdges.count)
        let crossLen = (alongLength ? c.widthMM : c.lengthMM) * Double(max(crossLines, 1)) / 1000.0
        return (mainLen, crossLen)
    }

    /// Health/readiness score 0...100 used on dashboards.
    static func readiness(_ c: Ceiling) -> Int {
        var score = 0
        if c.lengthMM > 100 && c.widthMM > 100 { score += 15 }
        if c.dropMM > 0 { score += 10 }
        let s = solve(c)
        if s.fullTiles > 0 { score += 15 }
        if !s.hasSlivers { score += 15 } else { score += 4 }
        if c.wireSpacingMM > 0 { score += 12 }
        if clearanceOK(c) { score += 13 } else { score += 3 }
        if !c.fittings.isEmpty { score += 8 }
        if c.costGrid + c.costTiles + c.costHangers + c.costLight > 0 { score += 7 }
        if c.signoff.signed { score += 5 }
        return min(score, 100)
    }
}
