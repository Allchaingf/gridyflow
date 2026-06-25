//
//  ReportsTab.swift
//  GridyFlow
//
//  The "Reports" tab: reminders (real local notifications), the PDF report
//  builder (19), a History timeline and the fully-wired Settings screen.
//

import SwiftUI

// MARK: - Reports tab hub

struct ReportsTabView: View {
    @EnvironmentObject var store: CeilingStore
    @EnvironmentObject var notifier: NotificationManager

    @State private var reminderType: ReminderType = .checkLevel
    @State private var when = Date().addingTimeInterval(86400)
    @State private var toast: String?

    var body: some View {
        NavigationView {
            ScreenScaffold(title: "Reports", subtitle: "Reminders, reports & settings", icon: Sym.reports) {
                if !notifier.authorized {
                    InfoBanner(text: "Allow notifications so Gridy Flow can remind you to check the level, coordinate lights and buy tiles.",
                               icon: Sym.bell, tint: AppColor.statusWork)
                    PrimaryButton(title: "Enable Reminders", icon: Sym.bell) {
                        notifier.requestAuthorization { ok in toast = ok ? "Notifications on" : "Enable in iOS Settings" }
                    }
                }

                FormCard("Add Reminder", icon: Sym.bell) {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("REMINDER TYPE").font(AppFont.caption(11)).foregroundColor(AppColor.inkSecondary)
                        Picker("", selection: $reminderType) {
                            ForEach(ReminderType.allCases) { Text($0.label).tag($0) }
                        }.pickerStyle(WheelPickerStyle()).frame(height: 92).clipped()
                    }
                    DatePicker("When", selection: $when, in: Date()...)
                        .font(AppFont.semibold(14)).accentColor(AppColor.primary)
                    PrimaryButton(title: "Add Reminder", icon: Sym.plus) { addReminder() }
                }

                if !store.reminders.isEmpty {
                    FormCard("Scheduled", icon: Sym.clock) {
                        ForEach(store.reminders) { r in
                            HStack(spacing: 10) {
                                Image(systemName: r.type.icon).foregroundColor(AppColor.primary)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(r.type.label).font(AppFont.semibold(14)).foregroundColor(AppColor.ink)
                                    Text(longDate(r.date)).font(AppFont.caption(11)).foregroundColor(AppColor.inkSecondary)
                                }
                                Spacer()
                                Button(action: { store.removeReminder(r); toast = "Reminder removed" }) {
                                    Image(systemName: Sym.trash).foregroundColor(AppColor.danger)
                                }
                            }
                            .padding(.vertical, 5)
                            if r.id != store.reminders.last?.id { DividerLine() }
                        }
                    }
                }

                SectionTitle(text: "More", icon: Sym.list)
                VStack(spacing: 10) {
                    if let c = store.selected {
                        NavCard(title: "Generate Report", subtitle: "Build & export “\(c.title)” PDF",
                                icon: Sym.docPlain, tint: AppColor.primary) { ReportView(id: c.id) }
                    }
                    NavCard(title: "History", subtitle: "Activity across all ceilings",
                            icon: Sym.clock, tint: AppColor.statusWork) { HistoryView() }
                    NavCard(title: "Settings", subtitle: "Theme, units, currency, data",
                            icon: Sym.gear, tint: AppColor.secondary) { SettingsView() }
                }
            }
            .navigationBarHidden(true)
            .dismissKeyboardToolbar()
            .toast($toast)
            .onAppear { notifier.refreshStatus() }
        }
        .navigationViewStyle(StackNavigationViewStyle())
    }

    private func addReminder() {
        var r = CeilingReminder(type: reminderType, date: when)
        r.ceilingTitle = store.selected?.title ?? ""
        store.addReminder(r)
        notifier.schedule(r)
        Haptics.success()
        toast = "Reminder set"
    }

    private func longDate(_ d: Date) -> String {
        let f = DateFormatter(); f.dateFormat = "EEE d MMM, HH:mm"; return f.string(from: d)
    }
}

