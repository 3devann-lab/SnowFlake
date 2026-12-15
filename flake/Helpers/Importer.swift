//
//  Importer.swift
//  SnowFlake
//

import Foundation
import ZIPFoundation

nonisolated enum Importer {

    struct Outcome: Sendable {
        var count = 0
        var log: [String] = []
    }

    static func run(_ file: URL) -> Outcome {
        var out = Outcome()
        let fm = FileManager.default
        let access = file.startAccessingSecurityScopedResource()
        defer { if access { file.stopAccessingSecurityScopedResource() } }
        let name = cleanName(file.deletingPathExtension().lastPathComponent)
        let temp = fm.temporaryDirectory.appendingPathComponent("iw-" + UUID().uuidString, isDirectory: true)
        defer { try? fm.removeItem(at: temp) }
        do {
            try fm.createDirectory(at: temp, withIntermediateDirectories: true)
            let local = temp.appendingPathComponent("src.zip")
            try fm.copyItem(at: file, to: local)
            out.count = archive(local, name: name, depth: 0, log: &out.log)
            if out.count == 0 {
                out.log.append("[IW] nothing to import in \(name). The file has no PosterBoard descriptors.")
            }
        } catch {
            out.log.append("[IW] can't import wallpaper: \(error.localizedDescription)")
        }
        return out
    }

    private static func archive(_ zip: URL, name: String, depth: Int, log: inout [String]) -> Int {
        let fm = FileManager.default
        let out = zip.deletingLastPathComponent().appendingPathComponent("x-" + UUID().uuidString, isDirectory: true)
        do {
            try fm.createDirectory(at: out, withIntermediateDirectories: true)
            try fm.unzipItem(at: zip, to: out)
        } catch {
            log.append("[IW] can't unzip \(name): \(error.localizedDescription)")
            return 0
        }
        stripJunk(out)

        let (normal, mercury) = descriptors(out)
        var count = 0
        if !normal.isEmpty, store(normal, name: name, mercury: false, log: &log) { count += normal.count }
        if !mercury.isEmpty, store(mercury, name: name, mercury: true, log: &log) { count += mercury.count }
        if count > 0 || depth >= 3 { return count }

        for inner in files(out) where ["tendies", "zip"].contains(inner.pathExtension.lowercased()) {
            let innerName = cleanName(inner.deletingPathExtension().lastPathComponent)
            count += archive(inner, name: innerName, depth: depth + 1, log: &log)
        }
        return count
    }

    private static func stripJunk(_ root: URL) {
        guard let e = FileManager.default.enumerator(at: root, includingPropertiesForKeys: nil) else { return }
        var junk: [URL] = []
        for case let u as URL in e {
            let n = u.lastPathComponent
            if n == "__MACOSX" || n == ".DS_Store" || n.hasPrefix("._") {
                junk.append(u)
                if n == "__MACOSX" { e.skipDescendants() }
            }
        }
        for u in junk { try? FileManager.default.removeItem(at: u) }
    }

    private static func isDir(_ u: URL) -> Bool {
        (try? u.resourceValues(forKeys: [.isDirectoryKey]).isDirectory) == true
    }

    private static func subdirs(_ u: URL) -> [URL] {
        ((try? FileManager.default.contentsOfDirectory(at: u, includingPropertiesForKeys: [.isDirectoryKey])) ?? [])
            .filter { isDir($0) }
    }

    private static func files(_ root: URL) -> [URL] {
        guard let e = FileManager.default.enumerator(at: root, includingPropertiesForKeys: [.isRegularFileKey]) else { return [] }
        var out: [URL] = []
        for case let u as URL in e where !isDir(u) { out.append(u) }
        return out
    }

    private static func looksLikeDescriptor(_ u: URL) -> Bool {
        let names = ((try? FileManager.default.contentsOfDirectory(atPath: u.path)) ?? []).map { $0.lowercased() }
        return names.contains("versions")
            && (names.contains("com.apple.posterkit.role.identifier")
                || names.contains("com.apple.posterkit.provider.descriptor.identifier")
                || names.contains("providerinfo.plist"))
    }

    private static func descriptors(_ root: URL) -> ([URL], [URL]) {
        var normal: [URL] = [], mercury: [URL] = []
        func add(_ d: URL) {
            if d.path.lowercased().contains("com.apple.mercuryposter") { mercury.append(d) } else { normal.append(d) }
        }
        func walk(_ dir: URL) {
            for d in subdirs(dir) {
                let n = d.lastPathComponent.lowercased()
                if n == "descriptors" || n == "descriptor" {
                    for item in subdirs(d) { add(item) }
                } else if looksLikeDescriptor(d) {
                    add(d)
                } else {
                    walk(d)
                }
            }
        }
        if looksLikeDescriptor(root) { add(root) } else { walk(root) }
        return (normal, mercury)
    }

    private static func store(_ descs: [URL], name: String, mercury: Bool, log: inout [String]) -> Bool {
        let fm = FileManager.default
        guard let docs = fm.urls(for: .documentDirectory, in: .userDomainMask).first else { return false }
        let lib = docs.appendingPathComponent("Wallpapers", isDirectory: true)
        let suffix = mercury ? "_MP" : ""
        let wrap = lib.appendingPathComponent("\(name)__\(UUID().uuidString)\(suffix)", isDirectory: true)
        do {
            try fm.createDirectory(at: wrap, withIntermediateDirectories: true)
            for d in descs {
                let final = wrap.appendingPathComponent(UUID().uuidString.uppercased(), isDirectory: true)
                try fm.moveItem(at: d, to: final)
                if !mercury { randomizeIDs(final) }
            }
            log.append("[\(mercury ? "MP" : "DE")] imported \(name) (\(descs.count))")
            return true
        } catch {
            try? fm.removeItem(at: wrap)
            log.append("[IW] can't store \(name): \(error.localizedDescription)")
            return false
        }
    }

    static func cleanName(_ s: String) -> String {
        let n = s.replacingOccurrences(of: "__", with: "_").trimmingCharacters(in: .whitespaces)
        return n.isEmpty ? "Wallpaper" : n
    }

    // from lung, thanks
    private static func randomizeIDs(_ descr: URL) {
        let id = Int.random(in: 9999...99999)
        guard let e = FileManager.default.enumerator(at: descr, includingPropertiesForKeys: [.isRegularFileKey],
                                                     options: [.skipsHiddenFiles]) else { return }
        for case let url as URL in e where !isDir(url) {
            switch url.lastPathComponent {
            case "com.apple.posterkit.provider.descriptor.identifier":
                try? String(id).data(using: .utf8)?.write(to: url)
            case "com.apple.posterkit.provider.contents.userInfo":
                setPlist(url, key: "wallpaperRepresentingIdentifier", value: id)
            case "Wallpaper.plist":
                setPlist(url, key: "identifier", value: id)
            default: continue
            }
        }
    }

    private static func setPlist(_ url: URL, key: String, value: Any) {
        guard let data = FileManager.default.contents(atPath: url.path),
              var dict = try? PropertyListSerialization.propertyList(from: data, options: [], format: nil) as? [String: Any]
        else { return }
        dict[key] = value
        guard let newData = try? PropertyListSerialization.data(fromPropertyList: dict, format: .binary, options: 0) else { return }
        try? newData.write(to: url)
    }
}
