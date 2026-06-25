//
//  OnboardingView.swift
//  GridyFlow
//
//  Four "grid-drop" onboarding screens, each with a unique interactive
//  element: tap (O1), drag (O2), tilt/gyro parallax (O3), long-press (O4).
//  All looping animation stops on disappear. Completion is persisted to
//  @AppStorage("hasCompletedOnboarding") and seeds the first ceiling.
//

import SwiftUI
import CoreMotion

// MARK: - Motion manager for tilt parallax

final class MotionManager: ObservableObject {
    private let manager = CMMotionManager()
    @Published var roll: Double = 0
    @Published var pitch: Double = 0

    func start() {
        guard manager.isDeviceMotionAvailable else { return }
        manager.deviceMotionUpdateInterval = 1 / 30
        manager.startDeviceMotionUpdates(to: .main) { [weak self] motion, _ in
            guard let m = motion else { return }
            self?.roll = m.attitude.roll
            self?.pitch = m.attitude.pitch
        }
    }
    func stop() { manager.stopDeviceMotionUpdates(); roll = 0; pitch = 0 }
}

struct OnboardingView: View {
    @EnvironmentObject var store: CeilingStore
    @EnvironmentObject var settings: AppSettings
    @AppStorage("hasCompletedOnboarding") private var done = false

    @State private var page = 0
    @State private var isVisible = true

    // Shared captured values
    @State private var module: TileModule = .m600x600
    @State private var length: Double = 4000
    @State private var width: Double = 3000
    @State private var drop: Double = 200
    @State private var shape: RoomShape = .rectangle
    @State private var title: String = "First Ceiling"
    @State private var priority: Priority = .medium
    @State private var photo: Data? = nil
    @State private var dropReason: String = "Services"

    var body: some View {
        ZStack {
            AppColor.background.ignoresSafeArea()

            VStack(spacing: 0) {
                // Top bar: skip + dots
                HStack {
                    PageDots(count: 4, index: page)
                    Spacer()
                    Button("Skip") { finish(createSample: false, createNow: false) }
                        .font(AppFont.semibold(15))
                        .foregroundColor(AppColor.onBgSecondary)
                }
                .padding(.horizontal, 22).padding(.top, 14)

                TabView(selection: $page) {
                    o1.tag(0)
                    o2.tag(1)
                    o3.tag(2)
                    o4.tag(3)
                }
                .tabViewStyle(PageTabViewStyle(indexDisplayMode: .never))
                .animation(.easeInOut, value: page)

                // Bottom navigation
                HStack(spacing: 12) {
                    if page > 0 {
                        GhostButton(title: "Back", icon: "chevron.left") {
                            withAnimation { page -= 1 }
                        }
                    }
                    PrimaryButton(title: bottomTitle, icon: page == 3 ? Sym.plusCircle : Sym.arrowRight) {
                        if page < 3 { withAnimation { page += 1 } }
                    }
                }
                .padding(.horizontal, 22).padding(.bottom, 22)
                .opacity(page == 3 ? 0.35 : 1) // on O4 the action buttons drive completion
                .disabled(page == 3)
            }
        }
        .onAppear {
            isVisible = true
            module = settings.defaultModule
            length = settings.obLength; width = settings.obWidth; drop = settings.obDrop
        }
        .onDisappear { isVisible = false }
    }

    private var bottomTitle: String {
        switch page {
        case 0: return "Enter \(module.label)"
        case 1: return "Set Room Size"
        case 2: return "Set Drop Height"
        default: return "Create Ceiling Record"
        }
    }

    // MARK: - O1 Grid Sky Entry (tap)

    private var o1: some View {
        OnboardingScaffold(
            title: "Grid Sky Entry",
            subtitle: "Turn a ceiling into a clear grid plan.",
            scene: { O1Scene(module: module, isVisible: isVisible) }
        ) {
            VStack(alignment: .leading, spacing: 16) {
                Text("Tip: tap the ceiling to drop the grid.")
                    .font(AppFont.caption(12)).foregroundColor(AppColor.onBgSecondary)
                PillPicker(label: "Tile Module",
                           options: TileModule.allCases.map { ($0, $0.label) },
                           selection: $module)
                    .onChange(of: module) { settings.defaultModule = $0 }
                PillPicker(label: "Use Frequency",
                           options: [("Often","Often"),("Sometimes","Sometimes"),("Rarely","Rarely")],
                           selection: $settings.useFrequency)
            }
            .padding(16)
            .background(cardBG)
        }
    }

