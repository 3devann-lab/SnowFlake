//
//  Theme.swift
//  SnowFlake
//
//  Created by Squair on 2026-11-20.
//

import SwiftUI
import UIKit

func dyn(_ light: UIColor, _ dark: UIColor) -> Color {
    Color(UIColor(dynamicProvider: { $0.userInterfaceStyle == .dark ? dark : light }))
}

enum SnowTheme {
    static let accent = dyn(
        UIColor(red: 0.42, green: 0.55, blue: 0.95, alpha: 1),
        UIColor(red: 0.60, green: 0.72, blue: 1.00, alpha: 1)
    )
    static let accentSoft = dyn(
        UIColor(red: 0.74, green: 0.80, blue: 0.98, alpha: 1),
        UIColor(red: 0.42, green: 0.49, blue: 0.78, alpha: 1)
    )
    static let frost = dyn(
        UIColor(red: 0.56, green: 0.78, blue: 0.95, alpha: 1),
        UIColor(red: 0.64, green: 0.84, blue: 1.00, alpha: 1)
    )
    static let cardTop = dyn(
        UIColor(red: 1.00, green: 1.00, blue: 1.00, alpha: 0.86),
        UIColor(red: 0.16, green: 0.19, blue: 0.30, alpha: 0.72)
    )
    static let cardBottom = dyn(
        UIColor(red: 0.93, green: 0.96, blue: 1.00, alpha: 0.80),
        UIColor(red: 0.11, green: 0.13, blue: 0.22, alpha: 0.72)
    )
    static let cardBorder = dyn(
        UIColor(red: 1.0, green: 1.0, blue: 1.0, alpha: 0.9),
        UIColor(red: 1.0, green: 1.0, blue: 1.0, alpha: 0.12)
    )

    static let bgStops: [Color] = [
        dyn(UIColor(red: 0.90, green: 0.95, blue: 1.00, alpha: 1),
            UIColor(red: 0.07, green: 0.09, blue: 0.18, alpha: 1)),
        dyn(UIColor(red: 0.82, green: 0.90, blue: 1.00, alpha: 1),
            UIColor(red: 0.10, green: 0.12, blue: 0.24, alpha: 1)),
        dyn(UIColor(red: 0.88, green: 0.86, blue: 0.99, alpha: 1),
            UIColor(red: 0.14, green: 0.11, blue: 0.26, alpha: 1))
    ]
}

struct WinterBackground: View {
    var body: some View {
        LinearGradient(colors: SnowTheme.bgStops,
                       startPoint: .top, endPoint: .bottom)
        .ignoresSafeArea()
    }
}

struct SnowCard: ViewModifier {
    var padding: CGFloat = 16
    var radius: CGFloat = 22
    func body(content: Content) -> some View {
        content
            .padding(padding)
            .background(
                LinearGradient(colors: [SnowTheme.cardTop, SnowTheme.cardBottom],
                               startPoint: .top, endPoint: .bottom)
            )
            .clipShape(RoundedRectangle(cornerRadius: radius, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: radius, style: .continuous)
                    .strokeBorder(SnowTheme.cardBorder, lineWidth: 1)
            )
            .shadow(color: .black.opacity(0.12), radius: 12, x: 0, y: 6)
    }
}

extension View {
    func snowCard(padding: CGFloat = 16, radius: CGFloat = 22) -> some View {
        modifier(SnowCard(padding: padding, radius: radius))
    }
}
