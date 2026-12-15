import SwiftUI
import UIKit

struct EditorView: View {
    @Environment(Library.self) private var library
    @Environment(\.dismiss) private var dismiss

    @State private var editor: EditorState
    @State private var panel: Panel = .layers
    @State private var exportState: ExportState = .idle
    @State private var shareURL: IdentifiableURL?
    @State private var showPreview = false
    @State private var stateView = 0
    @State private var showExportName = false
    @State private var exportName = ""
    @State private var exportTarget: ExportTarget = .share
    @State private var sizes: [UUID: CGSize] = [:]
    @State private var showClock = true
    @State private var playAnims = false
    @State private var guideX = false
    @State private var guideY = false
    @State private var showAddSheet = false
    @State private var toast: String?
    @State private var saveTask: Task<Void, Never>?

    @State private var dragStart: CGPoint?
    @State private var scaleStart: Double?
    @State private var rotationStart: Double?

    enum Panel: String, CaseIterable, Identifiable {
        case layers = "Layers"
        case background = "Canvas"
        case inspect = "Layer"
        case add = "Add"
        var id: String { rawValue }
        var icon: String {
            switch self {
            case .layers: return "square.3.layers.3d"
            case .background: return "paintpalette"
            case .inspect: return "slider.horizontal.3"
            case .add: return "plus"
            }
        }
    }

    enum ExportState: Equatable { case idle, rendering, saved, failed(String) }
    enum ExportTarget { case share, home }

    init(project: WallpaperProject) {
        _editor = State(initialValue: EditorState(project: project))
    }

    var body: some View {
        VStack(spacing: 0) {
            topBar
            canvasArea
            stateToggle
            panelBar
            panelContent
                .frame(height: 300)
        }
        .background(Theme.bg.ignoresSafeArea())
        .sheet(item: $shareURL) { ShareSheet(items: [$0.url]) }
        .fullScreenCover(isPresented: $showPreview) {
            PosterPreview(project: editor.project)
        }
        .alert("File name", isPresented: $showExportName) {
            TextField("Name", text: $exportName)
            Button("Export") { performTendiesExport(name: exportName) }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("Name for the .tendies file")
        }
        .sheet(isPresented: $showAddSheet) {
            AddLayerSheet(editor: editor) { panel = .inspect }
                .presentationDetents([.medium, .large])
        }
        .onChange(of: editor.project) { _, _ in scheduleSave() }
        .toast($toast)
        .preferredColorScheme(.dark)
    }

    private var topBar: some View {
        HStack(spacing: 4) {
            Button {
                saveTask?.cancel()
                library.upsert(editor.project)
                dismiss()
            } label: {
                Image(systemName: "chevron.left").font(.headline)
                    .frame(width: 36, height: 40)
            }

            TextField("Name", text: Binding(
                get: { editor.project.name },
                set: { editor.project.name = $0 }))
                .font(.headline)
                .textFieldStyle(.plain)
                .frame(maxWidth: .infinity)

            ToolButton(systemName: "arrow.uturn.backward", isDisabled: !editor.canUndo) { editor.undo() }
            ToolButton(systemName: "arrow.uturn.forward", isDisabled: !editor.canRedo) { editor.redo() }
            ToolButton(systemName: "clock", isOn: showClock) { showClock.toggle() }
            ToolButton(systemName: playAnims ? "pause.fill" : "play.fill", isOn: playAnims) { playAnims.toggle() }

            Menu {
                Button { showPreview = true } label: { Label("Preview Lock Screen", systemImage: "iphone") }
                Divider()
                Button { exportTarget = .home; performTendiesExport(name: editor.project.name) } label: {
                    Label("Add to Home", systemImage: "tray.and.arrow.down")
                }
                Button { exportTarget = .share; exportName = editor.project.name; showExportName = true } label: {
                    Label("Share .tendies", systemImage: "square.and.arrow.up")
                }
                Button { exportImage() } label: { Label("Save as Image", systemImage: "photo") }
            } label: {
                Group {
                    switch exportState {
                    case .rendering: ProgressView().tint(.white)
                    case .saved: Image(systemName: "checkmark")
                    case .failed: Image(systemName: "exclamationmark.triangle")
                    default: Image(systemName: "square.and.arrow.up")
                    }
                }
                .font(.headline)
                .frame(width: 40, height: 34)
                .background(Theme.accent, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                .foregroundStyle(.white)
            }
            .padding(.leading, 4)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 8)
    }

    private var canvasArea: some View {
        GeometryReader { geo in
            let canvasSize = fittedSize(in: geo.size)
            ZStack {
                WallpaperCanvas(project: editor.project, size: canvasSize,
                                stateProgress: Double(stateView), playAnims: playAnims,
                                showClock: showClock && stateView == 0) { id, s in
                    let unit = CGSize(width: s.width / canvasSize.width, height: s.height / canvasSize.height)
                    if sizes[id] != unit { sizes[id] = unit }
                }
                .clipShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 26, style: .continuous)
                    .strokeBorder(Theme.stroke, lineWidth: 1))
                .shadow(color: .black.opacity(0.5), radius: 24, y: 12)

                guides(canvasSize)

                if let sel = editor.selectedLayer, !sel.isHidden, !playAnims {
                    selectionBox(for: sel, canvasSize: canvasSize)
                }
            }
            .frame(width: canvasSize.width, height: canvasSize.height)
            .contentShape(Rectangle())
            .highPriorityGesture(moveGesture(canvasSize: canvasSize))
            .simultaneousGesture(magnifyGesture())
            .simultaneousGesture(rotateGesture())
            .onTapGesture { location in tapSelect(at: location, canvasSize: canvasSize) }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .padding(.horizontal, 24)
        .padding(.vertical, 8)
    }

