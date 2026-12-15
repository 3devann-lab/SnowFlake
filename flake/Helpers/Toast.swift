//
//  Toast.swift
//  SnowFlake
//

import SwiftUI

private struct ToastModifier: ViewModifier {
    @Binding var message: String?
    @State private var task: Task<Void, Never>?

    func body(content: Content) -> some View {
        content
            .overlay(alignment: .bottom) {
                if let message {
                    Text(message)
                        .font(.subheadline.weight(.semibold))
                        .multilineTextAlignment(.center)
                        .foregroundStyle(Theme.textPrimary)
                        .padding(.horizontal, 18).padding(.vertical, 11)
                        .glassEffect(.regular, in: Capsule())
                        .padding(.horizontal, 24)
                        .padding(.bottom, 16)
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                        .onTapGesture { withAnimation { self.message = nil } }
                }
            }
            .animation(.spring(response: 0.35, dampingFraction: 0.82), value: message)
            .onChange(of: message) { _, new in
                task?.cancel()
                guard new != nil else { return }
                task = Task {
                    try? await Task.sleep(for: .seconds(2.4))
                    if !Task.isCancelled { message = nil }
                }
            }
    }
}

extension View {
    func toast(_ message: Binding<String?>) -> some View {
        modifier(ToastModifier(message: message))
    }
}

enum AppInfo {
    static var version: String {
        let v = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "?"
        let b = Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? ""
        return b.isEmpty || b == v ? v : "\(v) (\(b))"
    }
}
