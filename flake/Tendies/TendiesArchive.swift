//
//  TendiesArchive.swift
//  SnowFlake
//

import Foundation
import ZIPFoundation

final class TendiesArchive {
    let workDir: URL
    var name: String

    private init(workDir: URL, name: String) {
        self.workDir = workDir
        self.name = name
    }

    static func open(_ file: URL) throws -> TendiesArchive {
        let access = file.startAccessingSecurityScopedResource()
        defer { if access { file.stopAccessingSecurityScopedResource() } }
        let dir = try tempDir()
        try FileManager.default.unzipItem(at: file, to: dir)
        return TendiesArchive(workDir: dir, name: file.deletingPathExtension().lastPathComponent)
    }

    static func new(name: String) throws -> TendiesArchive {
        let dir = try tempDir()
        let folder = dir.appendingPathComponent("descriptors/\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let id = Int.random(in: 10000...99999)
        try String(id).data(using: .utf8)?
            .write(to: folder.appendingPathComponent("com.apple.posterkit.provider.descriptor.identifier"))
        try writePlist(["wallpaperRepresentingIdentifier": id],
                       to: folder.appendingPathComponent("com.apple.posterkit.provider.contents.userInfo"))
        try writePlist(["identifier": id],
                       to: folder.appendingPathComponent("Wallpaper.plist"))
        return TendiesArchive(workDir: dir, name: name)
    }

    func export() throws -> URL {
        let out = FileManager.default.temporaryDirectory
            .appendingPathComponent(name).appendingPathExtension("tendies")
        if FileManager.default.fileExists(atPath: out.path) {
            try FileManager.default.removeItem(at: out)
        }
        try FileManager.default.zipItem(at: workDir, to: out,
                                        shouldKeepParent: false, compressionMethod: .deflate)
        return out
    }

    func cleanup() {
        try? FileManager.default.removeItem(at: workDir)
    }

    private static func tempDir() throws -> URL {
        let dir = FileManager.default.temporaryDirectory
            .appendingPathComponent("edit-" + UUID().uuidString, isDirectory: true)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir
    }

    static func writePlist(_ dict: [String: Any], to url: URL) throws {
        let data = try PropertyListSerialization.data(fromPropertyList: dict, format: .binary, options: 0)
        try data.write(to: url)
    }
}
