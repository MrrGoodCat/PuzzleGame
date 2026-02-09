//
//  PuzzleScene.swift
//  EasyPuzzle
//
//  Created by Codex.
//

import SpriteKit
import UIKit

/// Interactive SpriteKit scene for jigsaw-style puzzle gameplay.
final class PuzzleScene: SKScene {
    var onPuzzleCompleted: (() -> Void)?
    var onPiecePlaced: ((Int) -> Void)?

    private var definition: PuzzleDefinition?
    private var sourceImage: UIImage?
    private var hintsEnabled = true

    private var boardNode: BoardNode?
    private var piecesById: [String: PieceNode] = [:]

    private var selectedPiece: PieceNode?
    private var touchOffset: CGPoint = .zero
    private var dragZCounter: CGFloat = 100
    private var didCompletePuzzle = false

    private var dynamicSnapBonus: CGFloat = 0
    private var lastTouchedPieceId: String?
    private var delayedHighlightPieceId: String?
    private var isHoldingSelectedPiece = false

    private let delayedHighlightActionKey = "delayed-highlight"
    private let delayedHighlightDelay: TimeInterval = 6.0

    private let waitingLabel = SKLabelNode(text: "Preparing puzzle...")

    // MARK: - Configuration
    func configure(definition: PuzzleDefinition, sourceImage: UIImage, hintsEnabled: Bool) {
        self.definition = definition
        self.sourceImage = sourceImage
        self.hintsEnabled = hintsEnabled
        self.didCompletePuzzle = false
        self.dynamicSnapBonus = 0

        if view != nil {
            buildPuzzle()
        }
    }

    func configure(definition: PuzzleDefinition, sourceImage: UIImage) {
        configure(definition: definition, sourceImage: sourceImage, hintsEnabled: true)
    }

    func configure(definition: PuzzleDefinition) {
        self.definition = definition
        self.didCompletePuzzle = false
        self.dynamicSnapBonus = 0

        if view != nil {
            buildPuzzle()
        }
    }

    func flashHint() {
        guard hintsEnabled else { return }

        dynamicSnapBonus = 15
        if let piece = hintPiece() {
            lastTouchedPieceId = piece.pieceId
            boardNode?.highlightSlot(pieceId: piece.pieceId, pulse: true)
        }

        removeAction(forKey: "hint-bonus-reset")
        let seq = SKAction.sequence([
            SKAction.wait(forDuration: 1.2),
            SKAction.run { [weak self] in
                guard let self else { return }
                self.dynamicSnapBonus = 0
                if self.selectedPiece == nil {
                    self.boardNode?.highlightSlot(pieceId: nil)
                }
            }
        ])

        run(seq, withKey: "hint-bonus-reset")

        scheduleSoftHelpTimer()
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
        cancelDelayedHighlight(clearSlot: true)

        guard let piece = topMostMovablePiece(at: location) else {
            selectedPiece?.setHighlighted(false)
            selectedPiece = nil
            isHoldingSelectedPiece = false
            return
        }

        selectedPiece = piece
        lastTouchedPieceId = piece.pieceId
        isHoldingSelectedPiece = true

        touchOffset = CGPoint(x: piece.position.x - location.x, y: piece.position.y - location.y)
        dragZCounter += 1
        piece.zPosition = dragZCounter
        piece.setHighlighted(true)

        scheduleDelayedHighlight(for: piece)
    }

    override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let touch = touches.first, let piece = selectedPiece else { return }
        let location = touch.location(in: self)
        piece.position = CGPoint(x: location.x + touchOffset.x, y: location.y + touchOffset.y)
        isHoldingSelectedPiece = true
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
        boardNode = nil
        isHoldingSelectedPiece = false
        delayedHighlightPieceId = nil
        removeAction(forKey: delayedHighlightActionKey)

        guard let definition else {
            showWaitingState()
            return
        }

        // Target frames are already laid out inside PuzzleGenerator's reserved-top play area.
        let boardFrame = definition.pieces.map(\.targetFrame).reduce(into: CGRect.null) { result, frame in
            result = result.union(frame)
        }

        let board = BoardNode(boardFrame: boardFrame, pieceDefinitions: definition.pieces, hintsEnabled: hintsEnabled)
        boardNode = board
        addChild(board)

        // Pre-scale once to board size so all piece crops share one image coordinate system.
        let boardSourceImage = sourceImage ?? fallbackImage()
        let boardImageScaled = MaskedTextureFactory.makeBoardImageScaled(
            from: boardSourceImage,
            boardSize: boardFrame.size
        )

        for pieceDefinition in definition.pieces {
            let tileRect = CGRect(origin: .zero, size: pieceDefinition.targetFrame.size)
            let piecePath = JigsawPathFactory.makePath(pieceDef: pieceDefinition, tileRect: tileRect)

            let output: MaskedTextureFactory.Output
            if let boardImageScaled {
                output = MaskedTextureFactory.makeTexture(
                    fromBoardImage: boardImageScaled,
                    boardSize: boardFrame.size,
                    pieceDefinition: pieceDefinition,
                    piecePath: piecePath,
                    tileSize: tileRect.size,
                    bleedPixels: 8
                )
            } else {
                let fallbackTexture = PieceTextureFactory.fallbackTexture()
                output = MaskedTextureFactory.Output(
                    texture: fallbackTexture,
                    centerOffsetInNode: .zero
                )
            }

            let piece = PieceNode(
                pieceId: pieceDefinition.id,
                index: pieceDefinition.index,
                targetPosition: CGPoint(x: pieceDefinition.targetFrame.midX, y: pieceDefinition.targetFrame.midY),
                initialPosition: pieceDefinition.initialPosition,
                texture: output.texture,
                piecePath: piecePath,
                tileSize: tileRect.size,
                centerOffsetInNode: output.centerOffsetInNode
            )

            piecesById[pieceDefinition.id] = piece
            addChild(piece)
        }

