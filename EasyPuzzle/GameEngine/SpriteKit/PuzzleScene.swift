//
//  PuzzleScene.swift
//  EasyPuzzle
//
//  Created by Codex.
//

import SpriteKit
import UIKit

/// Interactive SpriteKit scene for grid-based puzzle gameplay.
final class PuzzleScene: SKScene {
    var onPuzzleCompleted: (() -> Void)?
    var onPiecePlaced: ((Int) -> Void)?

    private var definition: PuzzleDefinition?
    private var sourceImage: UIImage?
    private var boardNode: BoardNode?
    private var piecesById: [String: PieceNode] = [:]

    private var selectedPiece: PieceNode?
    private var touchOffset: CGPoint = .zero
    private var dragZCounter: CGFloat = 100
    private var didCompletePuzzle = false

    private let waitingLabel = SKLabelNode(text: "Preparing puzzle...")

    // MARK: - Configuration
    func configure(definition: PuzzleDefinition, sourceImage: UIImage) {
        self.definition = definition
        self.sourceImage = sourceImage
        didCompletePuzzle = false
        if view != nil {
            buildPuzzle()
        }
    }

    func configure(definition: PuzzleDefinition) {
        self.definition = definition
        didCompletePuzzle = false
        if view != nil {
            buildPuzzle()
        }
    }

    // MARK: - Scene Lifecycle
    override func didMove(to view: SKView) {
        super.didMove(to: view)
        backgroundColor = SKColor(red: 0.11, green: 0.45, blue: 0.63, alpha: 1)
        buildPuzzle()
    }

    override func didChangeSize(_ oldSize: CGSize) {
        super.didChangeSize(oldSize)
        if definition != nil {
            buildPuzzle()
        }
    }

    // MARK: - Touches
    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let touch = touches.first else { return }
        let location = touch.location(in: self)
        guard let piece = topMostMovablePiece(at: location) else { return }

        selectedPiece = piece
        touchOffset = CGPoint(x: piece.position.x - location.x, y: piece.position.y - location.y)
        dragZCounter += 1
        piece.zPosition = dragZCounter
        piece.setHighlighted(true)
    }

    override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let touch = touches.first, let piece = selectedPiece else { return }
        let location = touch.location(in: self)
        piece.position = CGPoint(x: location.x + touchOffset.x, y: location.y + touchOffset.y)
    }

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
        finishDragging()
    }

    override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) {
        finishDragging()
    }

    // MARK: - Build
    private func buildPuzzle() {
        removeAllChildren()
        piecesById.removeAll()
        selectedPiece = nil

        guard let definition else {
            showWaitingState()
            return
        }

        let slotFrames = definition.pieces.map { $0.targetFrame }
        let boardFrame = slotFrames.reduce(into: CGRect.null) { partial, frame in
            partial = partial.union(frame)
        }

        let board = BoardNode(boardFrame: boardFrame, slotFrames: slotFrames)
        boardNode = board
        addChild(board)

        for pieceDefinition in definition.pieces {
            let texture: SKTexture
            if let sourceImage {
                texture = PieceTextureFactory.texture(from: sourceImage, normalizedCropRect: pieceDefinition.normalizedCropRect)
            } else {
                texture = PieceTextureFactory.fallbackTexture()
            }

            let piece = PieceNode(definition: pieceDefinition, texture: texture)
            piecesById[pieceDefinition.id] = piece
            addChild(piece)
        }
    }

    private func showWaitingState() {
        waitingLabel.fontName = "AvenirNext-DemiBold"
        waitingLabel.fontSize = 26
        waitingLabel.fontColor = SKColor.white
        waitingLabel.verticalAlignmentMode = .center
        waitingLabel.position = CGPoint(x: size.width / 2, y: size.height / 2)
        addChild(waitingLabel)
    }

    // MARK: - Drag End
    private func finishDragging() {
        guard let piece = selectedPiece, let definition else { return }
        selectedPiece = nil

        let shouldSnap = distance(piece.position, piece.targetCenter) <= snapDistance(for: definition.pieceCount)
        if shouldSnap {
            lock(piece: piece, totalPieceCount: definition.pieceCount)
        } else {
            animate(piece: piece, to: piece.homePosition, duration: 0.18)
            piece.setHighlighted(false)
        }
    }

    private func lock(piece: PieceNode, totalPieceCount: Int) {
        guard !piece.isLocked else { return }

        piece.lockInPlace()
        animate(piece: piece, to: piece.targetCenter, duration: 0.16)

        let lockedCount = piecesById.values.filter { $0.isLocked }.count
        onPiecePlaced?(lockedCount)

        guard lockedCount == totalPieceCount, !didCompletePuzzle else { return }
        didCompletePuzzle = true
        run(SKAction.wait(forDuration: 0.1)) { [weak self] in
            self?.onPuzzleCompleted?()
        }
    }

    private func animate(piece: PieceNode, to target: CGPoint, duration: TimeInterval) {
        piece.removeAction(forKey: "move")
        let move = SKAction.move(to: target, duration: duration)
        move.timingMode = .easeOut
        piece.run(move, withKey: "move")
    }

    // MARK: - Helpers
    private func topMostMovablePiece(at location: CGPoint) -> PieceNode? {
        piecesById.values
            .filter { !$0.isLocked && $0.contains(location) }
            .max(by: { $0.zPosition < $1.zPosition })
    }

    private func snapDistance(for pieceCount: Int) -> CGFloat {
        switch pieceCount {
        case 4, 6: return 60
        case 9, 12: return 45
        case 16, 20: return 35
        default: return 40
        }
    }

    private func distance(_ lhs: CGPoint, _ rhs: CGPoint) -> CGFloat {
        let dx = lhs.x - rhs.x
        let dy = lhs.y - rhs.y
        return sqrt(dx * dx + dy * dy)
    }
}
