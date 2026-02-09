//
//  MaskedTextureFactory.swift
//  EasyPuzzle
//
//  Created by Codex.
//

import Foundation
import UIKit
import SpriteKit
import CoreGraphics

/// Renders transparent jigsaw-shaped textures from a single scaled board image.
enum MaskedTextureFactory {
    struct Output {
        let texture: SKTexture
        let centerOffsetInNode: CGPoint
    }

    // MARK: - Public

    /// Creates a board-sized image once so every piece shares identical scaling and orientation.
    static func makeBoardImageScaled(from sourceImage: UIImage, boardSize: CGSize) -> CGImage? {
        guard boardSize.width > 0, boardSize.height > 0,
              let normalized = normalizedImage(from: sourceImage) else {
            return nil
        }

        let targetSize = CGSize(width: max(1, round(boardSize.width)), height: max(1, round(boardSize.height)))
        let renderer = rendererWithScale1(size: targetSize, opaque: true)

        let image = renderer.image { _ in
            // UIKit draw-in-rect uses top-left image coordinates; we keep that convention for all crops.
            UIColor.black.setFill()
            UIRectFill(CGRect(origin: .zero, size: targetSize))

            let srcSize = normalized.size
            let fillScale = max(targetSize.width / srcSize.width, targetSize.height / srcSize.height)
            let drawSize = CGSize(width: srcSize.width * fillScale, height: srcSize.height * fillScale)
            let drawOrigin = CGPoint(
                x: (targetSize.width - drawSize.width) * 0.5,
                y: (targetSize.height - drawSize.height) * 0.5
            )
            normalized.draw(in: CGRect(origin: drawOrigin, size: drawSize))
        }

        return image.cgImage
    }

    static func makeTexture(
        fromBoardImage boardImage: CGImage,
        boardSize: CGSize,
        pieceDefinition: PuzzlePieceDefinition,
        piecePath: CGPath,
        tileSize: CGSize,
        bleedPixels: Int = 6
    ) -> Output {
        let boardPixelSize = CGSize(width: CGFloat(boardImage.width), height: CGFloat(boardImage.height))
        guard boardPixelSize.width > 0,
              boardPixelSize.height > 0,
              boardSize.width > 0,
              boardSize.height > 0,
              tileSize.width > 0,
              tileSize.height > 0 else {
            return fallbackOutput(tileSize: tileSize, piecePath: piecePath)
        }

        let pxPerPointX = boardPixelSize.width / boardSize.width
        let pxPerPointY = boardPixelSize.height / boardSize.height

        // row=0 is top row; crop rect is in top-left board-image pixel coordinates.
        let tileRectPixels = CGRect(
            x: CGFloat(pieceDefinition.col) * tileSize.width * pxPerPointX,
            y: CGFloat(pieceDefinition.row) * tileSize.height * pxPerPointY,
            width: tileSize.width * pxPerPointX,
            height: tileSize.height * pxPerPointY
        )

        let imageBounds = CGRect(origin: .zero, size: boardPixelSize)
        let tileRect = CGRect(origin: .zero, size: tileSize)
        let requiredBleedPoints = requiredBleedPoints(piecePath: piecePath, tileRect: tileRect)
        let requiredBleedPixels = Int(
            ceil(max(requiredBleedPoints * pxPerPointX, requiredBleedPoints * pxPerPointY))
        )
        let bleed = CGFloat(max(max(0, bleedPixels), requiredBleedPixels))
        let cropRect = tileRectPixels
            .insetBy(dx: -bleed, dy: -bleed)
            .integral
            .intersection(imageBounds)

        guard cropRect.width > 0,
              cropRect.height > 0,
              let cropped = boardImage.cropping(to: cropRect) else {
            return fallbackOutput(tileSize: tileSize, piecePath: piecePath)
        }

        let tileOriginInCrop = CGPoint(
            x: tileRectPixels.minX - cropRect.minX,
            y: tileRectPixels.minY - cropRect.minY
        )

        let pathInTexture = pathInTextureCoordinates(
            piecePath: piecePath,
            tileSize: tileSize,
            tileOriginInCrop: tileOriginInCrop,
            scaleX: pxPerPointX,
            scaleY: pxPerPointY
        )

        let outputSize = CGSize(width: cropRect.width, height: cropRect.height)
        let maskedImage = rendererWithScale1(size: outputSize, opaque: false).image { _ in
            let bounds = CGRect(origin: .zero, size: outputSize)
            UIBezierPath(cgPath: pathInTexture).addClip()
            UIImage(cgImage: cropped).draw(in: bounds)
        }

        let texture = SKTexture(image: maskedImage)
        texture.filteringMode = .linear

        let tileCenterInTexture = CGPoint(
            x: tileOriginInCrop.x + tileRectPixels.width / 2,
            y: tileOriginInCrop.y + tileRectPixels.height / 2
        )
        let centerOffsetInNode = CGPoint(
            x: (tileCenterInTexture.x - outputSize.width / 2) / pxPerPointX,
            y: (outputSize.height / 2 - tileCenterInTexture.y) / pxPerPointY
        )

        return Output(texture: texture, centerOffsetInNode: centerOffsetInNode)
    }

    // MARK: - Helpers
    private static func fallbackOutput(tileSize: CGSize, piecePath: CGPath) -> Output {
        let size = CGSize(width: max(tileSize.width, 80), height: max(tileSize.height, 80))
        let image = rendererWithScale1(size: size, opaque: false).image { context in
            UIColor(red: 0.82, green: 0.87, blue: 0.92, alpha: 1).setFill()
            context.fill(CGRect(origin: .zero, size: size))
        }

        let texture = SKTexture(image: image)
        texture.filteringMode = .linear

        return Output(texture: texture, centerOffsetInNode: .zero)
    }

    /// Converts piece-local path (bottom-left origin, y-up) to texture space (top-left origin, y-down).
    private static func pathInTextureCoordinates(
        piecePath: CGPath,
        tileSize: CGSize,
        tileOriginInCrop: CGPoint,
        scaleX: CGFloat,
        scaleY: CGFloat
    ) -> CGPath {
        var transform = CGAffineTransform(
            a: scaleX,
            b: 0,
            c: 0,
            d: -scaleY,
            tx: tileOriginInCrop.x,
            ty: tileOriginInCrop.y + (tileSize.height * scaleY)
        )
        return piecePath.copy(using: &transform) ?? piecePath
    }

    private static func normalizedImage(from image: UIImage) -> UIImage? {
        if image.imageOrientation == .up {
            return image
        }

        let renderer = rendererWithScale1(size: image.size, opaque: false)
        return renderer.image { _ in
            image.draw(in: CGRect(origin: .zero, size: image.size))
        }
    }

    private static func rendererWithScale1(size: CGSize, opaque: Bool) -> UIGraphicsImageRenderer {
        let format = UIGraphicsImageRendererFormat.default()
        format.scale = 1
        format.opaque = opaque
        return UIGraphicsImageRenderer(size: size, format: format)
    }

    private static func requiredBleedPoints(piecePath: CGPath, tileRect: CGRect) -> CGFloat {
        let bounds = piecePath.boundingBoxOfPath
        let overflow = max(
            0,
            tileRect.minX - bounds.minX,
            bounds.maxX - tileRect.maxX,
            tileRect.minY - bounds.minY,
            bounds.maxY - tileRect.maxY
        )
        return overflow + 1
    }
}
