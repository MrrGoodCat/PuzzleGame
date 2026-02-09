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
            VStack(alignment: .leading, spacing: 16) {
                Text("Choose your challenge")
                    .font(.system(size: 28, weight: .black, design: .rounded))
                    .foregroundStyle(.primary)
                    .padding(.horizontal, 20)
                    .padding(.top, 8)

                LazyVGrid(columns: columns, spacing: 16) {
                    ForEach(levels) { level in
                        NavigationLink {
                            PuzzleSelectView(level: level)
                        } label: {
                            SoftCard(minHeight: 170) {
                                VStack(spacing: 10) {
                                    Image(systemName: "puzzlepiece.extension.fill")
                                        .font(.system(size: 24, weight: .black))
                                        .foregroundStyle(Color.blue.opacity(0.85))

                                    Text("\(level.pieceCount)")
                                        .font(.system(size: 46, weight: .black, design: .rounded))
                                        .foregroundStyle(.blue)

                                    Text("pieces")
                                        .font(.system(size: 20, weight: .heavy, design: .rounded))
                                        .foregroundStyle(.primary)
                                }
                                .frame(maxWidth: .infinity)
                            }
                        }
                        .buttonStyle(SpringScaleButtonStyle())
                    }
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 20)
            }
        }
        .easyPuzzleBackground()
        .navigationTitle("Choose Level")
    }
}

#Preview {
    NavigationStack {
        LevelSelectView()
    }
}
