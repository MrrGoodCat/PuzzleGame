//
//  PuzzlePieceDefinition.swift
//  EasyPuzzle
//
//  Created by Codex.
//

import Foundation
import CoreGraphics

/// Describes a single puzzle piece placement and spawn state.
struct PuzzlePieceDefinition: Codable, Identifiable, Hashable {
    let id: String
    let index: Int
    let targetFrame: CGRect
    let initialPosition: CGPoint
    let initialRotation: CGFloat
    let correctRotation: CGFloat
    let normalizedCropRect: CGRect
}
