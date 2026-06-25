//
//  DesignSystem.swift
//  GridyFlow
//
//  Central design system: adaptive color palette, typography, reusable
//  components and the curated SF Symbol set (every symbol used here exists
//  on iOS 14.0 so all icons always render).
//

import SwiftUI

// MARK: - Hex helpers

extension UIColor {
    /// Create a UIColor from a hex string like "#0E1A2D" or "0E1A2D".
    convenience init(hex: String, alpha: CGFloat = 1.0) {
        var s = hex.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
        if s.hasPrefix("#") { s.removeFirst() }
        var rgb: UInt64 = 0
        Scanner(string: s).scanHexInt64(&rgb)
        let r = CGFloat((rgb & 0xFF0000) >> 16) / 255.0
        let g = CGFloat((rgb & 0x00FF00) >> 8) / 255.0
        let b = CGFloat(rgb & 0x0000FF) / 255.0
        self.init(red: r, green: g, blue: b, alpha: alpha)
    }

    /// Dynamic color that switches between a dark-mode and light-mode hex.
    static func dynamic(dark: String, light: String) -> UIColor {
        UIColor { trait in
            trait.userInterfaceStyle == .dark
                ? UIColor(hex: dark)
                : UIColor(hex: light)
        }
    }
}

extension Color {
    init(hex: String, alpha: Double = 1.0) {
        self.init(UIColor(hex: hex, alpha: CGFloat(alpha)))
    }
}

// MARK: - Palette

/// Semantic, theme-aware colors. Dark variant is the spec's navy palette;
/// light variant is a clean daylight version. Switching the app theme flips
/// the underlying trait so every color updates instantly.
enum AppColor {
    // Backgrounds
    static let background       = Color(UIColor.dynamic(dark: "0E1A2D", light: "E9F0F9"))
    static let backgroundDeep   = Color(UIColor.dynamic(dark: "091322", light: "DCE7F5"))
    static let backgroundSoft   = Color(UIColor.dynamic(dark: "14253B", light: "F2F7FD"))

    // Elevated chrome (tab bar / nav bar)
    static let chrome           = Color(UIColor.dynamic(dark: "0B1626", light: "FFFFFF"))

    // Cards (white in dark theme by design; subtly tinted in light theme)
    static let card             = Color(UIColor.dynamic(dark: "FFFFFF", light: "FFFFFF"))
    static let cardSoft         = Color(UIColor.dynamic(dark: "E7F0FB", light: "EEF4FC"))
    static let cardHover        = Color(UIColor.dynamic(dark: "DBE9F7", light: "E3EDF9"))
    static let cardBorder       = Color(UIColor.dynamic(dark: "C6D8ED", light: "C9DBEF"))
    static let divider          = Color(UIColor(hex: "78AAFF", alpha: 0.14))

    // Text on the background (titles / subtitles)
    static let onBg             = Color(UIColor.dynamic(dark: "FFFFFF", light: "102A4A"))
    static let onBgSecondary    = Color(UIColor.dynamic(dark: "8AA0BE", light: "44587A"))

    // Text on cards (always dark navy — cards stay light)
    static let ink              = Color(hex: "102A4A")
    static let inkSecondary     = Color(hex: "44587A")
    static let inkMuted         = Color(hex: "8AA0BE")

    // Brand accents
    static let primary          = Color(hex: "F77A1C")   // orange
    static let primaryActive    = Color(hex: "E0660A")
    static let primaryHi        = Color(hex: "FF9B4E")
    static let secondary        = Color(hex: "F4C32C")   // yellow
    static let secondaryHi      = Color(hex: "FFD964")
    static let danger           = Color(hex: "EF4444")

    // Ceiling-domain colors
    static let gridLine         = Color(hex: "4DA3F0")   // profiles
    static let tileFill         = Color(hex: "DCE8F6")   // tiles
    static let hanger           = Color(hex: "F4C32C")   // hanger dots
    static let lightModule      = Color(hex: "F77A1C")   // fittings

    // Status
    static let statusOk         = Color(hex: "38C172")
    static let statusWork       = Color(hex: "4DA3F0")
    static let statusWarn       = Color(hex: "F4C32C")
    static let statusDefect     = Color(hex: "EF4444")

    // Glows
    static let orangeGlow       = Color(UIColor(hex: "F77A1C", alpha: 0.34))
    static let yellowGlow       = Color(UIColor(hex: "F4C32C", alpha: 0.26))
}

// MARK: - Typography

