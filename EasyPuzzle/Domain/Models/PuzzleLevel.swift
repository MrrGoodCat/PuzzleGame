//
//  PuzzleLevel.swift
//  EasyPuzzle
//
//  Created by Codex.
//

import Foundation

/// Represents a difficulty level based on piece count.
struct PuzzleLevel: Codable, Identifiable, Hashable {
    let pieceCount: Int
    let id: String
    let displayName: String

    init(pieceCount: Int) {
        self.pieceCount = pieceCount
        self.id = String(pieceCount)
        self.displayName = "\(pieceCount) Pieces"
    }

    // MARK: - Presets
    static let allLevels: [PuzzleLevel] = [4, 6, 9, 12, 16, 20].map { PuzzleLevel(pieceCount: $0) }
}
