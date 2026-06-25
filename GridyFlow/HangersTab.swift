//
//  HangersTab.swift
//  GridyFlow
//
//  The "Hangers" tab: Hanger Wire (06), Perimeter Angle (07) and
//  Install Sequence (15).
//

import SwiftUI

// MARK: - Hangers tab hub

struct HangersTabView: View {
    @EnvironmentObject var store: CeilingStore
    @EnvironmentObject var settings: AppSettings

    var body: some View {
        NavigationView {
            ScreenScaffold(title: "Hangers", subtitle: "Suspension, perimeter & install order",
                           icon: Sym.hangers) {
                if let c = store.selected {
                    let sol = GridEngine.solve(c)
                    CeilingSwitcher()
                    HStack(spacing: 10) {
                        MetricTile(value: "\(sol.hangerCount)", label: "Hangers", icon: Sym.hangers, tint: AppColor.secondary)
                        MetricTile(value: "\(Int(c.wireSpacingMM))", label: "Spacing mm", icon: Sym.ruler, tint: AppColor.gridLine)
                        MetricTile(value: String(format: "%.1fm", sol.perimeterMM / 1000), label: "Perimeter", icon: Sym.target, tint: AppColor.primary)
                    }
                    CardView(padding: 10) {
                        GridCanvasView(ceiling: c, showHangers: settings.showHangerDots, showFittings: false).frame(height: 190)
                    }
                    SectionTitle(text: "Suspension Steps", icon: Sym.list)
                    VStack(spacing: 10) {
                        NavCard(title: "Hanger Wire", subtitle: "Space wires along the runners",
                                icon: Sym.hangers, tint: AppColor.secondary) { HangerWireView(id: c.id) }
                        NavCard(title: "Perimeter Angle", subtitle: "Wall angle around the room",
                                icon: Sym.target, tint: AppColor.primary) { PerimeterAngleView(id: c.id) }
                        NavCard(title: "Install Sequence", subtitle: "Build in the right order",
                                icon: Sym.listNumber, tint: AppColor.gridLine,
                                badge: "\(c.installStep)/6") { InstallSequenceView(id: c.id) }
                    }
                } else {
                    NoCeilingState(message: "Create a ceiling in Rooms first to plan its suspension.")
                }
            }
            .navigationBarHidden(true)
            .dismissKeyboardToolbar()
        }
        .navigationViewStyle(StackNavigationViewStyle())
    }
}

// MARK: - 06 Hanger Wire

struct HangerWireView: View, CeilingScreen {
    let id: UUID
    @EnvironmentObject var store: CeilingStore
    @State private var toast: String?

    var body: some View {
        let c = ceiling
        let sol = GridEngine.solve(current)
        let sag = current.wireSpacingMM > 1350
        ScreenScaffold(title: "Hanger Wire", subtitle: "Space hanger wires along the runners.",
                       icon: Sym.hangers) {
            CardView(padding: 10) { GridCanvasView(ceiling: current, showHangers: true, showFittings: false).frame(height: 190) }

            FormCard("Suspension", icon: Sym.hangers, accent: AppColor.secondary) {
                SliderField(label: "Wire Spacing", value: c.wireSpacingMM, range: 600...1800, step: 50, tint: AppColor.secondary)
                Picker("", selection: c.fixingType) {
                    ForEach(["Anchor", "Shot Fire", "Eye Bolt", "Strap"], id: \.self) { Text($0).tag($0) }
                }.pickerStyle(SegmentedPickerStyle())
                SliderField(label: "Load Per Wire", value: c.loadKg, range: 1...10, step: 0.5, unit: "kg", tint: AppColor.primary)
            }

            if sag {
                InfoBanner(text: "Spacing over 1350 mm risks a sagging grid. Tighten to ≤1200 mm for a flat ceiling.",
                           icon: Sym.warnTri, tint: AppColor.statusWarn)
            } else {
                InfoBanner(text: "Spacing keeps the grid flat — no sag between wires.",
                           icon: Sym.checkCircle, tint: AppColor.statusOk)
            }

            FormCard("Result", icon: Sym.list, accent: AppColor.statusOk) {
                ResultRow(label: "Hanger wires", value: "\(sol.hangerCount)", icon: Sym.hangers, tint: AppColor.secondary)
                DividerLine()
                ResultRow(label: "Deck fixings (\(current.fixingType))", value: "\(sol.hangerCount)", icon: Sym.wrench)
                DividerLine()
                ResultRow(label: "Total load", value: String(format: "%.0f kg", Double(sol.hangerCount) * current.loadKg))
            }

            HStack(spacing: 10) {
                SecondaryButton(title: "Set Hangers", icon: Sym.hangers, fullWidth: true) {
                    Haptics.success(); toast = "\(sol.hangerCount) wires set"
                }
                GhostButton(title: "Keep", icon: Sym.check, fullWidth: true) { store.update(current); toast = "Saved" }
            }
            GhostButton(title: "Clear Fields", icon: Sym.trash, tint: AppColor.danger, fullWidth: true) {
                c.wrappedValue.wireSpacingMM = 1200; c.wrappedValue.loadKg = 3; c.wrappedValue.fixingType = "Anchor"; toast = "Reset"
            }
            NavPrimaryLink("Open Perimeter Angle", icon: Sym.target) { PerimeterAngleView(id: id) }
        }
        .navigationBarTitle("", displayMode: .inline)
        .dismissKeyboardToolbar()
        .toast($toast)
    }
}

