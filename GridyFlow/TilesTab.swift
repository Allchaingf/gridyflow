//
//  TilesTab.swift
//  GridyFlow
//
//  The "Tiles" tab: Tile Count & Cuts (05), Material List (12) and
//  Cost Estimate (13). Everything derives from the live grid engine.
//

import SwiftUI

// MARK: - Tiles tab hub

struct TilesTabView: View {
    @EnvironmentObject var store: CeilingStore

    var body: some View {
        NavigationView {
            ScreenScaffold(title: "Tiles", subtitle: "Count, spec and cost the ceiling",
                           icon: Sym.tiles) {
                if let c = store.selected {
                    let buy = GridEngine.tilesToBuy(c)
                    CeilingSwitcher()
                    HStack(spacing: 10) {
                        MetricTile(value: "\(buy.full)", label: "Full Tiles", icon: Sym.tiles, tint: AppColor.gridLine)
                        MetricTile(value: "\(buy.cut)", label: "Cut Tiles", icon: Sym.scissors, tint: AppColor.statusWarn)
                        MetricTile(value: "\(buy.buy)", label: "To Buy", icon: Sym.cart, tint: AppColor.primary)
                    }
                    CardView(padding: 10) { GridCanvasView(ceiling: c, showHangers: false).frame(height: 190) }
                    SectionTitle(text: "Tile Steps", icon: Sym.list)
                    VStack(spacing: 10) {
                        NavCard(title: "Tile Count & Cuts", subtitle: "Full tiles + border cuts with waste",
                                icon: Sym.tiles, tint: AppColor.gridLine) { TileCountView(id: c.id) }
                        NavCard(title: "Material List", subtitle: "Runners, tees, tiles, wire, angle, clips",
                                icon: Sym.list, tint: AppColor.secondary) { MaterialListView(id: c.id) }
                        NavCard(title: "Cost Estimate", subtitle: "Price the whole ceiling",
                                icon: Sym.dollar, tint: AppColor.statusOk) { CostEstimateView(id: c.id) }
                    }
                } else {
                    NoCeilingState(message: "Create a ceiling in Rooms first to count its tiles.")
                }
            }
            .navigationBarHidden(true)
            .dismissKeyboardToolbar()
        }
        .navigationViewStyle(StackNavigationViewStyle())
    }
}

// MARK: - 05 Tile Count & Cuts

struct TileCountView: View, CeilingScreen {
    let id: UUID
    @EnvironmentObject var store: CeilingStore
    @State private var toast: String?

    var body: some View {
        let c = ceiling
        let sol = GridEngine.solve(current)
        let buy = GridEngine.tilesToBuy(current)
        ScreenScaffold(title: "Tile Count & Cuts", subtitle: "Count full tiles and border cuts.",
                       icon: Sym.tiles) {
            CardView(padding: 10) { GridCanvasView(ceiling: current, showHangers: false, highlightSlivers: true).frame(height: 190) }

            FormCard("Tile", icon: Sym.tiles, accent: AppColor.gridLine) {
                LabeledField(label: "Tile Type", placeholder: "Mineral Fibre", text: c.tileType)
                SliderField(label: "Waste %", value: c.wastePercent, range: 0...25, step: 1, unit: "%", tint: AppColor.secondary)
            }

            FormCard("Count", icon: Sym.list, accent: AppColor.statusOk) {
                ResultRow(label: "Full tiles", value: "\(buy.full)", icon: Sym.tiles, tint: AppColor.gridLine)
                DividerLine()
                ResultRow(label: "Cut / border tiles", value: "\(buy.cut)", icon: Sym.scissors, tint: AppColor.statusWarn)
                DividerLine()
                ResultRow(label: "Total cells", value: "\(sol.totalTiles)")
                DividerLine()
                ResultRow(label: "Buy (incl. \(Int(current.wastePercent))% waste)", value: "\(buy.buy)",
                          icon: Sym.cart, tint: AppColor.primary)
            }

            if sol.hasSlivers {
                InfoBanner(text: "Some border cuts are slivers. Centre the grid first for cleaner, equal cuts.",
                           icon: Sym.warnTri, tint: AppColor.statusWarn)
            }

            HStack(spacing: 10) {
                SecondaryButton(title: "Calculate Tiles", icon: Sym.speed, fullWidth: true) {
                    Haptics.success(); toast = "Buy \(buy.buy) tiles"
                }
                GhostButton(title: "Keep", icon: Sym.check, fullWidth: true) { store.update(current); toast = "Count saved" }
            }
            GhostButton(title: "Clear Fields", icon: Sym.trash, tint: AppColor.danger, fullWidth: true) {
                c.wrappedValue.wastePercent = 8; c.wrappedValue.tileType = "Mineral Fibre"; toast = "Reset"
            }
            NavPrimaryLink("Open Hanger Wire", icon: Sym.hangers) { HangerWireView(id: id) }
        }
        .navigationBarTitle("", displayMode: .inline)
        .dismissKeyboardToolbar()
        .toast($toast)
    }
}

