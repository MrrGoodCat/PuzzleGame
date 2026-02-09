//
//  AppFileManager.swift
//  EasyPuzzle
//
//  Created by Codex.
//

import Foundation

/// Resolves app-specific file URLs.
enum AppFileManager {
    private static let appFolderName = "EasyPuzzle"

    // MARK: - Directories
    static var appSupportDirectory: URL {
        let baseURL = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        let appURL = baseURL.appendingPathComponent(appFolderName, isDirectory: true)
        ensureDirectoryExists(at: appURL)
        return appURL
    }

    // MARK: - URLs
    static func fileURL(fileName: String) -> URL {
        appSupportDirectory.appendingPathComponent(fileName)
    }

    // MARK: - Helpers
    private static func ensureDirectoryExists(at url: URL) {
        guard !FileManager.default.fileExists(atPath: url.path) else { return }
        do {
            try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true, attributes: nil)
        } catch {
            print("Failed to create app support directory: \(error)")
        }
    }
}
