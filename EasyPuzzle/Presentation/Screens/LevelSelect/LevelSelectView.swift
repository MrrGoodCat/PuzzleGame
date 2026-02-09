//
//  LevelSelectView.swift
//  EasyPuzzle
//
//  Created by Codex.
//

import SwiftUI

/// Shows available piece-count levels.
struct LevelSelectView: View {
    private let levels = PuzzleLevel.allLevels

    private let columns = [
        GridItem(.flexible(), spacing: 16),
        GridItem(.flexible(), spacing: 16)
    ]

    // MARK: - Body
    var body: some View {
        ScrollView {
            LazyVGrid(columns: columns, spacing: 16) {
                ForEach(levels) { level in
                    NavigationLink {
                        PuzzleSelectView(level: level)
                    } label: {
                        CardSurface {
                            VStack(spacing: 12) {
                                Text("\(level.pieceCount)")
                                    .font(.system(size: 40, weight: .heavy, design: .rounded))
                                    .foregroundStyle(.blue)
                                Text(level.displayName)
                                    .font(.system(size: 20, weight: .semibold, design: .rounded))
                                    .foregroundStyle(.primary)
                            }
                        }
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(20)
        }
        .navigationTitle("Choose Level")
    }
}

#Preview {
    NavigationStack {
        LevelSelectView()
    }
}
