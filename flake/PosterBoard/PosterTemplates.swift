//
//  PosterTemplates.swift
//  SnowFlake
//
//  Created by Squair on 2026-11-29.
//

import SwiftUI

struct PosterTemplate: Identifiable {
    let id = UUID()
    let name: String
    let doc: PosterDocument
}

enum PosterTemplates {
    static func text(_ s: String, _ y: CGFloat, size: CGFloat = 0.07,
                     color: String = "#FFFFFF", font: String = "") -> PosterElement {
        var e = PosterElement(kind: .text)
        e.text = s; e.fontFraction = size; e.colorHex = color
        e.fontName = font; e.position = CGPoint(x: 0.5, y: y)
        return e
    }

    static func sticker(_ s: String, _ x: CGFloat, _ y: CGFloat, size: CGFloat = 0.1) -> PosterElement {
        var e = PosterElement(kind: .sticker)
        e.sticker = s; e.fontFraction = size; e.position = CGPoint(x: x, y: y)
        return e
    }

    static let all: [PosterTemplate] = [
        PosterTemplate(name: "Blank", doc: PosterDocument(
            background: .gradient("#223A6E", "#6E86C9"), elements: [])),

        PosterTemplate(name: "Snow Day", doc: PosterDocument(
            background: .gradient("#141E30", "#243B55"),
            elements: [
                sticker("❄️", 0.5, 0.2, size: 0.14),
                text("snow day :3", 0.42, size: 0.085),
                text("stay cozy & warm", 0.52, size: 0.04, color: "#CDE7FF"),
                sticker("☃️", 0.22, 0.78, size: 0.12),
                sticker("🧣", 0.78, 0.8, size: 0.1)
            ])),

        PosterTemplate(name: "Cozy Quote", doc: PosterDocument(
            background: .gradient("#1D2B4F", "#9BB8FF"),
            elements: [
                sticker("🫖", 0.5, 0.26, size: 0.13),
                text("let it snow,\nlet it glow", 0.46, size: 0.08, font: "SnellRoundhand-Bold"),
                text("❄︎ winter mode on ❄︎", 0.62, size: 0.035, color: "#E7F0FF")
            ])),

        PosterTemplate(name: "Minimal", doc: PosterDocument(
            background: .solid("#0F1830"),
            elements: [
                sticker("❄️", 0.5, 0.44, size: 0.2),
                text("flurry", 0.6, size: 0.05, color: "#8FB7FF", font: "HelveticaNeue-Thin")
            ])),

        PosterTemplate(name: "Starry Night", doc: PosterDocument(
            background: .gradient("#0F2027", "#2C5364"),
            elements: [
                sticker("🌙", 0.74, 0.18, size: 0.12),
                sticker("⭐️", 0.3, 0.14, size: 0.05),
                sticker("✨", 0.2, 0.3, size: 0.06),
                sticker("✨", 0.82, 0.4, size: 0.05),
                text("goodnight ❄︎", 0.52, size: 0.075)
            ]))
    ]
}
