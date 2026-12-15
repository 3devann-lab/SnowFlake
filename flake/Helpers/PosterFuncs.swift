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
            let r = Importer.run(file)
            r.log.forEach { print($0) }
            refresh()
            return r.count
        case .failure(let error):
            print("[IW] can't import wallpaper: \(error.localizedDescription)")
            return 0
        }
    }

    func importAsync(_ urls: [URL]) async -> [(URL, Int)] {
        let results = await Task.detached(priority: .userInitiated) {
            urls.map { ($0, Importer.run($0)) }
        }.value
        for (_, r) in results { r.log.forEach { print($0) } }
        refresh()
        return results.map { ($0.0, $0.1.count) }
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
