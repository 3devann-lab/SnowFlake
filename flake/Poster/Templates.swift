import SwiftUI

enum Templates {

    static func text(_ s: String, font: String = "", size: Double, weight: Int = 5, design: Int = 0,
                     color: RGBAColor = .white, gradient: GradientSpec? = nil, tracking: Double = 0,
                     caps: Bool = false, at y: CGFloat, name: String = "Title") -> Layer {
        let spec = TextSpec(string: s, fontName: font, fontSize: size, weight: weight, color: color,
                            tracking: tracking, design: design, gradient: gradient, caps: caps)
        return Layer(name: name, content: .text(spec), position: CGPoint(x: 0.5, y: y), depth: .floating)
    }

    static func glow(_ color: UInt32, size: Double, alpha: Double = 0.7, blur: Double = 70,
                     x: CGFloat = 0.5, y: CGFloat) -> Layer {
        var l = Layer(name: "Glow", content: .shape(ShapeSpec(kind: .circle, width: size, height: size,
                                                              color: .hex(color, alpha))),
                      position: CGPoint(x: x, y: y))
        l.adjust.blur = blur
        l.blend = .screenBlendMode
        return l
    }

    static func symbol(_ name: String, _ color: UInt32, alpha: Double = 1, scale: Double,
                       x: CGFloat = 0.5, y: CGFloat, depth: DepthPlane = .background) -> Layer {
        var l = Layer(name: name.components(separatedBy: ".").first?.capitalized ?? "Symbol",
                      content: .sticker(symbol: name, color: .hex(color, alpha)),
                      position: CGPoint(x: x, y: y), scale: scale, depth: depth)
        l.locked = depth == .background
        return l
    }

    static func goldGlow(_ l: Layer) -> Layer {
        var l = l
        l.shadow = ShadowSpec(enabled: true, color: .hex(0xD9B46A, 0.55), radius: 34, x: 0, y: 0)
        return l
    }

    static let gold = GradientSpec.make([0xFFF3D1, 0xE2C27F, 0xA9813F], angle: 90)

    static var all: [(String, WallpaperProject)] {
        func preset(_ n: String) -> GradientSpec {
            GradientSpec.presets.first { $0.0 == n }?.1 ?? .midnight
        }

        var silent = WallpaperProject(name: "Silent Night", background: .gradient(preset("Silent Night")))
        var moon = Layer(name: "Moon", content: .shape(ShapeSpec(kind: .circle, width: 230, height: 230,
                                                                 color: .hex(0xFFF6E0))),
                         position: CGPoint(x: 0.72, y: 0.36))
        moon.shadow = ShadowSpec(enabled: true, color: .hex(0xFFF6E0, 0.8), radius: 60, x: 0, y: 0)
        silent.layers = [
            glow(0x6E8CD0, size: 900, alpha: 0.35, blur: 120, x: 0.7, y: 0.36),
            moon,
            symbol("mountain.2.fill", 0x0A1124, scale: 4.2, y: 0.93),
            goldGlow(text("Silent Night", font: "Snell Roundhand", size: 130, color: .hex(0xF4EBD6), at: 0.62)),
        ]
        silent.particles.kind = .snow
        silent.particles.intensity = 0.45
        silent.vignette = 0.35

        var ever = WallpaperProject(name: "Evergreen", background: .gradient(preset("Evergreen")))
        ever.layers = [
            glow(0xD9B46A, size: 800, alpha: 0.28, blur: 110, y: 0.6),
            symbol("tree.fill", 0x0B2419, scale: 3.6, x: 0.2, y: 0.9),
            symbol("tree.fill", 0x0F2E21, scale: 4.6, x: 0.78, y: 0.9),
            symbol("tree.fill", 0x14392A, scale: 2.6, x: 0.5, y: 0.94),
            goldGlow(text("Merry\nChristmas", font: "Didot", size: 120, gradient: gold, at: 0.6)),
        ]
        ever.particles.kind = .glitter
        ever.particles.intensity = 0.35
        ever.vignette = 0.4

        var cran = WallpaperProject(name: "Cranberry", background: .gradient(preset("Cranberry")))
        var wreath = Layer(name: "Ring", content: .shape(ShapeSpec(kind: .circle, width: 560, height: 560,
                                                                   gradient: gold, outline: 10)),
                           position: CGPoint(x: 0.5, y: 0.6))
        wreath.shadow = ShadowSpec(enabled: true, color: .hex(0xD9B46A, 0.5), radius: 30, x: 0, y: 0)
        cran.layers = [
            glow(0xFF6A5C, size: 900, alpha: 0.25, blur: 120, y: 0.6),
            wreath,
            text("Noel", font: "Bodoni 72", size: 190, gradient: gold, at: 0.6),
            text("2026", size: 44, weight: 4, color: .hex(0xF4EBD6, 0.8), tracking: 24, at: 0.71, name: "Year"),
        ]
        cran.particles.kind = .flakes
        cran.particles.intensity = 0.3
        cran.grain = 0.25

        var frost = WallpaperProject(name: "Frost", background: .gradient(preset("Frost")))
        var flake = symbol("snowflake", 0xFFFFFF, alpha: 0.4, scale: 3.4, x: 0.5, y: 0.6)
        flake.spin = SpinSpec(enabled: true, turns: 1, duration: 90, clockwise: true)
        flake.locked = false
        frost.layers = [
            flake,
            text("let it snow", size: 64, weight: 5, color: .hex(0x1B2A55), tracking: 26, caps: true, at: 0.78),
        ]
        frost.particles.kind = .snow
        frost.particles.intensity = 0.6
        frost.clock.tintColor = .hex(0x1B2A55)

        var candle = WallpaperProject(name: "Candlelight", background: .gradient(preset("Candlelight")))
        candle.layers = [
            glow(0xFFB347, size: 700, alpha: 0.5, blur: 90, y: 0.62),
            goldGlow(text("Warm wishes", font: "Snell Roundhand", size: 120, color: .hex(0xFFE9C2), at: 0.62)),
        ]
        candle.particles.kind = .embers
        candle.particles.intensity = 0.3
        candle.vignette = 0.5

        var aurora = WallpaperProject(name: "Aurora", background: .gradient(preset("Aurora")))
        aurora.layers = [
            glow(0x9AD3B0, size: 1100, alpha: 0.3, blur: 140, x: 0.3, y: 0.4),
            symbol("mountain.2.fill", 0x03080C, scale: 4.6, y: 0.92),
        ]
        aurora.particles.kind = .stars
        aurora.particles.intensity = 0.4

        var mono = WallpaperProject(name: "Minimal", background: .solid(.hex(0x0E0E0E)))
        mono.layers = [
            text("stay cozy", size: 48, weight: 3, color: .hex(0xEDEDED, 0.85), tracking: 18, caps: true, at: 0.86),
        ]
        mono.grain = 0.35

        let blank = WallpaperProject(name: "New wallpaper", background: .gradient(preset("Evergreen")))

        return [("Blank", blank), ("Silent Night", silent), ("Evergreen", ever), ("Cranberry", cran),
                ("Frost", frost), ("Candlelight", candle), ("Aurora", aurora), ("Minimal", mono)]
    }
}
