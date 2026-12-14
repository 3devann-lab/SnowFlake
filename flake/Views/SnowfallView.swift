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
}

struct SnowfallView: View {
    @AppStorage("snowEnabled") private var snowEnabled = true

    private let flakes: [Flake]

    init(count: Int = 60) {
        var g = SystemRandomNumberGenerator()
        flakes = (0..<count).map { _ in
            Flake(
                x: .random(in: 0...1, using: &g),
                startY: .random(in: 0...1, using: &g),
                size: .random(in: 2.0...6.0, using: &g),
                speed: .random(in: 0.02...0.07, using: &g),
                drift: .random(in: 6...24, using: &g),
                phase: .random(in: 0...6.28, using: &g),
                opacity: .random(in: 0.35...0.85, using: &g)
            )
        }
    }

    var body: some View {
        if snowEnabled {
            TimelineView(.animation) { timeline in
                Canvas { ctx, size in
                    let t = timeline.date.timeIntervalSinceReferenceDate
                    for f in flakes {
                        let fall = (f.startY + CGFloat(t) * f.speed)
                            .truncatingRemainder(dividingBy: 1.2) - 0.1
                        let y = fall * size.height
                        let sway = sin(CGFloat(t) * 0.6 + f.phase) * f.drift
                        let x = f.x * size.width + sway
                        let rect = CGRect(x: x, y: y, width: f.size, height: f.size)
                        ctx.fill(Path(ellipseIn: rect), with: .color(.white.opacity(f.opacity)))
                    }
                }
            }
            .allowsHitTesting(false)
            .ignoresSafeArea()
            .accessibilityHidden(true)
        }
    }
}

private struct SnowBackground: ViewModifier {
    func body(content: Content) -> some View {
        content
            .scrollContentBackground(.hidden)
            .background {
                ZStack {
                    Color(.systemGroupedBackground)
                    SnowfallView()
                }
                .ignoresSafeArea()
            }
    }
}

extension View {
    func snowBackground() -> some View { modifier(SnowBackground()) }
}
