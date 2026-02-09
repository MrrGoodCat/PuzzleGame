//
//  HomeView.swift
//  EasyPuzzle
//
//  Created by Codex.
//

import SwiftUI

/// Home screen entry point.
struct HomeView: View {
    @State private var showParentSettings = false
    @State private var isHoldingParents = false

    // MARK: - Body
    var body: some View {
        ZStack {
            VStack(spacing: 18) {
                Spacer()
                VStack(spacing: 12) {
                    Text("EasyPuzzle")
                        .font(.system(size: 44, weight: .heavy, design: .rounded))
                    Text("Pick a puzzle and have fun!")
                        .font(.system(size: 20, weight: .semibold, design: .rounded))
                        .foregroundStyle(.secondary)
                }

                NavigationLink {
                    LevelSelectView()
                } label: {
                    BigButtonLabel(title: "Start", systemImageName: "play.fill")
                }

                NavigationLink {
                    StickerAlbumView()
                } label: {
                    BigButtonLabel(title: "Stickers", systemImageName: "star.circle.fill")
                }

                Spacer()
            }
            .padding(24)
        }
        .overlay(alignment: .topTrailing) {
            Button(action: {}) {
                HStack(spacing: 8) {
                    Image(systemName: "lock.fill")
                        .font(.system(size: 14, weight: .bold))
                    Text(isHoldingParents ? "Hold..." : "Parents")
                        .font(.system(size: 14, weight: .bold, design: .rounded))
                }
                .foregroundStyle(.white)
                .padding(.horizontal, 18)
                .padding(.vertical, 12)
                .frame(minWidth: 132, minHeight: 52)
                .background(
                    Capsule(style: .continuous)
                        .fill(.black.opacity(0.34))
                )
                .overlay(
                    Capsule(style: .continuous)
                        .stroke(.white.opacity(0.2), lineWidth: 1)
                        .blur(radius: 0.2)
                        .allowsHitTesting(false)
                )
                .contentShape(Capsule())
            }
            .buttonStyle(.plain)
            .padding(.top, 18)
            .padding(.trailing, 18)
            .onLongPressGesture(
                minimumDuration: 1.0,
                maximumDistance: 24,
                pressing: { pressing in
                    isHoldingParents = pressing
                },
                perform: {
                    showParentSettings = true
                }
            )
            #if DEBUG
            .onTapGesture(count: 2) {
                showParentSettings = true
            }
            #endif
        }
        .sheet(isPresented: $showParentSettings) {
            NavigationStack {
                ParentSettingsView()
            }
        }
    }
}

#Preview {
    let container = DependencyContainer()
    return NavigationStack {
        HomeView()
            .environmentObject(container.settingsRepository)
            .environmentObject(container.progressRepository)
            .environmentObject(container.puzzleRepository)
    }
}
