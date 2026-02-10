//
//  BoardNode.swift
//  EasyPuzzle
//
//  Created by Codex.
//

import SpriteKit
import CoreGraphics

/// Draws board frame and jigsaw slot outlines.
final class BoardNode: SKNode {
    private var slotNodes: [String: SKShapeNode] = [:]
    private let hintsEnabled: Bool
    private let baseSlotLineWidth: CGFloat = 1.4

    // MARK: - Init
    init(boardFrame: CGRect, pieceDefinitions: [PuzzlePieceDefinition], hintsEnabled: Bool) {
        self.hintsEnabled = hintsEnabled
        super.init()

        zPosition = 1
        // BoardNode local space origin is board bottom-left.
        position = boardFrame.origin

        let boardSize = boardFrame.size
        let borderLineWidth: CGFloat = 4
        let borderRect = CGRect(origin: .zero, size: boardSize)
            .insetBy(dx: borderLineWidth / 2, dy: borderLineWidth / 2)

        let borderPath = CGPath(
            roundedRect: borderRect,
            cornerWidth: min(16, min(borderRect.width, borderRect.height) * 0.08),
            cornerHeight: min(16, min(borderRect.width, borderRect.height) * 0.08),
            transform: nil
        )

        let boardShape = SKShapeNode(path: borderPath)
        boardShape.strokeColor = SKColor.white.withAlphaComponent(0.9)
        boardShape.lineWidth = borderLineWidth
        boardShape.fillColor = SKColor.black.withAlphaComponent(0.08)
        boardShape.zPosition = 1
        addChild(boardShape)

        for piece in pieceDefinitions {
            let tileRect = CGRect(
                x: piece.targetFrame.minX - boardFrame.minX,
                y: piece.targetFrame.minY - boardFrame.minY,
                width: piece.targetFrame.width,
                height: piece.targetFrame.height
            )
            let boardLocalPath = JigsawPathFactory.makePath(pieceDef: piece, tileRect: tileRect)

            let slot = SKShapeNode(path: boardLocalPath)
            slot.strokeColor = SKColor.black.withAlphaComponent(0.22)
            slot.lineWidth = baseSlotLineWidth
            slot.fillColor = SKColor.white.withAlphaComponent(0.02)
            slot.zPosition = 2
            addChild(slot)

            slotNodes[piece.id] = slot
        }
    }

    required init?(coder aDecoder: NSCoder) {
        nil
    }

    // MARK: - Highlight
    func highlightSlot(pieceId: String?, pulse: Bool = false) {
        for slot in slotNodes.values {
            slot.removeAction(forKey: "hint-pulse")
            slot.strokeColor = SKColor.black.withAlphaComponent(0.22)
            slot.lineWidth = baseSlotLineWidth
            slot.alpha = 1.0
        }

        guard hintsEnabled, let pieceId, let slot = slotNodes[pieceId] else { return }

        slot.strokeColor = SKColor.cyan.withAlphaComponent(0.44)
        slot.lineWidth = 2.0

        if pulse {
            let fadeOut = SKAction.fadeAlpha(to: 0.35, duration: 0.35)
            let fadeIn = SKAction.fadeAlpha(to: 1.0, duration: 0.35)
            let pulseAction = SKAction.sequence([fadeOut, fadeIn])
            slot.run(SKAction.repeat(pulseAction, count: 2), withKey: "hint-pulse")
        }
    }
}
