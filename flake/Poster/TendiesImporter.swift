import SwiftUI
import UIKit
import ZIPFoundation

enum TendiesImporter {

    static func project(from file: URL) -> WallpaperProject? {
        let access = file.startAccessingSecurityScopedResource()
        defer { if access { file.stopAccessingSecurityScopedResource() } }
        let fm = FileManager.default
        let temp = fm.temporaryDirectory.appendingPathComponent("import-" + UUID().uuidString, isDirectory: true)
        defer { try? fm.removeItem(at: temp) }
        do {
            try fm.createDirectory(at: temp, withIntermediateDirectories: true)
            try fm.unzipItem(at: file, to: temp)
        } catch { return nil }

        if let embedded = loadEmbedded(temp) { return embedded }
        return loadFromCAML(temp, name: file.deletingPathExtension().lastPathComponent)
    }

    private static func loadEmbedded(_ root: URL) -> WallpaperProject? {
        guard let jsonURL = findFirst(root, name: "project.json"),
              let data = try? Data(contentsOf: jsonURL),
              var project = try? JSONDecoder().decode(WallpaperProject.self, from: data) else { return nil }

        let imgDir = jsonURL.deletingLastPathComponent().appendingPathComponent("img", isDirectory: true)
        if let files = try? FileManager.default.contentsOfDirectory(at: imgDir, includingPropertiesForKeys: nil) {
            for f in files where f.pathExtension.lowercased() == "png" {
                if let id = UUID(uuidString: f.deletingPathExtension().lastPathComponent),
                   let d = try? Data(contentsOf: f) {
                    ImageStore.shared.restore(id, data: d)
                }
            }
        }
        project.id = UUID()
        return project
    }

    private static func loadFromCAML(_ root: URL, name: String) -> WallpaperProject? {
        guard let camlURL = findFirst(root, name: "main.caml"),
              let xml = try? String(contentsOf: camlURL, encoding: .utf8) else { return nil }
        let assetsDir = camlURL.deletingLastPathComponent().appendingPathComponent("assets", isDirectory: true)

        let pattern = "<CALayer\\b([^>]*)>\\s*(?:<compositingFilter[^>]*/>\\s*)?<contents>\\s*<CGImage src=\"assets/([^\"]+)\"\\s*/>"
        guard let re = try? NSRegularExpression(pattern: pattern, options: [.dotMatchesLineSeparators]) else { return nil }
        let ns = xml as NSString
        let matches = re.matches(in: xml, options: [], range: NSRange(location: 0, length: ns.length))

        var layers: [Layer] = []
        var background: BackgroundStyle = .solid(.black)

        for m in matches {
            let attrs = ns.substring(with: m.range(at: 1))
            let file = ns.substring(with: m.range(at: 2))
            guard let data = try? Data(contentsOf: assetsDir.appendingPathComponent(file)),
                  let img = UIImage(data: data) else { continue }

            let b = doubles(attr(attrs, "bounds"))
            let p = doubles(attr(attrs, "position"))
            let w = b.count >= 4 ? b[2] : 200
            let h = b.count >= 4 ? b[3] : 200
            let x = p.count >= 2 ? p[0] : 195
            let y = p.count >= 2 ? p[1] : 422
            let opacity = Double(attr(attrs, "opacity") ?? "") ?? 1
            let rotation = Double(attr(attrs, "transform.rotation.z") ?? "") ?? 0

            let id = ImageStore.shared.save(img)
            if file == "background.png" || (w >= 380 && h >= 820) {
                background = .photo(imageID: id)
                continue
            }
            let layer = Layer(name: "Layer", content: .photo(imageID: id, cornerRadius: 0),
                              position: CGPoint(x: clamp(x / 390), y: clamp(1 - y / 844)),
                              scale: max(0.1, w / 234), rotation: rotation, opacity: min(max(opacity, 0), 1),
                              depth: .floating)
            layers.append(layer)
        }

        guard !layers.isEmpty || background != .solid(.black) else { return nil }
        return WallpaperProject(name: name, background: background, layers: layers)
    }

    private static func findFirst(_ root: URL, name: String) -> URL? {
        guard let e = FileManager.default.enumerator(at: root, includingPropertiesForKeys: nil) else { return nil }
        for case let u as URL in e where u.lastPathComponent == name { return u }
        return nil
    }

    private static func attr(_ s: String, _ key: String) -> String? {
        guard let r = s.range(of: "\(key)=\"") else { return nil }
        let rest = s[r.upperBound...]
        guard let end = rest.firstIndex(of: "\"") else { return nil }
        return String(rest[..<end])
    }

    private static func doubles(_ s: String?) -> [Double] {
        (s ?? "").split(separator: " ").compactMap { Double($0) }
    }

    private static func clamp(_ v: Double) -> CGFloat { CGFloat(min(max(v, 0), 1)) }
}
