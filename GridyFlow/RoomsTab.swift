//
//  RoomsTab.swift
//  GridyFlow
//
//  The "Rooms" tab: the ceiling list plus Ceiling Capture (01),
//  Photo Markup (02), Defect & Sag Note (16), Ceiling Detail (17) and
//  Approval Signoff (18).
//

import SwiftUI

// MARK: - Rooms tab (ceiling list)

struct RoomsTabView: View {
    @EnvironmentObject var store: CeilingStore
    @State private var newID: UUID = UUID()
    @State private var goNew = false

    var body: some View {
        NavigationView {
            ScreenScaffold(title: "Rooms", subtitle: "\(store.ceilings.count) ceiling\(store.ceilings.count == 1 ? "" : "s")",
                           icon: Sym.rooms,
                           trailing: AnyView(
                            Button(action: createNew) {
                                Image(systemName: Sym.plusCircle).font(.system(size: 28)).foregroundColor(AppColor.primary)
                            })) {
                NavigationLink(destination: CeilingCaptureView(id: newID), isActive: $goNew) { EmptyView() }
                    .hidden()

                HStack(spacing: 10) {
                    MetricTile(value: "\(store.ceilings.count)", label: "Ceilings", icon: Sym.house, tint: AppColor.gridLine)
                    MetricTile(value: "\(store.totalTilesAcross)", label: "Tiles to Buy", icon: Sym.tiles, tint: AppColor.primary)
                    MetricTile(value: "\(store.attentionCount)", label: "Need Attention", icon: Sym.warnTri,
                               tint: store.attentionCount > 0 ? AppColor.statusWarn : AppColor.statusOk)
                }

                PrimaryButton(title: "New Ceiling", icon: Sym.plus) { createNew() }

                if store.ceilings.isEmpty {
                    CardView {
                        VStack(spacing: 12) {
                            Image(systemName: Sym.grid).font(.system(size: 42)).foregroundColor(AppColor.gridLine)
                            Text("No ceilings yet").font(AppFont.heading(18)).foregroundColor(AppColor.ink)
                            Text("Tap “New Ceiling” to capture a room and drop the grid.")
                                .font(AppFont.body(14)).foregroundColor(AppColor.inkSecondary)
                                .multilineTextAlignment(.center)
                        }
                        .frame(maxWidth: .infinity).padding(.vertical, 14)
                    }
                } else {
                    SectionTitle(text: "Your Ceilings", icon: Sym.list)
                    VStack(spacing: 12) {
                        ForEach(store.ceilings) { c in
                            CeilingRow(ceiling: c)
                        }
                    }
                }
            }
            .navigationBarHidden(true)
            .dismissKeyboardToolbar()
        }
        .navigationViewStyle(StackNavigationViewStyle())
    }

    private func createNew() {
        var c = Ceiling()
        c.title = "Ceiling \(store.ceilings.count + 1)"
        c.status = .draft
        newID = store.add(c)
        goNew = true
    }
}

// MARK: - Ceiling row card

struct CeilingRow: View {
    @EnvironmentObject var store: CeilingStore
    let ceiling: Ceiling

    var body: some View {
        NavigationLink(destination: CeilingDetailView(id: ceiling.id)) {
            HStack(spacing: 12) {
                GridCanvasView(ceiling: ceiling, showHangers: false, showFittings: true)
                    .frame(width: 78, height: 62)
                    .clipShape(RoundedRectangle(cornerRadius: 10))
                VStack(alignment: .leading, spacing: 5) {
                    Text(ceiling.title).font(AppFont.heading(16)).foregroundColor(AppColor.ink).lineLimit(1)
                    Text("\(Int(ceiling.lengthMM)) × \(Int(ceiling.widthMM)) mm · drop \(Int(ceiling.dropMM))")
                        .font(AppFont.caption(11)).foregroundColor(AppColor.inkSecondary)
                    HStack(spacing: 6) {
                        StatusChip(text: ceiling.status.label, color: ceiling.status.color)
                        StatusChip(text: "\(GridEngine.tilesToBuy(ceiling).buy) tiles", color: AppColor.gridLine)
                    }
                }
                Spacer()
                Image(systemName: Sym.chevronRight).font(.system(size: 13, weight: .bold)).foregroundColor(AppColor.inkMuted)
            }
            .padding(12)
            .background(AppColor.card)
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 16).stroke(AppColor.cardBorder.opacity(0.6), lineWidth: 1))
            .shadow(color: .black.opacity(0.14), radius: 7, x: 0, y: 4)
        }
        .buttonStyle(PlainButtonStyle())
        .contextMenu {
            Button(action: { store.duplicate(ceiling) }) { Label("Duplicate", systemImage: Sym.copy) }
            Button(action: { store.delete(ceiling) }) { Label("Delete", systemImage: Sym.trash) }
        }
    }
}

