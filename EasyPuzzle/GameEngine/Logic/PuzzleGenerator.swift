//
//  PuzzleGenerator.swift
//  EasyPuzzle
//
//  Created by Codex.
//

import Foundation
import CoreGraphics

/// Builds a deterministic puzzle layout and spawn positions from piece count.
enum PuzzleGenerator {
    private static let margin: CGFloat = 20
    private static let topReserved: CGFloat = 90
    private static let trayGap: CGFloat = 10
    private static let minimumTrayPieceSide: CGFloat = 34
    private static let fullTurn: CGFloat = .pi * 2
    private static let quarterTurn: CGFloat = .pi / 2

    // MARK: - Public
    static func makeDefinition(
        puzzleId: String,
        pieceCount: Int,
        sceneSize: CGSize,
        rotationMode: RotationMode = .off
    ) -> PuzzleDefinition {
        let safeSceneSize = CGSize(width: max(sceneSize.width, 1), height: max(sceneSize.height, 1))
        let playArea = makePlayArea(in: safeSceneSize)
        let grid = gridSize(for: pieceCount)
        let boardAspect = CGFloat(grid.columns) / CGFloat(max(grid.rows, 1))

        let boardMaxWidth = playArea.width * boardWidthScale(for: pieceCount)
        let boardMaxHeight = playArea.height * 0.78
        let proposedBoardSize = fittedBoardSize(
            maxWidth: boardMaxWidth,
            maxHeight: boardMaxHeight,
            aspectRatio: boardAspect
        )

        var boardSize = alignedBoardSize(
            proposed: proposedBoardSize,
            columns: grid.columns,
            rows: grid.rows
        )
        var boardFrame = makeBoardFrame(
            playArea: playArea,
            boardSize: boardSize,
            bottomTrayHeight: bottomTrayHeight(for: playArea.height)
        )
        var trays = makeTrays(playArea: playArea, boardFrame: boardFrame)

        var tileSize = CGSize(
            width: boardSize.width / CGFloat(grid.columns),
            height: boardSize.height / CGFloat(grid.rows)
        )

        // Keep shrinking board proportionally until tray capacity is enough.
        while totalCapacity(
            pieceSide: max(tileSize.width, tileSize.height),
            leftTray: trays.left,
            rightTray: trays.right,
            bottomTray: trays.bottom
        ) < pieceCount && max(tileSize.width, tileSize.height) > minimumTrayPieceSide {
            boardSize = alignedBoardSize(
                proposed: CGSize(width: boardSize.width * 0.92, height: boardSize.height * 0.92),
                columns: grid.columns,
                rows: grid.rows
            )
            boardFrame = makeBoardFrame(
                playArea: playArea,
                boardSize: boardSize,
                bottomTrayHeight: bottomTrayHeight(for: playArea.height)
            )
            trays = makeTrays(playArea: playArea, boardFrame: boardFrame)
            tileSize = CGSize(
                width: boardSize.width / CGFloat(grid.columns),
                height: boardSize.height / CGFloat(grid.rows)
            )
        }

        let startPositions = startPositions(
            count: pieceCount,
            pieceSide: max(tileSize.width, tileSize.height),
            leftTray: trays.left,
            rightTray: trays.right,
            bottomTray: trays.bottom,
            fallback: boardFrame.insetBy(dx: -margin * 0.5, dy: -margin * 0.5)
        )

        let puzzleSeed = deterministicSeed(puzzleId: puzzleId, pieceCount: pieceCount)
        let edges = buildEdgeMatrix(rows: grid.rows, columns: grid.columns, seed: puzzleSeed)
        var rotationRng = SeededGenerator(seed: puzzleSeed ^ 0xA5A5_A5A5_A5A5_A5A5)

        var pieces: [PuzzlePieceDefinition] = []
        pieces.reserveCapacity(pieceCount)

        for index in 0..<pieceCount {
            let row = index / grid.columns
            let column = index % grid.columns

            // Scene coordinates are bottom-left based; row=0 is top row.
            let targetFrame = CGRect(
                x: boardFrame.minX + CGFloat(column) * tileSize.width,
                y: boardFrame.maxY - CGFloat(row + 1) * tileSize.height,
                width: tileSize.width,
                height: tileSize.height
            )

            // Image coordinates for cropping are top-left based; row=0 maps to top strip.
            let normalizedCropRect = CGRect(
                x: CGFloat(column) / CGFloat(grid.columns),
                y: CGFloat(row) / CGFloat(grid.rows),
                width: 1.0 / CGFloat(grid.columns),
                height: 1.0 / CGFloat(grid.rows)
            )

            let edge = edges[index]
            let initialRotation = makeInitialRotation(mode: rotationMode, rng: &rotationRng)
            pieces.append(
                PuzzlePieceDefinition(
                    id: "\(puzzleId)-\(index)",
                    index: index,
                    row: row,
                    col: column,
                    rows: grid.rows,
                    cols: grid.columns,
                    topEdge: edge.top,
                    rightEdge: edge.right,
                    bottomEdge: edge.bottom,
                    leftEdge: edge.left,
                    seed: Int(truncatingIfNeeded: puzzleSeed),
                    targetFrame: targetFrame,
                    initialPosition: startPositions[index],
                    initialRotation: initialRotation,
                    correctRotation: 0,
                    normalizedCropRect: normalizedCropRect
                )
            )
        }

        return PuzzleDefinition(
            puzzleId: puzzleId,
            pieceCount: pieceCount,
            boardSize: boardSize,
            pieces: pieces
        )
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

    private static func alignedBoardSize(proposed: CGSize, columns: Int, rows: Int) -> CGSize {
        let cols = CGFloat(max(columns, 1))
        let rs = CGFloat(max(rows, 1))

        let alignedWidth = floor(max(proposed.width, cols) / cols) * cols
        let alignedHeight = floor(max(proposed.height, rs) / rs) * rs

        return CGSize(width: max(alignedWidth, cols), height: max(alignedHeight, rs))
    }

    private static func boardWidthScale(for pieceCount: Int) -> CGFloat {
        switch pieceCount {
        case ...6:
            return 0.58
        case 7...9:
            return 0.56
        default:
            return 0.52
        }
    }

    private static func bottomTrayHeight(for sceneHeight: CGFloat) -> CGFloat {
        max(96, sceneHeight * 0.14)
    }

    private static func fittedBoardSize(maxWidth: CGFloat, maxHeight: CGFloat, aspectRatio: CGFloat) -> CGSize {
        guard maxWidth > 0, maxHeight > 0, aspectRatio > 0 else {
            return CGSize(width: 1, height: 1)
        }

        let constrainedByWidth = maxWidth / maxHeight <= aspectRatio
        if constrainedByWidth {
            return CGSize(width: maxWidth, height: maxWidth / aspectRatio)
        }

        return CGSize(width: maxHeight * aspectRatio, height: maxHeight)
    }

    private static func makePlayArea(in sceneSize: CGSize) -> CGRect {
        let width = max(1, sceneSize.width - margin * 2)
        let height = max(1, sceneSize.height - margin * 2 - topReserved)
        return CGRect(x: margin, y: margin, width: width, height: height)
    }

    private static func makeBoardFrame(playArea: CGRect, boardSize: CGSize, bottomTrayHeight: CGFloat) -> CGRect {
        let boardZoneMinY = playArea.minY + bottomTrayHeight + trayGap
        let boardZoneMaxY = max(boardZoneMinY, playArea.maxY)
        let boardZone = CGRect(
            x: playArea.minX,
            y: boardZoneMinY,
            width: max(1, playArea.width),
            height: max(1, boardZoneMaxY - boardZoneMinY)
        )

        let origin = CGPoint(
            x: round(playArea.midX - boardSize.width * 0.5),
            y: round(boardZone.midY - boardSize.height * 0.5)
        )

        return CGRect(origin: origin, size: boardSize)
    }

    private static func makeTrays(playArea: CGRect, boardFrame: CGRect) -> (left: CGRect, right: CGRect, bottom: CGRect) {
        let bottomHeight = bottomTrayHeight(for: playArea.height)
        let bottom = CGRect(
            x: playArea.minX,
            y: playArea.minY,
            width: max(1, playArea.width),
            height: max(1, bottomHeight)
        )

        let sideY = bottom.maxY + trayGap
        let sideHeight = max(1, playArea.maxY - sideY)
        let left = CGRect(
            x: playArea.minX,
            y: sideY,
            width: max(0, boardFrame.minX - playArea.minX - trayGap),
            height: sideHeight
        )
        let right = CGRect(
            x: boardFrame.maxX + trayGap,
            y: sideY,
            width: max(0, playArea.maxX - (boardFrame.maxX + trayGap)),
            height: sideHeight
        )

        return (left: left, right: right, bottom: bottom)
    }

    // MARK: - Edges
    private struct PieceEdges {
        var top: PuzzlePieceDefinition.EdgeType = .flat
        var right: PuzzlePieceDefinition.EdgeType = .flat
        var bottom: PuzzlePieceDefinition.EdgeType = .flat
        var left: PuzzlePieceDefinition.EdgeType = .flat
    }

    private static func buildEdgeMatrix(rows: Int, columns: Int, seed: UInt64) -> [PieceEdges] {
        var rng = SeededGenerator(seed: seed)
        let count = rows * columns
        var matrix = Array(repeating: PieceEdges(), count: count)

        for row in 0..<rows {
            for col in 0..<columns {
                let index = row * columns + col

                if col < columns - 1 {
                    let rightIndex = row * columns + (col + 1)
                    let edge: PuzzlePieceDefinition.EdgeType = rng.nextBool() ? .out : .`in`
                    matrix[index].right = edge
                    matrix[rightIndex].left = complement(of: edge)
                }

                if row < rows - 1 {
                    let bottomIndex = (row + 1) * columns + col
                    let edge: PuzzlePieceDefinition.EdgeType = rng.nextBool() ? .out : .`in`
                    matrix[index].bottom = edge
                    matrix[bottomIndex].top = complement(of: edge)
                }
            }
        }

        return matrix
    }

    private static func complement(of edge: PuzzlePieceDefinition.EdgeType) -> PuzzlePieceDefinition.EdgeType {
        switch edge {
        case .flat:
            return .flat
        case .`in`:
            return .out
        case .out:
            return .`in`
        }
    }

    private static func makeInitialRotation(mode: RotationMode, rng: inout SeededGenerator) -> CGFloat {
        switch mode {
        case .off:
            return 0
        case .tap90:
            return quarterTurn * CGFloat(rng.nextInt(upperBound: 4))
        case .free:
            return fullTurn * rng.nextUnitInterval()
        }
    }

    // MARK: - Deterministic RNG
    private struct SeededGenerator {
        private var state: UInt64

        init(seed: UInt64) {
            state = seed == 0 ? 0x9E3779B97F4A7C15 : seed
        }

        mutating func nextBool() -> Bool {
            (nextUInt64() & 1) == 0
        }

        mutating func nextInt(upperBound: Int) -> Int {
            guard upperBound > 0 else { return 0 }
            return Int(nextUInt64() % UInt64(upperBound))
        }

        mutating func nextUnitInterval() -> CGFloat {
            CGFloat(Double(nextUInt64()) / Double(UInt64.max))
        }

        mutating func nextUInt64() -> UInt64 {
            state = state &* 6364136223846793005 &+ 1442695040888963407
            return state
        }
    }

    private static func deterministicSeed(puzzleId: String, pieceCount: Int) -> UInt64 {
        let text = "\(puzzleId)|\(pieceCount)"
        var hash: UInt64 = 1469598103934665603
        for byte in text.utf8 {
            hash ^= UInt64(byte)
            hash &*= 1099511628211
        }
        return hash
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
