//
//  ProgressStore.swift
//  EasyPuzzle
//
//  Created by Codex.
//

import Foundation

/// Handles persistence of progress data.
final class ProgressStore {
    private let store: JSONStore<UserProgress>

    // MARK: - Init
    init(fileURL: URL = AppFileManager.fileURL(fileName: "progress.json")) {
        self.store = JSONStore(fileURL: fileURL, defaultValue: .empty)
    }

    // MARK: - Load/Save
    func load() -> UserProgress {
        store.load()
    }

    func save(_ progress: UserProgress) throws {
        try store.save(progress)
    }
}