// MARK: - 01 Ceiling Capture

struct CeilingCaptureView: View, CeilingScreen {
    let id: UUID
    @EnvironmentObject var store: CeilingStore
    @State private var toast: String?

    var body: some View {
        let c = ceiling
        ScreenScaffold(title: "Ceiling Capture", subtitle: "Enter the room size and drop height.",
                       icon: Sym.ruler) {
            CardView(padding: 10) { GridCanvasView(ceiling: current, showHangers: false).frame(height: 180) }

            FormCard("Project", icon: Sym.house) {
                LabeledField(label: "Project / Ceiling", placeholder: "e.g. Reception Ceiling", text: c.title)
                EnumSegment(label: "Shape", options: RoomShape.allCases, title: { $0.label }, selection: c.shape)
                EnumSegment(label: "Priority", options: Priority.allCases, title: { $0.label }, selection: c.priority)
            }

            FormCard("Dimensions", icon: Sym.ruler, accent: AppColor.gridLine) {
                HStack(spacing: 12) {
                    NumberField(label: "Length", value: c.lengthMM, unit: "mm", range: 500...20000)
                    NumberField(label: "Width", value: c.widthMM, unit: "mm", range: 500...20000)
                }
                HStack(spacing: 12) {
                    NumberField(label: "Drop Height", value: c.dropMM, unit: "mm", range: 60...1000)
                    NumberField(label: "Tolerance", value: c.toleranceMM, unit: "mm", range: 0...50)
                }
            }

            let sol = GridEngine.solve(current)
            FormCard("Quick Read", icon: Sym.speed, accent: AppColor.statusOk) {
                ResultRow(label: "Floor area", value: String(format: "%.2f m²", sol.areaM2), icon: Sym.ruler)
                DividerLine()
                ResultRow(label: "Est. tiles", value: "\(GridEngine.tilesToBuy(current).buy)", icon: Sym.tiles, tint: AppColor.primary)
            }

            HStack(spacing: 10) {
                SecondaryButton(title: "Lock Ceiling", icon: Sym.shield, fullWidth: true) {
                    c.wrappedValue.status = .inProgress; Haptics.success(); toast = "Ceiling locked"
                }
                GhostButton(title: "Keep Measure", icon: Sym.check, fullWidth: true) { store.update(current); toast = "Saved" }
            }
            GhostButton(title: "Clear Fields", icon: Sym.trash, tint: AppColor.danger, fullWidth: true) {
                c.wrappedValue.lengthMM = 4000; c.wrappedValue.widthMM = 3000
                c.wrappedValue.dropMM = 200; c.wrappedValue.toleranceMM = 5; toast = "Reset"
            }
            NavPrimaryLink("Open Grid Layout", icon: Sym.grid) { GridLayoutView(id: id) }
        }
        .navigationBarTitle("", displayMode: .inline)
        .dismissKeyboardToolbar()
        .toast($toast)
    }
}

// MARK: - 02 Photo Markup

struct PhotoMarkupView: View, CeilingScreen {
    let id: UUID
    @EnvironmentObject var store: CeilingStore
    @State private var toast: String?
    @State private var photo: Data?
    @State private var area = "Duct"
    @State private var caption = ""
    @State private var severity = 2

