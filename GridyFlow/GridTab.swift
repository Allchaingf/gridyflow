//
//  GridTab.swift
//  GridyFlow
//
//  The "Grid" tab and its functional screens: Grid Layout (03),
//  Border & Centering (04), Drop & Clearance (08), Lights & Diffusers (09),
//  Services Above (10), Level & String (11) and Layout Board (14).
//  All operate on the currently selected ceiling through the store binding.
//

import SwiftUI

// MARK: - Grid tab hub

struct GridTabView: View {
    @EnvironmentObject var store: CeilingStore
    @EnvironmentObject var settings: AppSettings

    var body: some View {
        NavigationView {
            ScreenScaffold(title: "Grid", subtitle: "Lay the frame and centre the tiles",
                           icon: Sym.grid) {
                if let c = store.selected {
                    gridHub(c)
                } else {
                    NoCeilingState(message: "Create a ceiling in Rooms first, then design its grid here.")
                }
            }
            .navigationBarHidden(true)
            .dismissKeyboardToolbar()
        }
        .navigationViewStyle(StackNavigationViewStyle())
    }

    @ViewBuilder
    private func gridHub(_ c: Ceiling) -> some View {
        let sol = GridEngine.solve(c)
        CeilingSwitcher()

        // Live canvas
        CardView(padding: 10) {
            VStack(spacing: 8) {
                GridCanvasView(ceiling: c, showHangers: settings.showHangerDots, showFittings: settings.showFittings)
                    .frame(height: 220)
                HStack(spacing: 14) {
                    legend(AppColor.gridLine, "Profiles")
                    legend(AppColor.tileFill, "Tiles")
                    legend(AppColor.hanger, "Hangers")
                    legend(AppColor.primary, "Lights")
                }
            }
        }

        HStack(spacing: 10) {
            MetricTile(value: "\(sol.totalTiles)", label: "Tiles", icon: Sym.tiles, tint: AppColor.gridLine)
            MetricTile(value: sol.hasSlivers ? "Slivers" : "Equal", label: "Borders",
                       icon: sol.hasSlivers ? Sym.warnTri : Sym.checkCircle,
                       tint: sol.hasSlivers ? AppColor.statusWarn : AppColor.statusOk)
            MetricTile(value: "\(GridEngine.readiness(c))%", label: "Ready", icon: Sym.speed, tint: AppColor.primary)
        }

        SectionTitle(text: "Design Steps", icon: Sym.slider)
        VStack(spacing: 10) {
            NavCard(title: "Grid Layout", subtitle: "Main runners & cross tees",
                    icon: Sym.grid, tint: AppColor.gridLine) { GridLayoutView(id: c.id) }
            NavCard(title: "Border & Centering", subtitle: "Balance edge tiles, kill slivers",
                    icon: Sym.target, tint: AppColor.primary,
                    badge: sol.hasSlivers ? "Fix" : nil) { BorderCenteringView(id: c.id) }
            NavCard(title: "Lights & Diffusers", subtitle: "Fit fittings into grid cells",
                    icon: Sym.bulb, tint: AppColor.primary, badge: "\(c.fittings.count)") { LightsDiffusersView(id: c.id) }
            NavCard(title: "Drop & Clearance", subtitle: "Plenum gap above the grid",
                    icon: Sym.drop, tint: AppColor.statusWork,
                    badge: GridEngine.clearanceOK(c) ? nil : "Low") { DropClearanceView(id: c.id) }
            NavCard(title: "Services Above", subtitle: "Ducts, pipes & cable conflicts",
                    icon: Sym.wind, tint: AppColor.statusWork, badge: "\(c.services.count)") { ServicesAboveView(id: c.id) }
            NavCard(title: "Level & String Line", subtitle: "Set a flat datum",
                    icon: Sym.level, tint: AppColor.secondary) { LevelStringView(id: c.id) }
            NavCard(title: "Layout Board", subtitle: "Whole ceiling in one plan",
                    icon: Sym.layers, tint: AppColor.gridLine) { LayoutBoardView(id: c.id) }
        }
    }

    private func legend(_ color: Color, _ text: String) -> some View {
        HStack(spacing: 5) {
            RoundedRectangle(cornerRadius: 3).fill(color).frame(width: 12, height: 12)
            Text(text).font(AppFont.caption(11)).foregroundColor(AppColor.inkSecondary)
        }
    }
}

