//
//  Thumbs.swift
//  SnowFlake
//

import UIKit
import ImageIO

actor Thumbs {
    static let shared = Thumbs()
    private var cache: [URL: UIImage] = [:]
    private var misses: Set<URL> = []

    private static let exts: Set<String> = ["png", "jpg", "jpeg", "heic"]

    func image(for dir: URL) -> UIImage? {
        if let img = cache[dir] { return img }
        if misses.contains(dir) { return nil }
        guard let file = pick(dir), let img = Thumbs.load(file, max: 360) else {
            misses.insert(dir)
            return nil
        }
        cache[dir] = img
        return img
    }

    func forget(_ dir: URL) {
        cache[dir] = nil
        misses.remove(dir)
    }

    private func pick(_ dir: URL) -> URL? {
        guard let e = FileManager.default.enumerator(at: dir, includingPropertiesForKeys: [.fileSizeKey]) else { return nil }
        var best: (URL, Int)?
        var named: URL?
        for case let u as URL in e where Thumbs.exts.contains(u.pathExtension.lowercased()) {
            let n = u.lastPathComponent.lowercased()
            if n.hasPrefix("._") { continue }
            if named == nil, n.hasPrefix("background") || n.contains("portrait-layer_background") { named = u }
            let size = (try? u.resourceValues(forKeys: [.fileSizeKey]).fileSize) ?? 0
            if size > (best?.1 ?? 0) { best = (u, size) }
        }
        return named ?? best?.0
    }

    static func load(_ url: URL, max: CGFloat) -> UIImage? {
        guard let src = CGImageSourceCreateWithURL(url as CFURL, nil) else { return nil }
        let opts: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceThumbnailMaxPixelSize: max,
        ]
        guard let cg = CGImageSourceCreateThumbnailAtIndex(src, 0, opts as CFDictionary) else { return nil }
        return UIImage(cgImage: cg)
    }
}