    // MARK: - O2 Room Size (drag)

    private var o2: some View {
        OnboardingScaffold(
            title: "Room Size",
            subtitle: "Set the room size for the grid.",
            scene: { O2Scene(length: $length, width: $width, module: module) }
        ) {
            VStack(alignment: .leading, spacing: 14) {
                Text("Drag the corner handle to size the room.")
                    .font(AppFont.caption(12)).foregroundColor(AppColor.onBgSecondary)
                HStack(spacing: 12) {
                    miniReadout("Length", "\(Int(length)) mm")
                    miniReadout("Width", "\(Int(width)) mm")
                }
                PillPicker(label: "Shape",
                           options: RoomShape.allCases.map { ($0, $0.label) },
                           selection: $shape)
            }
            .padding(16)
            .background(cardBG)
            .onChange(of: length) { settings.obLength = $0 }
            .onChange(of: width) { settings.obWidth = $0 }
        }
    }

    // MARK: - O3 Drop Height (slider + tilt parallax)

    private var o3: some View {
        OnboardingScaffold(
            title: "Drop Height",
            subtitle: "Set how far the ceiling drops.",
            scene: { O3Scene(drop: drop, isVisible: isVisible) }
        ) {
            VStack(alignment: .leading, spacing: 14) {
                Text("Tilt your device — the plenum shifts in 3D.")
                    .font(AppFont.caption(12)).foregroundColor(AppColor.onBgSecondary)
                HStack {
                    Text("Drop Below Deck").font(AppFont.semibold(14)).foregroundColor(AppColor.ink)
                    Spacer()
                    Text("\(Int(drop)) mm").font(AppFont.mono(15)).foregroundColor(AppColor.primary)
                }
                Slider(value: $drop, in: 80...600, step: 10)
                    .accentColor(AppColor.primary)
                    .onChange(of: drop) { settings.obDrop = $0 }
                PillPicker(label: "Reason for Drop",
                           options: [("Minimal","Minimal Drop"),("Services","For Services"),("Lights","For Lights")],
                           selection: $dropReason)
            }
            .padding(16)
            .background(cardBG)
        }
    }

    // MARK: - O4 First Ceiling Record (long-press)

    private var o4: some View {
        OnboardingScaffold(
            title: "First Ceiling Record",
            subtitle: "Create one ceiling now or start empty.",
            scene: { O4Scene(isVisible: isVisible) }
        ) {
            VStack(alignment: .leading, spacing: 14) {
                LabeledField(label: "Ceiling Title", placeholder: "e.g. Office Ceiling", text: $title)
                HStack(spacing: 12) {
                    miniReadout("Date", shortDate(Date()))
                    VStack(alignment: .leading, spacing: 6) {
                        Text("PRIORITY").font(AppFont.caption(11)).foregroundColor(AppColor.inkSecondary)
                        Picker("", selection: $priority) {
                            ForEach(Priority.allCases) { Text($0.label).tag($0) }
                        }.pickerStyle(SegmentedPickerStyle())
                    }
                }
                HoldToCreate(title: "Hold to Create Ceiling") {
                    finish(createSample: false, createNow: true)
                }
                HStack(spacing: 12) {
                    SecondaryButton(title: "Use Sample", icon: Sym.stack, fullWidth: true) {
                        finish(createSample: true, createNow: false)
                    }
                    GhostButton(title: "Start Empty", fullWidth: true) {
                        finish(createSample: false, createNow: false)
                    }
                }
            }
            .padding(16)
            .background(cardBG)
        }
    }

    // MARK: - Helpers

    private var cardBG: some View {
        RoundedRectangle(cornerRadius: 18).fill(AppColor.card)
            .overlay(RoundedRectangle(cornerRadius: 18).stroke(AppColor.cardBorder.opacity(0.5), lineWidth: 1))
    }

    private func miniReadout(_ label: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(label.uppercased()).font(AppFont.caption(10)).foregroundColor(AppColor.inkSecondary)
            Text(value).font(AppFont.semibold(15)).foregroundColor(AppColor.ink)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(10)
        .background(AppColor.cardSoft)
        .clipShape(RoundedRectangle(cornerRadius: 10))
    }