    var body: some View {
        let c = ceiling
        ScreenScaffold(title: "Ceiling Photo Markup", subtitle: "Photo above and mark ducts and services.",
                       icon: Sym.camera) {
            FormCard("New Markup", icon: Sym.camera) {
                PhotoPickerButton(data: $photo, label: "Add Photo of Deck")
                Picker("", selection: $area) {
                    ForEach(["Duct", "Pipe", "Cable", "Light", "Beam"], id: \.self) { Text($0).tag($0) }
                }.pickerStyle(SegmentedPickerStyle())
                StepField(label: "Severity", value: $severity, range: 1...5)
                LabeledField(label: "Caption", placeholder: "What to watch above the grid", text: $caption)
                PrimaryButton(title: "Pin Markup", icon: Sym.pin) {
                    let m = MarkupNote(caption: caption.isEmpty ? area : caption, area: area, severity: severity, photo: photo)
                    c.wrappedValue.markups.append(m)
                    photo = nil; caption = ""; severity = 2
                    Haptics.success(); toast = "Markup pinned"
                }
            }

            if !current.markups.isEmpty {
                FormCard("Pinned Markups", icon: Sym.list) {
                    ForEach(current.markups) { m in
                        HStack(spacing: 10) {
                            if let d = m.photo, let ui = UIImage(data: d) {
                                Image(uiImage: ui).resizable().scaledToFill()
                                    .frame(width: 46, height: 46).clipShape(RoundedRectangle(cornerRadius: 8))
                            } else {
                                Image(systemName: Sym.wind).frame(width: 46, height: 46)
                                    .background(AppColor.cardSoft).clipShape(RoundedRectangle(cornerRadius: 8))
                                    .foregroundColor(AppColor.statusWork)
                            }
                            VStack(alignment: .leading, spacing: 2) {
                                Text(m.caption).font(AppFont.semibold(14)).foregroundColor(AppColor.ink)
                                Text("\(m.area) · severity \(m.severity)").font(AppFont.caption(11)).foregroundColor(AppColor.inkSecondary)
                            }
                            Spacer()
                            Button(action: { c.wrappedValue.markups.removeAll { $0.id == m.id } }) {
                                Image(systemName: Sym.trash).foregroundColor(AppColor.danger)
                            }
                        }
                        .padding(.vertical, 5)
                        if m.id != current.markups.last?.id { DividerLine() }
                    }
                }
            }

            GhostButton(title: "Keep Markup", icon: Sym.check, fullWidth: true) { store.update(current); toast = "Saved" }
            NavPrimaryLink("Open Grid Layout", icon: Sym.grid) { GridLayoutView(id: id) }
        }
        .navigationBarTitle("", displayMode: .inline)
        .dismissKeyboardToolbar()
        .toast($toast)
    }
}

// MARK: - 16 Defect & Sag Note

struct DefectNoteView: View, CeilingScreen {
    let id: UUID
    @EnvironmentObject var store: CeilingStore
    @State private var toast: String?
    @State private var photo: Data?
    @State private var type: DefectType = .sag
    @State private var severity = 3
    @State private var fix = ""

    var body: some View {
        let c = ceiling
        ScreenScaffold(title: "Defect & Sag Note", subtitle: "Log sagging grid, uneven tiles and lippage.",
                       icon: Sym.warnTri) {
            FormCard("New Issue", icon: Sym.warnTri, accent: AppColor.statusDefect) {
                PhotoPickerButton(data: $photo, label: "Add Photo of Defect")
                VStack(alignment: .leading, spacing: 8) {
                    Text("ISSUE TYPE").font(AppFont.caption(11)).foregroundColor(AppColor.inkSecondary)
                    Picker("", selection: $type) {
                        ForEach(DefectType.allCases) { Text($0.label).tag($0) }
                    }.pickerStyle(WheelPickerStyle()).frame(height: 96).clipped()
                }
                StepField(label: "Severity", value: $severity, range: 1...5)
                LabeledField(label: "Fix Action", placeholder: "e.g. retension hanger, swap tile", text: $fix)
                PrimaryButton(title: "Pin Issue", icon: Sym.pin) {
                    let d = DefectNote(type: type, severity: severity, fixAction: fix, note: "", photo: photo)
                    c.wrappedValue.defects.append(d)
                    if severity >= 4 { c.wrappedValue.status = .defect }
                    photo = nil; fix = ""; severity = 3
                    Haptics.warn(); toast = "Issue logged"
                }
            }

            if !current.defects.isEmpty {
                FormCard("Logged Defects", icon: Sym.list) {
                    ForEach(current.defects) { d in
                        HStack(spacing: 10) {
                            Circle().fill(d.severity >= 4 ? AppColor.statusDefect : AppColor.statusWarn).frame(width: 9, height: 9)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(d.type.label).font(AppFont.semibold(14)).foregroundColor(AppColor.ink)
                                Text("Severity \(d.severity)\(d.fixAction.isEmpty ? "" : " · \(d.fixAction)")")
                                    .font(AppFont.caption(11)).foregroundColor(AppColor.inkSecondary).lineLimit(1)
                            }
                            Spacer()
                            Button(action: { c.wrappedValue.defects.removeAll { $0.id == d.id } }) {
                                Image(systemName: Sym.trash).foregroundColor(AppColor.danger)
                            }
                        }
                        .padding(.vertical, 5)
                        if d.id != current.defects.last?.id { DividerLine() }
                    }
                }
            }

            GhostButton(title: "Keep Note", icon: Sym.check, fullWidth: true) { store.update(current); toast = "Saved" }
            NavPrimaryLink("Open Ceiling Detail", icon: Sym.house) { CeilingDetailView(id: id) }
        }
        .navigationBarTitle("", displayMode: .inline)
        .dismissKeyboardToolbar()
        .toast($toast)
    }
}

