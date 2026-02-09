//
//  PuzzleGenerator.swift
//  EasyPuzzle
//
//  Created by Codex.
//

import Foundation
import CoreGraphics

/// Builds a grid puzzle layout and tray spawn positions from piece count.
enum PuzzleGenerator {
    private static let margin: CGFloat = 20
    private static let trayGap: CGFloat = 10

    // MARK: - Public
    static func makeDefinition(puzzleId: String, pieceCount: Int, sceneSize: CGSize) -> PuzzleDefinition {
        let safeSceneSize = CGSize(width: max(sceneSize.width, 1), height: max(sceneSize.height, 1))
        let grid = gridSize(for: pieceCount)

        let sideTrayWidth = max(120, safeSceneSize.width * 0.16)
        let bottomTrayHeight = max(140, safeSceneSize.height * 0.18)

        var boardArea = CGRect(
            x: sideTrayWidth + margin,
            y: bottomTrayHeight + margin,
            width: safeSceneSize.width - (sideTrayWidth * 2) - (margin * 2),
            height: safeSceneSize.height - bottomTrayHeight - (margin * 2)
        )

        if boardArea.width <= 0 || boardArea.height <= 0 {
            boardArea = CGRect(x: margin, y: margin * 2, width: safeSceneSize.width - margin * 2, height: safeSceneSize.height - margin * 3)
        }

        let leftTray = CGRect(
            x: margin,
            y: bottomTrayHeight + margin,
            width: sideTrayWidth - margin,
            height: safeSceneSize.height - bottomTrayHeight - margin * 2
        )
        let rightTray = CGRect(
            x: safeSceneSize.width - sideTrayWidth,
            y: bottomTrayHeight + margin,
            width: sideTrayWidth - margin,
            height: safeSceneSize.height - bottomTrayHeight - margin * 2
        )
        let bottomTray = CGRect(
            x: sideTrayWidth + margin,
            y: margin,
            width: safeSceneSize.width - (sideTrayWidth * 2) - (margin * 2),
            height: bottomTrayHeight - margin
        )

        let maxPieceSide = min(boardArea.width / CGFloat(grid.columns), boardArea.height / CGFloat(grid.rows))
        var pieceSide = maxPieceSide
        while totalCapacity(pieceSide: pieceSide, leftTray: leftTray, rightTray: rightTray, bottomTray: bottomTray) < pieceCount && pieceSide > 34 {
            pieceSide *= 0.92
        }
        pieceSide = floor(pieceSide)

        let boardSize = CGSize(width: pieceSide * CGFloat(grid.columns), height: pieceSide * CGFloat(grid.rows))
        let boardFrame = CGRect(
            x: boardArea.midX - boardSize.width / 2,
            y: boardArea.midY - boardSize.height / 2,
            width: boardSize.width,
            height: boardSize.height
        )

        let startPositions = startPositions(
            count: pieceCount,
            pieceSide: pieceSide,
            leftTray: leftTray,
            rightTray: rightTray,
            bottomTray: bottomTray,
            fallback: boardArea
        )

        var pieces: [PuzzlePieceDefinition] = []
        pieces.reserveCapacity(pieceCount)

        for index in 0..<pieceCount {
            let row = index / grid.columns
            let column = index % grid.columns
            let targetFrame = CGRect(
                x: boardFrame.minX + CGFloat(column) * pieceSide,
                y: boardFrame.maxY - CGFloat(row + 1) * pieceSide,
                width: pieceSide,
                height: pieceSide
            )

            let normalizedCropRect = CGRect(
                x: CGFloat(column) / CGFloat(grid.columns),
                y: CGFloat(row) / CGFloat(grid.rows),
                width: 1.0 / CGFloat(grid.columns),
                height: 1.0 / CGFloat(grid.rows)
            )

            pieces.append(
                PuzzlePieceDefinition(
                    id: "\(puzzleId)-\(index)",
                    index: index,
                    targetFrame: targetFrame,
                    initialPosition: startPositions[index],
                    initialRotation: 0,
                    correctRotation: 0,
                    normalizedCropRect: normalizedCropRect
                )
            )
        }

        return PuzzleDefinition(puzzleId: puzzleId, pieceCount: pieceCount, boardSize: boardSize, pieces: pieces)
    }