// MARK: - Shared base for ceiling sub-screens

/// Convenience for any screen bound to a single ceiling.
protocol CeilingScreen {
    var id: UUID { get }
    var store: CeilingStore { get }
}
extension CeilingScreen {
    var ceiling: Binding<Ceiling> { store.binding(for: id) }
    var current: Ceiling { store.ceilings.first(where: { $0.id == id }) ?? Ceiling() }
}

// MARK: - 03 Grid Layout

struct GridLayoutView: View, CeilingScreen {
    let id: UUID
    @EnvironmentObject var store: CeilingStore
    @State private var toast: String?

    var body: some View {
        let c = ceiling
        ScreenScaffold(title: "Grid Layout", subtitle: "Lay main runners and cross tees.",
                       icon: Sym.grid) {
            CardView(padding: 10) { GridCanvasView(ceiling: current, showHangers: false).frame(height: 200) }

            FormCard("Frame Setup", icon: Sym.grid, accent: AppColor.gridLine) {
                EnumSegment(label: "Module",
                            options: TileModule.allCases, title: { $0.label },
                            selection: c.module)
                if current.module == .custom {
                    HStack(spacing: 12) {
                        NumberField(label: "Tile W", value: c.customTileW, unit: "mm", range: 100...2000)
                        NumberField(label: "Tile H", value: c.customTileH, unit: "mm", range: 100...2000)
                    }
                }
                EnumSegment(label: "Runner Direction",
                            options: RunnerDirection.allCases, title: { $0.label },
                            selection: c.runnerDirection)
                HStack(spacing: 12) {
                    NumberField(label: "Runner Spacing", value: c.runnerSpacingMM, unit: "mm", range: 300...2400)
                    NumberField(label: "Cross Tee", value: c.crossTeeMM, unit: "mm", range: 300...1200)
                }
            }

            let sol = GridEngine.solve(current)
            FormCard("Frame Result", icon: Sym.checkCircle, accent: AppColor.statusOk) {
                ResultRow(label: "Main runners", value: "\(sol.mainRunners.count + 2)", icon: Sym.grid, tint: AppColor.gridLine)
                DividerLine()
                ResultRow(label: "Cells across", value: "\(sol.xAxis.totalCells) × \(sol.yAxis.totalCells)", icon: Sym.tiles)
                DividerLine()
                ResultRow(label: "Floor area", value: String(format: "%.2f m²", sol.areaM2), icon: Sym.ruler)
            }

            actionButtons(c)
            NavPrimaryLink("Open Border & Centering", icon: Sym.target) { BorderCenteringView(id: id) }
        }
        .navigationBarTitle("", displayMode: .inline)
        .dismissKeyboardToolbar()
        .toast($toast)
    }

    @ViewBuilder
    private func actionButtons(_ c: Binding<Ceiling>) -> some View {
        HStack(spacing: 10) {
            SecondaryButton(title: "Build Grid", icon: Sym.wand, fullWidth: true) {
                Haptics.success(); toast = "Grid built — \(GridEngine.solve(current).totalTiles) cells"
            }
            GhostButton(title: "Keep", icon: Sym.check, fullWidth: true) {
                store.update(current); toast = "Grid saved"
            }
        }
        GhostButton(title: "Clear Fields", icon: Sym.trash, tint: AppColor.danger, fullWidth: true) {
            c.wrappedValue.runnerSpacingMM = 1200
            c.wrappedValue.crossTeeMM = 600
            c.wrappedValue.module = .m600x600
            toast = "Reset to defaults"
        }
    }
}

// MARK: - 04 Border & Centering

struct BorderCenteringView: View, CeilingScreen {
    let id: UUID
    @EnvironmentObject var store: CeilingStore
    @State private var toast: String?

