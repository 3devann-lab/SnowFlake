//
//  PosterBoardView.swift
//  SnowFlake
//
//  Created by Squair on 2026-12-01.
//

import SwiftUI
import PhotosUI

private enum PosterSheet: Identifiable {
    case templates, background, stickers, preview
    var id: Int { hashValue }
}

struct PosterBoardView: View {
    @StateObject private var store = PosterStore()
    @State private var sheet: PosterSheet?
    @State private var photoItem: PhotosPickerItem?
    @State private var bgPhotoItem: PhotosPickerItem?
    @State private var exportResult: ExportAlert?
    @FocusState private var textFocused: Bool

    var body: some View {
        ZStack {
            WinterBackground()
            VStack(spacing: 12) {
                header
                PosterCanvasView(store: store)
                    .padding(.horizontal)
                controls
            }
            .padding(.top, 6)
            .padding(.bottom, 10)
        }
        .navigationTitle("Poster Board")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(item: $sheet) { which in sheetView(which) }
        .alert(item: $exportResult) { r in
            Alert(title: Text(r.title), message: Text(r.message),
                  dismissButton: .default(Text("nice")))
        }
    }

    private var header: some View {
        HStack(spacing: 14) {
            VStack(alignment: .leading, spacing: 1) {
                Text("Poster Board").font(.headline)
                Text("build a wallpaper").font(.caption2).foregroundStyle(.secondary)
            }
            Spacer()
            iconButton("arrow.uturn.backward", enabled: store.canUndo) { store.undo() }
            iconButton("arrow.uturn.forward", enabled: store.canRedo) { store.redo() }
            iconButton("eye") { Haptics.tap(); sheet = .preview }
            Button {
                Haptics.tap(.medium)
                PosterExport.save(store.doc) { ok in
                    exportResult = ok
                        ? ExportAlert(title: "saved!", message: "your poster is in Photos")
                        : ExportAlert(title: "hmm", message: "couldn't save. allow Photos access and try again")
                    if ok { Haptics.success() } else { Haptics.error() }
                }
            } label: {
                Label("Save", systemImage: "square.and.arrow.down")
                    .font(.caption.weight(.bold))
            }
            .buttonStyle(.borderedProminent)
            .tint(SnowTheme.accent)
        }
        .padding(.horizontal)
    }

