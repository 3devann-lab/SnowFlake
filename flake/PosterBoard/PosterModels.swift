//
//  PosterModels.swift
//  SnowFlake
//
//  Created by Squair on 2026-11-26.
//

import SwiftUI

enum PosterElementKind: String, Equatable {
    case text
    case sticker
    case photo
}

struct PosterElement: Identifiable, Equatable {
    let id: UUID
    var kind: PosterElementKind

    var text: String = "tap to edit :3"
    var fontName: String = ""
    var bold: Bool = true

    var sticker: String = "❄️"

    var imageData: Data? = nil

    var colorHex: String = "#FFFFFF"
    var fontFraction: CGFloat = 0.06
    var widthFraction: CGFloat = 0.45
    var position: CGPoint = CGPoint(x: 0.5, y: 0.4)
    var scale: CGFloat = 1
    var rotation: Angle = .zero

    init(id: UUID = UUID(), kind: PosterElementKind) {
        self.id = id
        self.kind = kind
    }
}

enum PosterBackground: Equatable {
    case solid(String)
    case gradient(String, String)
    case photo(Data)
}

struct PosterDocument: Equatable {
    var background: PosterBackground = .gradient("#223A6E", "#6E86C9")
    var elements: [PosterElement] = []
}

enum PosterFonts {
    static let choices: [(label: String, name: String)] = [
        ("Rounded", ""),
        ("Serif", "Georgia-Bold"),
        ("Mono", "Menlo-Bold"),
        ("Marker", "MarkerFelt-Wide"),
        ("Thin", "HelveticaNeue-Thin"),
        ("Snell", "SnellRoundhand-Bold")
    ]

    static func font(_ name: String, size: CGFloat) -> Font {
        name.isEmpty ? .system(size: size, weight: .bold, design: .rounded)
                     : .custom(name, size: size)
    }
}

enum PosterPalette {
    static let colors = [
        "#FFFFFF", "#0A0A0A", "#8FB7FF", "#5A6BE0", "#B9A7FF",
        "#FFD6E7", "#FFE9A8", "#A8F0D0", "#FF9E9E", "#CDE7FF"
    ]
    static let gradients: [(String, String)] = [
        ("#223A6E", "#6E86C9"),
        ("#141E30", "#243B55"),
        ("#8E9EFF", "#D6B4FF"),
        ("#0F2027", "#2C5364"),
        ("#F3D9FF", "#AEC9FF"),
        ("#1D2B4F", "#9BB8FF")
    ]
    static let stickers = [
        "❄️", "⛄️", "☃️", "🌨️", "🧣", "🧤", "🫖", "🕯️", "⭐️", "🌙",
        "✨", "💙", "🤍", "🎀", "🧸", "🦌", "🌲", "🫧", "☕️", "🪐"
    ]
}