    var body: some View {
        let c = ceiling
        let sol = GridEngine.solve(current)
        ScreenScaffold(title: "Border & Centering", subtitle: "Center the grid so borders aren't slivers.",
                       icon: Sym.target) {
            CardView(padding: 10) { GridCanvasView(ceiling: current, showHangers: false, highlightSlivers: true).frame(height: 200) }

            if sol.hasSlivers {
                InfoBanner(text: "Edge tiles are thin slivers (\(Int(sol.sliverSizeMM)) mm). Turn on \"Avoid Slivers\" to drop a tile and grow the borders.",
                           icon: Sym.warnTri, tint: AppColor.statusWarn)
            } else {
                InfoBanner(text: "Borders are balanced and equal on both sides — a clean, professional edge.",
                           icon: Sym.checkCircle, tint: AppColor.statusOk)
            }

            FormCard("Centering", icon: Sym.target) {
                ToggleRow(label: "Center Grid", subtitle: "Equal border tiles on opposite walls", isOn: c.centerGrid)
                DividerLine()
                ToggleRow(label: "Avoid Slivers", subtitle: "Grow narrow borders to half a tile+", isOn: c.avoidSlivers)
                DividerLine()
                SliderField(label: "Manual Center Offset", value: c.manualOffsetMM,
                            range: -300...300, step: 5, unit: "mm")
            }

            FormCard("Border Result", icon: Sym.ruler, accent: AppColor.statusOk) {
                ResultRow(label: "Border tile (length)", value: sol.xAxis.hasBorder ? "\(Int(sol.xAxis.border)) mm" : "Full tile",
                          tint: sol.xAxis.hasBorder ? AppColor.ink : AppColor.statusOk)
                DividerLine()
                ResultRow(label: "Border tile (width)", value: sol.yAxis.hasBorder ? "\(Int(sol.yAxis.border)) mm" : "Full tile",
                          tint: sol.yAxis.hasBorder ? AppColor.ink : AppColor.statusOk)
                DividerLine()
                ResultRow(label: "Equal borders", value: sol.borderEqual ? "Yes" : "No",
                          icon: Sym.checkCircle, tint: sol.borderEqual ? AppColor.statusOk : AppColor.statusWarn)
            }

            HStack(spacing: 10) {
                SecondaryButton(title: "Center Grid", icon: Sym.target, fullWidth: true) {
                    c.wrappedValue.centerGrid = true
                    Haptics.success(); toast = "Grid centered"
                }
                GhostButton(title: "Keep", icon: Sym.check, fullWidth: true) { store.update(current); toast = "Centering saved" }
            }
            GhostButton(title: "Clear Fields", icon: Sym.trash, tint: AppColor.danger, fullWidth: true) {
                c.wrappedValue.manualOffsetMM = 0; c.wrappedValue.centerGrid = true; c.wrappedValue.avoidSlivers = true
                toast = "Reset"
            }
            NavPrimaryLink("Open Tile Count", icon: Sym.tiles) { TileCountView(id: id) }
        }
        .navigationBarTitle("", displayMode: .inline)
        .dismissKeyboardToolbar()
        .toast($toast)
    }
}

// MARK: - 08 Drop & Clearance

struct DropClearanceView: View, CeilingScreen {
    let id: UUID
    @EnvironmentObject var store: CeilingStore
    @State private var toast: String?

    var body: some View {
        let c = ceiling
        let ok = GridEngine.clearanceOK(current)
        ScreenScaffold(title: "Drop & Clearance", subtitle: "Check the plenum clearance above the grid.",
                       icon: Sym.drop) {
            ClearanceDiagram(ceiling: current).frame(height: 170)

            InfoBanner(text: ok
                       ? "Drop of \(Int(current.dropMM)) mm clears services and light fittings above the grid."
                       : "Drop is too shallow. Increase it above \(Int(max(current.minPlenumMM, current.serviceClearanceMM, current.lightDepthMM))) mm so services and lights fit.",
                       icon: ok ? Sym.checkCircle : Sym.warnTri,
                       tint: ok ? AppColor.statusOk : AppColor.statusWarn)

            FormCard("Plenum", icon: Sym.drop, accent: AppColor.statusWork) {
                SliderField(label: "Drop Below Deck", value: c.dropMM, range: 80...800, step: 10)
                DividerLine()
                NumberField(label: "Service Clearance", value: c.serviceClearanceMM, unit: "mm", range: 0...600)
                NumberField(label: "Light Fitting Depth", value: c.lightDepthMM, unit: "mm", range: 0...400)
                NumberField(label: "Min Plenum Required", value: c.minPlenumMM, unit: "mm", range: 0...600)
            }

            FormCard("Clearance Check", icon: Sym.shield, accent: ok ? AppColor.statusOk : AppColor.statusWarn) {
                ResultRow(label: "Drop", value: "\(Int(current.dropMM)) mm", tint: AppColor.ink)
                DividerLine()
                ResultRow(label: "Needed", value: "\(Int(max(current.minPlenumMM, current.serviceClearanceMM, current.lightDepthMM))) mm")
                DividerLine()
                ResultRow(label: "Status", value: ok ? "Clears" : "Too shallow",
                          icon: ok ? Sym.checkCircle : Sym.warnTri,
                          tint: ok ? AppColor.statusOk : AppColor.statusWarn)
            }

            HStack(spacing: 10) {
                SecondaryButton(title: "Check Clearance", icon: Sym.shield, fullWidth: true) {
                    ok ? Haptics.success() : Haptics.warn()
                    toast = ok ? "Clearance OK" : "Increase the drop"
                }
                GhostButton(title: "Keep", icon: Sym.check, fullWidth: true) { store.update(current); toast = "Saved" }
            }
            NavPrimaryLink("Open Lights & Diffusers", icon: Sym.bulb) { LightsDiffusersView(id: id) }
        }
        .navigationBarTitle("", displayMode: .inline)
        .dismissKeyboardToolbar()
        .toast($toast)
    }
}

