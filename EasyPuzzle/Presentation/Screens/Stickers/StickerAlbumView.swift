//
//  StickerAlbumView.swift
//  EasyPuzzle
//
//  Created by Codex.
//

import SwiftUI

struct StickerAlbumView: View {
    @EnvironmentObject private var progressRepository: ProgressRepository

    private let columns = [
        GridItem(.flexible(), spacing: 12),
        GridItem(.flexible(), spacing: 12),
        GridItem(.flexible(), spacing: 12)
    ]

    private var earnedStickerIds: [String] {
        progressRepository.earnedStickerIds()
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                Text("You earned \(earnedStickerIds.count) stickers")
                    .font(.system(size: 20, weight: .bold, design: .rounded))
                    .foregroundStyle(.secondary)

                if earnedStickerIds.isEmpty {
                    VStack(spacing: 10) {
                        Image(systemName: "star")
                            .font(.system(size: 40, weight: .regular))
                            .foregroundStyle(.yellow.opacity(0.8))
                        Text("Finish 3 puzzles to get your first sticker!")
                            .font(.system(size: 18, weight: .semibold, design: .rounded))
                            .multilineTextAlignment(.center)
                            .foregroundStyle(.secondary)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 34)
                } else {
                    LazyVGrid(columns: columns, spacing: 12) {
                        ForEach(Array(earnedStickerIds.enumerated()), id: \.element) { index, id in
                            StickerCell(
                                title: "#\(index + 1)",
                                symbolName: symbol(for: id, index: index)
                            )
                        }
                    }
                }
            }
            .padding(20)
        }
        .navigationTitle("Sticker Album")
    }

    private func symbol(for stickerId: String, index: Int) -> String {
        let fallback = [
            "star.fill",
            "heart.fill",
            "sun.max.fill",
            "cloud.fill",
            "leaf.fill",
            "ladybug.fill",
            "fish.fill",
            "crown.fill"
        ]
        let numeric = Int(stickerId.replacingOccurrences(of: "sticker-", with: ""))
        let position = max((numeric ?? (index + 1)) - 1, 0)
        return fallback[position % fallback.count]
    }
}

private struct StickerCell: View {
    let title: String
    let symbolName: String

    var body: some View {
        VStack(spacing: 8) {
            Image(systemName: symbolName)
                .font(.system(size: 34, weight: .bold))
                .foregroundStyle(.yellow)
            Text(title)
                .font(.system(size: 13, weight: .bold, design: .rounded))
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .frame(height: 100)
        .background(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(Color.yellow.opacity(0.12))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .stroke(Color.yellow.opacity(0.35), lineWidth: 1)
        )
    }
}

#Preview {
    let container = DependencyContainer()
    return NavigationStack {
        StickerAlbumView()
            .environmentObject(container.progressRepository)
            .environmentObject(container.settingsRepository)
            .environmentObject(container.puzzleRepository)
    }
}
