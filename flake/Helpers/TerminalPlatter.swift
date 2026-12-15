//
//  TerminalPlatter.swift
//  PartyUI
//

import SwiftUI

struct TerminalPlatter: ViewModifier {
    func body(content: Content) -> some View {
        content
            .frame(height: 240)
            .background(Color.black.opacity(0.35), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).strokeBorder(Theme.stroke))
    }
}

#Preview{
    LogView().modifier(TerminalPlatter()).preferredColorScheme(.dark)
}