/// Section diagram: deck, plenum gap, grid line.
struct ClearanceDiagram: View {
    let ceiling: Ceiling
    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width - 28
            let gap = CGFloat(min(max(ceiling.dropMM / 800, 0.12), 0.7)) * (geo.size.height - 60)
            ZStack(alignment: .top) {
                RoundedRectangle(cornerRadius: 12).fill(AppColor.card)
                VStack(spacing: 0) {
                    // Deck
                    ZStack {
                        Rectangle().fill(AppColor.backgroundDeep).frame(height: 26)
                        Text("STRUCTURAL DECK").font(AppFont.caption(9)).foregroundColor(.white)
                    }
                    .frame(width: w)
                    // Plenum gap with a service
                    ZStack {
                        Rectangle().fill(AppColor.gridLine.opacity(0.08))
                        HStack(spacing: 10) {
                            Capsule().fill(AppColor.statusWork).frame(width: 56, height: 9)
                            Capsule().fill(AppColor.secondary).frame(width: 30, height: 9)
                        }
                        Text("PLENUM \(Int(ceiling.dropMM)) mm")
                            .font(AppFont.caption(9)).foregroundColor(AppColor.inkSecondary)
                            .offset(y: 22)
                    }
                    .frame(width: w, height: max(gap, 28))
                    // Suspended grid
                    ZStack {
                        Rectangle().fill(AppColor.gridLine).frame(height: 5)
                        HStack(spacing: 0) {
                            ForEach(0..<8, id: \.self) { _ in
                                Rectangle().fill(AppColor.tileFill).frame(height: 14)
                                    .overlay(Rectangle().stroke(AppColor.gridLine, lineWidth: 0.6))
                            }
                        }
                        .frame(width: w).offset(y: 9)
                    }
                    .frame(width: w)
                    Spacer(minLength: 0)
                }
                .padding(.top, 14)
            }
        }
    }
}

// MARK: - 09 Lights & Diffusers

struct LightsDiffusersView: View, CeilingScreen {
    let id: UUID
    @EnvironmentObject var store: CeilingStore
    @State private var toast: String?
    @State private var pendingKind: FittingKind = .light