// MARK: - 17 Ceiling Detail

struct CeilingDetailView: View, CeilingScreen {
    let id: UUID
    @EnvironmentObject var store: CeilingStore
    @Environment(\.presentationMode) private var presentationMode
    @State private var toast: String?

    var body: some View {
        let c = ceiling
        let sol = GridEngine.solve(current)
        ScreenScaffold(title: "Ceiling Detail", subtitle: current.title, icon: Sym.house) {
            CardView(padding: 10) {
                VStack(spacing: 10) {
                    GridCanvasView(ceiling: current).frame(height: 200)
                    HStack {
                        StatusChip(text: current.status.label, color: current.status.color)
                        StatusChip(text: "\(GridEngine.readiness(current))% ready", color: AppColor.primary)
                        Spacer()
                        Text(shortDate(current.dateCreated)).font(AppFont.caption(11)).foregroundColor(AppColor.inkSecondary)
                    }
                }
            }

            HStack(spacing: 10) {
                MetricTile(value: "\(GridEngine.tilesToBuy(current).buy)", label: "Tiles", icon: Sym.tiles, tint: AppColor.gridLine)
                MetricTile(value: "\(sol.hangerCount)", label: "Hangers", icon: Sym.hangers, tint: AppColor.secondary)
                MetricTile(value: "\(current.fittings.count)", label: "Fittings", icon: Sym.bulb, tint: AppColor.primary)
            }

            FormCard("Status", icon: Sym.seal) {
                EnumSegment(label: "Ceiling Status", options: CeilingStatus.allCases, title: { $0.label }, selection: c.status)
                LabeledField(label: "Notes", placeholder: "Notes about this ceiling", text: c.notes)
            }

            SectionTitle(text: "Open", icon: Sym.list)
            VStack(spacing: 10) {
                NavCard(title: "Edit Measurements", subtitle: "Size & drop", icon: Sym.ruler, tint: AppColor.gridLine) { CeilingCaptureView(id: id) }
                NavCard(title: "Photo Markup", subtitle: "Mark deck services", icon: Sym.camera, tint: AppColor.statusWork) { PhotoMarkupView(id: id) }
                NavCard(title: "Grid Layout", subtitle: "Design the frame", icon: Sym.grid, tint: AppColor.primary) { GridLayoutView(id: id) }
                NavCard(title: "Defect & Sag", subtitle: "\(current.defects.count) logged", icon: Sym.warnTri,
                        tint: AppColor.statusDefect, badge: current.defects.isEmpty ? nil : "\(current.defects.count)") { DefectNoteView(id: id) }
                NavCard(title: "Approval Signoff", subtitle: current.signoff.signed ? "Signed" : "Pending",
                        icon: Sym.signature, tint: AppColor.statusOk) { ApprovalSignoffView(id: id) }
                NavCard(title: "Report", subtitle: "Build & export PDF", icon: Sym.docPlain, tint: AppColor.secondary) { ReportView(id: id) }
            }

            HStack(spacing: 10) {
                SecondaryButton(title: "Duplicate", icon: Sym.copy, fullWidth: true) {
                    store.duplicate(current); Haptics.success(); toast = "Duplicated"
                }
                GhostButton(title: "Update", icon: Sym.check, fullWidth: true) { store.update(current); toast = "Saved" }
            }
            GhostButton(title: "Delete Ceiling", icon: Sym.trash, tint: AppColor.danger, fullWidth: true) {
                store.delete(current); presentationMode.wrappedValue.dismiss()
            }
        }
        .navigationBarTitle("", displayMode: .inline)
        .dismissKeyboardToolbar()
        .toast($toast)
    }

