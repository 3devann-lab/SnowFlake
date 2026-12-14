//
//  ContentView.swift
//  flake
//
//  Created by Squair on 2026-11-16.
//

import SwiftUI

struct ContentView: View {
    var body: some View {
        RootView()
            .task { await UpdateChecker.shared.check() }
    }
}

#Preview {
    ContentView().preferredColorScheme(.dark)
}
