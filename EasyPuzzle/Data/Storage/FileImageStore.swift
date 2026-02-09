//
//  FileImageStore.swift
//  EasyPuzzle
//
//  Created by Codex.
//

import Foundation

/// Stores raw image files on disk.
final class FileImageStore {
    private let directoryURL: URL

    // MARK: - Init
    init(directoryURL: URL = AppFileManager.appSupportDirectory.appendingPathComponent("Images", isDirectory: true)) {
        self.directoryURL = directoryURL
        ensureDirectoryExists()
    }

    // MARK: - CRUD
    func save(imageData: Data) throws -> String {
        ensureDirectoryExists()
        let fileName = "\(UUID().uuidString).jpg"
        let fileURL = directoryURL.appendingPathComponent(fileName)
        try imageData.write(to: fileURL, options: [.atomic])
        return fileName
    }

    func load(fileName: String) -> Data? {
        ensureDirectoryExists()
        let fileURL = directoryURL.appendingPathComponent(fileName)
        return try? Data(contentsOf: fileURL)
    }

    func delete(fileName: String) {
        ensureDirectoryExists()
        let fileURL = directoryURL.appendingPathComponent(fileName)
        try? FileManager.default.removeItem(at: fileURL)
    }

    // MARK: - Helpers
    private func ensureDirectoryExists() {
        guard !FileManager.default.fileExists(atPath: directoryURL.path) else { return }
        try? FileManager.default.createDirectory(at: directoryURL, withIntermediateDirectories: true, attributes: nil)
    }
}