// MARK: - 07 Perimeter Angle

struct PerimeterAngleView: View, CeilingScreen {
    let id: UUID
    @EnvironmentObject var store: CeilingStore
    @State private var toast: String?

    var body: some View {
        let c = ceiling
        let sol = GridEngine.solve(current)
        ScreenScaffold(title: "Perimeter Angle", subtitle: "Run the wall angle around the perimeter.",
                       icon: Sym.target) {
            CardView {
                // simple perimeter illustration
                GeometryReader { geo in
                    RoundedRectangle(cornerRadius: 6)
                        .stroke(AppColor.gridLine, lineWidth: 4)
                        .frame(width: geo.size.width - 30, height: geo.size.height - 24)
                        .position(x: geo.size.width / 2, y: geo.size.height / 2)
                        .overlay(Text("WALL ANGLE").font(AppFont.caption(10)).foregroundColor(AppColor.inkSecondary))
                }
                .frame(height: 120)
            }

            FormCard("Perimeter Profile", icon: Sym.target) {
                Picker("", selection: c.angleType) {
                    ForEach(["Wall Angle", "Shadow Mould", "Bullnose"], id: \.self) { Text($0).tag($0) }
                }.pickerStyle(SegmentedPickerStyle())
                SliderField(label: "Shadow Gap", value: c.shadowGapMM, range: 0...30, step: 1, tint: AppColor.secondary)
            }

            FormCard("Result", icon: Sym.ruler, accent: AppColor.statusOk) {
                ResultRow(label: "Perimeter length", value: String(format: "%.2f m", sol.perimeterMM / 1000), icon: Sym.ruler)
                DividerLine()
                ResultRow(label: "Corners", value: "\(sol.corners)", icon: Sym.target)
                DividerLine()
                ResultRow(label: "Angle lengths (3 m)", value: "\(Int(ceil(sol.perimeterMM / 1000 / 3))) pcs", icon: Sym.box)
            }

            HStack(spacing: 10) {
                SecondaryButton(title: "Set Perimeter", icon: Sym.target, fullWidth: true) {
                    Haptics.success(); toast = "Perimeter set"
                }
                GhostButton(title: "Keep", icon: Sym.check, fullWidth: true) { store.update(current); toast = "Saved" }
            }
            NavPrimaryLink("Open Drop & Clearance", icon: Sym.drop) { DropClearanceView(id: id) }
        }
        .navigationBarTitle("", displayMode: .inline)
        .dismissKeyboardToolbar()
        .toast($toast)
    }
}

// MARK: - 15 Install Sequence

struct InstallSequenceView: View, CeilingScreen {
    let id: UUID
    @EnvironmentObject var store: CeilingStore
    @State private var toast: String?

