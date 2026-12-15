//
//  pb_funcs.swift
//  flake
//

import SwiftUI
import Foundation
import ZIPFoundation
import Combine

public class PosterFuncs: ObservableObject {
    static let shared = PosterFuncs()
    let wf = d0gFuncs()
    let mgr = Man.shared
    @Published var imports: [imported] = []
    
    // MARK: IW/importwall
    @discardableResult
    func importwall(_ source: Result<URL, Error>) -> Int {
        switch source {
        case .success(let file):
            let access = file.startAccessingSecurityScopedResource()
            defer { if access { file.stopAccessingSecurityScopedResource() } }
            let name = cleanName(file.deletingPathExtension().lastPathComponent)
            let temp = fm.temporaryDirectory.appendingPathComponent("iw-" + UUID().uuidString, isDirectory: true)
            defer { try? fm.removeItem(at: temp) }
            do {
                try fm.createDirectory(at: temp, withIntermediateDirectories: true)
                let local = temp.appendingPathComponent("src.zip")
                try fm.copyItem(at: file, to: local)
                let count = importArchive(local, name: name, depth: 0)
                if count == 0 {
                    print("[IW] nothing to import in \(name). The file has no PosterBoard descriptors.")
                }
                refresh()
                return count
            } catch {
                print("[IW] can't import wallpaper: \(error.localizedDescription)")
                return 0
            }
        case .failure(let error):
            print("[IW] can't import wallpaper: \(error.localizedDescription)")
            return 0
        }
    }

    private var fm: FileManager { .default }

    private func importArchive(_ zip: URL, name: String, depth: Int) -> Int {
        let out = zip.deletingLastPathComponent().appendingPathComponent("x-" + UUID().uuidString, isDirectory: true)
        do {
            try fm.createDirectory(at: out, withIntermediateDirectories: true)
            try fm.unzipItem(at: zip, to: out)
        } catch {
            print("[IW] can't unzip \(name): \(error.localizedDescription)")
            return 0
        }
        stripJunk(out)

        let (normal, mercury) = findDescriptors(out)
        var count = 0
        if !normal.isEmpty, store(normal, name: name, mercury: false) { count += normal.count }
        if !mercury.isEmpty, store(mercury, name: name, mercury: true) { count += mercury.count }
        if count > 0 { return count }

        guard depth < 3 else { return 0 }
        for inner in files(out) where ["tendies", "zip"].contains(inner.pathExtension.lowercased()) {
            let innerName = cleanName(inner.deletingPathExtension().lastPathComponent)
            count += importArchive(inner, name: innerName, depth: depth + 1)
        }
        return count
    }

    private func stripJunk(_ root: URL) {
        guard let e = fm.enumerator(at: root, includingPropertiesForKeys: nil) else { return }
        var junk: [URL] = []
        for case let u as URL in e {
            let n = u.lastPathComponent
            if n == "__MACOSX" || n == ".DS_Store" || n.hasPrefix("._") {
                junk.append(u)
                if n == "__MACOSX" { e.skipDescendants() }
            }
        }
        for u in junk { try? fm.removeItem(at: u) }
    }

    private func isDir(_ u: URL) -> Bool {
        (try? u.resourceValues(forKeys: [.isDirectoryKey]).isDirectory) == true
    }

    private func subdirs(_ u: URL) -> [URL] {
        ((try? fm.contentsOfDirectory(at: u, includingPropertiesForKeys: [.isDirectoryKey])) ?? [])
            .filter { isDir($0) }
    }

    private func files(_ root: URL) -> [URL] {
        guard let e = fm.enumerator(at: root, includingPropertiesForKeys: [.isRegularFileKey]) else { return [] }
        return e.compactMap { $0 as? URL }.filter { !isDir($0) }
    }

    private func looksLikeDescriptor(_ u: URL) -> Bool {
        let names = ((try? fm.contentsOfDirectory(atPath: u.path)) ?? []).map { $0.lowercased() }
        return names.contains("versions")
            && (names.contains("com.apple.posterkit.role.identifier")
                || names.contains("com.apple.posterkit.provider.descriptor.identifier")
                || names.contains("providerinfo.plist"))
    }