    private func iconButton(_ name: String, enabled: Bool = true, _ action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: name)
                .font(.body.weight(.semibold))
                .frame(width: 34, height: 34)
                .background(.ultraThinMaterial, in: Circle())
        }
        .disabled(!enabled)
        .opacity(enabled ? 1 : 0.4)
    }

    @ViewBuilder private var controls: some View {
        if store.selected != nil {
            inspector
                .snowCard(padding: 14)
                .padding(.horizontal)
                .transition(.move(edge: .bottom).combined(with: .opacity))
        } else {
            addTools
                .snowCard(padding: 14)
                .padding(.horizontal)
        }
    }

    private var addTools: some View {
        VStack(spacing: 12) {
            HStack(spacing: 10) {
                addButton("textformat", "Text") {
                    store.add(PosterElement(kind: .text))
                }
                addButton("face.smiling", "Sticker") { sheet = .stickers }
                PhotosPicker(selection: $photoItem, matching: .images) {
                    toolLabel("photo", "Photo")
                }
                .onChange(of: photoItem) { _, item in addPhoto(item) }
            }
            HStack(spacing: 10) {
                addButton("paintpalette", "Background") { sheet = .background }
                addButton("rectangle.on.rectangle.angled", "Templates") { sheet = .templates }
            }
        }
    }

    private func addButton(_ icon: String, _ title: String, _ action: @escaping () -> Void) -> some View {
        Button { Haptics.tap(); action() } label: { toolLabel(icon, title) }
    }

    private func toolLabel(_ icon: String, _ title: String) -> some View {
        VStack(spacing: 5) {
            Image(systemName: icon).font(.title3)
            Text(title).font(.caption2)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 10)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .foregroundStyle(.primary)
    }

    @ViewBuilder private var inspector: some View {
        if let el = store.selected {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Text(inspectorTitle(el)).font(.subheadline.weight(.semibold))
                    Spacer()
                    Button { Haptics.select(); store.clearSelection() } label: {
                        Image(systemName: "checkmark.circle.fill").foregroundStyle(SnowTheme.accent)
                    }
                }

                if el.kind == .text {
                    TextField("your words", text: textBinding(el.id), axis: .vertical)
                        .lineLimit(1...3)
                        .textFieldStyle(.roundedBorder)
                        .focused($textFocused)
                        .onChange(of: textFocused) { _, focused in
                            if focused { store.beginInteractive() } else { store.endInteractive() }
                        }
                    fontRow(el)
                }

                if el.kind != .photo { colorRow(el) }

                sliderRow("Size", value: scaleBinding(el.id), range: 0.3...4)
                sliderRow("Rotate", value: rotationBinding(el.id), range: -180...180)

                HStack(spacing: 10) {
                    smallButton("square.2.layers.3d.top.filled", "Front") { store.bringForward() }
                    smallButton("square.2.layers.3d.bottom.filled", "Back") { store.sendBackward() }
                    smallButton("plus.square.on.square", "Copy") { store.duplicateSelected() }
                    smallButton("trash", "Delete", tint: .red) { store.deleteSelected() }
                }
            }
        }
    }

    private func inspectorTitle(_ el: PosterElement) -> String {
        switch el.kind {
        case .text: return "Text"
        case .sticker: return "Sticker \(el.sticker)"
        case .photo: return "Photo"
        }
    }

    private func fontRow(_ el: PosterElement) -> some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(PosterFonts.choices, id: \.name) { choice in
                    Button {
                        Haptics.select()
                        store.record { store.update(el.id) { $0.fontName = choice.name } }
                    } label: {
                        Text("Aa")
                            .font(PosterFonts.font(choice.name, size: 18))
                            .frame(width: 44, height: 36)
                            .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 10))
                            .overlay(RoundedRectangle(cornerRadius: 10)
                                .strokeBorder(el.fontName == choice.name ? SnowTheme.accent : .clear, lineWidth: 2))
                    }
                    .foregroundStyle(.primary)
                }
            }
        }
    }

    private func colorRow(_ el: PosterElement) -> some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(PosterPalette.colors, id: \.self) { hex in
                    Circle()
                        .fill(Color(hex: hex))
                        .frame(width: 30, height: 30)
                        .overlay(Circle().strokeBorder(.white.opacity(0.6), lineWidth: 1))
                        .overlay(Circle().strokeBorder(
                            el.colorHex == hex ? SnowTheme.accent : .clear, lineWidth: 2.5).padding(-3))
                        .onTapGesture {
                            Haptics.select()
                            store.record { store.update(el.id) { $0.colorHex = hex } }
                        }
                }
            }
            .padding(.vertical, 3)
        }
    }

    private func sliderRow(_ label: String, value: Binding<Double>, range: ClosedRange<Double>) -> some View {
        HStack {
            Text(label).font(.caption).foregroundStyle(.secondary).frame(width: 52, alignment: .leading)
            Slider(value: value, in: range) { editing in
                if editing { store.beginInteractive() } else { store.endInteractive() }
            }
            .tint(SnowTheme.accent)
        }
    }

    private func smallButton(_ icon: String, _ title: String, tint: Color = .primary, _ action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: 3) {
                Image(systemName: icon)
                Text(title).font(.caption2)
            }
            .frame(maxWidth: .infinity)
            .foregroundStyle(tint)
        }
    }

    private func textBinding(_ id: UUID) -> Binding<String> {
        Binding(
            get: { store.doc.elements.first { $0.id == id }?.text ?? "" },
            set: { v in store.update(id) { $0.text = v } })
    }
    private func scaleBinding(_ id: UUID) -> Binding<Double> {
        Binding(
            get: { Double(store.doc.elements.first { $0.id == id }?.scale ?? 1) },
            set: { v in store.update(id) { $0.scale = CGFloat(v) } })
    }
    private func rotationBinding(_ id: UUID) -> Binding<Double> {
        Binding(
            get: { store.doc.elements.first { $0.id == id }?.rotation.degrees ?? 0 },
            set: { v in store.update(id) { $0.rotation = .degrees(v) } })
    }

    private func addPhoto(_ item: PhotosPickerItem?) {
        guard let item else { return }
        Task {
            if let data = try? await item.loadTransferable(type: Data.self) {
                var el = PosterElement(kind: .photo)
                el.imageData = data
                store.add(el)
            }
            photoItem = nil
        }
    }

    private func setBgPhoto(_ item: PhotosPickerItem?) {
        guard let item else { return }
        Task {
            if let data = try? await item.loadTransferable(type: Data.self) {
                store.setBackground(.photo(data))
            }
            bgPhotoItem = nil
        }
    }

    @ViewBuilder private func sheetView(_ which: PosterSheet) -> some View {
        switch which {
        case .templates:
            TemplatePicker { tpl in store.load(tpl.doc); sheet = nil }
        case .stickers:
            StickerPicker { s in
                var el = PosterElement(kind: .sticker)
                el.sticker = s; el.fontFraction = 0.12
                store.add(el); sheet = nil
            }
        case .background:
            BackgroundPicker(store: store, photoItem: $bgPhotoItem,
                             onPhotoChange: { setBgPhoto($0) })
        case .preview:
            PosterPreviewView(doc: store.doc)
        }
    }
}