    private let steps: [(String, String, String)] = [
        ("Set Perimeter", "Fix the wall angle to the datum line", "ruler"),
        ("Level & String", "Lay laser datum and string lines", "ruler"),
        ("Hang Wires", "Drop and tension the hanger wires", "link"),
        ("Main Runners", "Clip the main runners to the wires", "square.grid.3x3.fill"),
        ("Cross Tees", "Lock cross tees into the runners", "rectangle.grid.2x2.fill"),
        ("Tiles & Fittings", "Drop tiles and place light/vent modules", "square.grid.2x2")
    ]

    var body: some View {
        let c = ceiling
        let done = current.installStep
        ScreenScaffold(title: "Install Sequence", subtitle: "Install in the right order.",
                       icon: Sym.listNumber) {
            FormCard("Progress", icon: Sym.speed, accent: AppColor.primary) {
                ProgressBar(value: Double(done) / Double(steps.count))
                Text("\(done) of \(steps.count) stages complete")
                    .font(AppFont.caption(12)).foregroundColor(AppColor.inkSecondary)
            }

            VStack(spacing: 10) {
                ForEach(Array(steps.enumerated()), id: \.offset) { idx, step in
                    let complete = idx < done
                    let isNext = idx == done
                    Button(action: {
                        Haptics.tap()
                        if complete { c.wrappedValue.installStep = idx }     // tap a done step to roll back
                        else if isNext { c.wrappedValue.installStep = idx + 1 } // advance
                    }) {
                        HStack(spacing: 12) {
                            ZStack {
                                Circle().fill(complete ? AppColor.statusOk : (isNext ? AppColor.primary : AppColor.cardSoft))
                                    .frame(width: 38, height: 38)
                                Image(systemName: complete ? Sym.check : step.2)
                                    .font(.system(size: 15, weight: .bold))
                                    .foregroundColor(complete || isNext ? Color(hex: "0E1A2D") : AppColor.inkMuted)
                            }
                            VStack(alignment: .leading, spacing: 2) {
                                Text("\(idx + 1). \(step.0)").font(AppFont.heading(15)).foregroundColor(AppColor.ink)
                                Text(step.1).font(AppFont.caption(11)).foregroundColor(AppColor.inkSecondary)
                            }
                            Spacer()
                            if complete { Image(systemName: Sym.checkCircle).foregroundColor(AppColor.statusOk) }
                            else if isNext { Text("Next").font(AppFont.caption(10)).foregroundColor(AppColor.primary) }
                        }
                        .padding(12)
                        .background(AppColor.card)
                        .clipShape(RoundedRectangle(cornerRadius: 14))
                        .overlay(RoundedRectangle(cornerRadius: 14).stroke(isNext ? AppColor.primary : AppColor.cardBorder.opacity(0.6), lineWidth: isNext ? 1.5 : 1))
                    }
                    .buttonStyle(PlainButtonStyle())
                }
            }

            HStack(spacing: 10) {
                SecondaryButton(title: "Set Sequence", icon: Sym.play, fullWidth: true) {
                    if done < steps.count { c.wrappedValue.installStep = done + 1 }
                    Haptics.success(); toast = "Advanced to stage \(min(done + 1, steps.count))"
                }
                GhostButton(title: "Keep", icon: Sym.check, fullWidth: true) { store.update(current); toast = "Saved" }
            }
            GhostButton(title: "Reset Sequence", icon: Sym.arrowClockwise, tint: AppColor.danger, fullWidth: true) {
                c.wrappedValue.installStep = 0; toast = "Sequence reset"
            }
            NavPrimaryLink("Open Defect Note", icon: Sym.warnTri) { DefectNoteView(id: id) }
        }
        .navigationBarTitle("", displayMode: .inline)
        .dismissKeyboardToolbar()
        .toast($toast)
    }
}

// MARK: - Progress bar

struct ProgressBar: View {
    let value: Double  // 0...1
    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                Capsule().fill(AppColor.cardSoft).frame(height: 10)
                Capsule().fill(LinearGradient(colors: [AppColor.primaryHi, AppColor.primary], startPoint: .leading, endPoint: .trailing))
                    .frame(width: max(geo.size.width * CGFloat(min(max(value, 0), 1)), 0), height: 10)
            }
        }
        .frame(height: 10)
    }
}
