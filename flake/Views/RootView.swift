//
//  RootView.swift
//  SnowFlake
//

import SwiftUI

struct RootView: View {
    @State private var library = Library()
    var body: some View {
        TabView {
            NavigationStack { WorseView() }
                .tabItem { Label("Home", systemImage: "house.fill") }

            NavigationStack { WallpaperView() }
                .tabItem { Label("Explore", systemImage: "safari.fill") }

            GalleryView()
                .environment(library)
                .tabItem { Label("Maker", systemImage: "square.and.pencil") }

            NavigationStack { SettingsView() }
                .tabItem { Label("Settings", systemImage: "gearshape.fill") }
        }
    }
}

#Preview {
    RootView().preferredColorScheme(.dark)
}
