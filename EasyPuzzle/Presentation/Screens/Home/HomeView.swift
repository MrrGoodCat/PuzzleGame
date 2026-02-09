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
        VStack(spacing: 18) {
            Spacer(minLength: 12)

            VStack(spacing: 10) {
                Text("EasyPuzzle")
                    .font(.system(size: 54, weight: .black, design: .rounded))
                    .foregroundStyle(
                        LinearGradient(
                            colors: [
                                Color(red: 0.09, green: 0.45, blue: 0.86),
                                Color(red: 0.06, green: 0.66, blue: 0.70)
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                Text("Pick a puzzle and have fun!")
                    .font(.system(size: 21, weight: .bold, design: .rounded))
                    .foregroundStyle(.secondary)
            }
            .padding(.bottom, 10)

            NavigationLink {
                LevelSelectView()
            } label: {
                BigButtonLabel(title: "Play", systemImageName: "play.fill")
            }
            .buttonStyle(SpringScaleButtonStyle())

            Button(action: {}) {
                BigButtonLabel(
                    title: isHoldingParents ? "Hold..." : "Parents",
                    systemImageName: "lock.fill"
                )
            }
            .buttonStyle(SpringScaleButtonStyle())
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
            .accessibilityHint("Press and hold for parent settings")

            NavigationLink {
                StickerAlbumView()
            } label: {
                Label("Stickers", systemImage: "star.circle.fill")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(PillButtonStyle(tint: .orange, minHeight: 52))

            Spacer(minLength: 12)
        }
        .padding(.horizontal, 22)
        .padding(.vertical, 26)
        .easyPuzzleBackground()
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