    var body: some View {
        let c = ceiling
        let sol = GridEngine.solve(current)
        ScreenScaffold(title: "Lights & Diffusers", subtitle: "Fit lights, vents and access into the grid.",
                       icon: Sym.bulb) {
            CardView(padding: 10) {
                GridCanvasView(ceiling: current, showHangers: false, showFittings: true)
                    .frame(height: 210)
                    .overlay(Text("Tap a cell to place a \(pendingKind.label)")
                        .font(AppFont.caption(10)).foregroundColor(AppColor.inkSecondary)
                        .padding(6).background(AppColor.card.opacity(0.85)).clipShape(Capsule()),
                             alignment: .bottom)
            }
            // The canvas tap is wired through an overlay tappable grid below for reliability.
            TappableCellGrid(ceiling: current) { col, row in
                toggleFitting(c, col: col, row: row)
            }
            .frame(height: 150)

            FormCard("Fitting To Place", icon: Sym.bulb) {
                Picker("", selection: $pendingKind) {
                    ForEach(FittingKind.allCases) { Text($0.label).tag($0) }
                }.pickerStyle(SegmentedPickerStyle())
                Text("Tap a tile in the grid above to add or remove a \(pendingKind.label.lowercased()).")
                    .font(AppFont.caption(11)).foregroundColor(AppColor.inkSecondary)
            }

            FormCard("Fitting Count", icon: Sym.list, accent: AppColor.primary) {
                ResultRow(label: "Light modules", value: "\(count(.light))", icon: Sym.bulb, tint: AppColor.primary)
                DividerLine()
                ResultRow(label: "Diffusers / vents", value: "\(count(.diffuser))", icon: Sym.wind, tint: AppColor.statusWork)
                DividerLine()
                ResultRow(label: "Access panels", value: "\(count(.access))", icon: Sym.box, tint: AppColor.secondary)
                DividerLine()
                ResultRow(label: "Tiles replaced by fittings", value: "\(current.fittings.count) of \(sol.totalTiles)")
            }

            if !current.fittings.isEmpty {
                FormCard("Placed Fittings", icon: Sym.tray) {
                    ForEach(current.fittings) { f in
                        HStack {
                            Image(systemName: f.kind.icon).foregroundColor(f.kind.color)
                            Text("\(f.kind.label) @ R\(f.row + 1)·C\(f.col + 1)")
                                .font(AppFont.body(13)).foregroundColor(AppColor.ink)
                            Spacer()
                            Button(action: { remove(c, f) }) {
                                Image(systemName: Sym.minus).foregroundColor(AppColor.danger)
                            }
                        }
                        .padding(.vertical, 4)
                    }
                }
            }

            HStack(spacing: 10) {
                SecondaryButton(title: "Place Fittings", icon: Sym.wand, fullWidth: true) {
                    autoPlace(c); Haptics.success(); toast = "Symmetrical layout placed"
                }
                GhostButton(title: "Keep", icon: Sym.check, fullWidth: true) { store.update(current); toast = "Saved" }
            }
            GhostButton(title: "Clear Fittings", icon: Sym.trash, tint: AppColor.danger, fullWidth: true) {
                c.wrappedValue.fittings = []; toast = "Cleared"
            }
            NavPrimaryLink("Open Services Above", icon: Sym.wind) { ServicesAboveView(id: id) }
        }
        .navigationBarTitle("", displayMode: .inline)
        .dismissKeyboardToolbar()
        .toast($toast)
    }

    private func count(_ k: FittingKind) -> Int { current.fittings.filter { $0.kind == k }.count }

    private func toggleFitting(_ c: Binding<Ceiling>, col: Int, row: Int) {
        Haptics.tap()
        if let idx = c.wrappedValue.fittings.firstIndex(where: { $0.col == col && $0.row == row }) {
            c.wrappedValue.fittings.remove(at: idx)
        } else {
            c.wrappedValue.fittings.append(Fitting(kind: pendingKind, col: col, row: row, label: pendingKind.label))
        }
    }
    private func remove(_ c: Binding<Ceiling>, _ f: Fitting) {
        Haptics.tap(); c.wrappedValue.fittings.removeAll { $0.id == f.id }
    }
    private func autoPlace(_ c: Binding<Ceiling>) {
        let sol = GridEngine.solve(current)
        let cols = max(sol.xAxis.totalCells, 1)
        let rows = max(sol.yAxis.totalCells, 1)
        var out: [Fitting] = []
        // place lights in a balanced 2x2 grid of interior cells
        let cx = [cols / 4, (cols * 3) / 4].map { min(max($0, 0), cols - 1) }
        let cy = [rows / 4, (rows * 3) / 4].map { min(max($0, 0), rows - 1) }
        for x in cx { for y in cy { out.append(Fitting(kind: .light, col: x, row: y, label: "LED Panel")) } }
        out.append(Fitting(kind: .diffuser, col: min(cols / 2, cols - 1), row: min(rows / 2, rows - 1), label: "Vent"))
        c.wrappedValue.fittings = out
    }
}