struct ExportAlert: Identifiable {
    let id = UUID()
    let title: String
    let message: String
}

private struct TemplatePicker: View {
    @Environment(\.dismiss) var dismiss
    let pick: (PosterTemplate) -> Void
    private let cols = [GridItem(.adaptive(minimum: 110), spacing: 14)]
    var body: some View {
        NavigationStack {
            ScrollView {
                LazyVGrid(columns: cols, spacing: 14) {
                    ForEach(PosterTemplates.all) { tpl in
                        Button { Haptics.tap(); pick(tpl) } label: {
                            VStack(spacing: 6) {
                                PosterRenderView(doc: tpl.doc)
                                    .frame(width: 110, height: 110 * 19.5 / 9)
                                    .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                                Text(tpl.name).font(.caption).foregroundStyle(.primary)
                            }
                        }
                    }
                }
                .padding()
            }
            .navigationTitle("Templates")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .topBarTrailing) {
                Button("done") { dismiss() } } }
        }
    }
}

private struct StickerPicker: View {
    @Environment(\.dismiss) var dismiss
    let pick: (String) -> Void
    private let cols = [GridItem(.adaptive(minimum: 56))]
    var body: some View {
        NavigationStack {
            ScrollView {
                LazyVGrid(columns: cols, spacing: 12) {
                    ForEach(PosterPalette.stickers, id: \.self) { s in
                        Button { Haptics.tap(); pick(s) } label: {
                            Text(s).font(.system(size: 34))
                        }
                    }
                }
                .padding()
            }
            .navigationTitle("Stickers")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .topBarTrailing) {
                Button("done") { dismiss() } } }
        }
        .presentationDetents([.medium, .large])
    }
}

private struct BackgroundPicker: View {
    @Environment(\.dismiss) var dismiss
    @ObservedObject var store: PosterStore
    @Binding var photoItem: PhotosPickerItem?
    let onPhotoChange: (PhotosPickerItem?) -> Void
    private let cols = [GridItem(.adaptive(minimum: 90), spacing: 12)]

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    Text("Gradients").font(.headline)
                    LazyVGrid(columns: cols, spacing: 12) {
                        ForEach(0..<PosterPalette.gradients.count, id: \.self) { i in
                            let g = PosterPalette.gradients[i]
                            swatch(LinearGradient(colors: [Color(hex: g.0), Color(hex: g.1)],
                                                  startPoint: .topLeading, endPoint: .bottomTrailing))
                                .onTapGesture { Haptics.tap(); store.setBackground(.gradient(g.0, g.1)) }
                        }
                    }
                    Text("Solids").font(.headline)
                    LazyVGrid(columns: cols, spacing: 12) {
                        ForEach(PosterPalette.colors, id: \.self) { hex in
                            swatch(Color(hex: hex))
                                .onTapGesture { Haptics.tap(); store.setBackground(.solid(hex)) }
                        }
                    }
                    PhotosPicker(selection: $photoItem, matching: .images) {
                        Label("Use a photo", systemImage: "photo.on.rectangle")
                            .frame(maxWidth: .infinity).padding()
                            .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 14))
                    }
                    .onChange(of: photoItem) { _, item in onPhotoChange(item) }
                }
                .padding()
            }
            .navigationTitle("Background")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .topBarTrailing) {
                Button("done") { dismiss() } } }
        }
        .presentationDetents([.medium, .large])
    }

    private func swatch<S: ShapeStyle>(_ style: S) -> some View {
        RoundedRectangle(cornerRadius: 14, style: .continuous)
            .fill(style)
            .frame(height: 70)
            .overlay(RoundedRectangle(cornerRadius: 14).strokeBorder(.white.opacity(0.4), lineWidth: 1))
    }
}

#Preview {
    NavigationStack { PosterBoardView() }.preferredColorScheme(.dark)
}
