//
//  PosterStore.swift
//  SnowFlake
//
//  Created by Squair on 2026-11-26.
//

import SwiftUI
import Combine

enum PosterGuide { case vertical, horizontal }

@MainActor
final class PosterStore: ObservableObject {
    @Published var doc = PosterDocument()
    @Published var selectedID: UUID?
    @Published var guides: Set<PosterGuide> = []

    private var undoStack: [PosterDocument] = []
    private var redoStack: [PosterDocument] = []
    private var interactiveBase: PosterDocument?

    var canUndo: Bool { !undoStack.isEmpty }
    var canRedo: Bool { !redoStack.isEmpty }

    var selected: PosterElement? {
        guard let id = selectedID else { return nil }
        return doc.elements.first { $0.id == id }
    }

    func record(_ change: () -> Void) {
        pushUndo()
        change()
    }

    private func pushUndo() {
        undoStack.append(doc)
        if undoStack.count > 60 { undoStack.removeFirst() }
        redoStack.removeAll()
    }

    func undo() {
        guard let last = undoStack.popLast() else { return }
        redoStack.append(doc)
        doc = last
        Haptics.tap()
    }

    func redo() {
        guard let next = redoStack.popLast() else { return }
        undoStack.append(doc)
        doc = next
        Haptics.tap()
    }

    func beginInteractive() {
        if interactiveBase == nil { interactiveBase = doc }
    }

    func endInteractive() {
        if let base = interactiveBase, base != doc {
            undoStack.append(base)
            if undoStack.count > 60 { undoStack.removeFirst() }
            redoStack.removeAll()
        }
        interactiveBase = nil
        guides = []
    }

    func update(_ id: UUID, _ f: (inout PosterElement) -> Void) {
        guard let i = doc.elements.firstIndex(where: { $0.id == id }) else { return }
        f(&doc.elements[i])
    }

    func add(_ element: PosterElement) {
        record { doc.elements.append(element) }
        selectedID = element.id
        Haptics.tap()
    }

    func deleteSelected() {
        guard let id = selectedID else { return }
        record { doc.elements.removeAll { $0.id == id } }
        selectedID = nil
        Haptics.tap(.medium)
    }

    func duplicateSelected() {
        guard let el = selected else { return }
        var copy = PosterElement(kind: el.kind)
        copy.text = el.text; copy.fontName = el.fontName; copy.bold = el.bold
        copy.sticker = el.sticker; copy.imageData = el.imageData
        copy.colorHex = el.colorHex; copy.fontFraction = el.fontFraction
        copy.widthFraction = el.widthFraction; copy.scale = el.scale
        copy.rotation = el.rotation
        copy.position = CGPoint(x: min(el.position.x + 0.06, 0.95),
                                y: min(el.position.y + 0.06, 0.95))
        add(copy)
    }

    func bringForward() {
        guard let id = selectedID,
              let i = doc.elements.firstIndex(where: { $0.id == id }),
              i < doc.elements.count - 1 else { return }
        record { doc.elements.swapAt(i, i + 1) }
    }

    func sendBackward() {
        guard let id = selectedID,
              let i = doc.elements.firstIndex(where: { $0.id == id }),
              i > 0 else { return }
        record { doc.elements.swapAt(i, i - 1) }
    }

    func setBackground(_ bg: PosterBackground) {
        record { doc.background = bg }
    }

    func load(_ template: PosterDocument) {
        record {
            doc = template
        }
        selectedID = nil
        Haptics.success()
    }

    func clearSelection() { selectedID = nil }
}