    private func shortDate(_ d: Date) -> String {
        let f = DateFormatter(); f.dateFormat = "d MMM yyyy"; return f.string(from: d)
    }

    private func finish(createSample: Bool, createNow: Bool) {
        if createSample {
            store.loadSample()
        } else if createNow {
            var c = Ceiling()
            c.title = title.isEmpty ? "First Ceiling" : title
            c.module = module
            c.lengthMM = length; c.widthMM = width; c.dropMM = drop
            c.shape = shape
            c.priority = priority
            c.coverPhoto = photo
            c.status = .inProgress
            store.add(c)
        }
        withAnimation(.spring()) { done = true }
    }
}

// MARK: - Scaffold + page dots

private struct OnboardingScaffold<Scene: View, Controls: View>: View {
    let title: String
    let subtitle: String
    let scene: () -> Scene
    let controls: () -> Controls

    init(title: String, subtitle: String,
         @ViewBuilder scene: @escaping () -> Scene,
         @ViewBuilder controls: @escaping () -> Controls) {
        self.title = title; self.subtitle = subtitle
        self.scene = scene; self.controls = controls
    }

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 18) {
                scene()
                    .frame(height: 230)
                    .frame(maxWidth: .infinity)
                VStack(alignment: .leading, spacing: 6) {
                    Text(title).font(AppFont.title(28)).foregroundColor(AppColor.onBg)
                    Text(subtitle).font(AppFont.body(15)).foregroundColor(AppColor.onBgSecondary)
                }
                controls()
            }
            .padding(.horizontal, 22).padding(.top, 8).padding(.bottom, 24)
        }
    }
}

struct PageDots: View {
    let count: Int
    let index: Int
    var body: some View {
        HStack(spacing: 7) {
            ForEach(0..<count, id: \.self) { i in
                Capsule()
                    .fill(i == index ? AppColor.primary : AppColor.onBgSecondary.opacity(0.4))
                    .frame(width: i == index ? 22 : 7, height: 7)
                    .animation(.spring(response: 0.4, dampingFraction: 0.7), value: index)
            }
        }
    }
}

// MARK: - Scene 1 (tap to drop)

private struct O1Scene: View {
    let module: TileModule
    let isVisible: Bool
    @State private var drop: CGFloat = 0
    @State private var burst = false

    var body: some View {
        GeometryReader { geo in
            let cols = module == .m600x1200 ? 3 : 4
            let rows = 4
            let cell = min(geo.size.width / CGFloat(cols + 1), 50)
            let cellH = module == .m600x1200 ? cell * 1.4 : cell
            let gw = cell * CGFloat(cols)
            let gh = cellH * CGFloat(rows)
            let ox = (geo.size.width - gw) / 2
            let oy: CGFloat = 22

            ZStack(alignment: .topLeading) {
                gridShape(cols: cols, rows: rows, cell: cell, cellH: cellH, gw: gw, gh: gh, ox: ox, oy: oy)
                    .offset(y: (drop - 1) * 80)
                    .opacity(Double(drop))
                    .scaleEffect(burst ? 1.05 : 1)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .contentShape(Rectangle())
            .onTapGesture { triggerDrop() }
        }
        .background(sceneBG)
        .onAppear { triggerDrop() }
        .onChange(of: module) { _ in triggerDrop() }
    }

    private func triggerDrop() {
        guard isVisible else { return }
        Haptics.tap()
        drop = 0; burst = false
        withAnimation(.spring(response: 0.7, dampingFraction: 0.7)) { drop = 1 }
        withAnimation(.spring(response: 0.4, dampingFraction: 0.5).delay(0.5)) { burst = true }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.9) { withAnimation { burst = false } }
    }

