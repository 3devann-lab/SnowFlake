//
//  TendiesTreeView.swift
//  SnowFlake
//

import SwiftUI
import Foundation
import UIKit
import UniformTypeIdentifiers

struct DirectoryView: View {
    let url: URL
    @State private var entries: [URL] = []
    @State private var addingImage = false
    @State private var addingFolder = false
    @State private var folderName = "folder"
    @State private var renaming: URL?
    @State private var renameText = ""

    var body: some View {
        List {
            if entries.isEmpty {
                Text("Empty folder").foregroundStyle(.secondary)
            }
            ForEach(entries, id: \.self) { e in
                if e.hasDirectoryPath {
                    NavigationLink {
                        DirectoryView(url: e)
                    } label: {
                        Label(e.lastPathComponent, systemImage: "folder")
                    }
                    .swipeActions { renameButton(e) }
                } else {
                    NavigationLink {
                        FileView(url: e)
                    } label: {
                        Label(e.lastPathComponent, systemImage: "doc")
                    }
                    .swipeActions { renameButton(e) }
                }
            }
            .onDelete(perform: delete)
        }
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Menu {
                    Button("Add file") { addingImage = true }
                    Button("New folder") { addingFolder = true }
                } label: {
                    Image(systemName: "plus")
                }
            }
        }
        .onAppear(perform: reload)
        .snowBackground()
        .fileImporter(isPresented: $addingImage,
                      allowedContentTypes: [.item], allowsMultipleSelection: true) { result in
            if case .success(let urls) = result { addFiles(urls) }
        }
        .alert("New folder", isPresented: $addingFolder) {
            TextField("name", text: $folderName)
            Button("Create") { createFolder() }
            Button("Cancel", role: .cancel) {}
        }
        .alert("Rename", isPresented: Binding(
            get: { renaming != nil }, set: { if !$0 { renaming = nil } })) {
            TextField("name", text: $renameText)
            Button("Rename") { commitRename() }
            Button("Cancel", role: .cancel) {}
        }
    }

    private func renameButton(_ e: URL) -> some View {
        Button("Rename") {
            renameText = e.lastPathComponent
            renaming = e
        }
        .tint(.gray)
    }

    private func reload() {
        let items = (try? FileManager.default.contentsOfDirectory(
            at: url, includingPropertiesForKeys: [.isDirectoryKey], options: [.skipsHiddenFiles])) ?? []
        entries = items.sorted {
            if $0.hasDirectoryPath != $1.hasDirectoryPath { return $0.hasDirectoryPath }
            return $0.lastPathComponent.localizedCaseInsensitiveCompare($1.lastPathComponent) == .orderedAscending
        }
    }

    private func delete(_ offsets: IndexSet) {
        for i in offsets { try? FileManager.default.removeItem(at: entries[i]) }
        reload()
    }

    private func createFolder() {
        let name = folderName.isEmpty ? "folder" : folderName
        try? FileManager.default.createDirectory(
            at: url.appendingPathComponent(name, isDirectory: true), withIntermediateDirectories: true)
        reload()
    }

    private func addFiles(_ urls: [URL]) {
        for src in urls {
            let access = src.startAccessingSecurityScopedResource()
            defer { if access { src.stopAccessingSecurityScopedResource() } }
            let dest = url.appendingPathComponent(src.lastPathComponent)
            try? FileManager.default.removeItem(at: dest)
            try? FileManager.default.copyItem(at: src, to: dest)
        }
        reload()
    }

    private func commitRename() {
        guard let old = renaming, !renameText.isEmpty else { return }
        try? FileManager.default.moveItem(at: old, to: old.deletingLastPathComponent().appendingPathComponent(renameText))
        renaming = nil
        reload()
    }
}

private enum PlistType { case string, int, double, bool }

private struct PlistRow: Identifiable {
    let id = UUID()
    let key: String
    var value: String
    let type: PlistType
}

struct FileView: View {
    let url: URL

    enum Kind { case loading, image, plist, text, binary }

    @State private var kind: Kind = .loading
    @State private var text = ""
    @State private var rows: [PlistRow] = []
    @State private var other: [String: Any] = [:]
    @State private var image: UIImage?
    @State private var size = 0
    @State private var replacing = false
    @State private var status: String?

