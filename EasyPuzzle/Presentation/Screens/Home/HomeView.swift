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

            HStack(spacing: 10) {
                Button(action: {}) {
                    Image(systemName: isHoldingParents ? "lock.open.fill" : "lock.fill")
                        .font(.system(size: 18, weight: .black))
                        .frame(width: 44, height: 44)
                }
                .buttonStyle(HomeAccessoryButtonStyle(tint: .blue))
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
                .accessibilityLabel("Parent Settings")
                .accessibilityHint("Press and hold")

                NavigationLink {
                    StickerAlbumView()
                } label: {
                    Image(systemName: "star.fill")
                        .font(.system(size: 18, weight: .black))
                        .frame(width: 44, height: 44)
                }
                .buttonStyle(HomeAccessoryButtonStyle(tint: .orange))
                .accessibilityLabel("Stickers")
            }
            .frame(maxWidth: .infinity, alignment: .trailing)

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

private struct HomeAccessoryButtonStyle: ButtonStyle {
    let tint: Color

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .foregroundStyle(tint.opacity(0.80))
            .background(
                Circle()
                    .fill(.ultraThinMaterial)
                    .overlay(
                        Circle()
                            .fill(tint.opacity(0.08))
                    )
                    .overlay(
                        Circle()
                            .stroke(Color.white.opacity(0.42), lineWidth: 1)
                    )
            )
            .shadow(color: Color.black.opacity(0.08), radius: 4, x: 0, y: 2)
            .scaleEffect(configuration.isPressed ? 0.94 : 1.0)
            .animation(.spring(response: 0.24, dampingFraction: 0.72), value: configuration.isPressed)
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