    private func gridShape(cols: Int, rows: Int, cell: CGFloat, cellH: CGFloat, gw: CGFloat, gh: CGFloat, ox: CGFloat, oy: CGFloat) -> some View {
        ZStack {
            ForEach(0..<rows, id: \.self) { r in
                ForEach(0..<cols, id: \.self) { c in
                    let lit = (r == 1 && c == min(2, cols - 1))
                    RoundedRectangle(cornerRadius: 3)
                        .fill(lit ? AppColor.lightModule : AppColor.tileFill)
                        .frame(width: cell - 4, height: cellH - 4)
                        .position(x: ox + CGFloat(c) * cell + cell / 2, y: oy + CGFloat(r) * cellH + cellH / 2)
                }
            }
            Path { p in
                for c in 0...cols { let x = ox + CGFloat(c) * cell; p.move(to: .init(x: x, y: oy)); p.addLine(to: .init(x: x, y: oy + gh)) }
                for r in 0...rows { let y = oy + CGFloat(r) * cellH; p.move(to: .init(x: ox, y: y)); p.addLine(to: .init(x: ox + gw, y: y)) }
            }
            .stroke(AppColor.gridLine, lineWidth: 1.6)
        }
    }
}

// MARK: - Scene 2 (drag to size)

private struct O2Scene: View {
    @Binding var length: Double
    @Binding var width: Double
    let module: TileModule

    var body: some View {
        GeometryReader { geo in
            let maxW = geo.size.width - 80
            let maxH = geo.size.height - 60
            let w = CGFloat(length / 8000) * maxW + 60
            let h = CGFloat(width / 6000) * maxH + 50
            let ox = (geo.size.width - w) / 2
            let oy = (geo.size.height - h) / 2

            ZStack {
                // mini live grid
                GridCanvasView(ceiling: previewCeiling, showHangers: false, showFittings: false)
                    .frame(width: w, height: h)
                    .position(x: geo.size.width / 2, y: geo.size.height / 2)

                // drag handle (bottom-right)
                Circle()
                    .fill(AppColor.primary)
                    .frame(width: 30, height: 30)
                    .overlay(Image(systemName: "arrow.up.left.and.arrow.down.right").font(.system(size: 12, weight: .bold)).foregroundColor(Color(hex: "0E1A2D")))
                    .shadow(color: AppColor.orangeGlow, radius: 8)
                    .position(x: ox + w, y: oy + h)
                    .gesture(
                        DragGesture()
                            .onChanged { v in
                                let nl = Double((v.location.x - geo.size.width / 2) / maxW * 8000) * 2
                                let nw = Double((v.location.y - geo.size.height / 2) / maxH * 6000) * 2
                                length = min(max(nl, 1500), 9000)
                                width = min(max(nw, 1200), 7000)
                            }
                    )
            }
        }
        .background(sceneBG)
    }

    private var previewCeiling: Ceiling {
        var c = Ceiling(); c.lengthMM = length; c.widthMM = width; c.module = module
        c.runnerSpacingMM = 1200; return c
    }
}

// MARK: - Scene 3 (tilt parallax)

private struct O3Scene: View {
    let drop: Double
    let isVisible: Bool
    @StateObject private var motion = MotionManager()