    var body: some View {
        content
            .navigationTitle(url.lastPathComponent)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    switch kind {
                    case .text, .plist:
                        Button("Save") { save() }
                    case .image, .binary:
                        Button("Replace") { replacing = true }
                    case .loading:
                        EmptyView()
                    }
                }
            }
            .fileImporter(isPresented: $replacing, allowedContentTypes: [.item]) { result in
                if case .success(let u) = result { replace(u) }
            }
            .onAppear(perform: load)
            .overlay(alignment: .bottom) {
                if let status {
                    Text(status).font(.footnote).foregroundStyle(.secondary).padding(8)
                }
            }
    }

    @ViewBuilder private var content: some View {
        switch kind {
        case .loading:
            ProgressView()
        case .image:
            if let image {
                Image(uiImage: image).resizable().scaledToFit().padding()
            }
        case .plist:
            Form {
                ForEach($rows) { $row in
                    if row.type == .bool {
                        Toggle(row.key, isOn: Binding(
                            get: { row.value == "true" },
                            set: { row.value = $0 ? "true" : "false" }))
                    } else {
                        HStack {
                            Text(row.key).font(.subheadline)
                            Spacer()
                            TextField("value", text: $row.value)
                                .multilineTextAlignment(.trailing)
                                .keyboardType(row.type == .string ? .default : .numbersAndPunctuation)
                        }
                    }
                }
                if !other.isEmpty {
                    Section {
                        Text("\(other.count) other value(s) kept as-is").foregroundStyle(.secondary)
                    }
                }
            }
        case .text:
            TextEditor(text: $text)
                .font(.system(.footnote, design: .monospaced))
                .padding(4)
        case .binary:
            Form {
                Text("Binary file")
                Text("\(size) bytes").foregroundStyle(.secondary)
            }
        }
    }

    private func load() {
        guard let data = try? Data(contentsOf: url) else { kind = .binary; return }
        size = data.count
        let ext = url.pathExtension.lowercased()
        if ["png", "jpg", "jpeg", "heic", "gif"].contains(ext), let ui = UIImage(data: data) {
            image = ui; kind = .image; return
        }
        if let obj = try? PropertyListSerialization.propertyList(from: data, options: [], format: nil),
           let dict = obj as? [String: Any] {
            for (k, v) in dict {
                if let (s, t) = scalar(v) { rows.append(PlistRow(key: k, value: s, type: t)) }
                else { other[k] = v }
            }
            rows.sort { $0.key < $1.key }
            kind = .plist; return
        }
        if data.count < 500_000, let s = String(data: data, encoding: .utf8) {
            text = s; kind = .text; return
        }
        kind = .binary
    }

    private func save() {
        do {
            if kind == .text {
                try text.data(using: .utf8)?.write(to: url)
            } else if kind == .plist {
                var dict = other
                for r in rows { dict[r.key] = typed(r) }
                try TendiesArchive.writePlist(dict, to: url)
            }
            status = "Saved"
        } catch {
            status = error.localizedDescription
        }
    }

    private func replace(_ src: URL) {
        let access = src.startAccessingSecurityScopedResource()
        defer { if access { src.stopAccessingSecurityScopedResource() } }
        do {
            let data = try Data(contentsOf: src)
            try data.write(to: url)
            image = UIImage(data: data)
            size = data.count
            status = "Replaced"
        } catch {
            status = error.localizedDescription
        }
    }

    private func scalar(_ v: Any) -> (String, PlistType)? {
        if let s = v as? String { return (s, .string) }
        if let n = v as? NSNumber {
            if CFGetTypeID(n) == CFBooleanGetTypeID() { return (n.boolValue ? "true" : "false", .bool) }
            let t = String(cString: n.objCType)
            if t == "d" || t == "f" { return (n.stringValue, .double) }
            return (n.stringValue, .int)
        }
        return nil
    }

    private func typed(_ r: PlistRow) -> Any {
        switch r.type {
        case .string: return r.value
        case .int: return Int(r.value) ?? 0
        case .double: return Double(r.value) ?? 0
        case .bool: return r.value == "true"
        }
    }
}
