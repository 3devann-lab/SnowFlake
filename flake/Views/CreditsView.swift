//
//  CreditsView.swift
//  SnowFlake
//
//  Created by Squair on 2026-11-16.
//

import Foundation
import SwiftUI
import UIKit

struct CreditsView: View {
    let name: String
    let url: String
    let desc: String
    private var pfp: String { url + ".png" }
    var body: some View {
        HStack(alignment: .center) {
            AsyncImage(url: URL(string: pfp)) { image in
                image.resizable().scaledToFill()
            } placeholder: {
                ProgressView()
            }
            .frame(width: 44, height: 44)
            .clipShape(Circle())
            .overlay(Circle().strokeBorder(.white.opacity(0.4), lineWidth: 1))

            VStack(alignment: .leading, spacing: 2) {
                Text(name).font(.headline)
                Text(desc).font(.subheadline).foregroundColor(.secondary)
            }
            Spacer()
            Image(systemName: "arrow.up.right.square").foregroundStyle(.secondary)
        }
        .contentShape(Rectangle())
        .onTapGesture {
            Haptics.tap()
            if let u = URL(string: url) { UIApplication.shared.open(u) }
        }
    }
}

private struct Contributor {
    let name, url, desc: String
}

struct CreditsScreen: View {
    private let owner = Contributor(
        name: "Squair", url: "https://github.com/squairdev",
        desc: "Original creator of Flake")

    private let contributors = [
        Contributor(name: "lost", url: "https://github.com/lostfnm", desc: "hotd0g sandbox escape"),
        Contributor(name: "jailbreakdotparty", url: "https://github.com/jailbreakdotparty", desc: "Logs"),
        Contributor(name: "roooot", url: "https://github.com/rooootdev", desc: "File picker fix & credits UI"),
        Contributor(name: "leminlimez", url: "https://github.com/leminlimez", desc: "Wallpaper explorer backend & rendering"),
        Contributor(name: "SerStars", url: "https://github.com/SerStars", desc: "Wallpaper repo")
    ]

    var body: some View {
        ZStack {
            WinterBackground()
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    Text("SnowFlake is a winter fork of Flake. Thanks to everyone who worked on the original.")
                        .font(.footnote).foregroundStyle(.secondary)

                    VStack(alignment: .leading, spacing: 10) {
                        Text("ORIGINAL PROJECT")
                            .font(.caption2.weight(.bold)).foregroundStyle(.secondary)
                        CreditsView(name: owner.name, url: owner.url, desc: owner.desc)
                    }
                    .snowCard(padding: 16)

                    VStack(alignment: .leading, spacing: 14) {
                        Text("CONTRIBUTORS")
                            .font(.caption2.weight(.bold)).foregroundStyle(.secondary)
                        ForEach(contributors, id: \.url) { c in
                            CreditsView(name: c.name, url: c.url, desc: c.desc)
                        }
                    }
                    .snowCard(padding: 16)
                }
                .padding()
            }
        }
        .navigationTitle("Credits")
        .navigationBarTitleDisplayMode(.inline)
    }
}

#Preview {
    NavigationStack { CreditsScreen() }.preferredColorScheme(.dark)
}
