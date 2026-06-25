//
//  MainTabView.swift
//  GridyFlow
//
//  Custom themed tab bar with five tabs: Rooms, Grid, Tiles, Hangers, Reports.
//

import SwiftUI

enum AppTab: Int, CaseIterable {
    case rooms, grid, tiles, hangers, reports
    var title: String {
        switch self {
        case .rooms: return "Rooms"
        case .grid: return "Grid"
        case .tiles: return "Tiles"
        case .hangers: return "Hangers"
        case .reports: return "Reports"
        }
    }
    var icon: String {
        switch self {
        case .rooms: return Sym.rooms
        case .grid: return Sym.grid
        case .tiles: return Sym.tiles
        case .hangers: return Sym.hangers
        case .reports: return Sym.reports
        }
    }
}

/// App-wide router so any screen can switch the active tab.
final class AppRouter: ObservableObject {
    @Published var tab: AppTab = .rooms
}

struct MainTabView: View {
    @EnvironmentObject var store: CeilingStore
    @EnvironmentObject var router: AppRouter

    var body: some View {
        ZStack(alignment: .bottom) {
            AppColor.background.ignoresSafeArea()

            Group {
                switch router.tab {
                case .rooms:   RoomsTabView()
                case .grid:    GridTabView()
                case .tiles:   TilesTabView()
                case .hangers: HangersTabView()
                case .reports: ReportsTabView()
                }
            }
            .padding(.bottom, 64)

            CustomTabBar(tab: $router.tab)
        }
        .onAppear { styleNavBar() }
    }

    private func styleNavBar() {
        // Make the system nav bar transparent so our navy background shows.
        let appearance = UINavigationBarAppearance()
        appearance.configureWithTransparentBackground()
        appearance.titleTextAttributes = [.foregroundColor: UIColor.clear]
        appearance.largeTitleTextAttributes = [.foregroundColor: UIColor.clear]
        UINavigationBar.appearance().standardAppearance = appearance
        UINavigationBar.appearance().scrollEdgeAppearance = appearance
        UINavigationBar.appearance().compactAppearance = appearance
    }
}

struct CustomTabBar: View {
    @Binding var tab: AppTab
    @Namespace private var ns

    var body: some View {
        HStack(spacing: 0) {
            ForEach(AppTab.allCases, id: \.self) { t in
                let selected = t == tab
                Button(action: {
                    Haptics.tap()
                    withAnimation(.spring(response: 0.4, dampingFraction: 0.7)) { tab = t }
                }) {
                    VStack(spacing: 4) {
                        ZStack {
                            if selected {
                                Circle()
                                    .fill(AppColor.primary)
                                    .frame(width: 42, height: 42)
                                    .matchedGeometryEffect(id: "tabsel", in: ns)
                                    .shadow(color: AppColor.orangeGlow, radius: 8)
                            }
                            Image(systemName: t.icon)
                                .font(.system(size: 18, weight: .semibold))
                                .foregroundColor(selected ? Color(hex: "0E1A2D") : AppColor.onBgSecondary)
                        }
                        .frame(height: 42)
                        Text(t.title)
                            .font(AppFont.caption(10))
                            .foregroundColor(selected ? AppColor.primary : AppColor.onBgSecondary)
                    }
                    .frame(maxWidth: .infinity)
                }
                .buttonStyle(PlainButtonStyle())
            }
        }
        .padding(.top, 8)
        .padding(.bottom, 6)
        .background(
            AppColor.chrome
                .clipShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 26).stroke(AppColor.divider, lineWidth: 1))
                .shadow(color: .black.opacity(0.4), radius: 14, y: -2)
                .ignoresSafeArea(edges: .bottom)
        )
    }
}

// MARK: - Shared screen scaffold

/// Standard screen background + scrollable content with a themed header.
struct ScreenScaffold<Content: View>: View {
    let title: String
    var subtitle: String? = nil
    var icon: String? = nil
    var trailing: AnyView? = nil
    let content: () -> Content

    init(title: String, subtitle: String? = nil, icon: String? = nil,
         trailing: AnyView? = nil, @ViewBuilder content: @escaping () -> Content) {
        self.title = title; self.subtitle = subtitle; self.icon = icon
        self.trailing = trailing; self.content = content
    }

    var body: some View {
        ZStack {
            AppColor.background.ignoresSafeArea()
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 16) {
                    HStack(alignment: .top) {
                        VStack(alignment: .leading, spacing: 4) {
                            HStack(spacing: 8) {
                                if let icon = icon {
                                    Image(systemName: icon).foregroundColor(AppColor.primary)
                                        .font(.system(size: 20, weight: .bold))
                                }
                                Text(title).font(AppFont.title(26)).foregroundColor(AppColor.onBg)
                            }
                            if let subtitle = subtitle {
                                Text(subtitle).font(AppFont.body(14)).foregroundColor(AppColor.onBgSecondary)
                            }
                        }
                        Spacer()
                        if let trailing = trailing { trailing }
                    }
                    content()
                }
                .padding(.horizontal, 18)
                .padding(.top, 16)
                .padding(.bottom, 40)
            }
            // iOS 14-safe keyboard dismissal: dragging the form resigns the field.
            .simultaneousGesture(DragGesture(minimumDistance: 12).onChanged { _ in
                UIApplication.shared.endEditing()
            })
        }
    }
}

/// Empty-state shown when no ceiling is selected.
struct NoCeilingState: View {
    var message: String = "Create a ceiling in the Rooms tab to start planning the grid."
    var body: some View {
        CardView {
            VStack(spacing: 12) {
                Image(systemName: Sym.grid)
                    .font(.system(size: 40))
                    .foregroundColor(AppColor.gridLine)
                Text("No Ceiling Selected")
                    .font(AppFont.heading(18)).foregroundColor(AppColor.ink)
                Text(message)
                    .font(AppFont.body(14)).foregroundColor(AppColor.inkSecondary)
                    .multilineTextAlignment(.center)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 12)
        }
    }
}
