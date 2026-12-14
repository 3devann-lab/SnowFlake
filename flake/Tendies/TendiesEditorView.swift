//
//  TendiesEditorView.swift
//  SnowFlake
//

import SwiftUI
import Foundation
import UIKit
import UniformTypeIdentifiers

struct IdentifiableURL: Identifiable {
    let id = UUID()
    let url: URL
}

struct TendiesEditorView: View {
    @Environment(\.dismiss) var dismiss
    @State private var archive: TendiesArchive?
    @State private var importing = false
    @State private var naming = false
    @State private var newName = "wallpaper"
    @State private var share: IdentifiableURL?
    @State private var errorText: String?

    var body: some View {
        NavigationStack {
            Group {
                if let archive {
                    DirectoryView(url: archive.workDir)
                } else {
                    start
                }
            }
            .navigationTitle(archive?.name ?? "Editor")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Close") { close() }
                }
                if archive != nil {
                    ToolbarItem(placement: .topBarTrailing) {
                        Button("Export") { exportArchive() }
                    }
                }
            }
            .fileImporter(isPresented: $importing,
                          allowedContentTypes: [.tendies, .zip]) { result in
                if case .success(let url) = result { open(url) }
            }
            .sheet(item: $share) { ShareSheet(items: [$0.url]) }
            .alert("Create new", isPresented: $naming) {
                TextField("name", text: $newName)
                Button("Create") { makeNew() }
                Button("Cancel", role: .cancel) {}
            }
            .alert("Error", isPresented: Binding(
                get: { errorText != nil },
                set: { if !$0 { errorText = nil } })) {
                Button("OK") {}
            } message: {
                Text(errorText ?? "")
            }
        }
    }

    private var start: some View {
        Form {
            Section {
                Button("Open a .tendies file") { importing = true }
                Button("New from scratch") { naming = true }
            }
            Section {
                NavigationLink("How .tendies files work") { FormatGuideView() }
            }
        }
    }

    private func open(_ url: URL) {
        do {
            archive?.cleanup()
            archive = try TendiesArchive.open(url)
        } catch {
            errorText = error.localizedDescription
        }
    }

    private func makeNew() {
        do {
            archive?.cleanup()
            let name = newName.isEmpty ? "wallpaper" : newName
            archive = try TendiesArchive.new(name: name)
        } catch {
            errorText = error.localizedDescription
        }
    }

    private func exportArchive() {
        guard let archive else { return }
        do {
            share = IdentifiableURL(url: try archive.export())
        } catch {
            errorText = error.localizedDescription
        }
    }

    private func close() {
        archive?.cleanup()
        archive = nil
        dismiss()
    }
}

struct ShareSheet: UIViewControllerRepresentable {
    let items: [Any]
    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: items, applicationActivities: nil)
    }
    func updateUIViewController(_ vc: UIActivityViewController, context: Context) {}
}
