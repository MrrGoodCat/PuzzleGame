//
//  GameSettings.swift
//  EasyPuzzle
//
//  Created by Codex.
//

import Foundation

/// Parent-controlled settings for the game.
struct GameSettings: Codable, Equatable {
    var soundEnabled: Bool
    var hintsEnabled: Bool
    var rotationEnabled: Bool

    // MARK: - Defaults
    static let `default` = GameSettings(soundEnabled: true, hintsEnabled: true, rotationEnabled: false)
}
