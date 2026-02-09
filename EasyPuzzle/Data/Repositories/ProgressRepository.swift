//
//  ProgressRepository.swift
//  EasyPuzzle
//
//  Created by Codex.
//

import Foundation
import Combine

/// Coordinates access to user progress.
final class ProgressRepository: ObservableObject {
    @Published private(set) var progress: UserProgress

    private let store: ProgressStore

    init(store: ProgressStore) {
        self.store = store
        self.progress = store.load()
    }

    // MARK: - Updates
    func markCompleted(puzzleId: String, pieceCount: Int) {
        let key = String(pieceCount)
        var updated = progress
        var ids = updated.completedPuzzleIdsByLevel[key, default: []]
        guard !ids.contains(puzzleId) else {
            updated.lastPlayedAt = Date()
            progress = updated
            persist()
            return
        }
        ids.append(puzzleId)
        updated.completedPuzzleIdsByLevel[key] = ids
        updated.completedCountByLevel[key] = ids.count
        updated.lastPlayedAt = Date()
        progress = updated
        persist()
    }

    func completionCount(pieceCount: Int) -> Int {
        progress.completedCountByLevel[String(pieceCount)] ?? 0
    }

    // MARK: - Queries
    func isCompleted(puzzleId: String, pieceCount: Int) -> Bool {
        let key = String(pieceCount)
        return progress.completedPuzzleIdsByLevel[key, default: []].contains(puzzleId)
    }

    /// Returns true when the level is unlocked using the "3 completions" rule.
    func isLevelUnlocked(pieceCount: Int, levels: [Int] = PuzzleLevel.allLevels.map { $0.pieceCount }) -> Bool {
        guard let index = levels.firstIndex(of: pieceCount) else { return true }
        if index == 0 { return true }
        let previous = levels[index - 1]
        return completionCount(pieceCount: previous) >= 3
    }

    private func persist() {
        do {
            try store.save(progress)
        } catch {
            print("Failed to save progress: \(error)")
        }
    }
}
