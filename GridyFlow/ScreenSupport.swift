//
//  ScreenSupport.swift
//  GridyFlow
//
//  Reusable building blocks shared by the 19 functional screens: navigation
//  cards, the ceiling switcher, result rows, info banners and small controls.
//  Everything is iOS 14 compatible.
//

import SwiftUI

// MARK: - Keyboard dismissal

extension UIApplication {
    func endEditing() {
        sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
    }
}

/// iOS 14 has no `.keyboard` toolbar placement, so keyboards are dismissed by
/// dragging/scrolling the form (see ScreenScaffold). This modifier is kept as a
/// no-op so call sites read clearly and can be upgraded later.
extension View {
    func dismissKeyboardToolbar() -> some View { self }
}

// MARK: - Navigation card (a NavigationLink styled as a card row)

struct NavCard<Destination: View>: View {
    let title: String
    var subtitle: String? = nil
    var icon: String = Sym.grid
    var tint: Color = AppColor.primary
    var badge: String? = nil
    let destination: () -> Destination

    init(title: String, subtitle: String? = nil, icon: String = Sym.grid,
         tint: Color = AppColor.primary, badge: String? = nil,
         @ViewBuilder destination: @escaping () -> Destination) {
        self.title = title; self.subtitle = subtitle; self.icon = icon
        self.tint = tint; self.badge = badge; self.destination = destination
    }

    var body: some View {
        NavigationLink(destination: destination()) {
            HStack(spacing: 14) {
                ZStack {
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(tint.opacity(0.16))
                        .frame(width: 44, height: 44)
                    Image(systemName: icon)
                        .font(.system(size: 19, weight: .bold))
                        .foregroundColor(tint)
                }
                VStack(alignment: .leading, spacing: 3) {
                    Text(title).font(AppFont.heading(16)).foregroundColor(AppColor.ink)
                    if let subtitle = subtitle {
                        Text(subtitle).font(AppFont.caption(12)).foregroundColor(AppColor.inkSecondary)
                            .lineLimit(2)
                    }
                }
                Spacer()
                if let badge = badge {
                    Text(badge)
                        .font(AppFont.caption(11))
                        .foregroundColor(AppColor.ink)
                        .padding(.vertical, 4).padding(.horizontal, 8)
                        .background(AppColor.secondary.opacity(0.8))
                        .clipShape(Capsule())
                }
                Image(systemName: Sym.chevronRight)
                    .font(.system(size: 13, weight: .bold))
                    .foregroundColor(AppColor.inkMuted)
            }
            .padding(14)
            .background(AppColor.card)
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 16).stroke(AppColor.cardBorder.opacity(0.6), lineWidth: 1))
            .shadow(color: .black.opacity(0.14), radius: 7, x: 0, y: 4)
        }
        .buttonStyle(PlainButtonStyle())
    }
}

// MARK: - Ceiling switcher (used by Grid / Tiles / Hangers tabs)

struct CeilingSwitcher: View {
    @EnvironmentObject var store: CeilingStore

    var body: some View {
        if store.ceilings.count > 1 {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(store.ceilings) { c in
                        let sel = c.id == store.selectedID
                        Button(action: {
                            Haptics.tap()
                            withAnimation(.spring(response: 0.4, dampingFraction: 0.7)) { store.selectedID = c.id }
                        }) {
                            HStack(spacing: 6) {
                                Circle().fill(c.status.color).frame(width: 7, height: 7)
                                Text(c.title).font(AppFont.semibold(13)).lineLimit(1)
                            }
                            .foregroundColor(sel ? Color(hex: "0E1A2D") : AppColor.onBgSecondary)
                            .padding(.vertical, 8).padding(.horizontal, 13)
                            .background(sel ? AppColor.secondary : AppColor.backgroundSoft)
                            .clipShape(Capsule())
                            .overlay(Capsule().stroke(AppColor.divider, lineWidth: sel ? 0 : 1))
                        }
                        .buttonStyle(PlainButtonStyle())
                    }
                }
            }
        }
    }
}

// MARK: - Result row & key/value strip

struct ResultRow: View {
    let label: String
    let value: String
    var icon: String? = nil
    var tint: Color = AppColor.ink
    var body: some View {
        HStack {
            if let icon = icon {
                Image(systemName: icon).font(.system(size: 14, weight: .semibold)).foregroundColor(tint)
            }
            Text(label).font(AppFont.body(14)).foregroundColor(AppColor.inkSecondary)
            Spacer()
            Text(value).font(AppFont.semibold(15)).foregroundColor(tint)
        }
        .padding(.vertical, 7)
    }
}

struct DividerLine: View {
    var body: some View { Rectangle().fill(AppColor.cardBorder.opacity(0.5)).frame(height: 1) }
}

// MARK: - Info / warning banner

