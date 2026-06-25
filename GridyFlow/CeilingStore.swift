//
//  CeilingStore.swift
//  GridyFlow
//
//  Central data store. Holds every ceiling record and the reminder list,
//  persists them to a JSON file in the app's Documents directory, and exposes
//  CRUD + analytics. Injected app-wide as an @EnvironmentObject.
//

import SwiftUI
import Combine

final class CeilingStore: ObservableObject {
    @Published var ceilings: [Ceiling] = [] { didSet { save() } }
    @Published var reminders: [CeilingReminder] = [] { didSet { saveReminders() } }

    /// Currently focused ceiling id (used by the Grid/Tiles/Hangers tabs).
    @Published var selectedID: UUID? {
        didSet { UserDefaults.standard.set(selectedID?.uuidString, forKey: "selectedCeiling") }
    }

    private let fileName = "ceilings.json"
    private let remindersFile = "reminders.json"

    init() {
        load()
        loadReminders()
        if let raw = UserDefaults.standard.string(forKey: "selectedCeiling"),
           let id = UUID(uuidString: raw), ceilings.contains(where: { $0.id == id }) {
            selectedID = id
        } else {
            selectedID = ceilings.first?.id
        }
    }

    // MARK: - Selection

    var selected: Ceiling? {
        guard let id = selectedID else { return ceilings.first }
        return ceilings.first(where: { $0.id == id }) ?? ceilings.first
    }

    /// Binding to the currently selected ceiling so screens can edit live.
    func binding(for id: UUID) -> Binding<Ceiling> {
        Binding(
            get: { self.ceilings.first(where: { $0.id == id }) ?? Ceiling() },
            set: { newVal in
                if let idx = self.ceilings.firstIndex(where: { $0.id == id }) {
                    self.ceilings[idx] = newVal
                }
            }
        )
    }

    // MARK: - CRUD

    @discardableResult
    func add(_ ceiling: Ceiling) -> UUID {
        ceilings.insert(ceiling, at: 0)
        selectedID = ceiling.id
        return ceiling.id
    }

    func update(_ ceiling: Ceiling) {
        if let idx = ceilings.firstIndex(where: { $0.id == ceiling.id }) {
            ceilings[idx] = ceiling
        }
    }

    func delete(_ ceiling: Ceiling) {
        ceilings.removeAll { $0.id == ceiling.id }
        if selectedID == ceiling.id { selectedID = ceilings.first?.id }
    }

    func delete(at offsets: IndexSet) {
        let ids = offsets.map { ceilings[$0].id }
        ceilings.remove(atOffsets: offsets)
        if let sel = selectedID, ids.contains(sel) { selectedID = ceilings.first?.id }
    }

    @discardableResult
    func duplicate(_ ceiling: Ceiling) -> UUID {
        var copy = ceiling
        copy.id = UUID()
        copy.title = ceiling.title + " (Copy)"
        copy.dateCreated = Date()
        copy.signoff = Signoff()
        ceilings.insert(copy, at: 0)
        selectedID = copy.id
        return copy.id
    }

    // MARK: - Reminders

    func addReminder(_ r: CeilingReminder) { reminders.insert(r, at: 0) }
    func removeReminder(_ r: CeilingReminder) {
        reminders.removeAll { $0.id == r.id }
        NotificationManager.shared.cancel(id: r.notificationId)
    }

    // MARK: - Analytics

    var totalTilesAcross: Int {
        ceilings.reduce(0) { $0 + GridEngine.tilesToBuy($1).buy }
    }
    var attentionCount: Int {
        ceilings.filter { GridEngine.solve($0).hasSlivers || !GridEngine.clearanceOK($0) }.count
    }
    var approvedCount: Int { ceilings.filter { $0.status == .approved }.count }

    // MARK: - Sample data

    func loadSample() {
        var s = Ceiling()
        s.title = "Open-Plan Office"
        s.status = .inProgress
        s.priority = .high
        s.lengthMM = 6000; s.widthMM = 4800; s.dropMM = 350
        s.module = .m600x600
        s.runnerSpacingMM = 1200; s.crossTeeMM = 600
        s.wireSpacingMM = 1200; s.loadKg = 4
        s.tileType = "Mineral Fibre"
        s.serviceClearanceMM = 200; s.lightDepthMM = 90; s.minPlenumMM = 150
        s.costGrid = 320; s.costTiles = 540; s.costHangers = 120; s.costLight = 480
        s.fittings = [
            Fitting(kind: .light, col: 2, row: 1, label: "LED Panel"),
            Fitting(kind: .light, col: 5, row: 1, label: "LED Panel"),
            Fitting(kind: .light, col: 2, row: 4, label: "LED Panel"),
            Fitting(kind: .light, col: 5, row: 4, label: "LED Panel"),
            Fitting(kind: .diffuser, col: 3, row: 2, label: "Supply Vent"),
            Fitting(kind: .access, col: 7, row: 5, label: "Hatch")
        ]
        s.services = [
            ServiceItem(name: "Main Supply Duct", kind: "Duct", depth: 220, conflict: false),
            ServiceItem(name: "Sprinkler Pipe", kind: "Pipe", depth: 120, conflict: true),
            ServiceItem(name: "Power Tray", kind: "Cable", depth: 80, conflict: false)
        ]
        s.notes = "Centered grid, equal borders, services routed clear of main runners."
        add(s)
    }

    // MARK: - Persistence

    private func url(_ name: String) -> URL {
        let dir = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        return dir.appendingPathComponent(name)
    }

    private func save() {
        DispatchQueue.global(qos: .utility).async { [ceilings, fileName, url] in
            if let data = try? JSONEncoder().encode(ceilings) {
                try? data.write(to: url(fileName), options: .atomic)
            }
        }
    }

    private func load() {
        if let data = try? Data(contentsOf: url(fileName)),
           let decoded = try? JSONDecoder().decode([Ceiling].self, from: data) {
            ceilings = decoded
        }
    }

    private func saveReminders() {
        if let data = try? JSONEncoder().encode(reminders) {
            try? data.write(to: url(remindersFile), options: .atomic)
        }
    }

    private func loadReminders() {
        if let data = try? Data(contentsOf: url(remindersFile)),
           let decoded = try? JSONDecoder().decode([CeilingReminder].self, from: data) {
            reminders = decoded
        }
    }
}
