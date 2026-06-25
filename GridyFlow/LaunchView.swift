//
//  LaunchView.swift
//  GridyFlow
//
//  Thematic splash: a blue profile grid drops from the ceiling, cells fill
//  with tiles, and one cell lights up orange. Three simultaneous animated
//  layers (gradient shift, dropping grid, logo entrance) with a staged
//  sequence and a designed exit. All loops stop cleanly on disappear.
//

import SwiftUI

struct LaunchView: View {
    var onFinished: () -> Void

    // Layer 1 — background
    @State private var gradientShift = false
    // Layer 2 — dropping grid
    @State private var gridDrop: CGFloat = 0        // 0 hidden -> 1 down
    @State private var tilesFill = false
    @State private var lightOn = false
    @State private var glowPulse = false
    // Layer 3 — logo
    @State private var logoIn = false
    @State private var exit = false

    @State private var isVisible = true
    @State private var timer: Timer?

    var body: some View {
        ZStack {
            backgroundLayer
            DroppingGridLayer(gridDrop: gridDrop, tilesFill: tilesFill,
                              lightOn: lightOn, glowPulse: glowPulse)
            logoLayer
        }
        .scaleEffect(exit ? 1.25 : 1)
        .opacity(exit ? 0 : 1)
        .onAppear { startSequence() }
        .onDisappear { stopAll() }
    }

    // MARK: - Layers

    private var backgroundLayer: some View {
        LinearGradient(
            colors: [Color(hex: "091322"), Color(hex: "0E1A2D"), Color(hex: "14253B")],
            startPoint: gradientShift ? .topLeading : .bottomTrailing,
            endPoint: gradientShift ? .bottomTrailing : .topLeading
        )
        .ignoresSafeArea()
    }

    private var logoLayer: some View {
        VStack(spacing: 14) {
            Spacer()
            ZStack {
                Circle()
                    .fill(AppColor.primary.opacity(0.18))
                    .frame(width: 96, height: 96)
                    .scaleEffect(glowPulse ? 1.12 : 0.95)
                Image(systemName: Sym.grid)
                    .font(.system(size: 46, weight: .bold))
                    .foregroundColor(AppColor.gridLine)
                Image(systemName: Sym.bulb)
                    .font(.system(size: 18, weight: .bold))
                    .foregroundColor(AppColor.primary)
                    .offset(x: 16, y: -14)
            }
            .opacity(logoIn ? 1 : 0)
            .scaleEffect(logoIn ? 1 : 0.6)

            Text("Gridy Flow")
                .font(.system(size: 34, weight: .heavy, design: .rounded))
                .foregroundColor(.white)
                .opacity(logoIn ? 1 : 0)
                .offset(y: logoIn ? 0 : 16)

            Text("Drop the grid, fill the sky.")
                .font(AppFont.semibold(15))
                .foregroundColor(AppColor.secondary)
                .opacity(logoIn ? 1 : 0)
            Spacer()
            Spacer()
        }
        .padding(.bottom, 40)
    }

    // MARK: - Sequence

    private func startSequence() {
        isVisible = true
        withAnimation(.easeInOut(duration: 2.4).repeatForever(autoreverses: true)) {
            gradientShift = true
        }
        withAnimation(.spring(response: 0.9, dampingFraction: 0.75)) {
            gridDrop = 1
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.55) {
            guard isVisible else { return }
            withAnimation { tilesFill = true }
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.15) {
            guard isVisible else { return }
            withAnimation(.spring(response: 0.5, dampingFraction: 0.6)) { lightOn = true }
            withAnimation(.easeInOut(duration: 1.1).repeatForever(autoreverses: true)) { glowPulse = true }
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
            guard isVisible else { return }
            withAnimation(.spring(response: 0.6, dampingFraction: 0.6)) { logoIn = true }
        }
        // Phase 4 — hold, then designed exit (single coordinator timer).
        timer = Timer.scheduledTimer(withTimeInterval: 2.55, repeats: false) { _ in
            guard isVisible else { return }
            withAnimation(.easeIn(duration: 0.45)) { exit = true }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.42) { onFinished() }
        }
    }

    private func stopAll() {
        isVisible = false
        timer?.invalidate(); timer = nil
        gradientShift = false
        gridDrop = 0
        tilesFill = false
        lightOn = false
        glowPulse = false
        logoIn = false
    }
}

