//
//  BoardNode.swift
//  EasyPuzzle
//
//  Created by Codex.
//

import SpriteKit

/// Draws board frame and slot outlines.
final class BoardNode: SKNode {
    // MARK: - Init
    init(boardFrame: CGRect, slotFrames: [CGRect]) {
        super.init()
        zPosition = 1

        let boardShape = SKShapeNode(rect: boardFrame, cornerRadius: 16)
        boardShape.strokeColor = SKColor.white.withAlphaComponent(0.9)
        boardShape.lineWidth = 4
        boardShape.fillColor = SKColor.black.withAlphaComponent(0.08)
        addChild(boardShape)

        for frame in slotFrames {
            let slot = SKShapeNode(rect: frame)
            slot.strokeColor = SKColor.white.withAlphaComponent(0.45)
            slot.lineWidth = 2
            slot.fillColor = SKColor.white.withAlphaComponent(0.08)
            addChild(slot)
        }
    }

    required init?(coder aDecoder: NSCoder) {
        nil
    }
}
