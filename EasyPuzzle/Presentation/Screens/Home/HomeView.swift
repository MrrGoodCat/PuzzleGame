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
        VStack(spacing: 28) {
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

            VStack(spacing: 8) {
                Button(action: {}) {
                    BigButtonLabel(
                        title: isHoldingParents ? "Hold..." : "Parents",
                        systemImageName: "lock.fill"
                    )
                }
                .onLongPressGesture(minimumDuration: 1.0, pressing: { pressing in
                    isHoldingParents = pressing
                }) {
                    showParentSettings = true
                }
                #if DEBUG
                .onTapGesture(count: 2) {
                    showParentSettings = true
                }
                #endif

                Text(isHoldingParents ? "Keep holding..." : "Hold 1 second to open settings")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }

            Spacer()
        }
        .padding(24)
        .navigationDestination(isPresented: $showParentSettings) {
            ParentSettingsView()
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
