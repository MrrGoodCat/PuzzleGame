//
//  PieceNode.swift
//  EasyPuzzle
//
//  Created by Codex.
//

import SpriteKit
import CoreGraphics

/// Movable textured jigsaw piece with shape-based hit testing.
final class PieceNode: SKSpriteNode {
    let pieceId: String
    let index: Int
    let targetTileCenter: CGPoint
    let homeTileCenter: CGPoint

    private let centerOffsetInNode: CGPoint
    private let outlinePathInNode: CGPath

    private(set) var isLocked = false

    var currentTileCenter: CGPoint {
        CGPoint(x: position.x + centerOffsetInNode.x, y: position.y + centerOffsetInNode.y)
    }

    var targetNodePosition: CGPoint {
        nodePosition(forTileCenter: targetTileCenter)
    }

    var homeNodePosition: CGPoint {
        nodePosition(forTileCenter: homeTileCenter)
    }

    // MARK: - Init
    init(
        pieceId: String,
        index: Int,
        targetPosition: CGPoint,
        initialPosition: CGPoint,
        texture: SKTexture,
        piecePath: CGPath,
        tileSize: CGSize,
        centerOffsetInNode: CGPoint
    ) {
        self.pieceId = pieceId
        self.index = index
        self.targetTileCenter = targetPosition
        self.homeTileCenter = initialPosition
        self.centerOffsetInNode = centerOffsetInNode

        let textureSize = texture.size()
        self.outlinePathInNode = PieceNode.nodePath(
            fromPiecePath: piecePath,
            tileSize: tileSize,
            centerOffsetInNode: centerOffsetInNode
        )
        super.init(texture: texture, color: .clear, size: textureSize)

        name = "piece-\(pieceId)"
        position = nodePosition(forTileCenter: initialPosition)
        zPosition = 20
        isUserInteractionEnabled = false

        let overlayPath = outlinePathInNode

        let shadow = SKShapeNode(path: overlayPath)
        shadow.strokeColor = SKColor.black.withAlphaComponent(0.22)
        shadow.lineWidth = 3.8
        shadow.fillColor = .clear
        shadow.position = CGPoint(x: 2, y: -2)
        shadow.zPosition = 1
        addChild(shadow)

        let border = SKShapeNode(path: overlayPath)
        border.strokeColor = SKColor.white.withAlphaComponent(0.9)
        border.lineWidth = 3.2
        border.fillColor = .clear
        border.zPosition = 2
        addChild(border)
    }

    required init?(coder aDecoder: NSCoder) {
        nil
    }

    // MARK: - Hit Testing
    override func contains(_ point: CGPoint) -> Bool {
        outlinePathInNode.contains(point)
    }

    // MARK: - State
    func setHighlighted(_ highlighted: Bool) {
        let scale: CGFloat = highlighted ? 1.05 : 1.0
        setScale(scale)
    }

    func lockInPlace() {
        isLocked = true
        zPosition = 10
        setHighlighted(false)
    }

    // MARK: - Helpers
    private func nodePosition(forTileCenter center: CGPoint) -> CGPoint {
        CGPoint(x: center.x - centerOffsetInNode.x, y: center.y - centerOffsetInNode.y)
    }

    private static func nodePath(
        fromPiecePath piecePath: CGPath,
        tileSize: CGSize,
        centerOffsetInNode: CGPoint
    ) -> CGPath {
        var transform = CGAffineTransform(
            a: 1,
            b: 0,
            c: 0,
            d: 1,
            tx: centerOffsetInNode.x - tileSize.width / 2,
            ty: centerOffsetInNode.y - tileSize.height / 2
        )
        return piecePath.copy(using: &transform) ?? piecePath
    }
}
