//
//  AppSettings.swift
//  GridyFlow
//
//  App-wide preferences (theme, units, currency, default tile module, canvas
//  toggles). Each property is @Published and persisted to UserDefaults in its
//  didSet, so any change re-renders every observing view instantly and is
//  remembered next launch. Injected app-wide as an @EnvironmentObject.
//

import SwiftUI
import Combine

enum ThemeMode: String, CaseIterable, Identifiable {
    case system, light, dark
    var id: String { rawValue }
    var label: String { rawValue.capitalized }
    var scheme: ColorScheme? {
        switch self {
        case .system: return nil
        case .light: return .light
        case .dark: return .dark
        }
    }
}

final class AppSettings: ObservableObject {
    private let d = UserDefaults.standard

    @Published var themeMode: ThemeMode { didSet { d.set(themeMode.rawValue, forKey: "themeMode") } }
    @Published var units: Units { didSet { d.set(units.rawValue, forKey: "units") } }
    @Published var currencySymbol: String { didSet { d.set(currencySymbol, forKey: "currency") } }
    @Published var defaultModule: TileModule { didSet { d.set(defaultModule.rawValue, forKey: "defaultModule") } }
    @Published var hapticsOn: Bool { didSet { d.set(hapticsOn, forKey: "hapticsOn"); Haptics.enabled = hapticsOn } }
    @Published var showHangerDots: Bool { didSet { d.set(showHangerDots, forKey: "showHangerDots") } }
    @Published var showFittings: Bool { didSet { d.set(showFittings, forKey: "showFittings") } }
    @Published var useFrequency: String { didSet { d.set(useFrequency, forKey: "useFrequency") } }

    // Onboarding-captured defaults
    @Published var obLength: Double { didSet { d.set(obLength, forKey: "ob_lengthMM") } }
    @Published var obWidth: Double { didSet { d.set(obWidth, forKey: "ob_widthMM") } }
    @Published var obDrop: Double { didSet { d.set(obDrop, forKey: "ob_dropMM") } }

    init() {
        themeMode = ThemeMode(rawValue: d.string(forKey: "themeMode") ?? "") ?? .dark
        units = Units(rawValue: d.string(forKey: "units") ?? "") ?? .mm
        currencySymbol = d.string(forKey: "currency") ?? "$"
        defaultModule = TileModule(rawValue: d.string(forKey: "defaultModule") ?? "") ?? .m600x600
        hapticsOn = (d.object(forKey: "hapticsOn") as? Bool) ?? true
        showHangerDots = (d.object(forKey: "showHangerDots") as? Bool) ?? true
        showFittings = (d.object(forKey: "showFittings") as? Bool) ?? true
        useFrequency = d.string(forKey: "useFrequency") ?? "Often"
        obLength = (d.object(forKey: "ob_lengthMM") as? Double) ?? 4000
        obWidth = (d.object(forKey: "ob_widthMM") as? Double) ?? 3000
        obDrop = (d.object(forKey: "ob_dropMM") as? Double) ?? 200
        Haptics.enabled = hapticsOn
    }

    /// Format a millimetre value for display in the chosen unit.
    func display(_ mm: Double) -> String {
        let v = units.fromMM(mm)
        let s = (v == v.rounded()) ? String(Int(v)) : String(format: "%.2f", v)
        return "\(s) \(units.label)"
    }
}