/// A lightweight tappable representation of the grid cells (kept separate from
/// the decorative GridCanvasView so taps land reliably).
struct TappableCellGrid: View {
    let ceiling: Ceiling
    let onTap: (Int, Int) -> Void
    var body: some View {
        GeometryReader { geo in
            let sol = GridEngine.solve(ceiling)
            let cols = max(sol.xAxis.totalCells, 1)
            let rows = max(sol.yAxis.totalCells, 1)
            let cw = geo.size.width / CGFloat(cols)
            let ch = geo.size.height / CGFloat(rows)
            ForEach(0..<rows, id: \.self) { r in
                ForEach(0..<cols, id: \.self) { col in
                    let has = ceiling.fittings.contains { $0.col == col && $0.row == r }
                    RoundedRectangle(cornerRadius: 3)
                        .fill(has ? AppColor.primary.opacity(0.85) : AppColor.tileFill)
                        .overlay(RoundedRectangle(cornerRadius: 3).stroke(AppColor.gridLine.opacity(0.6), lineWidth: 0.8))
                        .frame(width: cw - 2, height: ch - 2)
                        .position(x: cw * CGFloat(col) + cw / 2, y: ch * CGFloat(r) + ch / 2)
                        .onTapGesture { onTap(col, r) }
                }
            }
        }
        .background(AppColor.backgroundDeep.clipShape(RoundedRectangle(cornerRadius: 10)))
    }
}

// MARK: - 10 Services Above

struct ServicesAboveView: View, CeilingScreen {
    let id: UUID
    @EnvironmentObject var store: CeilingStore
    @State private var toast: String?
    @State private var newName = ""
    @State private var newKind = "Duct"
    @State private var newDepth: Double = 150

    var body: some View {
        let c = ceiling
        let conflicts = current.services.filter { $0.conflict }.count
        ScreenScaffold(title: "Services Above", subtitle: "Coordinate services in the plenum.",
                       icon: Sym.wind) {
            if conflicts > 0 {
                InfoBanner(text: "\(conflicts) service(s) clash with hangers or runners. Re-route them or add an access panel below.",
                           icon: Sym.warnTri, tint: AppColor.statusDefect)
            } else {
                InfoBanner(text: "No conflicts logged — hangers and profiles run clear of services.",
                           icon: Sym.checkCircle, tint: AppColor.statusOk)
            }

            FormCard("Add Service", icon: Sym.plusCircle) {
                LabeledField(label: "Name", placeholder: "e.g. Supply Duct", text: $newName)
                Picker("", selection: $newKind) {
                    ForEach(["Duct", "Pipe", "Cable"], id: \.self) { Text($0).tag($0) }
                }.pickerStyle(SegmentedPickerStyle())
                SliderField(label: "Depth Needed Above Grid", value: $newDepth, range: 40...500, step: 10)
                PrimaryButton(title: "Map Service", icon: Sym.plus) {
                    let s = ServiceItem(name: newName.isEmpty ? newKind : newName, kind: newKind,
                                        depth: newDepth, conflict: newDepth > current.dropMM - 30)
                    c.wrappedValue.services.append(s)
                    newName = ""; Haptics.success(); toast = "Service mapped"
                }
            }

            if !current.services.isEmpty {
                FormCard("Plenum Services", icon: Sym.list) {
                    ForEach(current.services) { s in
                        HStack {
                            Circle().fill(s.conflict ? AppColor.statusDefect : AppColor.statusOk).frame(width: 8, height: 8)
                            VStack(alignment: .leading, spacing: 1) {
                                Text(s.name).font(AppFont.semibold(14)).foregroundColor(AppColor.ink)
                                Text("\(s.kind) · \(Int(s.depth)) mm").font(AppFont.caption(11)).foregroundColor(AppColor.inkSecondary)
                            }
                            Spacer()
                            Button(action: { c.wrappedValue.services.removeAll { $0.id == s.id } }) {
                                Image(systemName: Sym.trash).foregroundColor(AppColor.danger)
                            }
                        }
                        .padding(.vertical, 5)
                        if s.id != current.services.last?.id { DividerLine() }
                    }
                }
            }

            GhostButton(title: "Keep Services", icon: Sym.check, fullWidth: true) { store.update(current); toast = "Saved" }
            NavPrimaryLink("Open Level & String", icon: Sym.level) { LevelStringView(id: id) }
        }
        .navigationBarTitle("", displayMode: .inline)
        .dismissKeyboardToolbar()
        .toast($toast)
    }
}

// MARK: - 11 Level & String Line

struct LevelStringView: View, CeilingScreen {
    let id: UUID
    @EnvironmentObject var store: CeilingStore
    @State private var toast: String?
    @State private var datum: String = ""
    @State private var flatness = true

