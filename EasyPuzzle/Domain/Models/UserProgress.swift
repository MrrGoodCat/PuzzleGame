//
//  UserProgress.swift
//  EasyPuzzle
//
//  Created by Codex.
//

import Foundation

/// Tracks completion progress across levels.
struct UserProgress: Codable, Equatable {
    var completedPuzzleIdsByLevel: [String: [String]]
    var completedCountByLevel: [String: Int]
    var lastPlayedAt: Date?

    // MARK: - Defaults
    static let empty = UserProgress(completedPuzzleIdsByLevel: [:], completedCountByLevel: [:], lastPlayedAt: nil)
}
