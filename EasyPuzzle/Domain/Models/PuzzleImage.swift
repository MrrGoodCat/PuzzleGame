//
//  PuzzleImage.swift
//  EasyPuzzle
//
//  Created by Codex.
//

import Foundation

/// Metadata for a puzzle image.
struct PuzzleImage: Codable, Identifiable, Hashable {
    enum Source: String, Codable {
        case bundled
        case user
    }

    let id: String
    var title: String
    var source: Source
    var levelPieceCount: Int
    var createdAt: Date
    var bundledResourceName: String?
    var userFileName: String?
    var thumbnailFileName: String?
    var systemImageName: String?
    var isCompleted: Bool?

    // MARK: - Init
    init(
        id: String = UUID().uuidString,
        title: String,
        source: Source,
        levelPieceCount: Int,
        createdAt: Date = Date(),
        bundledResourceName: String? = nil,
        userFileName: String? = nil,
        thumbnailFileName: String? = nil,
        systemImageName: String? = nil,
        isCompleted: Bool? = nil
    ) {
        self.id = id
        self.title = title
        self.source = source
        self.levelPieceCount = levelPieceCount
        self.createdAt = createdAt
        self.bundledResourceName = bundledResourceName
        self.userFileName = userFileName
        self.thumbnailFileName = thumbnailFileName
        self.systemImageName = systemImageName
        self.isCompleted = isCompleted
    }
}
