//
//  PieceTextureFactory.swift
//  EasyPuzzle
//
//  Created by Codex.
//

import Foundation
import UIKit
import SpriteKit
import CoreGraphics

/// Legacy rectangular texture utility kept for non-jigsaw previews.
enum PieceTextureFactory {
    // MARK: - Public
    static func texture(from sourceImage: UIImage, normalizedCropRect: CGRect) -> SKTexture {
        guard let normalized = normalizedImage(from: sourceImage),
              let cgImage = normalized.cgImage else {
            return fallbackTexture()
        }

        let imageRect = CGRect(x: 0, y: 0, width: CGFloat(cgImage.width), height: CGFloat(cgImage.height))
        let cropRect = CGRect(
            x: normalizedCropRect.minX * imageRect.width,
            y: normalizedCropRect.minY * imageRect.height,
            width: normalizedCropRect.width * imageRect.width,
            height: normalizedCropRect.height * imageRect.height
        )
        .integral
        .intersection(imageRect)

        guard cropRect.width > 0,
              cropRect.height > 0,
              let cropped = cgImage.cropping(to: cropRect) else {
            return fallbackTexture()
        }

        let texture = SKTexture(image: UIImage(cgImage: cropped))
        texture.filteringMode = .linear
        return texture
    }

    static func fallbackTexture() -> SKTexture {
        let size = CGSize(width: 128, height: 128)
        let renderer = UIGraphicsImageRenderer(size: size)
        let image = renderer.image { context in
            UIColor(red: 0.82, green: 0.87, blue: 0.92, alpha: 1).setFill()
            context.fill(CGRect(origin: .zero, size: size))

            let path = UIBezierPath(rect: CGRect(x: 6, y: 6, width: size.width - 12, height: size.height - 12))
            UIColor.white.setStroke()
            path.lineWidth = 4
            path.stroke()
        }

        let texture = SKTexture(image: image)
        texture.filteringMode = .linear
        return texture
    }

    // MARK: - Helpers
    private static func normalizedImage(from image: UIImage) -> UIImage? {
        if image.imageOrientation == .up {
            return image
        }

        let format = UIGraphicsImageRendererFormat.default()
        format.scale = 1
        let renderer = UIGraphicsImageRenderer(size: image.size, format: format)
        return renderer.image { _ in
            image.draw(in: CGRect(origin: .zero, size: image.size))
        }
    }
}
