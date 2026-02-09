//
//  PuzzleDefinition.swift
//  EasyPuzzle
//
//  Created by Codex.
//

import Foundation
import CoreGraphics

/// Describes a generated puzzle board and all piece metadata.
struct PuzzleDefinition: Codable, Identifiable, Hashable {
    let puzzleId: String
    let pieceCount: Int
    let boardSize: CGSize
    let pieces: [PuzzlePieceDefinition]

    var id: String { puzzleId }
}
