//
//  GameSettings.swift
//  EasyPuzzle
//
//  Created by Codex.
//

import Foundation

enum RotationMode: String, Codable, CaseIterable, Equatable {
    case off
    case tap90
    case free
}

/// Parent-controlled settings for the game.
struct GameSettings: Codable, Equatable {
    var soundEnabled: Bool
    var hintsEnabled: Bool
    var rotationMode: RotationMode

    // Compatibility shim for older call sites.
    var rotationEnabled: Bool {
        rotationMode != .off
    }

    // MARK: - Defaults
    static let `default` = GameSettings(soundEnabled: true, hintsEnabled: true, rotationMode: .off)

    // MARK: - Codable
    private enum CodingKeys: String, CodingKey {
        case soundEnabled
        case hintsEnabled
        case rotationMode
        case rotationEnabled
    }

    init(soundEnabled: Bool, hintsEnabled: Bool, rotationMode: RotationMode) {
        self.soundEnabled = soundEnabled
        self.hintsEnabled = hintsEnabled
        self.rotationMode = rotationMode
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        soundEnabled = try container.decodeIfPresent(Bool.self, forKey: .soundEnabled) ?? true
        hintsEnabled = try container.decodeIfPresent(Bool.self, forKey: .hintsEnabled) ?? true

        if let mode = try container.decodeIfPresent(RotationMode.self, forKey: .rotationMode) {
            rotationMode = mode
        } else {
            let legacyEnabled = try container.decodeIfPresent(Bool.self, forKey: .rotationEnabled) ?? false
            rotationMode = legacyEnabled ? .tap90 : .off
        }
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(soundEnabled, forKey: .soundEnabled)
        try container.encode(hintsEnabled, forKey: .hintsEnabled)
        try container.encode(rotationMode, forKey: .rotationMode)
        try container.encode(rotationEnabled, forKey: .rotationEnabled)
    }
}
