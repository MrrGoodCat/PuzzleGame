//
//  PuzzleRepository.swift
//  EasyPuzzle
//
//  Created by Codex.
//

import Foundation
import Combine
import UIKit

/// Coordinates access to puzzle metadata and image persistence.
final class PuzzleRepository: ObservableObject {
    @Published private(set) var allPuzzles: [PuzzleImage]

    private let store: ImagesMetadataStore
    private let imageStore: FileImageStore

    // MARK: - Init
    init(store: ImagesMetadataStore, imageStore: FileImageStore = FileImageStore()) {
        self.store = store
        self.imageStore = imageStore

        let loaded = store.load()
        if loaded.isEmpty {
            let seeded = PuzzleRepository.seededPuzzles()
            self.allPuzzles = seeded
            persist(seeded)
        } else {
            self.allPuzzles = loaded
        }
    }

    // MARK: - Query
    func getPuzzles(pieceCount: Int) -> [PuzzleImage] {
        allPuzzles
            .filter { $0.levelPieceCount == pieceCount }
            .sorted(by: { $0.createdAt > $1.createdAt })
    }

    func loadImageData(fileName: String) -> Data? {
        imageStore.load(fileName: fileName)
    }

    func previewImage(for puzzle: PuzzleImage) -> UIImage? {
        if let fileName = puzzle.userFileName,
           let data = imageStore.load(fileName: fileName),
           let image = UIImage(data: data) {
            return image
        }

        if let bundledName = puzzle.bundledResourceName,
           let image = UIImage(named: bundledName) {
            return image
        }

        return nil
    }

    func loadGameImage(for puzzle: PuzzleImage) -> UIImage {
        if let preview = previewImage(for: puzzle) {
            return preview
        }
        return makeFallbackImage(symbolName: puzzle.systemImageName ?? "photo", title: puzzle.title)
    }

    // MARK: - Commands
    @discardableResult
    func addUserPuzzle(imageData: Data, title: String, pieceCount: Int) throws -> PuzzleImage {
        let fileName = try imageStore.save(imageData: imageData)
        let puzzle = PuzzleImage(
            title: title,
            source: .user,
            levelPieceCount: pieceCount,
            userFileName: fileName,
            systemImageName: "photo"
        )

        var updated = allPuzzles
        updated.append(puzzle)
        allPuzzles = updated
        try store.save(updated)
        return puzzle
    }

    func deleteUserPuzzle(id: String) throws {
        var images = store.load()
        guard let index = images.firstIndex(where: { $0.id == id }) else { return }

        let puzzle = images[index]
        guard puzzle.source == .user else { return }

        if let fileName = puzzle.userFileName, !fileName.isEmpty {
            imageStore.delete(fileName: fileName)
        }

        images.remove(at: index)
        try store.save(images)
        allPuzzles = images
    }

    // MARK: - Seeding
    private static func seededPuzzles() -> [PuzzleImage] {
        let titles = [
            "Sunny Farm",
            "Star Rocket",
            "Ocean Buddies",
            "Jungle Trek",
            "City Ride",
            "Magic Castle"
        ]
        let symbols = [
            "sun.max.fill",
            "sparkles",
            "tortoise.fill",
            "leaf.fill",
            "car.fill",
            "crown.fill"
        ]

        var puzzles: [PuzzleImage] = []
        for level in PuzzleLevel.allLevels {
            for index in titles.indices {
                let resourceName = "bundled_\(index + 1)"
                puzzles.append(
                    PuzzleImage(
                        title: titles[index],
                        source: .bundled,
                        levelPieceCount: level.pieceCount,
                        bundledResourceName: resourceName,
                        systemImageName: symbols[index]
                    )
                )
            }
        }
        return puzzles
    }

    private func persist(_ puzzles: [PuzzleImage]) {
        do {
            try store.save(puzzles)
        } catch {
            print("Failed to save puzzle metadata: \(error)")
        }
    }

    private func makeFallbackImage(symbolName: String, title: String) -> UIImage {
        let size = CGSize(width: 1200, height: 900)
        let renderer = UIGraphicsImageRenderer(size: size)
        return renderer.image { context in
            let colors = [
                UIColor(red: 0.13, green: 0.61, blue: 0.86, alpha: 1),
                UIColor(red: 0.18, green: 0.78, blue: 0.62, alpha: 1)
            ]
            let cgColors = colors.map { $0.cgColor } as CFArray
            let space = CGColorSpaceCreateDeviceRGB()
            if let gradient = CGGradient(colorsSpace: space, colors: cgColors, locations: [0, 1]) {
                context.cgContext.drawLinearGradient(gradient, start: CGPoint(x: 0, y: 0), end: CGPoint(x: size.width, y: size.height), options: [])
            }

            if let symbol = UIImage(systemName: symbolName)?.withTintColor(.white, renderingMode: .alwaysOriginal) {
                let symbolSize = CGSize(width: 260, height: 260)
                let origin = CGPoint(x: (size.width - symbolSize.width) / 2, y: (size.height - symbolSize.height) / 2 - 40)
                symbol.draw(in: CGRect(origin: origin, size: symbolSize))
            }

            let paragraph = NSMutableParagraphStyle()
            paragraph.alignment = .center
            let attributes: [NSAttributedString.Key: Any] = [
                .font: UIFont.boldSystemFont(ofSize: 72),
                .foregroundColor: UIColor.white,
                .paragraphStyle: paragraph
            ]
            let titleRect = CGRect(x: 40, y: size.height - 190, width: size.width - 80, height: 120)
            NSString(string: title).draw(in: titleRect, withAttributes: attributes)
        }
    }
}
