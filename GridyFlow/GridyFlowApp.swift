//
//  GridyFlowApp.swift
//  GridyFlow
//
//  App entry point. Wires up the shared environment objects and applies the
//  selected theme to the entire app. Flow: Splash → (first launch) Onboarding
//  → Main. No login, no account, no gates.
//

import SwiftUI

@main
struct GridyFlowApp: App {
    @StateObject private var store = CeilingStore()
    @StateObject private var settings = AppSettings()
    @StateObject private var notifier = NotificationManager.shared
    @StateObject private var router = AppRouter()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(store)
                .environmentObject(settings)
                .environmentObject(notifier)
                .environmentObject(router)
                .accentColor(AppColor.primary)
                .preferredColorScheme(settings.themeMode.scheme)
        }
    }
}

/// Coordinates the launch sequence.
struct RootView: View {
    @EnvironmentObject var settings: AppSettings
    @AppStorage("hasCompletedOnboarding") private var onboarded = false

    @State private var showSplash = true

    var body: some View {
        ZStack {
            AppColor.background.ignoresSafeArea()

            if showSplash {
                LaunchView { withAnimation(.easeInOut(duration: 0.4)) { showSplash = false } }
                    .transition(.opacity)
            } else if !onboarded {
                OnboardingView()
                    .transition(.move(edge: .trailing).combined(with: .opacity))
            } else {
                MainTabView()
                    .transition(.opacity)
            }
        }
        // Re-apply theme live whenever it changes.
        .preferredColorScheme(settings.themeMode.scheme)
    }
}