enum AppFont {
    static func title(_ size: CGFloat = 26) -> Font { .system(size: size, weight: .heavy, design: .rounded) }
    static func heading(_ size: CGFloat = 19) -> Font { .system(size: size, weight: .bold, design: .rounded) }
    static func body(_ size: CGFloat = 15) -> Font { .system(size: size, weight: .regular, design: .rounded) }
    static func semibold(_ size: CGFloat = 15) -> Font { .system(size: size, weight: .semibold, design: .rounded) }
    static func mono(_ size: CGFloat = 15) -> Font { .system(size: size, weight: .semibold, design: .monospaced) }
    static func caption(_ size: CGFloat = 12) -> Font { .system(size: size, weight: .medium, design: .rounded) }
}

// MARK: - Curated icon set (all guaranteed on iOS 14.0)

enum Sym {
    // Tabs
    static let rooms    = "square.grid.2x2.fill"
    static let grid     = "square.grid.3x3.fill"
    static let tiles    = "square.grid.2x2"
    static let hangers  = "link"
    static let reports  = "doc.text.fill"

    // General
    static let plus      = "plus"
    static let plusCircle = "plus.circle.fill"
    static let minus     = "minus.circle.fill"
    static let check     = "checkmark"
    static let checkCircle = "checkmark.circle.fill"
    static let seal      = "checkmark.seal.fill"
    static let xmark     = "xmark"
    static let xCircle   = "xmark.circle.fill"
    static let trash     = "trash.fill"
    static let pencil    = "pencil"
    static let edit      = "square.and.pencil"
    static let gear      = "gearshape.fill"
    static let bell      = "bell.fill"
    static let camera    = "camera.fill"
    static let photo     = "photo.fill"
    static let photoStack = "photo.on.rectangle"
    static let ruler     = "ruler.fill"
    static let hammer    = "hammer.fill"
    static let wrench    = "wrench.fill"
    static let bulb      = "lightbulb.fill"
    static let bolt      = "bolt.fill"
    static let flame     = "flame.fill"
    static let drop      = "drop.fill"
    static let wind      = "wind"
    static let scissors  = "scissors"
    static let arrowRight = "arrow.right"
    static let arrowRightCircle = "arrow.right.circle.fill"
    static let chevronRight = "chevron.right"
    static let chevronDown = "chevron.down"
    static let slider    = "slider.horizontal.3"
    static let list      = "list.bullet"
    static let share     = "square.and.arrow.up"
    static let calendar  = "calendar"
    static let clock     = "clock.fill"
    static let pin       = "mappin.circle.fill"
    static let warnTri   = "exclamationmark.triangle.fill"
    static let info      = "info.circle.fill"
    static let box       = "shippingbox.fill"
    static let cube      = "cube.box.fill"
    static let dollar    = "dollarsign.circle.fill"
    static let stack     = "square.stack.3d.up.fill"
    static let chart     = "chart.bar.fill"
    static let pie       = "chart.pie.fill"
    static let tray      = "tray.full.fill"
    static let folder    = "folder.fill"
    static let brush     = "paintbrush.fill"
    static let signature = "pencil.and.outline"   // iOS 13-safe (was "signature")
    static let viewfinder = "viewfinder"
    static let location  = "location.fill"
    static let scope     = "gauge"                // iOS 13-safe (was "scope")
    static let copy      = "doc.on.doc.fill"
    static let down      = "arrow.down"
    static let layers    = "square.stack.fill"
    static let target    = "viewfinder"           // iOS 13-safe centering aim
    static let house     = "house.fill"
    static let speed     = "speedometer"
    static let shield    = "checkmark.shield.fill"
    static let magnify   = "magnifyingglass"
    static let listNumber = "list.number"

    // Extra verified iOS 13/14 symbols used by the functional screens
    static let arrowLeft = "arrow.left"
    static let swap      = "arrow.left.arrow.right"
    static let wand      = "wand.and.stars"           // iOS 14
    static let docPlain  = "doc.plaintext.fill"
    static let clipboard = "doc.on.clipboard.fill"
    static let circle    = "circle"
    static let circleFill = "checkmark.circle.fill"
    static let squareCheck = "checkmark.square.fill"
    static let play      = "play.fill"
    static let cart      = "cart.fill"
    static let tag       = "tag.fill"
    static let bellSlash = "bell.slash.fill"
    static let arrowsExpand = "arrow.up.left.and.arrow.down.right"
    static let level     = "ruler"                    // measuring datum
    static let sun       = "sun.max.fill"
    static let grid2     = "rectangle.grid.2x2.fill"  // iOS 13
    static let arrowClockwise = "arrow.triangle.2.circlepath"
    static let doc       = "doc.fill"
}