// MARK: - 19 Report builder

struct ReportView: View, CeilingScreen {
    let id: UUID
    @EnvironmentObject var store: CeilingStore
    @EnvironmentObject var settings: AppSettings
    @EnvironmentObject var router: AppRouter
    @State private var toast: String?
    @State private var sections: Set<String> = ["Dimensions", "Tiles", "Hangers", "Cost", "Fittings"]
    @State private var shareURL: URL?
    @State private var showShare = false

    private let all = ["Dimensions", "Tiles", "Hangers", "Cost", "Fittings"]

    var body: some View {
        let c = current
        ScreenScaffold(title: "Report", subtitle: "Set nudges and export a clean report.", icon: Sym.docPlain) {
            CardView(padding: 10) { GridCanvasView(ceiling: c).frame(height: 180) }

            FormCard("Include Sections", icon: Sym.list) {
                ForEach(all, id: \.self) { s in
                    Button(action: { toggle(s) }) {
                        HStack {
                            Image(systemName: sections.contains(s) ? Sym.squareCheck : Sym.circle)
                                .foregroundColor(sections.contains(s) ? AppColor.statusOk : AppColor.inkMuted)
                            Text(s).font(AppFont.semibold(14)).foregroundColor(AppColor.ink)
                            Spacer()
                        }
                    }
                    .buttonStyle(PlainButtonStyle())
                    .padding(.vertical, 4)
                }
            }

            FormCard("Report Preview", icon: Sym.docPlain, accent: AppColor.primary) {
                let sol = GridEngine.solve(c)
                ResultRow(label: "Ceiling", value: c.title)
                DividerLine()
                ResultRow(label: "Tiles to buy", value: "\(GridEngine.tilesToBuy(c).buy)", icon: Sym.tiles, tint: AppColor.gridLine)
                DividerLine()
                ResultRow(label: "Hangers", value: "\(sol.hangerCount)", icon: Sym.hangers, tint: AppColor.secondary)
                DividerLine()
                ResultRow(label: "Readiness", value: "\(GridEngine.readiness(c))%", icon: Sym.speed, tint: AppColor.primary)
            }

            PrimaryButton(title: "Generate Report", icon: Sym.docPlain) {
                Haptics.success(); toast = "Report ready — tap Export PDF"
            }
            HStack(spacing: 10) {
                SecondaryButton(title: "Export PDF", icon: Sym.share, fullWidth: true) { exportPDF() }
                GhostButton(title: "Back to Rooms", icon: Sym.house, fullWidth: true) { router.tab = .rooms }
            }
        }
        .navigationBarTitle("", displayMode: .inline)
        .toast($toast)
        .sheet(isPresented: $showShare) {
            if let url = shareURL { ShareSheet(items: [url]) }
        }
    }

    private func toggle(_ s: String) {
        Haptics.tap()
        if sections.contains(s) { sections.remove(s) } else { sections.insert(s) }
    }

    private func exportPDF() {
        if let url = CeilingPDF.build(current, currency: settings.currencySymbol, sections: sections) {
            shareURL = url; showShare = true; Haptics.success()
        } else {
            toast = "Could not build PDF"
        }
    }
}

// MARK: - History timeline

struct HistoryView: View {
    @EnvironmentObject var store: CeilingStore

    private struct Event: Identifiable {
        let id = UUID(); let date: Date; let title: String; let detail: String; let icon: String; let tint: Color
    }

