//
//  DependencyContainer.swift
//  EasyPuzzle
//
//  Created by Codex.
//

import Foundation

/// Wires together stores and repositories for dependency injection.
final class DependencyContainer {
    let settingsRepository: SettingsRepository
    let progressRepository: ProgressRepository
    let puzzleRepository: PuzzleRepository

    // MARK: - Init
    init() {
        let settingsStore = SettingsStore()
        let progressStore = ProgressStore()
        let imagesStore = ImagesMetadataStore()
        let fileImageStore = FileImageStore()

        self.settingsRepository = SettingsRepository(store: settingsStore)
        self.progressRepository = ProgressRepository(store: progressStore)
        self.puzzleRepository = PuzzleRepository(store: imagesStore, imageStore: fileImageStore)
    }
}
