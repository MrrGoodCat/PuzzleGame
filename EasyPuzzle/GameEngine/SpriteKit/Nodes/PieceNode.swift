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
    let correctRotation: CGFloat

    private let centerOffsetInNode: CGPoint
    private let outlinePathInNode: CGPath

    private(set) var isLocked = false
    private(set) var currentRotation: CGFloat = 0

    var currentTileCenter: CGPoint {
        let rotatedOffset = centerOffsetInNode.applying(CGAffineTransform(rotationAngle: currentRotation))
        return CGPoint(x: position.x + rotatedOffset.x, y: position.y + rotatedOffset.y)
    }

    var targetNodePosition: CGPoint {
        nodePosition(forTileCenter: targetTileCenter, rotation: currentRotation)
    }

    var homeNodePosition: CGPoint {
        nodePosition(forTileCenter: homeTileCenter, rotation: currentRotation)
    }

    // MARK: - Init
    init(
        pieceId: String,
        index: Int,
        targetPosition: CGPoint,
        initialPosition: CGPoint,
        initialRotation: CGFloat,
        correctRotation: CGFloat,
        texture: SKTexture,
        piecePath: CGPath,
        tileSize: CGSize,
        centerOffsetInNode: CGPoint
    ) {
        self.pieceId = pieceId
        self.index = index
        self.targetTileCenter = targetPosition
        self.homeTileCenter = initialPosition
        self.correctRotation = correctRotation
        self.centerOffsetInNode = centerOffsetInNode

        let textureSize = texture.size()
        self.outlinePathInNode = PieceNode.nodePath(
            fromPiecePath: piecePath,
            tileSize: tileSize,
            centerOffsetInNode: centerOffsetInNode
        )
        super.init(texture: texture, color: .clear, size: textureSize)

        name = "piece-\(pieceId)"
        self.currentRotation = initialRotation
        zRotation = initialRotation
        position = nodePosition(forTileCenter: initialPosition, rotation: initialRotation)
        zPosition = 20
        isUserInteractionEnabled = false

        let overlayPath = outlinePathInNode

        let dropShadow = SKShapeNode(path: overlayPath)
        dropShadow.strokeColor = SKColor.black.withAlphaComponent(0.12)
        dropShadow.lineWidth = 1.8
        dropShadow.fillColor = .clear
        dropShadow.position = CGPoint(x: 0.8, y: -0.8)
        dropShadow.zPosition = 1
        addChild(dropShadow)

        let outerEdge = SKShapeNode(path: overlayPath)
        outerEdge.strokeColor = SKColor.black.withAlphaComponent(0.22)
        outerEdge.lineWidth = 1.6
        outerEdge.fillColor = .clear
        outerEdge.zPosition = 2
        addChild(outerEdge)

        let innerHighlight = SKShapeNode(path: overlayPath)
        innerHighlight.strokeColor = SKColor.white.withAlphaComponent(0.13)
        innerHighlight.lineWidth = 0.9
        innerHighlight.fillColor = .clear
        innerHighlight.position = CGPoint(x: -1.0, y: 1.0)
        innerHighlight.zPosition = 3
        addChild(innerHighlight)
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

    func setRotation(_ angle: CGFloat) {
        currentRotation = angle
        zRotation = angle
    }

    func animateRotation(to angle: CGFloat, duration: TimeInterval, completion: (() -> Void)? = nil) {
        removeAction(forKey: "rotate")
        currentRotation = angle
        let rotate = SKAction.rotate(toAngle: angle, duration: duration, shortestUnitArc: true)
        rotate.timingMode = .easeOut
        if let completion {
            run(SKAction.sequence([rotate, .run(completion)]), withKey: "rotate")
        } else {
            run(rotate, withKey: "rotate")
        }
    }

    // MARK: - Helpers
    func nodePosition(forTileCenter center: CGPoint, rotation: CGFloat) -> CGPoint {
        let rotatedOffset = centerOffsetInNode.applying(CGAffineTransform(rotationAngle: rotation))
        return CGPoint(x: center.x - rotatedOffset.x, y: center.y - rotatedOffset.y)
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