// MARK: - Reusable components

/// Primary (orange) capsule button.
struct PrimaryButton: View {
    let title: String
    var icon: String? = nil
    var fullWidth: Bool = true
    var enabled: Bool = true
    let action: () -> Void

    @State private var pressed = false

    var body: some View {
        Button(action: {
            Haptics.tap()
            action()
        }) {
            HStack(spacing: 8) {
                if let icon = icon { Image(systemName: icon) }
                Text(title)
            }
            .font(AppFont.heading(16))
            .foregroundColor(Color(hex: "0E1A2D"))
            .frame(maxWidth: fullWidth ? .infinity : nil)
            .padding(.vertical, 15)
            .padding(.horizontal, 22)
            .background(
                LinearGradient(colors: [AppColor.primaryHi, AppColor.primary],
                               startPoint: .top, endPoint: .bottom)
            )
            .clipShape(Capsule())
            .shadow(color: AppColor.orangeGlow, radius: pressed ? 4 : 14, x: 0, y: 6)
            .opacity(enabled ? 1 : 0.4)
            .scaleEffect(pressed ? 0.97 : 1)
        }
        .disabled(!enabled)
        .buttonStyle(PlainButtonStyle())
        .simultaneousGesture(DragGesture(minimumDistance: 0)
            .onChanged { _ in withAnimation(.spring(response: 0.3, dampingFraction: 0.6)) { pressed = true } }
            .onEnded { _ in withAnimation(.spring(response: 0.3, dampingFraction: 0.6)) { pressed = false } })
    }
}

/// Secondary (yellow) button.
struct SecondaryButton: View {
    let title: String
    var icon: String? = nil
    var fullWidth: Bool = false
    let action: () -> Void

    var body: some View {
        Button(action: { Haptics.tap(); action() }) {
            HStack(spacing: 7) {
                if let icon = icon { Image(systemName: icon) }
                Text(title)
            }
            .font(AppFont.semibold(15))
            .foregroundColor(Color(hex: "0E1A2D"))
            .frame(maxWidth: fullWidth ? .infinity : nil)
            .padding(.vertical, 13)
            .padding(.horizontal, 18)
            .background(AppColor.secondary)
            .clipShape(Capsule())
            .shadow(color: AppColor.yellowGlow, radius: 8, x: 0, y: 4)
        }
        .buttonStyle(PlainButtonStyle())
    }
}

/// Ghost / outline button used for tertiary actions like "Clear Fields".
struct GhostButton: View {
    let title: String
    var icon: String? = nil
    var tint: Color = AppColor.onBg
    var fullWidth: Bool = false
    let action: () -> Void

    var body: some View {
        Button(action: { Haptics.tap(); action() }) {
            HStack(spacing: 7) {
                if let icon = icon { Image(systemName: icon) }
                Text(title)
            }
            .font(AppFont.semibold(15))
            .foregroundColor(tint)
            .frame(maxWidth: fullWidth ? .infinity : nil)
            .padding(.vertical, 13)
            .padding(.horizontal, 18)
            .background(
                Capsule().stroke(tint.opacity(0.45), lineWidth: 1.4)
            )
        }
        .buttonStyle(PlainButtonStyle())
    }
}

/// White / light card container with rounded corners and subtle border.
struct CardView<Content: View>: View {
    var padding: CGFloat = 16
    var soft: Bool = false
    let content: () -> Content

    init(padding: CGFloat = 16, soft: Bool = false, @ViewBuilder content: @escaping () -> Content) {
        self.padding = padding
        self.soft = soft
        self.content = content
    }

    var body: some View {
        content()
            .padding(padding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(soft ? AppColor.cardSoft : AppColor.card)
            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .stroke(AppColor.cardBorder.opacity(0.6), lineWidth: 1)
            )
            .shadow(color: Color.black.opacity(0.18), radius: 10, x: 0, y: 6)
    }
}

/// Section title shown on the navy background.
struct SectionTitle: View {
    let text: String
    var icon: String? = nil
    var body: some View {
        HStack(spacing: 8) {
            if let icon = icon {
                Image(systemName: icon).foregroundColor(AppColor.primary)
            }
            Text(text)
                .font(AppFont.heading(17))
                .foregroundColor(AppColor.onBg)
            Spacer()
        }
    }
}

