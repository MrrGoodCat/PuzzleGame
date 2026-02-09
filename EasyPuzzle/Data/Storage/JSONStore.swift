//
//  JSONStore.swift
//  EasyPuzzle
//
//  Created by Codex.
//

import Foundation

/// Loads and saves Codable values as JSON on disk.
struct JSONStore<T: Codable> {
    let fileURL: URL
    let defaultValue: T

    private let encoder: JSONEncoder
    private let decoder: JSONDecoder

    init(fileURL: URL, defaultValue: T) {
        self.fileURL = fileURL
        self.defaultValue = defaultValue
        self.encoder = JSONEncoder()
        self.decoder = JSONDecoder()
        self.encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        self.encoder.dateEncodingStrategy = .iso8601
        self.decoder.dateDecodingStrategy = .iso8601
    }

    // MARK: - Persistence
    func load() -> T {
        ensureDirectoryExists()
        guard FileManager.default.fileExists(atPath: fileURL.path) else {
            try? save(defaultValue)
            return defaultValue
        }
        guard let data = try? Data(contentsOf: fileURL) else { return defaultValue }
        return (try? decoder.decode(T.self, from: data)) ?? defaultValue
    }

    func save(_ value: T) throws {
        ensureDirectoryExists()
        let data = try encoder.encode(value)
        try data.write(to: fileURL, options: [.atomic])
    }

    private func ensureDirectoryExists() {
        let directory = fileURL.deletingLastPathComponent()
        guard !FileManager.default.fileExists(atPath: directory.path) else { return }
        try? FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true, attributes: nil)
    }
}
