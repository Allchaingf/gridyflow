//
//  Models.swift
//  GridyFlow
//
//  All domain models for the suspended (Armstrong) ceiling planner.
//  Everything is Codable and persisted locally as JSON — no account, no network.
//

import Foundation
import SwiftUI

// MARK: - Enums

enum TileModule: String, Codable, CaseIterable, Identifiable {
    case m600x600, m600x1200, custom
    var id: String { rawValue }
    var label: String {
        switch self {
        case .m600x600: return "600×600"
        case .m600x1200: return "600×1200"
        case .custom: return "Custom"
        }
    }
    /// Tile size in millimetres (width, height). Custom falls back to 600×600.
    var size: (w: Double, h: Double) {
        switch self {
        case .m600x600: return (600, 600)
        case .m600x1200: return (600, 1200)
        case .custom: return (600, 600)
        }
    }
}

enum RoomShape: String, Codable, CaseIterable, Identifiable {
    case rectangle, lShape, custom
    var id: String { rawValue }
    var label: String {
        switch self {
        case .rectangle: return "Rectangle"
        case .lShape: return "L-Shape"
        case .custom: return "Custom"
        }
    }
}

enum Units: String, Codable, CaseIterable, Identifiable {
    case mm, cm, m
    var id: String { rawValue }
    var label: String { rawValue }
    /// Convert a value stored in mm into the display unit.
    func fromMM(_ mm: Double) -> Double {
        switch self {
        case .mm: return mm
        case .cm: return mm / 10
        case .m: return mm / 1000
        }
    }
    func toMM(_ v: Double) -> Double {
        switch self {
        case .mm: return v
        case .cm: return v * 10
        case .m: return v * 1000
        }
    }
}

enum RunnerDirection: String, Codable, CaseIterable, Identifiable {
    case alongLength, alongWidth
    var id: String { rawValue }
    var label: String { self == .alongLength ? "Along Length" : "Along Width" }
}

enum CeilingStatus: String, Codable, CaseIterable, Identifiable {
    case draft, inProgress, attention, approved, defect
    var id: String { rawValue }
    var label: String {
        switch self {
        case .draft: return "Draft"
        case .inProgress: return "In Progress"
        case .attention: return "Attention"
        case .approved: return "Approved"
        case .defect: return "Defect"
        }
    }
    var color: Color {
        switch self {
        case .draft: return AppColor.inkMuted
        case .inProgress: return AppColor.statusWork
        case .attention: return AppColor.statusWarn
        case .approved: return AppColor.statusOk
        case .defect: return AppColor.statusDefect
        }
    }
}

enum Priority: String, Codable, CaseIterable, Identifiable {
    case low, medium, high
    var id: String { rawValue }
    var label: String { rawValue.capitalized }
    var color: Color {
        switch self {
        case .low: return AppColor.statusOk
        case .medium: return AppColor.statusWarn
        case .high: return AppColor.statusDefect
        }
    }
}

enum FittingKind: String, Codable, CaseIterable, Identifiable {
    case light, diffuser, access
    var id: String { rawValue }
    var label: String {
        switch self {
        case .light: return "Light"
        case .diffuser: return "Vent / Diffuser"
        case .access: return "Access Panel"
        }
    }
    var icon: String {
        switch self {
        case .light: return Sym.bulb
        case .diffuser: return Sym.wind
        case .access: return Sym.box
        }
    }
    var color: Color {
        switch self {
        case .light: return AppColor.primary
        case .diffuser: return AppColor.statusWork
        case .access: return AppColor.secondary
        }
    }
}

enum DefectType: String, Codable, CaseIterable, Identifiable {
    case sag, lippage, unevenTile, dirtyTile, gap, crack
    var id: String { rawValue }
    var label: String {
        switch self {
        case .sag: return "Sagging Grid"
        case .lippage: return "Lippage / Step"
        case .unevenTile: return "Uneven Tile"
        case .dirtyTile: return "Dirty Tile"
        case .gap: return "Edge Gap"
        case .crack: return "Cracked Tile"
        }
    }
}

enum ReminderType: String, Codable, CaseIterable, Identifiable {
    case checkLevel, coordinateLight, buyTiles, buyProfile, inspect
    var id: String { rawValue }
    var label: String {
        switch self {
        case .checkLevel: return "Check Level / String"
        case .coordinateLight: return "Coordinate Light w/ Electrician"
        case .buyTiles: return "Buy More Tiles"
        case .buyProfile: return "Buy More Profile"
        case .inspect: return "Re-inspect Ceiling"
        }
    }
    var icon: String {
        switch self {
        case .checkLevel: return Sym.scope
        case .coordinateLight: return Sym.bolt
        case .buyTiles: return Sym.box
        case .buyProfile: return Sym.ruler
        case .inspect: return Sym.viewfinder
        }
    }
}

// MARK: - Sub-models

