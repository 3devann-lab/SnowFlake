//
//  UpdateBannerView.swift
//  SnowFlake
//
//  Created by Squair on 2026-11-25.
//

import SwiftUI
import UIKit

struct UpdateBannerView: View {
    @ObservedObject var checker = UpdateChecker.shared

    var body: some View {
        if checker.available && !checker.dismissed {
            HStack(spacing: 12) {
                Image(systemName: "gift.fill")
                    .font(.title3)
                    .foregroundStyle(SnowTheme.frost)
                VStack(alignment: .leading, spacing: 2) {
                    Text("a fresh flurry is out!")
                        .font(.subheadline.weight(.semibold))
                    Text("SnowFlake \(checker.latestTag) is ready to grab")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer(minLength: 4)
                Button("Get it") {
                    Haptics.tap()
                    if let url = URL(string: checker.releaseURL) {
                        UIApplication.shared.open(url)
                    }
                }
                .font(.caption.weight(.bold))
                .buttonStyle(.borderedProminent)
                .tint(SnowTheme.accent)
                Button {
                    Haptics.select()
                    withAnimation { checker.dismissed = true }
                } label: {
                    Image(systemName: "xmark")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(.secondary)
                }
            }
            .snowCard(padding: 14, radius: 20)
            .padding(.horizontal)
            .transition(.move(edge: .top).combined(with: .opacity))
        }
    }
}