struct InfoBanner: View {
    let text: String
    var icon: String = Sym.info
    var tint: Color = AppColor.statusWork
    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: icon).foregroundColor(tint).font(.system(size: 16, weight: .bold))
            Text(text).font(AppFont.body(13)).foregroundColor(AppColor.ink)
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
        }
        .padding(12)
        .background(tint.opacity(0.14))
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 12).stroke(tint.opacity(0.45), lineWidth: 1))
    }
}

// MARK: - Segmented enum picker on a card

struct EnumSegment<T: Hashable & Identifiable>: View {
    let label: String
    let options: [T]
    let title: (T) -> String
    @Binding var selection: T

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(label.uppercased()).font(AppFont.caption(11)).foregroundColor(AppColor.inkSecondary)
            Picker(label, selection: $selection) {
                ForEach(options) { opt in Text(title(opt)).tag(opt) }
            }
            .pickerStyle(SegmentedPickerStyle())
        }
    }
}

// MARK: - Slider field with live readout

struct SliderField: View {
    let label: String
    @Binding var value: Double
    var range: ClosedRange<Double>
    var step: Double = 1
    var unit: String = "mm"
    var tint: Color = AppColor.primary

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(label.uppercased()).font(AppFont.caption(11)).foregroundColor(AppColor.inkSecondary)
                Spacer()
                Text("\(Format.num(value)) \(unit)").font(AppFont.mono(14)).foregroundColor(tint)
            }
            Slider(value: $value, in: range, step: step).accentColor(tint)
        }
    }
}

// MARK: - Toggle row on a card

struct ToggleRow: View {
    let label: String
    var subtitle: String? = nil
    @Binding var isOn: Bool
    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(label).font(AppFont.semibold(15)).foregroundColor(AppColor.ink)
                if let subtitle = subtitle {
                    Text(subtitle).font(AppFont.caption(11)).foregroundColor(AppColor.inkSecondary)
                }
            }
            Spacer()
            Toggle("", isOn: $isOn).labelsHidden().toggleStyle(SwitchToggleStyle(tint: AppColor.primary))
        }
    }
}

// MARK: - Stepper field (integer +/-)

struct StepField: View {
    let label: String
    @Binding var value: Int
    var range: ClosedRange<Int> = 1...5
    var body: some View {
        HStack {
            Text(label).font(AppFont.semibold(14)).foregroundColor(AppColor.ink)
            Spacer()
            HStack(spacing: 14) {
                Button(action: { if value > range.lowerBound { Haptics.tap(); value -= 1 } }) {
                    Image(systemName: Sym.minus).font(.system(size: 22)).foregroundColor(AppColor.primary)
                }
                Text("\(value)").font(AppFont.heading(17)).foregroundColor(AppColor.ink).frame(minWidth: 24)
                Button(action: { if value < range.upperBound { Haptics.tap(); value += 1 } }) {
                    Image(systemName: Sym.plusCircle).font(.system(size: 22)).foregroundColor(AppColor.primary)
                }
            }
        }
    }
}

// MARK: - Share sheet bridge (PDF / text export)

struct ShareSheet: UIViewControllerRepresentable {
    let items: [Any]
    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: items, applicationActivities: nil)
    }
    func updateUIViewController(_ vc: UIActivityViewController, context: Context) {}
}

// MARK: - Primary-styled navigation link ("Open …" buttons)

struct NavPrimaryLink<Destination: View>: View {
    let title: String
    var icon: String = Sym.arrowRightCircle
    let destination: () -> Destination
    init(_ title: String, icon: String = Sym.arrowRightCircle,
         @ViewBuilder destination: @escaping () -> Destination) {
        self.title = title; self.icon = icon; self.destination = destination
    }
    var body: some View {
        NavigationLink(destination: destination()) {
            HStack(spacing: 8) {
                Image(systemName: icon)
                Text(title)
            }
            .font(AppFont.heading(16))
            .foregroundColor(Color(hex: "0E1A2D"))
            .frame(maxWidth: .infinity)
            .padding(.vertical, 15).padding(.horizontal, 22)
            .background(LinearGradient(colors: [AppColor.primaryHi, AppColor.primary],
                                       startPoint: .top, endPoint: .bottom))
            .clipShape(Capsule())
            .shadow(color: AppColor.orangeGlow, radius: 12, x: 0, y: 6)
        }
        .buttonStyle(PlainButtonStyle())
    }
}

// MARK: - Small section card wrapper with a header

struct FormCard<Content: View>: View {
    let title: String
    var icon: String? = nil
    var accent: Color = AppColor.primary
    let content: () -> Content
    init(_ title: String, icon: String? = nil, accent: Color = AppColor.primary,
         @ViewBuilder content: @escaping () -> Content) {
        self.title = title; self.icon = icon; self.accent = accent; self.content = content
    }
    var body: some View {
        CardView {
            VStack(alignment: .leading, spacing: 14) {
                HStack(spacing: 8) {
                    if let icon = icon {
                        Image(systemName: icon).foregroundColor(accent).font(.system(size: 15, weight: .bold))
                    }
                    Text(title).font(AppFont.heading(16)).foregroundColor(AppColor.ink)
                }
                content()
            }
        }
    }
}
