//
//  RootView.swift
//  SnowFlake
//

import SwiftUI

struct RootView: View {
    var body: some View {
        TabView {
            NavigationStack { WorseView() }
                .tabItem { Label("Home", systemImage: "house.fill") }

            NavigationStack { WallpaperView() }
                .tabItem { Label("Explore", systemImage: "safari.fill") }

            NavigationStack { TendiesEditorView() }
                .tabItem { Label("Editor", systemImage: "square.and.pencil") }

            NavigationStack { SettingsView() }
                .tabItem { Label("Settings", systemImage: "gearshape.fill") }
        }
    }
}

#Preview {
    RootView().preferredColorScheme(.dark)
}