    private func shortDate(_ d: Date) -> String {
        let f = DateFormatter(); f.dateFormat = "d MMM yyyy"; return f.string(from: d)
    }
}

// MARK: - 18 Approval Signoff

struct ApprovalSignoffView: View, CeilingScreen {
    let id: UUID
    @EnvironmentObject var store: CeilingStore
    @State private var toast: String?
    @State private var reviewer = ""
    @State private var decision = "Approved"
    @State private var comment = ""

    var body: some View {
        let c = ceiling
        ScreenScaffold(title: "Approval Signoff", subtitle: "Review the evidence and record a decision.",
                       icon: Sym.signature) {
            CardView(padding: 10) { GridCanvasView(ceiling: current).frame(height: 160) }

            FormCard("Review", icon: Sym.seal) {
                LabeledField(label: "Reviewer", placeholder: "Name", text: $reviewer)
                VStack(alignment: .leading, spacing: 8) {
                    Text("DECISION").font(AppFont.caption(11)).foregroundColor(AppColor.inkSecondary)
                    Picker("", selection: $decision) {
                        ForEach(["Approved", "Rejected", "Pending"], id: \.self) { Text($0).tag($0) }
                    }.pickerStyle(SegmentedPickerStyle())
                }
                LabeledField(label: "Comment", placeholder: "Notes for the record", text: $comment)
            }

            FormCard("Signature", icon: Sym.signature, accent: AppColor.primary) {
                SignaturePad(strokes: c.signoff.signature)
                Text("Sign with your finger to confirm the decision.")
                    .font(AppFont.caption(11)).foregroundColor(AppColor.inkSecondary)
            }

            if current.signoff.signed {
                InfoBanner(text: "Signed by \(current.signoff.reviewer.isEmpty ? "reviewer" : current.signoff.reviewer) — \(current.signoff.decision).",
                           icon: Sym.checkCircle, tint: AppColor.statusOk)
            }

            HStack(spacing: 10) {
                PrimaryButton(title: "Approve Ceiling", icon: Sym.seal, fullWidth: true) {
                    c.wrappedValue.signoff.reviewer = reviewer
                    c.wrappedValue.signoff.decision = decision
                    c.wrappedValue.signoff.comment = comment
                    c.wrappedValue.signoff.date = Date()
                    c.wrappedValue.signoff.signed = !current.signoff.signature.isEmpty
                    if decision == "Approved" { c.wrappedValue.status = .approved }
                    Haptics.success(); toast = current.signoff.signed ? "Signed off" : "Add a signature first"
                }
            }
            HStack(spacing: 10) {
                GhostButton(title: "Keep Signoff", icon: Sym.check, fullWidth: true) { store.update(current); toast = "Saved" }
                GhostButton(title: "Clear", icon: Sym.trash, tint: AppColor.danger, fullWidth: true) {
                    c.wrappedValue.signoff = Signoff(); reviewer = ""; comment = ""; toast = "Cleared"
                }
            }
            NavPrimaryLink("Open Reports", icon: Sym.docPlain) { ReportView(id: id) }
        }
        .onAppear {
            reviewer = current.signoff.reviewer
            comment = current.signoff.comment
            if current.signoff.decision != "Pending" { decision = current.signoff.decision }
        }
        .navigationBarTitle("", displayMode: .inline)
        .dismissKeyboardToolbar()
        .toast($toast)
    }
}
