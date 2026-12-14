//
//  RootView.swift
//  SnowFlake
//
//  Created by Squair on 2026-11-22.
//

import SwiftUI
import UIKit

struct RootView: View {
    @State private var tab = 0

    init() {
        let appear = UITabBarAppearance()
        appear.configureWithDefaultBackground()
        UITabBar.appearance().standardAppearance = appear
        UITabBar.appearance().scrollEdgeAppearance = appear
    }

    var body: some View {
        TabView(selection: $tab) {
            NavigationStack { HomeView() }
                .tabItem { Label("Flakes", systemImage: "snowflake") }
                .tag(0)

            NavigationStack { WallpaperView() }
                .tabItem { Label("Explore", systemImage: "safari.fill") }
                .tag(1)

            NavigationStack { PosterBoardView() }
                .tabItem { Label("Posters", systemImage: "sparkles.rectangle.stack.fill") }
                .tag(2)

            NavigationStack { SettingsView() }
                .tabItem { Label("Settings", systemImage: "gearshape.fill") }
                .tag(3)
        }
        .tint(SnowTheme.accent)
        .onChange(of: tab) { _, _ in Haptics.select() }
    }
}

#Preview {
    RootView().preferredColorScheme(.dark)
}
