//
//  PosterRenderView.swift
//  SnowFlake
//
//  Created by Squair on 2026-11-27.
//

import SwiftUI
import UIKit

struct PosterBackgroundView: View {
    let background: PosterBackground
    var body: some View {
        switch background {
        case .solid(let hex):
            Color(hex: hex)
        case .gradient(let a, let b):
            LinearGradient(colors: [Color(hex: a), Color(hex: b)],
                           startPoint: .topLeading, endPoint: .bottomTrailing)
        case .photo(let data):
            if let ui = UIImage(data: data) {
                Image(uiImage: ui).resizable().scaledToFill()
            } else {
                Color.black
            }
        }
    }
}

struct PosterElementContent: View {
    let element: PosterElement
    let size: CGSize

    var body: some View {
        switch element.kind {
        case .text:
            Text(element.text.isEmpty ? " " : element.text)
                .font(PosterFonts.font(element.fontName,
                                       size: element.fontFraction * size.height * element.scale))
                .fontWeight(element.bold ? .bold : .regular)
                .foregroundStyle(Color(hex: element.colorHex))
                .multilineTextAlignment(.center)
                .shadow(color: .black.opacity(0.25), radius: 3, y: 1)
                .frame(maxWidth: size.width * 0.9)
                .fixedSize(horizontal: false, vertical: true)
        case .sticker:
            Text(element.sticker)
                .font(.system(size: element.fontFraction * size.height * element.scale))
        case .photo:
            if let data = element.imageData, let ui = UIImage(data: data) {
                Image(uiImage: ui)
                    .resizable()
                    .scaledToFit()
                    .frame(width: element.widthFraction * size.width * element.scale)
                    .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                    .shadow(color: .black.opacity(0.25), radius: 6, y: 3)
            } else {
                RoundedRectangle(cornerRadius: 14)
                    .fill(.gray)
                    .frame(width: element.widthFraction * size.width * element.scale,
                           height: element.widthFraction * size.width * element.scale)
            }
        }
    }
}

struct PosterRenderView: View {
    let doc: PosterDocument
    var body: some View {
        GeometryReader { geo in
            ZStack {
                PosterBackgroundView(background: doc.background)
                ForEach(doc.elements) { el in
                    PosterElementContent(element: el, size: geo.size)
                        .rotationEffect(el.rotation)
                        .position(x: el.position.x * geo.size.width,
                                  y: el.position.y * geo.size.height)
                }
            }
            .frame(width: geo.size.width, height: geo.size.height)
            .clipped()
        }
    }
}
