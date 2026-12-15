//
//  LogView.swift
//  dirtyZero
//

import SwiftUI

struct LogView: View {
    @ObservedObject private var mgr = Man.shared

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 0) {
                    Text(mgr.logOutput.isEmpty ? "Nothing logged yet." : mgr.logOutput)
                        .font(.system(size: 11, weight: .regular, design: .monospaced))
                        .foregroundStyle(mgr.logOutput.isEmpty ? .secondary : .primary)
                        .multilineTextAlignment(.leading)
                        .textSelection(.enabled)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    Color.clear.frame(height: 1).id("end")
                }
                .padding(14)
            }
            .onAppear { proxy.scrollTo("end", anchor: .bottom) }
            .onChange(of: mgr.logOutput) { _, _ in
                withAnimation(.easeOut(duration: 0.2)) { proxy.scrollTo("end", anchor: .bottom) }
            }
        }
    }
}

enum Logs {
    static func copy() {
        UIPasteboard.general.string = header + Man.shared.logOutput
    }

    static func file() -> URL? {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("SnowFlake-log.txt")
        do {
            try (header + Man.shared.logOutput).write(to: url, atomically: true, encoding: .utf8)
            return url
        } catch {
            return nil
        }
    }

    private static var header: String {
        let d = UIDevice.current
        return "SnowFlake \(AppInfo.version) on \(d.model), iOS \(d.systemVersion)\n\n"
    }
}

func print(_ e: String){
    let line = "\(e)\n"
    if Thread.isMainThread {
        Man.shared.logOutput += line
    } else {
        DispatchQueue.main.async { Man.shared.logOutput += line }
    }
}

#Preview {
    LogView().modifier(TerminalPlatter()).preferredColorScheme(.dark)
}
