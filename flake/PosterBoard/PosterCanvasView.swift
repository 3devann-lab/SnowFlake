//
//  PosterCanvasView.swift
//  SnowFlake
//
//  Created by Squair on 2026-11-27.
//

import SwiftUI

struct PosterCanvasView: View {
    @ObservedObject var store: PosterStore

    var body: some View {
        GeometryReader { geo in
            ZStack {
                PosterBackgroundView(background: store.doc.background)
                    .contentShape(Rectangle())
                    .onTapGesture { store.clearSelection() }

                ForEach(store.doc.elements) { el in
                    EditableElement(store: store, id: el.id, canvasSize: geo.size)
                }

                guideLines(geo.size)
            }
            .frame(width: geo.size.width, height: geo.size.height)
            .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 28, style: .continuous)
                    .strokeBorder(.white.opacity(0.25), lineWidth: 1)
            )
        }
        .aspectRatio(9.0 / 19.5, contentMode: .fit)
    }

    @ViewBuilder private func guideLines(_ size: CGSize) -> some View {
        if store.guides.contains(.vertical) {
            Rectangle().fill(SnowTheme.frost)
                .frame(width: 1).frame(maxHeight: .infinity)
                .position(x: size.width / 2, y: size.height / 2)
        }
        if store.guides.contains(.horizontal) {
            Rectangle().fill(SnowTheme.frost)
                .frame(height: 1).frame(maxWidth: .infinity)
                .position(x: size.width / 2, y: size.height / 2)
        }
    }
}

private struct EditableElement: View {
    @ObservedObject var store: PosterStore
    let id: UUID
    let canvasSize: CGSize

    @State private var basePos: CGPoint?
    @State private var baseScale: CGFloat?
    @State private var baseRot: Angle?

    private var element: PosterElement? { store.doc.elements.first { $0.id == id } }
    private var isSelected: Bool { store.selectedID == id }

    private let snap: CGFloat = 0.018

    var body: some View {
        if let el = element {
            PosterElementContent(element: el, size: canvasSize)
                .overlay(selectionChrome)
                .rotationEffect(el.rotation)
                .gesture(dragGesture(el).simultaneously(with: scaleGesture(el))
                    .simultaneously(with: rotateGesture(el)))
                .onTapGesture {
                    Haptics.select()
                    store.selectedID = id
                }
                .position(x: el.position.x * canvasSize.width,
                          y: el.position.y * canvasSize.height)
        }
    }

    @ViewBuilder private var selectionChrome: some View {
        if isSelected {
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .strokeBorder(SnowTheme.frost, style: StrokeStyle(lineWidth: 1.5, dash: [5, 4]))
                .padding(-6)
        }
    }

    private func dragGesture(_ el: PosterElement) -> some Gesture {
        DragGesture()
            .onChanged { v in
                store.beginInteractive()
                if store.selectedID != id { store.selectedID = id }
                let base = basePos ?? el.position
                if basePos == nil { basePos = base }
                var nx = base.x + v.translation.width / canvasSize.width
                var ny = base.y + v.translation.height / canvasSize.height
                var g: Set<PosterGuide> = []
                if abs(nx - 0.5) < snap { nx = 0.5; g.insert(.vertical) }
                if abs(ny - 0.5) < snap { ny = 0.5; g.insert(.horizontal) }
                store.guides = g
                store.update(id) { $0.position = CGPoint(
                    x: min(max(nx, 0), 1), y: min(max(ny, 0), 1)) }
            }
            .onEnded { _ in
                basePos = nil
                store.endInteractive()
            }
    }

    private func scaleGesture(_ el: PosterElement) -> some Gesture {
        MagnifyGesture()
            .onChanged { value in
                store.beginInteractive()
                let base = baseScale ?? el.scale
                if baseScale == nil { baseScale = base }
                store.update(id) { $0.scale = min(max(base * value.magnification, 0.2), 6) }
            }
            .onEnded { _ in
                baseScale = nil
                store.endInteractive()
            }
    }

    private func rotateGesture(_ el: PosterElement) -> some Gesture {
        RotateGesture()
            .onChanged { value in
                store.beginInteractive()
                let base = baseRot ?? el.rotation
                if baseRot == nil { baseRot = base }
                store.update(id) { $0.rotation = base + value.rotation }
            }
            .onEnded { _ in
                baseRot = nil
                store.endInteractive()
            }
    }
}