struct MarkupNote: Identifiable, Codable, Hashable {
    var id = UUID()
    var caption: String = ""
    var area: String = "Duct"
    var severity: Int = 2          // 1...5
    var photo: Data? = nil
}

struct DefectNote: Identifiable, Codable, Hashable {
    var id = UUID()
    var type: DefectType = .sag
    var severity: Int = 3
    var fixAction: String = ""
    var note: String = ""
    var photo: Data? = nil
    var date = Date()
}

struct Fitting: Identifiable, Codable, Hashable {
    var id = UUID()
    var kind: FittingKind = .light
    var col: Int = 0
    var row: Int = 0
    var label: String = ""
}

struct ServiceItem: Identifiable, Codable, Hashable {
    var id = UUID()
    var name: String = ""
    var kind: String = "Duct"      // Duct / Pipe / Cable
    var depth: Double = 150        // mm needed above grid
    var conflict: Bool = false
}

struct Signoff: Codable, Hashable {
    var reviewer: String = ""
    var decision: String = "Pending"   // Approved / Rejected / Pending
    var comment: String = ""
    var signature: [[CGPoint]] = []     // captured strokes
    var date: Date? = nil
    var signed: Bool = false

    // CGPoint isn't Hashable on every SDK, so hash only the scalar fields.
    func hash(into hasher: inout Hasher) {
        hasher.combine(reviewer); hasher.combine(decision)
        hasher.combine(comment); hasher.combine(date); hasher.combine(signed)
    }
    static func == (lhs: Signoff, rhs: Signoff) -> Bool {
        lhs.reviewer == rhs.reviewer && lhs.decision == rhs.decision &&
        lhs.comment == rhs.comment && lhs.date == rhs.date && lhs.signed == rhs.signed &&
        lhs.signature == rhs.signature
    }
}

struct CeilingReminder: Identifiable, Codable, Hashable {
    var id = UUID()
    var type: ReminderType = .checkLevel
    var date = Date().addingTimeInterval(86400)
    var notificationId: String = UUID().uuidString
    var ceilingTitle: String = ""
}

// CGPoint Codable conformance for signature storage.
extension CGPoint: Codable {
    public init(from decoder: Decoder) throws {
        var c = try decoder.unkeyedContainer()
        let x = try c.decode(CGFloat.self)
        let y = try c.decode(CGFloat.self)
        self.init(x: x, y: y)
    }
    public func encode(to encoder: Encoder) throws {
        var c = encoder.unkeyedContainer()
        try c.encode(x); try c.encode(y)
    }
}

// MARK: - The Ceiling record

struct Ceiling: Identifiable, Codable, Hashable {
    var id = UUID()
    var title: String = "New Ceiling"
    var dateCreated = Date()
    var priority: Priority = .medium
    var status: CeilingStatus = .draft
    var notes: String = ""
    var coverPhoto: Data? = nil

    // 01 Capture
    var lengthMM: Double = 4000
    var widthMM: Double = 3000
    var dropMM: Double = 200          // drop below deck
    var toleranceMM: Double = 5
    var shape: RoomShape = .rectangle

    // 03 Grid layout
    var module: TileModule = .m600x600
    var customTileW: Double = 600
    var customTileH: Double = 600
    var runnerDirection: RunnerDirection = .alongLength
    var runnerSpacingMM: Double = 1200
    var crossTeeMM: Double = 600

    // 04 Border & centering
    var centerGrid: Bool = true
    var avoidSlivers: Bool = true
    var manualOffsetMM: Double = 0

    // 05 Tiles
    var tileType: String = "Mineral Fibre"
    var wastePercent: Double = 8

    // 06 Hangers
    var wireSpacingMM: Double = 1200
    var fixingType: String = "Anchor"
    var loadKg: Double = 3

    // 07 Perimeter
    var angleType: String = "Wall Angle"
    var shadowGapMM: Double = 0

    // 08 Drop & clearance
    var serviceClearanceMM: Double = 100
    var lightDepthMM: Double = 90
    var minPlenumMM: Double = 150

    // 09 Lights & diffusers
    var fittings: [Fitting] = []

    // 10 Services above
    var services: [ServiceItem] = []

    // 11 Level
    var datumNote: String = ""
    var laserUsed: Bool = true

    // 13 Cost
    var costGrid: Double = 0
    var costTiles: Double = 0
    var costHangers: Double = 0
    var costLight: Double = 0

    // 02/16 photos & defects
    var markups: [MarkupNote] = []
    var defects: [DefectNote] = []

    // 15 install sequence completion (index of last completed step)
    var installStep: Int = 0

    // 18 signoff
    var signoff = Signoff()

    /// Tile size resolved from the module (or custom values).
    var tileSize: (w: Double, h: Double) {
        if module == .custom { return (max(customTileW, 100), max(customTileH, 100)) }
        return module.size
    }
}