    var body: some View {
        let c = ceiling
        ScreenScaffold(title: "Level & String Line", subtitle: "Set a flat level for the whole ceiling.",
                       icon: Sym.level) {
            CardView {
                VStack(spacing: 10) {
                    // simple level illustration
                    ZStack {
                        Capsule().fill(AppColor.cardSoft).frame(height: 14)
                        Capsule().fill(AppColor.statusOk).frame(width: 14, height: 14)
                    }
                    Text("Laser datum + strings keep every runner in one plane.")
                        .font(AppFont.caption(11)).foregroundColor(AppColor.inkSecondary)
                }
            }

            FormCard("Datum", icon: Sym.level, accent: AppColor.secondary) {
                NumberField(label: "Datum Level (below deck)", value: c.dropMM, unit: "mm", range: 80...800)
                LabeledField(label: "Datum Note", placeholder: "e.g. 2700 AFFL all walls", text: $datum)
                ToggleRow(label: "Use Laser / String Lines", isOn: c.laserUsed)
                DividerLine()
                ToggleRow(label: "Flatness Check Passed", isOn: $flatness)
            }

            InfoBanner(text: flatness ? "Plane is flat — no waves. Good to hang the grid." : "Re-check string tension before fixing runners.",
                       icon: flatness ? Sym.checkCircle : Sym.warnTri,
                       tint: flatness ? AppColor.statusOk : AppColor.statusWarn)

            HStack(spacing: 10) {
                SecondaryButton(title: "Set Level", icon: Sym.level, fullWidth: true) {
                    c.wrappedValue.datumNote = datum; Haptics.success(); toast = "Level set"
                }
                GhostButton(title: "Keep", icon: Sym.check, fullWidth: true) {
                    c.wrappedValue.datumNote = datum; store.update(current); toast = "Saved"
                }
            }
            NavPrimaryLink("Open Material List", icon: Sym.list) { MaterialListView(id: id) }
        }
        .onAppear { datum = current.datumNote }
        .navigationBarTitle("", displayMode: .inline)
        .dismissKeyboardToolbar()
        .toast($toast)
    }
}

// MARK: - 14 Layout Board

struct LayoutBoardView: View, CeilingScreen {
    let id: UUID
    @EnvironmentObject var store: CeilingStore
    @EnvironmentObject var settings: AppSettings
    @State private var showHangers = true
    @State private var showFittings = true
    @State private var didInit = false
    @State private var toast: String?

    var body: some View {
        let sol = GridEngine.solve(current)
        ScreenScaffold(title: "Layout Board", subtitle: "See the whole ceiling grid in one plan.",
                       icon: Sym.layers) {
            CardView(padding: 10) {
                GridCanvasView(ceiling: current, showHangers: showHangers, showFittings: showFittings)
                    .frame(height: 300)
            }
            FormCard("View Options", icon: Sym.slider) {
                ToggleRow(label: "Show Hangers", isOn: $showHangers)
                DividerLine()
                ToggleRow(label: "Show Fittings", isOn: $showFittings)
            }
            FormCard("Plan Summary", icon: Sym.doc, accent: AppColor.gridLine) {
                ResultRow(label: "Tiles", value: "\(sol.totalTiles)", icon: Sym.tiles)
                DividerLine()
                ResultRow(label: "Hangers", value: "\(sol.hangerCount)", icon: Sym.hangers, tint: AppColor.secondary)
                DividerLine()
                ResultRow(label: "Fittings", value: "\(current.fittings.count)", icon: Sym.bulb, tint: AppColor.primary)
                DividerLine()
                ResultRow(label: "Perimeter", value: String(format: "%.1f m", sol.perimeterMM / 1000), icon: Sym.ruler)
            }
            GhostButton(title: "Keep Layout", icon: Sym.check, fullWidth: true) { store.update(current); toast = "Layout saved" }
            NavPrimaryLink("Open Install Sequence", icon: Sym.listNumber) { InstallSequenceView(id: id) }
        }
        .onAppear {
            if !didInit { showHangers = settings.showHangerDots; showFittings = settings.showFittings; didInit = true }
        }
        .navigationBarTitle("", displayMode: .inline)
        .dismissKeyboardToolbar()
        .toast($toast)
    }
}
