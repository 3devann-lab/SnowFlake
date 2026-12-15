//
//  FetchWallpapers.swift
//  Flake
//

import Foundation
import SwiftUI

// some code here is refrenced from https://github.com/leminlimez/Pocket-Poster/blob/main/Pocket%20Poster/API/CowabungaAPI.swift
enum FetchError: LocalizedError {
    case status(Int)
    var errorDescription: String? {
        switch self {
        case .status(let c): return "The server responded with code \(c)."
        }
    }
}

public class FetchWallpapers{
    let qf = PosterFuncs.shared
    static let base = "https://raw.githubusercontent.com/SerStars/Nugget-Wallpapers/refs/heads/main/"

    static func link(_ path: String) -> URL? {
        if let u = URL(string: base + path) { return u }
        let enc = path.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed) ?? path
        return URL(string: base + enc)
    }

    func FetchWalls(_ type: String) async throws -> [wallpapers]{
        guard let url = FetchWallpapers.link("wallpapers-\(type).json") else { return [] }
        var res = URLRequest(url: url)
        res.cachePolicy = .reloadRevalidatingCacheData
        do{
            let (data, response) = try await URLSession.shared.data(for: res)
            if let http = response as? HTTPURLResponse, http.statusCode != 200 {
                print("[FW] can't fetch wallpapers: server responded with code \(http.statusCode)")
                throw FetchError.status(http.statusCode)
            }
            return try JSONDecoder().decode([wallpapers].self, from: data)
        } catch{
            print("[FW] can't fetch wallpapers: \(error.localizedDescription)")
            throw error
        }
    }
    
    @discardableResult
    func DownloadWallpaper(_ url: String, _ name: String? = nil) async -> Bool{
        guard let wallurl = FetchWallpapers.link(url) else {
            print("[DW] bad wallpaper url: \(url)")
            return false
        }
        let res = URLRequest(url: wallurl)

        do{
            let (data, response) = try await URLSession.shared.data(for: res)
            if let http = response as? HTTPURLResponse, http.statusCode != 200 {
                print("[DW] can't download wallpaper: server responded with code \(http.statusCode)")
                return false
            }

            // makes temp dir so it dont mess anything up
            let dir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString, isDirectory: true)
            try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
            defer{try? FileManager.default.removeItem(at: dir)}

            // __ is used for finding walls in pbhandler
            let base = (name ?? wallurl.deletingPathExtension().lastPathComponent)
                .replacingOccurrences(of: "/", with: "-")
                .replacingOccurrences(of: "__", with: "_")
            let dest = dir.appendingPathComponent(base).appendingPathExtension("tendies")
            try data.write(to: dest)
            print("[DW] downloaded \(base)")
            return (await qf.importAsync([dest]).first?.1 ?? 0) > 0
        } catch{
            print("[DW] can't download wallpaper: \(error.localizedDescription)")
            return false
        }
    }
    
}

class wallpapers: Identifiable, Codable {
    var name: String
    var description: String?
    var url: String
    var preview: String
    var authors: String?
    init(name: String, description: String?, authors: String?, preview: String, url: String, version: String) {
        self.name = name
        self.description = description
        self.authors = authors
        self.preview = preview
        self.url = url
    }
    func IsGif() -> Bool {
        return preview.hasSuffix(".gif")
    }
}
