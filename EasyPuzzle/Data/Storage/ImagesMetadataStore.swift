//
//  ImagesMetadataStore.swift
//  EasyPuzzle
//
//  Created by Codex.
//

import Foundation

/// Handles persistence of puzzle image metadata.
final class ImagesMetadataStore {
    private let store: JSONStore<[PuzzleImage]>

    // MARK: - Init
    init(fileURL: URL = AppFileManager.fileURL(fileName: "images.json")) {
        self.store = JSONStore(fileURL: fileURL, defaultValue: [])
    }

    // MARK: - Load/Save
    func load() -> [PuzzleImage] {
        store.load()
    }

    func save(_ images: [PuzzleImage]) throws {
        try store.save(images)
    }
}