    private var events: [Event] {
        var out: [Event] = []
        for c in store.ceilings {
            out.append(Event(date: c.dateCreated, title: "Ceiling created", detail: c.title, icon: Sym.plusCircle, tint: AppColor.statusWork))
            for d in c.defects {
                out.append(Event(date: d.date, title: d.type.label, detail: "\(c.title) · severity \(d.severity)",
                                 icon: Sym.warnTri, tint: d.severity >= 4 ? AppColor.statusDefect : AppColor.statusWarn))
            }
            if c.signoff.signed, let sd = c.signoff.date {
                out.append(Event(date: sd, title: "Signed off", detail: "\(c.title) · \(c.signoff.decision)",
                                 icon: Sym.seal, tint: AppColor.statusOk))
            }
        }
        return out.sorted { $0.date > $1.date }
    }

    var body: some View {
        ScreenScaffold(title: "History", subtitle: "Activity timeline", icon: Sym.clock) {
            if events.isEmpty {
                NoCeilingState(message: "Activity will appear here as you create ceilings, log defects and sign off.")
            } else {
                VStack(spacing: 0) {
                    ForEach(events) { e in
                        HStack(alignment: .top, spacing: 12) {
                            VStack(spacing: 0) {
                                Circle().fill(e.tint).frame(width: 12, height: 12)
                                Rectangle().fill(AppColor.divider).frame(width: 2)
                            }
                            CardView(padding: 12) {
                                HStack(spacing: 10) {
                                    Image(systemName: e.icon).foregroundColor(e.tint)
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(e.title).font(AppFont.semibold(14)).foregroundColor(AppColor.ink)
                                        Text(e.detail).font(AppFont.caption(11)).foregroundColor(AppColor.inkSecondary)
                                    }
                                    Spacer()
                                    Text(shortDate(e.date)).font(AppFont.caption(10)).foregroundColor(AppColor.inkMuted)
                                }
                            }
                            .padding(.bottom, 10)
                        }
                    }
                }
            }
        }
        .navigationBarTitle("", displayMode: .inline)
    }

    private func shortDate(_ d: Date) -> String {
        let f = DateFormatter(); f.dateFormat = "d MMM"; return f.string(from: d)
    }
}

// MARK: - Settings

struct SettingsView: View {
    @EnvironmentObject var settings: AppSettings
    @EnvironmentObject var store: CeilingStore
    @EnvironmentObject var notifier: NotificationManager
    @State private var toast: String?
    @State private var showWipeConfirm = false

    private let currencies = ["$", "€", "£", "₽", "₴", "zł"]

    var body: some View {
        ScreenScaffold(title: "Settings", subtitle: "Everything stays on this device", icon: Sym.gear) {
            FormCard("Appearance", icon: Sym.brush) {
                VStack(alignment: .leading, spacing: 8) {
                    Text("THEME").font(AppFont.caption(11)).foregroundColor(AppColor.inkSecondary)
                    Picker("", selection: themeBinding) {
                        ForEach(ThemeMode.allCases) { Text($0.label).tag($0) }
                    }.pickerStyle(SegmentedPickerStyle())
                    Text("Switches the whole app instantly and is remembered next launch.")
                        .font(AppFont.caption(11)).foregroundColor(AppColor.inkSecondary)
                }
            }

            FormCard("Units & Currency", icon: Sym.ruler) {
                VStack(alignment: .leading, spacing: 8) {
                    Text("UNITS").font(AppFont.caption(11)).foregroundColor(AppColor.inkSecondary)
                    Picker("", selection: unitsBinding) {
                        ForEach(Units.allCases) { Text($0.label).tag($0) }
                    }.pickerStyle(SegmentedPickerStyle())
                    Text("Sample: \(settings.display(2700))").font(AppFont.caption(11)).foregroundColor(AppColor.inkSecondary)
                }
                DividerLine()
                VStack(alignment: .leading, spacing: 8) {
                    Text("CURRENCY").font(AppFont.caption(11)).foregroundColor(AppColor.inkSecondary)
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            ForEach(currencies, id: \.self) { cur in
                                let sel = cur == settings.currencySymbol
                                Text(cur)
                                    .font(AppFont.heading(16))
                                    .foregroundColor(sel ? Color(hex: "0E1A2D") : AppColor.inkSecondary)
                                    .frame(width: 44, height: 40)
                                    .background(sel ? AppColor.secondary : AppColor.cardSoft)
                                    .clipShape(RoundedRectangle(cornerRadius: 10))
                                    .onTapGesture { Haptics.tap(); settings.currencySymbol = cur }
                            }
                        }
                    }
                }
            }

