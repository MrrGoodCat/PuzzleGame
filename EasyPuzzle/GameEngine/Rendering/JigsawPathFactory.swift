//
//  JigsawPathFactory.swift
//  EasyPuzzle
//
//  Created by Codex.
//

import Foundation
import CoreGraphics

/// Builds classic jigsaw outlines from deterministic edge metadata.
enum JigsawPathFactory {
    struct Geometry {
        let tileRect: CGRect
        let strokeWidth: CGFloat
        let inset: CGFloat
        let tabRadius: CGFloat
        let tabDepth: CGFloat
    }

    private struct Metrics {
        let knobRadius: CGFloat
        let arcSegments: Int
    }

    // MARK: - Public
    static func geometry(in tileRect: CGRect) -> Geometry {
        let baseRect = tileRect.standardized
        let minSide = max(1, min(baseRect.width, baseRect.height))
        let strokeWidth: CGFloat = 3.5
        let inset = strokeWidth / 2 + 0.5
        let tabRadius = minSide * 0.14
        let maxTabDepth = max(0, minSide / 2 - inset - 1)
        let tabDepth = min(tabRadius * 1.05, maxTabDepth)

        return Geometry(
            tileRect: baseRect,
            strokeWidth: strokeWidth,
            inset: inset,
            tabRadius: max(0, tabRadius),
            tabDepth: max(0, tabDepth)
        )
    }

    static func makePath(pieceDef: PuzzlePieceDefinition, tileRect: CGRect) -> CGPath {
        makePath(pieceDef: pieceDef, geometry: geometry(in: tileRect))
    }

    static func makePath(for pieceDef: PuzzlePieceDefinition, in tileRect: CGRect) -> CGPath {
        makePath(pieceDef: pieceDef, tileRect: tileRect)
    }

    static func makePath(for pieceDef: PuzzlePieceDefinition, geometry: Geometry) -> CGPath {
        makePath(pieceDef: pieceDef, geometry: geometry)
    }

    static func makePath(pieceDef: PuzzlePieceDefinition, geometry: Geometry) -> CGPath {
        let path = CGMutablePath()
        let boundsRect = pathBounds(for: pieceDef, geometry: geometry)

        let topLeft = CGPoint(x: boundsRect.minX, y: boundsRect.maxY)
        let topRight = CGPoint(x: boundsRect.maxX, y: boundsRect.maxY)
        let bottomRight = CGPoint(x: boundsRect.maxX, y: boundsRect.minY)
        let bottomLeft = CGPoint(x: boundsRect.minX, y: boundsRect.minY)

        path.move(to: topLeft)

        addEdge(
            path: path,
            edgeType: pieceDef.topEdge,
            start: topLeft,
            end: topRight,
            outwardNormal: CGVector(dx: 0, dy: 1),
            metrics: metrics(edgeLength: boundsRect.width, geometry: geometry)
        )

        addEdge(
            path: path,
            edgeType: pieceDef.rightEdge,
            start: topRight,
            end: bottomRight,
            outwardNormal: CGVector(dx: 1, dy: 0),
            metrics: metrics(edgeLength: boundsRect.height, geometry: geometry)
        )

        addEdge(
            path: path,
            edgeType: pieceDef.bottomEdge,
            start: bottomRight,
            end: bottomLeft,
            outwardNormal: CGVector(dx: 0, dy: -1),
            metrics: metrics(edgeLength: boundsRect.width, geometry: geometry)
        )

        addEdge(
            path: path,
            edgeType: pieceDef.leftEdge,
            start: bottomLeft,
            end: topLeft,
            outwardNormal: CGVector(dx: -1, dy: 0),
            metrics: metrics(edgeLength: boundsRect.height, geometry: geometry)
        )

        path.closeSubpath()
        return path
    }

    // MARK: - Edge Construction
    private static func addEdge(
        path: CGMutablePath,
        edgeType: PuzzlePieceDefinition.EdgeType,
        start: CGPoint,
        end: CGPoint,
        outwardNormal: CGVector,
        metrics: Metrics
    ) {
        guard edgeType != .flat, metrics.knobRadius > 0, metrics.arcSegments > 0 else {
            path.addLine(to: end)
            return
        }

        let dx = end.x - start.x
        let dy = end.y - start.y
        let length = hypot(dx, dy)
        guard length > 0 else {
            path.addLine(to: end)
            return
        }

        let tangent = CGVector(dx: dx / length, dy: dy / length)
        let sign: CGFloat = edgeType == .out ? 1 : -1
        let radius = metrics.knobRadius
        let centerGuard = radius + 1
        let centerMin = centerGuard
        let centerMax = length - centerGuard
        guard centerMin < centerMax else {
            path.addLine(to: end)
            return
        }

        let center = clamp(length / 2, min: centerMin, max: centerMax)
        let arcStart = center - radius

        func point(_ s: CGFloat, _ n: CGFloat) -> CGPoint {
            CGPoint(
                x: start.x + tangent.dx * s + outwardNormal.dx * n,
                y: start.y + tangent.dy * s + outwardNormal.dy * n
            )
        }

        path.addLine(to: point(arcStart, 0))

        // Canonical jigsaw knob/hole: centered circular half-profile.
        for segment in 1...metrics.arcSegments {
            let t = CGFloat(segment) / CGFloat(metrics.arcSegments)
            let theta = CGFloat.pi * (1 - t) // π -> 0
            let s = center + radius * cos(theta)
            let n = sign * radius * sin(theta)
            path.addLine(to: point(s, n))
        }

        path.addLine(to: end)
    }

    // MARK: - Metrics
    private static func metrics(edgeLength: CGFloat, geometry: Geometry) -> Metrics {
        let knobRadius = clamp(
            min(geometry.tabRadius, geometry.tabDepth),
            min: 0,
            max: edgeLength * 0.24
        )
        guard knobRadius > 1.2 else {
            return Metrics(knobRadius: 0, arcSegments: 0)
        }

        return Metrics(knobRadius: knobRadius, arcSegments: 20)
    }

    private static func pathBounds(for pieceDef: PuzzlePieceDefinition, geometry: Geometry) -> CGRect {
        let tile = geometry.tileRect
        let inset = geometry.inset

        let leftInset = pieceDef.col == 0 ? inset : 0
        let rightInset = pieceDef.col == pieceDef.cols - 1 ? inset : 0
        let topInset = pieceDef.row == 0 ? inset : 0
        let bottomInset = pieceDef.row == pieceDef.rows - 1 ? inset : 0

        let left = tile.minX + leftInset
        let right = tile.maxX - rightInset
        let bottom = tile.minY + bottomInset
        let top = tile.maxY - topInset

        return CGRect(
            x: left,
            y: bottom,
            width: max(0, right - left),
            height: max(0, top - bottom)
        )
    }

    private static func clamp(_ value: CGFloat, min minValue: CGFloat, max maxValue: CGFloat) -> CGFloat {
        Swift.max(minValue, Swift.min(maxValue, value))
    }
}
