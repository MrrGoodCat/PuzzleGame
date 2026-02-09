//
//  EasyPuzzleTests.swift
//  EasyPuzzleTests
//
//  Created by Олександр Вишневський on 09.02.2026.
//

import XCTest
@testable import EasyPuzzle

final class EasyPuzzleTests: XCTestCase {
    func testMarkCompletedAddsIdAndCount() {
        let repo = makeProgressRepository()

        repo.markCompleted(puzzleId: "puzzle-1", pieceCount: 4)

        XCTAssertTrue(repo.isCompleted(puzzleId: "puzzle-1", pieceCount: 4))
        XCTAssertEqual(repo.completionCount(pieceCount: 4), 1)
    }

    func testDuplicateCompletionDoesNotIncreaseCount() {
        let repo = makeProgressRepository()

        repo.markCompleted(puzzleId: "puzzle-1", pieceCount: 4)
        repo.markCompleted(puzzleId: "puzzle-1", pieceCount: 4)

        XCTAssertEqual(repo.completionCount(pieceCount: 4), 1)
    }

    func testNextLevelUnlocksAfterThreeCompletions() {
        let repo = makeProgressRepository()
        let levels = [4, 6, 9]

        XCTAssertFalse(repo.isLevelUnlocked(pieceCount: 6, levels: levels))

        repo.markCompleted(puzzleId: "puzzle-1", pieceCount: 4)
        repo.markCompleted(puzzleId: "puzzle-2", pieceCount: 4)
        repo.markCompleted(puzzleId: "puzzle-3", pieceCount: 4)

        XCTAssertTrue(repo.isLevelUnlocked(pieceCount: 6, levels: levels))
    }

    private func makeProgressRepository() -> ProgressRepository {
        let tempDir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString, isDirectory: true)
        try? FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        let storeURL = tempDir.appendingPathComponent("progress.json")
        return ProgressRepository(store: ProgressStore(fileURL: storeURL))
    }
}
