//
//  ProgressRepository.swift
//  EasyPuzzle
//
//  Created by Codex.
//

import Foundation
import Combine

struct CompletionUpdate {
    let wasNewUniqueCompletion: Bool
    let uniqueCompletionsInLevel: Int
    let totalUniqueCompletions: Int
    let newlyEarnedStickerIds: [String]
    let didUnlockNextLevel: Bool
    let didReachFinalLevelCompletion: Bool
}

/// Coordinates access to user progress.
final class ProgressRepository: ObservableObject {
    @Published private(set) var progress: UserProgress

    private let store: ProgressStore

    init(store: ProgressStore) {
        self.store = store
        let loaded = store.load()
        let normalized = Self.normalize(loaded)
        self.progress = normalized
        if normalized != loaded {
            persist()
        }
    }

    // MARK: - Updates
    @discardableResult
    func markCompleted(puzzleId: String, pieceCount: Int, totalPuzzlesInLevel: Int) -> CompletionUpdate {
        let key = String(pieceCount)
        var updated = progress
        let previousIds = Self.deduplicated(updated.completedPuzzleIdsByLevel[key, default: []])
        var ids = previousIds
        let wasNewUniqueCompletion: Bool
        if ids.contains(puzzleId) {
            wasNewUniqueCompletion = false
        } else {
            ids.append(puzzleId)
            wasNewUniqueCompletion = true
        }

        updated.completedPuzzleIdsByLevel[key] = ids
        updated.completedCountByLevel[key] = ids.count

        let previousTotal = Self.totalUniqueCompletions(in: progress)
        let updatedTotal = Self.totalUniqueCompletions(in: updated)
        updated.totalUniqueCompletions = updatedTotal

        let newStickerIds = makeNewStickerIds(previousTotal: previousTotal, newTotal: updatedTotal)
        if !newStickerIds.isEmpty {
            let existing = Set(updated.earnedStickers)
            updated.earnedStickers.append(contentsOf: newStickerIds.filter { !existing.contains($0) })
            updated.earnedStickers.sort(by: Self.stickerSort)
        }

        let previousLevelCount = previousIds.count
        let currentLevelCount = ids.count
        let didUnlockNextLevel = previousLevelCount < 3 && currentLevelCount >= 3 && nextLevel(after: pieceCount) != nil
        let isLastLevel = pieceCount == (PuzzleLevel.allLevels.map(\.pieceCount).max() ?? pieceCount)
        let didReachFinalLevelCompletion =
            wasNewUniqueCompletion
            && isLastLevel
            && totalPuzzlesInLevel > 0
            && currentLevelCount >= totalPuzzlesInLevel

        updated.lastPlayedAt = Date()
        progress = updated
        persist()

        return CompletionUpdate(
            wasNewUniqueCompletion: wasNewUniqueCompletion,
            uniqueCompletionsInLevel: currentLevelCount,
            totalUniqueCompletions: updatedTotal,
            newlyEarnedStickerIds: newStickerIds,
            didUnlockNextLevel: didUnlockNextLevel,
            didReachFinalLevelCompletion: didReachFinalLevelCompletion
        )
    }

    @discardableResult
    func markCompleted(puzzleId: String, pieceCount: Int) -> CompletionUpdate {
        markCompleted(puzzleId: puzzleId, pieceCount: pieceCount, totalPuzzlesInLevel: 0)
    }

    func removePuzzleFromProgress(puzzleId: String, pieceCount: Int) {
        let key = String(pieceCount)
        let existingIds = Self.deduplicated(progress.completedPuzzleIdsByLevel[key, default: []])
        let updatedIds = existingIds.filter { $0 != puzzleId }
        guard updatedIds.count != existingIds.count else { return }

        var updated = progress
        if updatedIds.isEmpty {
            updated.completedPuzzleIdsByLevel.removeValue(forKey: key)
            updated.completedCountByLevel.removeValue(forKey: key)
        } else {
            updated.completedPuzzleIdsByLevel[key] = updatedIds
            updated.completedCountByLevel[key] = updatedIds.count
        }

        updated.totalUniqueCompletions = Self.totalUniqueCompletions(in: updated)
        progress = updated
        persist()
    }

    func completionCount(pieceCount: Int) -> Int {
        let key = String(pieceCount)
        return Self.deduplicated(progress.completedPuzzleIdsByLevel[key, default: []]).count
    }

    func completedPuzzleIds(pieceCount: Int) -> Set<String> {
        let key = String(pieceCount)
        return Set(Self.deduplicated(progress.completedPuzzleIdsByLevel[key, default: []]))
    }

    func earnedStickerIds() -> [String] {
        progress.earnedStickers.sorted(by: Self.stickerSort)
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

    func nextLevel(after pieceCount: Int, levels: [Int] = PuzzleLevel.allLevels.map { $0.pieceCount }) -> Int? {
        guard let index = levels.firstIndex(of: pieceCount), index + 1 < levels.count else { return nil }
        return levels[index + 1]
    }

    // MARK: - Normalization
    private static func normalize(_ raw: UserProgress) -> UserProgress {
        var normalized = raw
        var normalizedByLevel: [String: [String]] = [:]
        var normalizedCounts: [String: Int] = [:]

        for (key, ids) in raw.completedPuzzleIdsByLevel {
            let unique = Self.deduplicated(ids)
            normalizedByLevel[key] = unique
            normalizedCounts[key] = unique.count
        }

        normalized.completedPuzzleIdsByLevel = normalizedByLevel
        normalized.completedCountByLevel = normalizedCounts
        normalized.totalUniqueCompletions = Self.totalUniqueCompletions(in: normalized)

        let thresholdCount = normalized.totalUniqueCompletions / 3
        var stickers = Set(normalized.earnedStickers)
        if thresholdCount > 0 {
            for index in 1...thresholdCount {
                stickers.insert(stickerId(for: index))
            }
        }
        normalized.earnedStickers = Array(stickers).sorted(by: Self.stickerSort)
        return normalized
    }

    private static func totalUniqueCompletions(in progress: UserProgress) -> Int {
        progress.completedPuzzleIdsByLevel.values.reduce(into: Set<String>()) { partialResult, ids in
            partialResult.formUnion(ids)
        }.count
    }

    private func makeNewStickerIds(previousTotal: Int, newTotal: Int) -> [String] {
        let previousTier = previousTotal / 3
        let newTier = newTotal / 3
        guard newTier > previousTier else { return [] }
        return (previousTier + 1...newTier).map { Self.stickerId(for: $0) }
    }

    private static func stickerId(for index: Int) -> String {
        "sticker-\(index)"
    }

    private static func deduplicated(_ ids: [String]) -> [String] {
        var seen: Set<String> = []
        var result: [String] = []
        for id in ids where seen.insert(id).inserted {
            result.append(id)
        }
        return result
    }

    private static func stickerSort(_ lhs: String, _ rhs: String) -> Bool {
        let l = Int(lhs.replacingOccurrences(of: "sticker-", with: "")) ?? 0
        let r = Int(rhs.replacingOccurrences(of: "sticker-", with: "")) ?? 0
        return l < r
    }

    private func persist() {
        do {
            try store.save(progress)
        } catch {
            print("Failed to save progress: \(error)")
        }
    }
}