    // MARK: - Grid
    private static func gridSize(for pieceCount: Int) -> (columns: Int, rows: Int) {
        switch pieceCount {
        case 4: return (2, 2)
        case 6: return (3, 2)
        case 9: return (3, 3)
        case 12: return (4, 3)
        case 16: return (4, 4)
        case 20: return (5, 4)
        default:
            let columns = max(2, Int(round(sqrt(Double(pieceCount)))))
            let rows = max(2, Int(ceil(Double(pieceCount) / Double(columns))))
            return (columns, rows)
        }
    }

    // MARK: - Trays
    private static func totalCapacity(pieceSide: CGFloat, leftTray: CGRect, rightTray: CGRect, bottomTray: CGRect) -> Int {
        trayCenters(in: leftTray, pieceSide: pieceSide).count
        + trayCenters(in: rightTray, pieceSide: pieceSide).count
        + trayCenters(in: bottomTray, pieceSide: pieceSide).count
    }

    private static func startPositions(
        count: Int,
        pieceSide: CGFloat,
        leftTray: CGRect,
        rightTray: CGRect,
        bottomTray: CGRect,
        fallback: CGRect
    ) -> [CGPoint] {
        var left = trayCenters(in: leftTray, pieceSide: pieceSide)
        var right = trayCenters(in: rightTray, pieceSide: pieceSide)
        var bottom = trayCenters(in: bottomTray, pieceSide: pieceSide)

        var merged: [CGPoint] = []
        while merged.count < count {
            let previousCount = merged.count

            if let center = left.first {
                merged.append(center)
                left.removeFirst()
                if merged.count == count { break }
            }
            if let center = right.first {
                merged.append(center)
                right.removeFirst()
                if merged.count == count { break }
            }
            if let center = bottom.first {
                merged.append(center)
                bottom.removeFirst()
                if merged.count == count { break }
            }

            if merged.count == previousCount {
                break
            }
        }

        if merged.count < count {
            let stillNeeded = count - merged.count
            merged.append(contentsOf: fallbackCenters(in: fallback, pieceSide: pieceSide, count: stillNeeded))
        }

        return Array(merged.prefix(count))
    }

    private static func trayCenters(in rect: CGRect, pieceSide: CGFloat) -> [CGPoint] {
        guard rect.width >= pieceSide, rect.height >= pieceSide else { return [] }

        let step = pieceSide + trayGap
        let columns = Int(floor((rect.width - pieceSide) / step)) + 1
        let rows = Int(floor((rect.height - pieceSide) / step)) + 1

        guard columns > 0, rows > 0 else { return [] }

        let usedWidth = CGFloat(columns - 1) * step + pieceSide
        let usedHeight = CGFloat(rows - 1) * step + pieceSide
        let startX = rect.minX + (rect.width - usedWidth) / 2 + pieceSide / 2
        let startY = rect.maxY - (rect.height - usedHeight) / 2 - pieceSide / 2

        var centers: [CGPoint] = []
        centers.reserveCapacity(columns * rows)

        for row in 0..<rows {
            for column in 0..<columns {
                centers.append(
                    CGPoint(
                        x: startX + CGFloat(column) * step,
                        y: startY - CGFloat(row) * step
                    )
                )
            }
        }

        return centers
    }

    private static func fallbackCenters(in rect: CGRect, pieceSide: CGFloat, count: Int) -> [CGPoint] {
        guard count > 0 else { return [] }
        var centers: [CGPoint] = []
        centers.reserveCapacity(count)

        let stepX = max(pieceSide * 0.35, 14)
        let stepY = max(pieceSide * 0.3, 12)
        let startX = rect.midX - (CGFloat(count - 1) * stepX / 2)
        let y = rect.midY - pieceSide * 0.1

        for index in 0..<count {
            centers.append(CGPoint(x: startX + CGFloat(index) * stepX, y: y + CGFloat(index % 2) * stepY))
        }

        return centers
    }
}
