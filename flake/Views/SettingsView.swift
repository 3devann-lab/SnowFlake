//
//  SettingsView.swift
//  SnowFlake
//
//  Created by Squair on 2026-11-23.
//

import SwiftUI

struct SettingsView: View {
    @State private var qf = PosterFuncs()
    @State private var wf = d0gFuncs()
    @StateObject private var mgr = Man.shared
    @ObservedObject private var updater = UpdateChecker.shared

    @AppStorage("snowEnabled") private var snowEnabled = true
    @AppStorage("hapticsEnabled") private var hapticsEnabled = true
    @State private var checking = false

    private var version: String {
        Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "?"
    }

    var body: some View {
        Form {
            Section {
                Toggle(isOn: $snowEnabled) {
                    Label("Falling snow", systemImage: "snowflake")
                }
                Toggle(isOn: $hapticsEnabled) {
                    Label("Haptics", systemImage: "hand.tap")
                }
            } header: {
                Text("Appearance")
            }

            Section("Updates") {
                HStack {
                    Label("Version", systemImage: "app.badge")
                    Spacer()
                    Text(version).foregroundStyle(.secondary)
                }
                Button {
                    Haptics.tap()
                    checking = true
                    Task {
                        await updater.check()
                        updater.dismissed = false
                        checking = false
                    }
                } label: {
                    HStack {
                        Label("Check for updates", systemImage: "arrow.triangle.2.circlepath")
                        Spacer()
                        if checking { ProgressView() }
                    }
                }
                if updater.available {
                    Text("new version available: \(updater.latestTag)")
                        .font(.caption).foregroundStyle(SnowTheme.accent)
                }
            }

            Section("Credits") {
                NavigationLink {
                    CreditsScreen()
                } label: {
                    Label("Contributors", systemImage: "heart.fill")
                }
            }

            Section("Logs") {
                LogView()
                    .buttonStyle(.plain)
                    .modifier(TerminalPlatter())
            }

            Section("Cache") {
                TextField("PosterBoard Container Path", text: $mgr.pbpath, axis: .vertical).lineLimit(2)
                Button("Update path") {
                    Haptics.tap()
                    if mgr.pbpath == "" {
                        UserDefaults.standard.removeObject(forKey: "com.apple.PosterBoard")
                        return
                    }
                    wf.save("com.apple.PosterBoard", mgr.pbpath)
                }.disabled(mgr.pbpath.isEmpty)
                Button("Fetch path") {
                    Haptics.tap()
                    _ = wf.reachContainers(skipcheck: true)
                }
            }

            Section("PosterBoard") {
                Button("Reset collections", role: .destructive) {
                    Haptics.tap(.medium)
                    _ = wf.reachContainers(skipcheck: true)
                    reset(mgr.pbpath + mgr.pbextension, tag: "collections")
                }.disabled(mgr.pbpath.isEmpty)

                Button("Reset MercuryPoster", role: .destructive) {
                    Haptics.tap(.medium)
                    _ = wf.reachContainers()
                    reset(mgr.pbpath + mgr.mpextension, tag: "mercury")
                }.disabled(mgr.pbpath.isEmpty)

                Button("Open PosterBoard") {
                    Haptics.tap()
                    openPosterBoard()
                }
            }
        }
        .navigationTitle("Settings")
    }

    private func reset(_ path: String, tag: String) {
        let dir = URL(fileURLWithPath: path, isDirectory: true)
        do {
            for f in try FileManager.default.contentsOfDirectory(at: dir, includingPropertiesForKeys: nil) {
                try FileManager.default.removeItem(at: f)
            }
            print("[RM] reset \(tag)")
        } catch {
            print("[RM] can't reset \(tag): \(error.localizedDescription)")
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

#Preview {
    NavigationStack { SettingsView() }.preferredColorScheme(.dark)
}