    private func fittedSize(in available: CGSize) -> CGSize {
        let aspect = editor.project.device.aspect
        var w = available.width
        var h = w / aspect
        if h > available.height {
            h = available.height
            w = h * aspect
        }
        return CGSize(width: max(1, w), height: max(1, h))
    }

    @ViewBuilder
    private func guides(_ size: CGSize) -> some View {
        ZStack {
            if guideX {
                Rectangle().fill(Theme.accent2).frame(width: 1, height: size.height)
            }
            if guideY {
                Rectangle().fill(Theme.accent2).frame(width: size.width, height: 1)
            }
        }
        .allowsHitTesting(false)
    }

    private func unitSize(_ layer: Layer) -> CGSize {
        let s = sizes[layer.id] ?? CGSize(width: 0.3, height: 0.15)
        return CGSize(width: s.width * layer.scale, height: s.height * layer.scale)
    }

    private func selectionBox(for layer: Layer, canvasSize: CGSize) -> some View {
        let u = unitSize(layer)
        let w = max(28, u.width * canvasSize.width + 12)
        let h = max(28, u.height * canvasSize.height + 12)
        let center = CGPoint(x: layer.position.x * canvasSize.width,
                             y: layer.position.y * canvasSize.height)
        let tint = layer.locked ? Theme.textSecondary : Theme.accent2
        return ZStack {
            RoundedRectangle(cornerRadius: 6, style: .continuous)
                .strokeBorder(tint, style: StrokeStyle(lineWidth: 1.5, dash: [5, 4]))
            if layer.locked {
                Image(systemName: "lock.fill")
                    .font(.system(size: 10, weight: .bold))
                    .foregroundStyle(.white)
                    .padding(4)
                    .background(Theme.surfaceHigh, in: Circle())
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topTrailing)
                    .offset(x: 8, y: -8)
            }
        }
        .frame(width: w, height: h)
        .rotationEffect(.radians(layer.rotation))
        .position(center)
        .allowsHitTesting(false)
    }

    private func hit(_ location: CGPoint, canvasSize: CGSize, includeLocked: Bool) -> Layer? {
        let p = CGPoint(x: location.x / canvasSize.width, y: location.y / canvasSize.height)
        let fg = editor.project.layers.filter { $0.depth == .foreground }
        let rest = editor.project.layers.filter { $0.depth != .foreground }
        let aspect = canvasSize.width / canvasSize.height
        for layer in (rest + fg).reversed() where !layer.isHidden && (includeLocked || !layer.locked) {
            let u = unitSize(layer)
            let dx = Double(p.x - layer.position.x)
            let dy = Double(p.y - layer.position.y) / Double(aspect)
            let c = cos(-layer.rotation), s = sin(-layer.rotation)
            let rx = dx * c - dy * s
            let ry = (dx * s + dy * c) * Double(aspect)
            let hw = max(Double(u.width) / 2, 0.04), hh = max(Double(u.height) / 2, 0.025)
            if abs(rx) <= hw && abs(ry) <= hh { return layer }
        }
        return nil
    }

    private func tapSelect(at location: CGPoint, canvasSize: CGSize) {
        if let layer = hit(location, canvasSize: canvasSize, includeLocked: true) {
            editor.selectedLayerID = layer.id
            if panel != .inspect { panel = .inspect }
        } else {
            editor.selectedLayerID = nil
        }
    }

    private func moveGesture(canvasSize: CGSize) -> some Gesture {
        DragGesture(minimumDistance: 6)
            .onChanged { value in
                if dragStart == nil {
                    if let layer = hit(value.startLocation, canvasSize: canvasSize, includeLocked: false) {
                        editor.selectedLayerID = layer.id
                    }
                    guard let sel = editor.selectedLayer, !sel.locked else { return }
                    dragStart = sel.position
                    editor.checkpoint()
                }
                guard let start = dragStart else { return }
                var x = min(max(start.x + value.translation.width / canvasSize.width, -0.2), 1.2)
                var y = min(max(start.y + value.translation.height / canvasSize.height, -0.2), 1.2)
                let snapX = abs(x - 0.5) < 0.012
                let snapY = abs(y - 0.5) < 0.008
                if snapX { x = 0.5 }
                if snapY { y = 0.5 }
                if snapX != guideX || snapY != guideY {
                    UIImpactFeedbackGenerator(style: .light).impactOccurred()
                }
                guideX = snapX
                guideY = snapY
                editor.updateSelected { $0.position = CGPoint(x: x, y: y) }
            }
            .onEnded { _ in
                dragStart = nil
                guideX = false
                guideY = false
            }
    }

    private func magnifyGesture() -> some Gesture {
        MagnifyGesture()
            .onChanged { value in
                guard let sel = editor.selectedLayer, !sel.locked else { return }
                if scaleStart == nil {
                    scaleStart = sel.scale
                    editor.checkpoint()
                }
                guard let start = scaleStart else { return }
                editor.updateSelected { $0.scale = min(max(start * value.magnification, 0.05), 10) }
            }
            .onEnded { _ in scaleStart = nil }
    }

    private func rotateGesture() -> some Gesture {
        RotateGesture()
            .onChanged { value in
                guard let sel = editor.selectedLayer, !sel.locked else { return }
                if rotationStart == nil {
                    rotationStart = sel.rotation
                    editor.checkpoint()
                }
                guard let start = rotationStart else { return }
                var r = start + value.rotation.radians
                let quarter = Double.pi / 2
                let nearest = (r / quarter).rounded() * quarter
                if abs(r - nearest) < 0.06 { r = nearest }
                editor.updateSelected { $0.rotation = r }
            }
            .onEnded { _ in rotationStart = nil }
    }

    private var hasStateLayers: Bool {
        editor.project.layers.contains { !$0.states.isDefault }
    }

    @ViewBuilder
    private var stateToggle: some View {
        if hasStateLayers {
            Picker("", selection: $stateView.animation(.spring(response: 0.4, dampingFraction: 0.82))) {
                Text("Lock Screen").tag(0)
                Text("Home Screen").tag(1)
            }
            .pickerStyle(.segmented)
            .padding(.horizontal, 14)
            .padding(.bottom, 6)
        }
    }

    private var panelBar: some View {
        HStack(spacing: 6) {
            ForEach(Panel.allCases) { p in
                let selected = panel == p
                Button {
                    if p == .add { showAddSheet = true }
                    else { withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) { panel = p } }
                } label: {
                    VStack(spacing: 4) {
                        Image(systemName: p.icon).font(.system(size: 16, weight: .semibold))
                        Text(p.rawValue.loc).font(.system(size: 11, weight: .semibold))
                    }
                    .foregroundStyle(selected ? .white : Theme.textSecondary)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 9)
                    .background {
                        if selected {
                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .fill(Theme.accentGradient)
                        }
                    }
                }
                .contentShape(Rectangle())
            }
        }
        .padding(6)
        .background(Theme.surface)
    }

    @ViewBuilder
    private var panelContent: some View {
        Group {
            switch panel {
            case .layers: LayerListPanel(editor: editor) { panel = .inspect }
            case .background: BackgroundPanel(editor: editor)
            case .inspect: InspectorPanel(editor: editor)
            case .add: LayerListPanel(editor: editor) { panel = .inspect }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Theme.bg)
    }

    private func scheduleSave() {
        saveTask?.cancel()
        let snapshot = editor.project
        saveTask = Task { @MainActor in
            try? await Task.sleep(for: .seconds(1.2))
            if !Task.isCancelled { library.upsert(snapshot) }
        }
    }

    private func exportImage() {
        exportState = .rendering
        Task { @MainActor in
            if let img = WallpaperRenderer.render(editor.project), let data = img.pngData() {
                let url = FileManager.default.temporaryDirectory
                    .appendingPathComponent(editor.project.name.isEmpty ? "Wallpaper" : editor.project.name.replacingOccurrences(of: "/", with: "-"))
                    .appendingPathExtension("png")
                try? data.write(to: url)
                exportState = .idle
                shareURL = IdentifiableURL(url: url)
            } else {
                exportState = .failed("render")
                try? await Task.sleep(for: .seconds(1.5))
                exportState = .idle
            }
        }
    }

    private func performTendiesExport(name: String) {
        exportState = .rendering
        let target = exportTarget
        Task { @MainActor in
            do {
                let url = try TendiesExporter.export(editor.project, fileName: name)
                library.upsert(editor.project)
                if target == .home {
                    let n = PosterFuncs.shared.importwall(.success(url))
                    toast = n > 0 ? "Added to Home" : "Couldn't add it. See logs."
                } else {
                    shareURL = IdentifiableURL(url: url)
                }
                exportState = .saved
                try? await Task.sleep(for: .seconds(1.5))
                exportState = .idle
            } catch {
                exportState = .failed(error.localizedDescription)
                toast = error.localizedDescription
                try? await Task.sleep(for: .seconds(2))
                exportState = .idle
            }
        }
    }
}

struct IdentifiableURL: Identifiable {
    let id = UUID()
    let url: URL
}

struct ShareSheet: UIViewControllerRepresentable {
    let items: [Any]
    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: items, applicationActivities: nil)
    }
    func updateUIViewController(_ vc: UIActivityViewController, context: Context) {}
}