// MARK: - Dropping grid layer (extracted to keep the type-checker fast)

private struct DroppingGridLayer: View {
    let gridDrop: CGFloat
    let tilesFill: Bool
    let lightOn: Bool
    let glowPulse: Bool

    private let cols = 4
    private let rows = 5

    var body: some View {
        GeometryReader { geo in
            let cell: CGFloat = min(geo.size.width / CGFloat(cols + 1), 64)
            let gw: CGFloat = cell * CGFloat(cols)
            let gh: CGFloat = cell * CGFloat(rows)
            let ox: CGFloat = (geo.size.width - gw) / 2
            let oy: CGFloat = geo.size.height * 0.16

            ZStack(alignment: .topLeading) {
                wires(cell: cell, ox: ox, oy: oy)
                ZStack {
                    tiles(cell: cell, ox: ox, oy: oy)
                    profileLines(cell: cell, gw: gw, gh: gh, ox: ox, oy: oy)
                }
                .offset(y: (gridDrop - 1) * 120)
                .opacity(Double(gridDrop))
                .shadow(color: AppColor.gridLine.opacity(glowPulse ? 0.5 : 0.2), radius: glowPulse ? 18 : 8)
            }
        }
    }

    private func wires(cell: CGFloat, ox: CGFloat, oy: CGFloat) -> some View {
        Path { p in
            for c in 0...cols {
                let x: CGFloat = ox + CGFloat(c) * cell
                p.move(to: CGPoint(x: x, y: 0))
                p.addLine(to: CGPoint(x: x, y: oy + gridDrop * 8))
            }
        }
        .stroke(AppColor.hanger.opacity(0.5), lineWidth: 1)
    }

    private func tiles(cell: CGFloat, ox: CGFloat, oy: CGFloat) -> some View {
        ForEach(0..<rows, id: \.self) { r in
            ForEach(0..<cols, id: \.self) { c in
                tileCell(r: r, c: c, cell: cell, ox: ox, oy: oy)
            }
        }
    }

    private func tileCell(r: Int, c: Int, cell: CGFloat, ox: CGFloat, oy: CGFloat) -> some View {
        let isLight: Bool = (r == 1 && c == 2)
        let delay: Double = Double(r * cols + c) * 0.04
        return RoundedRectangle(cornerRadius: 3)
            .fill(isLight && lightOn ? AppColor.lightModule : AppColor.tileFill)
            .frame(width: cell - 4, height: cell - 4)
            .overlay(lightBulb(show: isLight && lightOn, cell: cell))
            .position(x: ox + CGFloat(c) * cell + cell / 2,
                      y: oy + CGFloat(r) * cell + cell / 2)
            .opacity(tilesFill ? 1 : 0)
            .scaleEffect(tilesFill ? 1 : 0.5)
            .animation(.spring(response: 0.5, dampingFraction: 0.7).delay(delay), value: tilesFill)
    }

    @ViewBuilder
    private func lightBulb(show: Bool, cell: CGFloat) -> some View {
        if show {
            Image(systemName: Sym.bulb)
                .foregroundColor(Color(hex: "0E1A2D"))
                .font(.system(size: cell * 0.4))
        }
    }

    private func profileLines(cell: CGFloat, gw: CGFloat, gh: CGFloat, ox: CGFloat, oy: CGFloat) -> some View {
        Path { p in
            for c in 0...cols {
                let x: CGFloat = ox + CGFloat(c) * cell
                p.move(to: CGPoint(x: x, y: oy)); p.addLine(to: CGPoint(x: x, y: oy + gh))
            }
            for r in 0...rows {
                let y: CGFloat = oy + CGFloat(r) * cell
                p.move(to: CGPoint(x: ox, y: y)); p.addLine(to: CGPoint(x: ox + gw, y: y))
            }
        }
        .stroke(AppColor.gridLine, lineWidth: 1.6)
    }
}
