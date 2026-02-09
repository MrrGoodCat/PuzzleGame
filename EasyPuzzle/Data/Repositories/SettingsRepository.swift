//
//  SettingsRepository.swift
//  EasyPuzzle
//
//  Created by Codex.
//

import Foundation
import Combine

/// Coordinates access to GameSettings.
final class SettingsRepository: ObservableObject {
    @Published private(set) var settings: GameSettings

    private let store: SettingsStore

    init(store: SettingsStore) {
        self.store = store
        self.settings = store.load()
    }

    // MARK: - Access
    func getSettings() -> GameSettings {
        settings
    }

    // MARK: - Updates
    func update(_ newSettings: GameSettings) {
        settings = newSettings
        persist()
    }

    func setSoundEnabled(_ isEnabled: Bool) {
        settings.soundEnabled = isEnabled
        persist()
    }

    func setHintsEnabled(_ isEnabled: Bool) {
        settings.hintsEnabled = isEnabled
        persist()
    }

    func setRotationMode(_ mode: RotationMode) {
        settings.rotationMode = mode
        persist()
    }

    func setRotationEnabled(_ isEnabled: Bool) {
        settings.rotationMode = isEnabled ? .tap90 : .off
        persist()
    }

    private func persist() {
        do {
            try store.save(settings)
        } catch {
            print("Failed to save settings: \(error)")
        }
    }
}
