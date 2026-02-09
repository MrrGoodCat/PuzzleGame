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
    var earnedStickers: [String]
    var totalUniqueCompletions: Int
    var lastPlayedAt: Date?

    // MARK: - Defaults
    static let empty = UserProgress(
        completedPuzzleIdsByLevel: [:],
        completedCountByLevel: [:],
        earnedStickers: [],
        totalUniqueCompletions: 0,
        lastPlayedAt: nil
    )

    private enum CodingKeys: String, CodingKey {
        case completedPuzzleIdsByLevel
        case completedCountByLevel
        case earnedStickers
        case totalUniqueCompletions
        case lastPlayedAt
    }

    init(
        completedPuzzleIdsByLevel: [String: [String]],
        completedCountByLevel: [String: Int],
        earnedStickers: [String],
        totalUniqueCompletions: Int,
        lastPlayedAt: Date?
    ) {
        self.completedPuzzleIdsByLevel = completedPuzzleIdsByLevel
        self.completedCountByLevel = completedCountByLevel
        self.earnedStickers = earnedStickers
        self.totalUniqueCompletions = totalUniqueCompletions
        self.lastPlayedAt = lastPlayedAt
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        completedPuzzleIdsByLevel = try container.decodeIfPresent([String: [String]].self, forKey: .completedPuzzleIdsByLevel) ?? [:]
        completedCountByLevel = try container.decodeIfPresent([String: Int].self, forKey: .completedCountByLevel) ?? [:]
        earnedStickers = try container.decodeIfPresent([String].self, forKey: .earnedStickers) ?? []

        if let storedTotal = try container.decodeIfPresent(Int.self, forKey: .totalUniqueCompletions) {
            totalUniqueCompletions = storedTotal
        } else {
            totalUniqueCompletions = completedPuzzleIdsByLevel.values.reduce(into: Set<String>()) { partialResult, ids in
                partialResult.formUnion(ids)
            }.count
        }

        lastPlayedAt = try container.decodeIfPresent(Date.self, forKey: .lastPlayedAt)
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(completedPuzzleIdsByLevel, forKey: .completedPuzzleIdsByLevel)
        try container.encode(completedCountByLevel, forKey: .completedCountByLevel)
        try container.encode(earnedStickers, forKey: .earnedStickers)
        try container.encode(totalUniqueCompletions, forKey: .totalUniqueCompletions)
        try container.encode(lastPlayedAt, forKey: .lastPlayedAt)
    }
}