/// Labeled text field rendered on a card.
struct LabeledField: View {
    let label: String
    var placeholder: String = ""
    @Binding var text: String
    var keyboard: UIKeyboardType = .default

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(label.uppercased())
                .font(AppFont.caption(11))
                .foregroundColor(AppColor.inkSecondary)
            TextField(placeholder, text: $text)
                .font(AppFont.semibold(16))
                .foregroundColor(AppColor.ink)
                .keyboardType(keyboard)
                .padding(.vertical, 11)
                .padding(.horizontal, 13)
                .background(AppColor.cardSoft)
                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 12).stroke(AppColor.cardBorder, lineWidth: 1))
        }
    }
}

/// Numeric field with a unit suffix.
struct NumberField: View {
    let label: String
    @Binding var value: Double
    var unit: String = ""
    var range: ClosedRange<Double> = 0...100000

    @State private var text: String = ""

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(label.uppercased())
                .font(AppFont.caption(11))
                .foregroundColor(AppColor.inkSecondary)
            HStack {
                TextField("0", text: $text)
                    .font(AppFont.semibold(16))
                    .foregroundColor(AppColor.ink)
                    .keyboardType(.decimalPad)
                    .onChange(of: text) { newVal in
                        let cleaned = newVal.replacingOccurrences(of: ",", with: ".")
                        if let d = Double(cleaned) {
                            value = min(max(d, range.lowerBound), range.upperBound)
                        } else if newVal.isEmpty {
                            value = 0
                        }
                    }
                if !unit.isEmpty {
                    Text(unit)
                        .font(AppFont.caption(12))
                        .foregroundColor(AppColor.inkMuted)
                }
            }
            .padding(.vertical, 11)
            .padding(.horizontal, 13)
            .background(AppColor.cardSoft)
            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 12).stroke(AppColor.cardBorder, lineWidth: 1))
        }
        .onAppear { text = value == 0 ? "" : Format.num(value) }
    }
}

/// Pill-style single-select segmented control.
struct PillPicker<T: Hashable>: View {
    let label: String
    let options: [(T, String)]
    @Binding var selection: T

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(label.uppercased())
                .font(AppFont.caption(11))
                .foregroundColor(AppColor.inkSecondary)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(options, id: \.0) { opt in
                        let isSel = opt.0 == selection
                        Text(opt.1)
                            .font(AppFont.semibold(14))
                            .foregroundColor(isSel ? Color(hex: "0E1A2D") : AppColor.inkSecondary)
                            .padding(.vertical, 9)
                            .padding(.horizontal, 15)
                            .background(isSel ? AppColor.primary : AppColor.cardSoft)
                            .clipShape(Capsule())
                            .overlay(Capsule().stroke(AppColor.cardBorder, lineWidth: isSel ? 0 : 1))
                            .onTapGesture {
                                Haptics.tap()
                                withAnimation(.spring(response: 0.4, dampingFraction: 0.7)) { selection = opt.0 }
                            }
                    }
                }
            }
        }
    }
}

/// Small colored status chip.
struct StatusChip: View {
    let text: String
    let color: Color
    var body: some View {
        Text(text)
            .font(AppFont.caption(11))
            .foregroundColor(color)
            .padding(.vertical, 4)
            .padding(.horizontal, 9)
            .background(color.opacity(0.16))
            .clipShape(Capsule())
            .overlay(Capsule().stroke(color.opacity(0.5), lineWidth: 1))
    }
}

/// A metric tile used on dashboards.
struct MetricTile: View {
    let value: String
    let label: String
    var icon: String = Sym.chart
    var tint: Color = AppColor.primary
    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Image(systemName: icon).foregroundColor(tint).font(.system(size: 18, weight: .bold))
            Text(value).font(AppFont.title(22)).foregroundColor(AppColor.ink)
            Text(label).font(AppFont.caption(11)).foregroundColor(AppColor.inkSecondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .background(AppColor.card)
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 16).stroke(AppColor.cardBorder.opacity(0.6), lineWidth: 1))
    }
}

// MARK: - Haptics

enum Haptics {
    /// Toggled by the Settings screen; when off, all feedback is silenced.
    static var enabled = true

    static func tap() {
        guard enabled else { return }
        let g = UIImpactFeedbackGenerator(style: .light)
        g.impactOccurred()
    }
    static func success() {
        guard enabled else { return }
        let g = UINotificationFeedbackGenerator()
        g.notificationOccurred(.success)
    }
    static func warn() {
        guard enabled else { return }
        let g = UINotificationFeedbackGenerator()
        g.notificationOccurred(.warning)
    }
}

// MARK: - Formatting

enum Format {
    static func num(_ v: Double) -> String {
        if v == v.rounded() { return String(Int(v)) }
        return String(format: "%.1f", v)
    }
    static func money(_ v: Double, _ symbol: String) -> String {
        "\(symbol)\(String(format: "%.2f", v))"
    }
}