// MARK: - 12 Material List

struct MaterialListView: View, CeilingScreen {
    let id: UUID
    @EnvironmentObject var store: CeilingStore
    @State private var toast: String?

    var body: some View {
        let sol = GridEngine.solve(current)
        let metres = GridEngine.gridMetres(current)
        let buy = GridEngine.tilesToBuy(current)
        ScreenScaffold(title: "Material List", subtitle: "Full suspended ceiling material list.",
                       icon: Sym.list) {
            FormCard("Frame", icon: Sym.grid, accent: AppColor.gridLine) {
                ResultRow(label: "Main runners", value: String(format: "%.1f m", metres.mainM), icon: Sym.grid)
                DividerLine()
                ResultRow(label: "Cross tees", value: String(format: "%.1f m", metres.crossM), icon: Sym.grid)
                DividerLine()
                ResultRow(label: "Perimeter angle", value: String(format: "%.1f m", sol.perimeterMM / 1000), icon: Sym.ruler)
            }
            FormCard("Tiles & Fittings", icon: Sym.tiles, accent: AppColor.primary) {
                ResultRow(label: "Tiles (\(current.tileType))", value: "\(buy.buy)", icon: Sym.tiles)
                DividerLine()
                ResultRow(label: "Light / vent fittings", value: "\(current.fittings.count)", icon: Sym.bulb, tint: AppColor.primary)
            }
            FormCard("Suspension & Fixings", icon: Sym.hangers, accent: AppColor.secondary) {
                ResultRow(label: "Hanger wires", value: "\(sol.hangerCount)", icon: Sym.hangers, tint: AppColor.secondary)
                DividerLine()
                ResultRow(label: "Deck fixings", value: "\(sol.hangerCount)", icon: Sym.wrench)
                DividerLine()
                ResultRow(label: "Tee clips (est.)", value: "\(max(sol.totalTiles * 2, 0))", icon: Sym.box)
            }

            HStack(spacing: 10) {
                SecondaryButton(title: "Build List", icon: Sym.list, fullWidth: true) {
                    Haptics.success(); toast = "Material list built"
                }
                GhostButton(title: "Keep", icon: Sym.check, fullWidth: true) { store.update(current); toast = "Saved" }
            }
            NavPrimaryLink("Open Cost Estimate", icon: Sym.dollar) { CostEstimateView(id: id) }
        }
        .navigationBarTitle("", displayMode: .inline)
        .dismissKeyboardToolbar()
        .toast($toast)
    }
}

// MARK: - 13 Cost Estimate

struct CostEstimateView: View, CeilingScreen {
    let id: UUID
    @EnvironmentObject var store: CeilingStore
    @EnvironmentObject var settings: AppSettings
    @State private var toast: String?

    var body: some View {
        let c = ceiling
        let sym = settings.currencySymbol
        let total = current.costGrid + current.costTiles + current.costHangers + current.costLight
        let reserve = total * 0.1
        ScreenScaffold(title: "Cost Estimate", subtitle: "Add up grid, tiles and hangers.",
                       icon: Sym.dollar) {
            FormCard("Line Items (\(sym))", icon: Sym.tag) {
                NumberField(label: "Grid (runners & tees)", value: c.costGrid, unit: sym, range: 0...100000)
                NumberField(label: "Tiles", value: c.costTiles, unit: sym, range: 0...100000)
                NumberField(label: "Hangers & Angle", value: c.costHangers, unit: sym, range: 0...100000)
                NumberField(label: "Lights & Fittings", value: c.costLight, unit: sym, range: 0...100000)
            }
            FormCard("Total", icon: Sym.dollar, accent: AppColor.statusOk) {
                ResultRow(label: "Subtotal", value: Format.money(total, sym))
                DividerLine()
                ResultRow(label: "Reserve (10%)", value: Format.money(reserve, sym), tint: AppColor.inkSecondary)
                DividerLine()
                ResultRow(label: "Estimate", value: Format.money(total + reserve, sym),
                          icon: Sym.dollar, tint: AppColor.statusOk)
            }

            HStack(spacing: 10) {
                SecondaryButton(title: "Calculate Cost", icon: Sym.speed, fullWidth: true) {
                    Haptics.success(); toast = "Estimate \(Format.money(total + reserve, sym))"
                }
                GhostButton(title: "Keep", icon: Sym.check, fullWidth: true) { store.update(current); toast = "Estimate saved" }
            }
            GhostButton(title: "Clear Fields", icon: Sym.trash, tint: AppColor.danger, fullWidth: true) {
                c.wrappedValue.costGrid = 0; c.wrappedValue.costTiles = 0
                c.wrappedValue.costHangers = 0; c.wrappedValue.costLight = 0; toast = "Cleared"
            }
            NavPrimaryLink("Open Layout Board", icon: Sym.layers) { LayoutBoardView(id: id) }
        }
        .navigationBarTitle("", displayMode: .inline)
        .dismissKeyboardToolbar()
        .toast($toast)
    }
}