    private func findDescriptors(_ root: URL) -> ([URL], [URL]) {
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

    private func store(_ descs: [URL], name: String, mercury: Bool) -> Bool {
        guard let docs = fm.urls(for: .documentDirectory, in: .userDomainMask).first else { return false }
        let lib = docs.appendingPathComponent("Wallpapers", isDirectory: true)
        let wrap = lib.appendingPathComponent("\(name)__\(UUID().uuidString)\(mercury ? "_MP" : "")", isDirectory: true)
        do {
            try fm.createDirectory(at: wrap, withIntermediateDirectories: true)
            for d in descs {
                let final = wrap.appendingPathComponent(UUID().uuidString.uppercased(), isDirectory: true)
                try fm.moveItem(at: d, to: final)
                if !mercury { randomizeWPIds(final) }
            }
            print("[\(mercury ? "MP" : "DE")] imported \(name) (\(descs.count))")
            return true
        } catch {
            try? fm.removeItem(at: wrap)
            print("[IW] can't store \(name): \(error.localizedDescription)")
            return false
        }
    }

    private func cleanName(_ s: String) -> String {
        let n = s.replacingOccurrences(of: "__", with: "_").trimmingCharacters(in: .whitespaces)
        return n.isEmpty ? "Wallpaper" : n
    }


    // MARK: LC/list
    func list() -> [URL]{
        guard let docsurl = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first else {return []}
        let url = docsurl.appendingPathComponent("Wallpapers", isDirectory: true)
        do{
            // finds multiple walls
            let contents = try FileManager.default.contentsOfDirectory(at: url, includingPropertiesForKeys: nil)
            return contents.filter {$0.hasDirectoryPath}
        } catch{
            print("[LC] can't list wallpapers dir: \(error.localizedDescription)")
            return []
        }
    }
    
    
    // MARK: LC/checkimports
    func checkimports() -> Bool{
        var donen = true
        var donem = true
        for wrapper in list() {
            let inner: [URL]
            do{
                let e = wf.reachContainers()
                if e == false{
                    print("[LC] can't check imports, reachContainers returned false")
                    return false
                }
                // gets content of wrapper
                inner = try FileManager.default.contentsOfDirectory(
                    at: wrapper,
                    includingPropertiesForKeys: [.isDirectoryKey],
                    options: [.skipsHiddenFiles]
                ).filter {(try? $0.resourceValues(forKeys: [.isDirectoryKey]).isDirectory) == true}
                .filter {$0.lastPathComponent != "__MACOSX"}
                .filter {$0.lastPathComponent != ".DS_Store"}
                if wrapper.lastPathComponent.hasSuffix("_MP"){
                    // its mercuryposter. FileManager.defaultl
                    if !mercurycopy(inner) { donem = false }
                } else{
                    if !normalcopy(inner) { donen = false }
                }
            } catch {
                print("[LC] can't list \(wrapper.lastPathComponent): \(error.localizedDescription)")
                return false
            }
        }
        // make sure both succeed
        return donem && donen
    }
    
    
    // MARK: MP/mercurycopy
    func mercurycopy(_ inner: [URL]) -> Bool{
        let root = URL(fileURLWithPath: mgr.pbpath + mgr.mpextension, isDirectory: true)
        
        for folder in inner {
            let target = root.appendingPathComponent(folder.lastPathComponent, isDirectory: true)
            do{
                // delete if exists
                if FileManager.default.fileExists(atPath: target.path) {
                    try FileManager.default.removeItem(at: target)
                }
                // copy
                try FileManager.default.copyItem(at: folder, to: target)
                print("[MP] copied mercury \(folder.lastPathComponent) over")
            } catch{
                print("[MP] can't copy mercury: \(error.localizedDescription)")
                return false
            }
        }
        return true
    }
    
    
    // MARK: DE/normalcopy
    func normalcopy(_ inner: [URL]) -> Bool{
        let root = URL(fileURLWithPath: mgr.pbpath + mgr.pbextension, isDirectory: true)
        for folder in inner {
            let target = root.appendingPathComponent(folder.lastPathComponent, isDirectory: true)
            do{
                // delete if exists
                if FileManager.default.fileExists(atPath: target.path) {
                    try FileManager.default.removeItem(at: target)
                }
                // copy
                try FileManager.default.copyItem(at: folder, to: target)
                print("[DE] copied \(folder.lastPathComponent) over")
            } catch {
                print("[DE] can't copy descriptor: \(error.localizedDescription)")
                return false
            }
        }
        return true
    }
    
    //the following is stolen from lung. thanks!!!
    // MARK: DE/randomizeWPIds
    private func randomizeWPIds(_ descrURL: URL) {
        let id = Int.random(in: 9999...99999)
        var descrFiles: [URL] = []
        if let enumerator = FileManager.default.enumerator(at: descrURL, includingPropertiesForKeys: [.isRegularFileKey], options: [.skipsHiddenFiles]) {
            for case let fileURL as URL in enumerator {
                let fileAtts = try? fileURL.resourceValues(forKeys: [.isRegularFileKey])
                if fileAtts?.isRegularFile ?? false {
                    descrFiles.append(fileURL)
                }
            }
        }
        
        for url in descrFiles {
            switch url.lastPathComponent {
            case "com.apple.posterkit.provider.descriptor.identifier":
                try? String(id).data(using: .utf8)?.write(to: url)
            case "com.apple.posterkit.provider.contents.userInfo":
                setPlistValAndWrite(url, key: "wallpaperRepresentingIdentifier", value: id)
            case "Wallpaper.plist":
                setPlistValAndWrite(url, key: "identifier", value: id)
            default: continue
            }
        }
    }
    
    // MARK: DE/setPlistValAndWrite
    private func setPlistValAndWrite(_ url: URL, key: String, value: Any) {
        do {
            guard let data = FileManager.default.contents(atPath: url.path),
                  var dict = try PropertyListSerialization.propertyList(from: data, options: [], format: nil) as? [String : Any] else {
                return
            }
            dict[key] = value
            guard let newData = try? PropertyListSerialization.data(fromPropertyList: dict, format: .binary, options: 0) else {
                return
            }
            try newData.write(to: url)
        } catch {
            print("(pb) failed to update plist: \(error.localizedDescription)")
        }
    }
    // end of stealing from lung
    
    func listimported() -> [imported] {
        guard let docsurl = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first else { return [] }
        let url = docsurl.appendingPathComponent("Wallpapers", isDirectory: true)
        do {
            // lists walls
            let urls = try FileManager.default.contentsOfDirectory(at: url, includingPropertiesForKeys: nil,options: [.skipsHiddenFiles])
            return urls.filter { $0.hasDirectoryPath }
                .map { imported(url: $0) }
                .sorted { $0.added > $1.added }
        } catch {
            print("[LW] can't list imported wallpapers: \(error.localizedDescription)")
            return []
        }
    }

    func deleteimported(_ item: imported) {
        do {
            // guess...
            try FileManager.default.removeItem(at: item.url)
        } catch {
            print("[LW] can't delete \(item.url.lastPathComponent): \(error.localizedDescription)")
        }
        refresh()
    }

    func refresh() {
        let list = listimported()
        if Thread.isMainThread {
            imports = list
        } else {
            DispatchQueue.main.async { self.imports = list }
        }
    }
}
// annoying
struct imported: Identifiable, Hashable {
    let url: URL
    var id: URL{url}
    var names: String {
        let name = url.lastPathComponent
        if let e = name.range(of: "__") {
            return String(name[..<e.lowerBound])
        }
        return name
    }
    var isMercury: Bool { url.lastPathComponent.hasSuffix("_MP") }
    var count: Int {
        ((try? FileManager.default.contentsOfDirectory(atPath: url.path)) ?? [])
            .filter { !$0.hasPrefix(".") }.count
    }
    var added: Date {
        (try? url.resourceValues(forKeys: [.creationDateKey]).creationDate) ?? .distantPast
    }
}
