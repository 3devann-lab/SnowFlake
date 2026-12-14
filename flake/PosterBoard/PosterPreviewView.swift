//
//  PosterPreviewView.swift
//  SnowFlake
//
//  Created by Squair on 2026-11-30.
//

import SwiftUI

struct PosterPreviewView: View {
    @Environment(\.dismiss) var dismiss
    let doc: PosterDocument
    @State private var mode = 0

    var body: some View {
        NavigationStack {
            ZStack {
                WinterBackground()
                VStack(spacing: 18) {
                    Picker("", selection: $mode) {
                        Text("Lock").tag(0)
                        Text("Home").tag(1)
                    }
                    .pickerStyle(.segmented)
                    .padding(.horizontal)
                    .onChange(of: mode) { _, _ in Haptics.select() }

                    GeometryReader { geo in
                        let h = geo.size.height
                        let w = h * 9 / 19.5
                        PhoneFrame {
                            ZStack {
                                PosterRenderView(doc: doc)
                                if mode == 0 { LockOverlay() } else { HomeOverlay() }
                            }
                        }
                        .frame(width: w, height: h)
                        .frame(maxWidth: .infinity)
                    }
                    .padding(.vertical, 4)
                }
                .padding(.vertical, 16)
            }
            .navigationTitle("Preview")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .topBarTrailing) {
                Button("done") { dismiss() } } }
        }
    }
}

private struct PhoneFrame<Content: View>: View {
    @ViewBuilder var content: Content
    var body: some View {
        GeometryReader { geo in
            content
                .frame(width: geo.size.width, height: geo.size.height)
                .clipShape(RoundedRectangle(cornerRadius: geo.size.width * 0.14, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: geo.size.width * 0.14, style: .continuous)
                        .strokeBorder(.black.opacity(0.85), lineWidth: 7)
                )
                .overlay(alignment: .top) {
                    Capsule().fill(.black)
                        .frame(width: geo.size.width * 0.3, height: geo.size.width * 0.085)
                        .padding(.top, geo.size.width * 0.03)
                }
                .shadow(color: .black.opacity(0.35), radius: 18, y: 10)
        }
    }
}

private struct LockOverlay: View {
    var body: some View {
        VStack {
            Image(systemName: "lock.fill")
                .font(.system(size: 15))
                .foregroundStyle(.white)
                .padding(.top, 30)
            Text("Monday, December 14")
                .font(.footnote.weight(.medium))
                .foregroundStyle(.white.opacity(0.9))
                .padding(.top, 6)
            Text("9:41")
                .font(.system(size: 72, weight: .semibold, design: .rounded))
                .foregroundStyle(.white)
            Spacer()
            HStack {
                circleButton("flashlight.off.fill")
                Spacer()
                circleButton("camera.fill")
            }
            .padding(.horizontal, 26)
            .padding(.bottom, 26)
        }
        .shadow(radius: 4)
    }
    private func circleButton(_ icon: String) -> some View {
        Image(systemName: icon)
            .font(.system(size: 16))
            .foregroundStyle(.white)
            .frame(width: 40, height: 40)
            .background(.black.opacity(0.35), in: Circle())
    }
}

private struct HomeOverlay: View {
    private let cols = Array(repeating: GridItem(.flexible(), spacing: 18), count: 4)
    private let tints: [Color] = [
        .blue, .purple, .cyan, .pink, .mint, .indigo, .teal, .orange,
        .blue, .purple, .cyan, .pink, .mint, .indigo, .teal, .orange
    ]
    var body: some View {
        VStack {
            Text("9:41").font(.caption2.weight(.semibold))
                .foregroundStyle(.white).frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 20).padding(.top, 14)
            LazyVGrid(columns: cols, spacing: 16) {
                ForEach(0..<16, id: \.self) { i in
                    RoundedRectangle(cornerRadius: 11, style: .continuous)
                        .fill(tints[i].opacity(0.85))
                        .aspectRatio(1, contentMode: .fit)
                        .overlay(Image(systemName: "snowflake")
                            .font(.system(size: 13)).foregroundStyle(.white.opacity(0.9)))
                }
            }
            .padding(.horizontal, 18).padding(.top, 10)
            Spacer()
            HStack(spacing: 18) {
                ForEach(0..<4, id: \.self) { _ in
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(.white.opacity(0.28))
                        .frame(width: 46, height: 46)
                }
            }
            .padding(14)
            .background(.white.opacity(0.12), in: RoundedRectangle(cornerRadius: 26, style: .continuous))
            .padding(.horizontal, 16).padding(.bottom, 22)
        }
    }
}
