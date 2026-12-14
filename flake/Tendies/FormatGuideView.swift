//
//  FormatGuideView.swift
//  SnowFlake
//

import SwiftUI

struct FormatGuideView: View {
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                section("What it is",
                        "A .tendies file is a zip. Inside is the folder tree that gets restored into PosterBoard to install a Lock Screen or Home Screen wallpaper. This editor unzips it, lets you change the files, and zips it back.")

                section("Top folder",
                        "The name of the top folder decides how it is restored:\n\n• container — restored straight into the PosterBoard app container, kept as-is. IDs are not randomized.\n• descriptor or descriptors — restored into the descriptors store. IDs are randomized so they do not clash with existing wallpapers.")

                section("Routing by name",
                        "For the descriptor format, keywords in the folder name pick the extension:\n\n• default — Collections (com.apple.WallpaperKit.CollectionsPoster)\n• mercury — Mercury Poster (com.apple.MercuryPoster)\n• photos or video — Suggested Photos\n• ordered — keeps collection order")

                section("Inside a descriptor",
                        "Each wallpaper is a folder named with a UUID under descriptors/. Common files:\n\n• com.apple.posterkit.provider.descriptor.identifier — a number id\n• com.apple.posterkit.provider.contents.userInfo — a plist\n• Wallpaper.plist — a plist\n• version/1/... — the background and foreground assets (images and .ca layers)")

                section("Making one",
                        "Start from an existing .tendies and swap the assets, or use New from scratch to get an empty descriptor folder and add your own files. A blank one will not show a wallpaper until it has valid assets, so copying an existing one is the easiest path.")

                section("Note",
                        "The structure differs across iOS versions and some asset files are Core Animation archives, so test on your device after editing.")
            }
            .padding()
        }
        .navigationTitle("Format")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func section(_ title: String, _ body: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title).font(.headline)
            Text(body).font(.subheadline).foregroundStyle(.secondary)
        }
    }
}