    var body: some View {
        GeometryReader { geo in
            let dx = CGFloat(motion.roll) * 26
            let dy = CGFloat(motion.pitch) * 18
            let gridY = CGFloat(drop / 600) * 70

            ZStack {
                // deck (ceiling slab)
                RoundedRectangle(cornerRadius: 6)
                    .fill(AppColor.backgroundDeep)
                    .frame(width: geo.size.width - 50, height: 26)
                    .overlay(Text("DECK").font(AppFont.caption(10)).foregroundColor(AppColor.onBgSecondary))
                    .position(x: geo.size.width / 2 + dx * 0.3, y: 40)

                // plenum services (parallax layer)
                HStack(spacing: 14) {
                    Capsule().fill(AppColor.statusWork).frame(width: 70, height: 8)
                    Capsule().fill(AppColor.secondary).frame(width: 44, height: 8)
                    Capsule().fill(AppColor.danger.opacity(0.8)).frame(width: 30, height: 8)
                }
                .position(x: geo.size.width / 2 + dx, y: 60 + gridY * 0.5 + dy)

                // dropped grid
                miniGrid
                    .frame(width: geo.size.width - 60, height: 90)
                    .position(x: geo.size.width / 2 + dx * 0.6, y: 100 + gridY + dy * 0.5)

                // wires
                Path { p in
                    let top: CGFloat = 53
                    let bottom: CGFloat = 100 + gridY
                    for i in 0..<5 {
                        let x = geo.size.width / 2 - 90 + CGFloat(i) * 45 + dx * 0.45
                        p.move(to: CGPoint(x: x, y: top)); p.addLine(to: CGPoint(x: x, y: bottom))
                    }
                }
                .stroke(AppColor.hanger.opacity(0.55), lineWidth: 1)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .background(sceneBG)
        .onAppear { if isVisible { motion.start() } }
        .onDisappear { motion.stop() }
    }

    private var miniGrid: some View {
        GeometryReader { g in
            let cols = 6, rows = 2
            let cw = g.size.width / CGFloat(cols)
            let ch = g.size.height / CGFloat(rows)
            ZStack {
                ForEach(0..<rows, id: \.self) { r in
                    ForEach(0..<cols, id: \.self) { c in
                        RoundedRectangle(cornerRadius: 2)
                            .fill(AppColor.tileFill)
                            .frame(width: cw - 3, height: ch - 3)
                            .position(x: cw * CGFloat(c) + cw / 2, y: ch * CGFloat(r) + ch / 2)
                    }
                }
                Path { p in
                    for c in 0...cols { p.move(to: .init(x: cw * CGFloat(c), y: 0)); p.addLine(to: .init(x: cw * CGFloat(c), y: g.size.height)) }
                    for r in 0...rows { p.move(to: .init(x: 0, y: ch * CGFloat(r))); p.addLine(to: .init(x: g.size.width, y: ch * CGFloat(r))) }
                }.stroke(AppColor.gridLine, lineWidth: 1.4)
            }
        }
    }
}

// MARK: - Scene 4 (the finished sample)

private struct O4Scene: View {
    let isVisible: Bool
    @State private var float = false
    var body: some View {
        ZStack {
            GridCanvasView(ceiling: sample)
                .frame(height: 200)
                .padding(.horizontal, 20)
                .offset(y: float ? -6 : 6)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(sceneBG)
        .onAppear {
            guard isVisible else { return }
            withAnimation(.easeInOut(duration: 2).repeatForever(autoreverses: true)) { float = true }
        }
        .onDisappear { float = false }
    }
    private var sample: Ceiling {
        var c = Ceiling(); c.lengthMM = 4800; c.widthMM = 3600
        c.module = .m600x600; c.runnerSpacingMM = 1200; c.wireSpacingMM = 1200
        c.fittings = [Fitting(kind: .light, col: 2, row: 1), Fitting(kind: .light, col: 5, row: 3),
                      Fitting(kind: .diffuser, col: 4, row: 2)]
        return c
    }
}

// MARK: - Long-press confirm control

private struct HoldToCreate: View {
    let title: String
    let action: () -> Void
    @State private var progress: CGFloat = 0
    @State private var holding = false
    @State private var timer: Timer?

    var body: some View {
        ZStack {
            Capsule().fill(AppColor.cardSoft)
            Capsule().fill(AppColor.primary)
                .scaleEffect(x: progress, y: 1, anchor: .leading)
                .clipShape(Capsule())
            HStack(spacing: 8) {
                Image(systemName: Sym.plusCircle)
                Text(progress >= 1 ? "Creating…" : title)
            }
            .font(AppFont.heading(16))
            .foregroundColor(Color(hex: "0E1A2D"))
        }
        .frame(height: 52)
        .overlay(Capsule().stroke(AppColor.primary, lineWidth: 1.5))
        .gesture(
            LongPressGesture(minimumDuration: 0.01)
                .onChanged { _ in startHold() }
                .onEnded { _ in }
        )
        .simultaneousGesture(
            DragGesture(minimumDistance: 0)
                .onEnded { _ in endHold() }
        )
    }

    private func startHold() {
        guard !holding else { return }
        holding = true
        Haptics.tap()
        timer = Timer.scheduledTimer(withTimeInterval: 0.02, repeats: true) { t in
            progress += 0.02 / 0.9
            if progress >= 1 {
                progress = 1; t.invalidate(); holding = false
                Haptics.success(); action()
            }
        }
    }
    private func endHold() {
        holding = false
        timer?.invalidate()
        if progress < 1 { withAnimation(.spring()) { progress = 0 } }
    }
}

// Shared faint scene background
private var sceneBG: some View {
    RoundedRectangle(cornerRadius: 20)
        .fill(AppColor.backgroundSoft)
        .overlay(RoundedRectangle(cornerRadius: 20).stroke(AppColor.divider, lineWidth: 1))
}
