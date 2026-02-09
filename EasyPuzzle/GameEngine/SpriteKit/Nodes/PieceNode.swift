//
//  PieceNode.swift
//  EasyPuzzle
//
//  Created by Codex.
//

import SpriteKit

/// Movable textured rectangular puzzle piece node.
final class PieceNode: SKSpriteNode {
    let pieceId: String
    let index: Int
    let targetFrame: CGRect
    let homePosition: CGPoint

    private(set) var isLocked = false

    var targetCenter: CGPoint {
        CGPoint(x: targetFrame.midX, y: targetFrame.midY)
    }

    // MARK: - Init
    init(definition: PuzzlePieceDefinition, texture: SKTexture) {
        self.pieceId = definition.id
        self.index = definition.index
        self.targetFrame = definition.targetFrame
        self.homePosition = definition.initialPosition

        super.init(texture: texture, color: .clear, size: definition.targetFrame.size)

        name = "piece-\(pieceId)"
        position = definition.initialPosition
        zPosition = 20
        isUserInteractionEnabled = false

        let shadow = SKShapeNode(rectOf: size, cornerRadius: 6)
        shadow.fillColor = .clear
        shadow.strokeColor = SKColor.black.withAlphaComponent(0.25)
        shadow.lineWidth = 6
        shadow.zPosition = 1
        addChild(shadow)

        let border = SKShapeNode(rectOf: size, cornerRadius: 6)
        border.strokeColor = SKColor.white.withAlphaComponent(0.85)
        border.lineWidth = 2
        border.fillColor = .clear
        border.zPosition = 2
        addChild(border)
    }

    required init?(coder aDecoder: NSCoder) {
        nil
    }

    // MARK: - State
    func setHighlighted(_ highlighted: Bool) {
        let scale: CGFloat = highlighted ? 1.06 : 1.0
        setScale(scale)
    }

    func lockInPlace() {
        isLocked = true
        zPosition = 10
        setHighlighted(false)
    }
}
