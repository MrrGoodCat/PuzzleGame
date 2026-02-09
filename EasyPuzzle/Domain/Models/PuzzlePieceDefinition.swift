//
//  PuzzlePieceDefinition.swift
//  EasyPuzzle
//
//  Created by Codex.
//

import Foundation
import CoreGraphics

/// Describes a single puzzle piece placement, shape, and spawn state.
struct PuzzlePieceDefinition: Codable, Identifiable, Hashable {
    enum EdgeType: String, Codable, Hashable {
        case flat
        case `in` = "in"
        case out
    }

    let id: String
    let index: Int

    /// Grid row index where 0 is the top row of the board/image.
    let row: Int
    let col: Int
    let rows: Int
    let cols: Int

    let topEdge: EdgeType
    let rightEdge: EdgeType
    let bottomEdge: EdgeType
    let leftEdge: EdgeType

    /// Deterministic puzzle-level seed used for repeatable jigsaw geometry.
    let seed: Int

    let targetFrame: CGRect
    let initialPosition: CGPoint
    let initialRotation: CGFloat
    let correctRotation: CGFloat

    /// Normalized board-space crop rect in top-left image coordinates.
    let normalizedCropRect: CGRect
}