            FormCard("Defaults", icon: Sym.grid) {
                VStack(alignment: .leading, spacing: 8) {
                    Text("DEFAULT TILE MODULE").font(AppFont.caption(11)).foregroundColor(AppColor.inkSecondary)
                    Picker("", selection: moduleBinding) {
                        ForEach(TileModule.allCases) { Text($0.label).tag($0) }
                    }.pickerStyle(SegmentedPickerStyle())
                }
            }

            FormCard("Canvas & Feedback", icon: Sym.slider) {
                ToggleRow(label: "Show Hanger Dots", subtitle: "On grid & layout canvases", isOn: $settings.showHangerDots)
                DividerLine()
                ToggleRow(label: "Show Fittings", subtitle: "Lights & vents in the grid", isOn: $settings.showFittings)
                DividerLine()
                ToggleRow(label: "Haptic Feedback", subtitle: "Taps & confirmations", isOn: $settings.hapticsOn)
            }

            FormCard("Notifications", icon: Sym.bell) {
                HStack {
                    Image(systemName: notifier.authorized ? Sym.checkCircle : Sym.bellSlash)
                        .foregroundColor(notifier.authorized ? AppColor.statusOk : AppColor.inkMuted)
                    Text(notifier.authorized ? "Reminders enabled" : "Reminders disabled")
                        .font(AppFont.semibold(14)).foregroundColor(AppColor.ink)
                    Spacer()
                    if !notifier.authorized {
                        Button("Enable") { notifier.requestAuthorization { ok in toast = ok ? "Enabled" : "Enable in iOS Settings" } }
                            .font(AppFont.semibold(14)).foregroundColor(AppColor.primary)
                    }
                }
            }

            FormCard("Data", icon: Sym.shield, accent: AppColor.danger) {
                ResultRow(label: "Ceilings stored", value: "\(store.ceilings.count)", icon: Sym.house)
                DividerLine()
                ResultRow(label: "Reminders", value: "\(store.reminders.count)", icon: Sym.bell)
                DividerLine()
                Text("All data is stored locally as JSON — no account, no cloud.")
                    .font(AppFont.caption(11)).foregroundColor(AppColor.inkSecondary)
                GhostButton(title: showWipeConfirm ? "Tap again to confirm" : "Delete All Data",
                            icon: Sym.trash, tint: AppColor.danger, fullWidth: true) {
                    if showWipeConfirm {
                        store.ceilings = []; store.reminders = []
                        NotificationManager.shared.cancelAll()
                        showWipeConfirm = false; Haptics.warn(); toast = "All data deleted"
                    } else { showWipeConfirm = true }
                }
            }

            Text("Gridy Flow v1.0 · Estimates only — verify on site before ordering.")
                .font(AppFont.caption(11)).foregroundColor(AppColor.onBgSecondary)
                .frame(maxWidth: .infinity, alignment: .center).padding(.top, 4)
        }
        .navigationBarTitle("", displayMode: .inline)
        .toast($toast)
    }

    // Bindings into the settings object (they trigger objectWillChange so the app re-themes live).
    private var themeBinding: Binding<ThemeMode> {
        Binding(get: { settings.themeMode }, set: { settings.themeMode = $0; Haptics.tap() })
    }
    private var unitsBinding: Binding<Units> {
        Binding(get: { settings.units }, set: { settings.units = $0 })
    }
    private var moduleBinding: Binding<TileModule> {
        Binding(get: { settings.defaultModule }, set: { settings.defaultModule = $0 })
    }
}
