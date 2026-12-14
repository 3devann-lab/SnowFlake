//
//  HomeView.swift
//  SnowFlake
//
//  Created by Squair on 2026-11-23.
//

import SwiftUI
import UIKit
import UniformTypeIdentifiers

struct HomeView: View {
    @ObservedObject var qf = PosterFuncs.shared
    @State private var importing = false
    @State private var applyState: applydone?

    var body: some View {
        ZStack {
            WinterBackground()
            SnowfallView()
            ScrollView {
                VStack(spacing: 16) {
                    hero
                    UpdateBannerView()
                    actions
                    importedList
                }
                .padding(.horizontal)
                .padding(.top, 8)
                .padding(.bottom, 24)
            }
        }
        .navigationTitle("SnowFlake")
        .onAppear { qf.refresh() }
        .fileImporter(isPresented: $importing,
                      allowedContentTypes: [.zip, .tendies]) { result in
            qf.importwall(result)
            qf.refresh()
        }
        .alert(item: $applyState) { alert in
            switch alert {
            case .success:
                return Alert(
                    title: Text("all done!"),
                    message: Text("tap below and an app will pop open. close it from the app switcher (don't swipe it away normally) :3"),
                    dismissButton: .default(Text("Open PosterBoard")) {
                        Haptics.tap()
                        openPosterBoard()
                    })
            case .error:
                return Alert(
                    title: Text("oopsie >_<"),
                    message: Text("something went wrong applying. peek at the logs in Settings!"),
                    dismissButton: .default(Text("okay")))
            }
        }
    }

    private var hero: some View {
        VStack(spacing: 8) {
            Image(systemName: "snowflake")
                .font(.system(size: 40, weight: .light))
                .foregroundStyle(SnowTheme.frost)
            Text("welcome to SnowFlake")
                .font(.title3.weight(.bold))
            Text("import a wallpaper bundle, then apply it. cozy winter wallpapers in a tap :3")
                .font(.footnote)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .snowCard(padding: 20)
    }

    private var actions: some View {
        VStack(spacing: 12) {
            Button {
                Haptics.tap()
                importing = true
            } label: {
                bigButton("square.and.arrow.down.on.square", "Import a wallpaper",
                          "pick a .tendies or .zip bundle")
            }
            Button {
                Haptics.tap(.medium)
                let ok = qf.checkimports()
                applyState = ok ? .success : .error
                if ok { Haptics.success() } else { Haptics.error() }
            } label: {
                bigButton("wand.and.stars", "Apply now",
                          "push your imported flakes to the home screen")
            }
            .disabled(qf.imports.isEmpty)
            .opacity(qf.imports.isEmpty ? 0.5 : 1)
        }
    }

    private func bigButton(_ icon: String, _ title: String, _ sub: String) -> some View {
        HStack(spacing: 14) {
            Image(systemName: icon)
                .font(.title2)
                .foregroundStyle(SnowTheme.accent)
                .frame(width: 34)
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.headline).foregroundStyle(.primary)
                Text(sub).font(.caption).foregroundStyle(.secondary)
            }
            Spacer()
            Image(systemName: "chevron.right").font(.caption).foregroundStyle(.secondary)
        }
        .snowCard(padding: 16)
    }

    private var importedList: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("your flakes")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.secondary)
            if qf.imports.isEmpty {
                VStack(spacing: 6) {
                    Text("☃️").font(.system(size: 34))
                    Text("nothing here yet!")
                        .font(.subheadline).foregroundStyle(.secondary)
                    Text("import something to get started :3")
                        .font(.caption).foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity)
                .snowCard(padding: 24)
            } else {
                VStack(spacing: 0) {
                    ForEach(qf.imports) { item in
                        HStack {
                            Image(systemName: "snowflake")
                                .foregroundStyle(SnowTheme.frost)
                            Text(item.names).font(.subheadline)
                            Spacer()
                            Button {
                                Haptics.tap(.medium)
                                withAnimation { qf.deleteimported(item) }
                            } label: {
                                Image(systemName: "trash")
                                    .font(.caption)
                                    .foregroundStyle(.red)
                            }
                        }
                        .padding(.vertical, 12)
                        if item.id != qf.imports.last?.id {
                            Divider().opacity(0.3)
                        }
                    }
                }
                .snowCard(padding: 16)
            }
        }
    }

    private func openPosterBoard() {
        if let cls = NSClassFromString("LSApplicationWorkspace") as? NSObject.Type,
           let workspace = cls.perform(NSSelectorFromString("defaultWorkspace"))?
            .takeUnretainedValue() as? NSObject {
            _ = workspace.perform(NSSelectorFromString("openApplicationWithBundleID:"),
                                  with: "com.apple.PosterBoard")
        }
    }
}

enum applydone: Identifiable {
    case success, error
    var id: Self { self }
}

extension UTType {
    static let tendies = UTType(filenameExtension: "tendies", conformingTo: .zip)!
}

#Preview {
    NavigationStack { HomeView() }.preferredColorScheme(.dark)
}