        scheduleSoftHelpTimer()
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
        cancelDelayedHighlight(clearSlot: true)
        isHoldingSelectedPiece = false

        guard let piece = selectedPiece, let definition else { return }
        selectedPiece = nil

        let shouldSnap = distance(piece.currentTileCenter, piece.targetTileCenter) <= snapDistance(for: definition.pieceCount)
        if shouldSnap {
            lock(piece: piece, totalPieceCount: definition.pieceCount)
            return
        }

        animate(piece: piece, toNodePosition: piece.homeNodePosition, duration: 0.18)
        piece.setHighlighted(false)
    }

    private func lock(piece: PieceNode, totalPieceCount: Int) {
        guard !piece.isLocked else { return }

        piece.lockInPlace()
        animate(piece: piece, toNodePosition: piece.targetNodePosition, duration: 0.16)

        dynamicSnapBonus = 0
        boardNode?.highlightSlot(pieceId: nil)
        scheduleSoftHelpTimer()

        let lockedCount = piecesById.values.filter { $0.isLocked }.count
        onPiecePlaced?(lockedCount)

        guard lockedCount == totalPieceCount, !didCompletePuzzle else { return }
        didCompletePuzzle = true
        removeAction(forKey: "soft-help")
        run(SKAction.wait(forDuration: 0.1)) { [weak self] in
            self?.onPuzzleCompleted?()
        }
    }

    private func animate(piece: PieceNode, toNodePosition target: CGPoint, duration: TimeInterval) {
        piece.removeAction(forKey: "move")
        let move = SKAction.move(to: target, duration: duration)
        move.timingMode = .easeOut
        piece.run(move, withKey: "move")
    }

    private func scheduleDelayedHighlight(for piece: PieceNode) {
        cancelDelayedHighlight(clearSlot: true)
        guard hintsEnabled else { return }

        delayedHighlightPieceId = piece.pieceId
        let sequence = SKAction.sequence([
            SKAction.wait(forDuration: delayedHighlightDelay),
            SKAction.run { [weak self] in
                self?.activateDelayedHighlight(for: piece.pieceId)
            }
        ])
        run(sequence, withKey: delayedHighlightActionKey)
    }

    private func activateDelayedHighlight(for pieceId: String) {
        guard hintsEnabled else { return }
        guard isHoldingSelectedPiece else { return }
        guard delayedHighlightPieceId == pieceId else { return }
        guard let selectedPiece, selectedPiece.pieceId == pieceId, !selectedPiece.isLocked else { return }
        boardNode?.highlightSlot(pieceId: pieceId, pulse: true)
    }

    private func cancelDelayedHighlight(clearSlot: Bool) {
        removeAction(forKey: delayedHighlightActionKey)
        delayedHighlightPieceId = nil
        if clearSlot {
            boardNode?.highlightSlot(pieceId: nil)
        }
    }

    // MARK: - Hints
    private func scheduleSoftHelpTimer() {
        removeAction(forKey: "soft-help")
        guard hintsEnabled else { return }

        let seq = SKAction.sequence([
            SKAction.wait(forDuration: 10),
            SKAction.run { [weak self] in
                self?.activateSoftHelp()
            }
        ])

        run(seq, withKey: "soft-help")

    }

    private func activateSoftHelp() {
        guard hintsEnabled else { return }

        dynamicSnapBonus = 15
        if let piece = selectedPiece ?? hintPiece() {
            boardNode?.highlightSlot(pieceId: piece.pieceId, pulse: true)
            lastTouchedPieceId = piece.pieceId
        }
    }

    private func hintPiece() -> PieceNode? {
        if let selectedPiece, !selectedPiece.isLocked {
            return selectedPiece
        }

        if let lastTouchedPieceId,
           let piece = piecesById[lastTouchedPieceId],
           !piece.isLocked {
            return piece
        }

        return piecesById.values
            .filter { !$0.isLocked }
            .sorted(by: { $0.index < $1.index })
            .first
    }

    // MARK: - Helpers
    private func topMostMovablePiece(at location: CGPoint) -> PieceNode? {
        piecesById.values
            .filter { piece in
                guard !piece.isLocked else { return false }
                let pointInPiece = piece.convert(location, from: self)
                return piece.contains(pointInPiece)
            }
            .max(by: { $0.zPosition < $1.zPosition })
    }

    private func snapDistance(for pieceCount: Int) -> CGFloat {
        let base: CGFloat
        switch pieceCount {
        case 4, 6: base = 60
        case 9, 12: base = 45
        case 16, 20: base = 35
        default: base = 40
        }
        return base + dynamicSnapBonus
    }

    private func distance(_ lhs: CGPoint, _ rhs: CGPoint) -> CGFloat {
        let dx = lhs.x - rhs.x
        let dy = lhs.y - rhs.y
        return sqrt(dx * dx + dy * dy)
    }

    private func fallbackImage() -> UIImage {
        let size = CGSize(width: 900, height: 900)
        let renderer = UIGraphicsImageRenderer(size: size)
        return renderer.image { context in
            UIColor(red: 0.16, green: 0.6, blue: 0.85, alpha: 1).setFill()
            context.fill(CGRect(origin: .zero, size: size))
        }
    }
}
