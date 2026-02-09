//
//  SettingsStore.swift
//  EasyPuzzle
//
//  Created by Codex.
//

import Foundation

/// Handles persistence of parent settings.
final class SettingsStore {
    private let store: JSONStore<GameSettings>

    // MARK: - Init
    init(fileURL: URL = AppFileManager.fileURL(fileName: "settings.json")) {
        self.store = JSONStore(fileURL: fileURL, defaultValue: .default)
    }

    // MARK: - Load/Save
    func load() -> GameSettings {
        store.load()
    }

    func save(_ settings: GameSettings) throws {
        try store.save(settings)
    }
}
