//
//  PieceTextureFactory.swift
//  EasyPuzzle
//
//  Created by Codex.
//

import Foundation
import UIKit
import SpriteKit

/// Creates SpriteKit textures by cropping source image regions.
enum PieceTextureFactory {
    // MARK: - Public
    static func texture(from sourceImage: UIImage, normalizedCropRect: CGRect) -> SKTexture {
        guard let normalized = normalizedImage(from: sourceImage),
              let cgImage = normalized.cgImage else {
            return fallbackTexture()
        }

        let clamped = clamp(rect: normalizedCropRect)
        let pixelRect = CGRect(
            x: clamped.minX * CGFloat(cgImage.width),
            y: clamped.minY * CGFloat(cgImage.height),
            width: clamped.width * CGFloat(cgImage.width),
            height: clamped.height * CGFloat(cgImage.height)
        )
        .integral
        .intersection(CGRect(x: 0, y: 0, width: CGFloat(cgImage.width), height: CGFloat(cgImage.height)))

        guard pixelRect.width > 0,
              pixelRect.height > 0,
              let cropped = cgImage.cropping(to: pixelRect) else {
            return SKTexture(cgImage: cgImage)
        }

        return SKTexture(cgImage: cropped)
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
        return SKTexture(image: image)
    }

    // MARK: - Helpers
    private static func normalizedImage(from image: UIImage) -> UIImage? {
        if image.imageOrientation == .up {
            return image
        }

        let renderer = UIGraphicsImageRenderer(size: image.size)
        return renderer.image { _ in
            image.draw(in: CGRect(origin: .zero, size: image.size))
        }
    }

    private static func clamp(rect: CGRect) -> CGRect {
        let x = min(max(rect.origin.x, 0), 1)
        let y = min(max(rect.origin.y, 0), 1)
        let maxWidth = 1 - x
        let maxHeight = 1 - y
        let width = min(max(rect.size.width, 0), maxWidth)
        let height = min(max(rect.size.height, 0), maxHeight)
        return CGRect(x: x, y: y, width: width, height: height)
    }
}
