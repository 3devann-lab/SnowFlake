//
//  SnowfallView.swift
//  SnowFlake
//

import SwiftUI
import UIKit

private struct Flake {
    var x: CGFloat
    var startY: CGFloat
    var size: CGFloat
    var speed: CGFloat
    var drift: CGFloat
    var phase: CGFloat
    var opacity: CGFloat
    var depth: CGFloat
}

struct SnowfallView: View {
    @AppStorage("snowEnabled") private var snowEnabled = true
    @AppStorage("snowAmount") private var amount = 0.5
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private let flakes: [Flake]

    init(count: Int = 110) {
        var g = SystemRandomNumberGenerator()
        flakes = (0..<count).map { _ in
            let depth = CGFloat.random(in: 0...1, using: &g)
            return Flake(
                x: .random(in: 0...1, using: &g),
                startY: .random(in: 0...1, using: &g),
                size: 1.2 + depth * 4.6,
                speed: 0.012 + depth * 0.05,
                drift: 4 + depth * 18,
                phase: .random(in: 0...6.28, using: &g),
                opacity: 0.25 + depth * 0.6,
                depth: depth
            )
        }
        .sorted { $0.depth < $1.depth }
    }

    var body: some View {
        if snowEnabled {
            let visible = Array(flakes.prefix(Int(Double(flakes.count) * (0.3 + amount * 0.7))))
            TimelineView(.animation(paused: reduceMotion)) { timeline in
                Canvas { ctx, size in
                    let t = CGFloat(timeline.date.timeIntervalSinceReferenceDate)
                    let wind = sin(t * 0.07) * 0.6 + sin(t * 0.023) * 0.4
                    for f in visible {
                        let fall = (f.startY + t * f.speed).truncatingRemainder(dividingBy: 1.15) - 0.075
                        let y = fall * size.height
                        let sway = sin(t * (0.4 + f.depth * 0.5) + f.phase) * f.drift
                        var x = f.x * size.width + sway + wind * 26 * f.depth
                        x = x.truncatingRemainder(dividingBy: size.width + 20)
                        if x < -10 { x += size.width + 20 }
                        let r = CGRect(x: x - f.size / 2, y: y - f.size / 2, width: f.size, height: f.size)
                        if f.depth > 0.75 {
                            let c = CGPoint(x: r.midX, y: r.midY)
                            ctx.fill(Path(ellipseIn: r.insetBy(dx: -f.size * 0.6, dy: -f.size * 0.6)),
                                     with: .radialGradient(
                                        Gradient(colors: [.white.opacity(f.opacity), .white.opacity(0)]),
                                        center: c, startRadius: 0, endRadius: f.size * 1.1))
                        } else {
                            ctx.fill(Path(ellipseIn: r), with: .color(.white.opacity(f.opacity)))
                        }
                    }
                }
            }
            .allowsHitTesting(false)
            .ignoresSafeArea()
            .accessibilityHidden(true)
        }
    }
}

struct Backdrop: View {
    @AppStorage("palette") private var palette = Palette.evergreen.rawValue

    var body: some View {
        let p = Palette(rawValue: palette) ?? .evergreen
        ZStack {
            LinearGradient(colors: [p.top, p.bottom], startPoint: .top, endPoint: .bottom)
            RadialGradient(colors: [p.glow.opacity(0.16), .clear],
                           center: UnitPoint(x: 0.5, y: -0.1), startRadius: 0, endRadius: 520)
            RadialGradient(colors: [p.accent.opacity(0.08), .clear],
                           center: UnitPoint(x: 1.0, y: 1.0), startRadius: 0, endRadius: 420)
            SnowfallView()
        }
        .ignoresSafeArea()
    }
}

private struct SnowBackground: ViewModifier {
    func body(content: Content) -> some View {
        content
            .scrollContentBackground(.hidden)
            .background { Backdrop() }
    }
}

extension View {
    func snowBackground() -> some View { modifier(SnowBackground()) }
}
