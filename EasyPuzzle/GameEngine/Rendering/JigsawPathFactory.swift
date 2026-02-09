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
        let tabRadius: CGFloat
        let neckWidth: CGFloat
        let shoulderDepth: CGFloat
        let apexDepth: CGFloat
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
        guard edgeType != .flat, metrics.apexDepth > 0, metrics.tabRadius > 0 else {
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

        let neckHalf = metrics.neckWidth * 0.5
        let bulbHalf = metrics.tabRadius
        let centerGuard = bulbHalf + neckHalf + 1
        let centerMin = centerGuard
        let centerMax = length - centerGuard
        guard centerMin < centerMax else {
            path.addLine(to: end)
            return
        }

        let center = clamp(length / 2, min: centerMin, max: centerMax)

        let neckStart = center - bulbHalf - neckHalf
        let bulbStart = center - bulbHalf
        let bulbEnd = center + bulbHalf
        let neckEnd = center + bulbHalf + neckHalf
        let shoulderDepth = metrics.shoulderDepth
        let apexDepth = metrics.apexDepth

        func point(_ s: CGFloat, _ n: CGFloat) -> CGPoint {
            CGPoint(
                x: start.x + tangent.dx * s + outwardNormal.dx * n,
                y: start.y + tangent.dy * s + outwardNormal.dy * n
            )
        }

        path.addLine(to: point(neckStart, 0))

        // Smooth shoulder out from the baseline.
        path.addCurve(
            to: point(bulbStart, sign * shoulderDepth),
            control1: point(neckStart + neckHalf * 0.65, 0),
            control2: point(bulbStart - bulbHalf * 0.55, sign * shoulderDepth * 0.9)
        )

        // Left half of a round knob cap.
        path.addCurve(
            to: point(center, sign * apexDepth),
            control1: point(bulbStart + bulbHalf * 0.33, sign * (shoulderDepth + (apexDepth - shoulderDepth) * 0.65)),
            control2: point(center - bulbHalf * 0.35, sign * apexDepth)
        )

        // Right half of the round knob cap.
        path.addCurve(
            to: point(bulbEnd, sign * shoulderDepth),
            control1: point(center + bulbHalf * 0.35, sign * apexDepth),
            control2: point(bulbEnd - bulbHalf * 0.33, sign * (shoulderDepth + (apexDepth - shoulderDepth) * 0.65))
        )

        // Shoulder back to baseline.
        path.addCurve(
            to: point(neckEnd, 0),
            control1: point(bulbEnd + bulbHalf * 0.55, sign * shoulderDepth * 0.9),
            control2: point(neckEnd - neckHalf * 0.65, 0)
        )

        path.addLine(to: end)
    }

    // MARK: - Metrics
    private static func metrics(edgeLength: CGFloat, geometry: Geometry) -> Metrics {
        let tabRadius = clamp(geometry.tabRadius, min: 0, max: edgeLength * 0.22)
        let tabDepth = max(0, geometry.tabDepth)
        guard tabRadius > 1.2, tabDepth > 1.2 else {
            return Metrics(tabRadius: 0, neckWidth: 0, shoulderDepth: 0, apexDepth: 0)
        }

        let neckWidth = clamp(tabRadius * 0.74, min: tabRadius * 0.48, max: edgeLength * 0.16)
        let shoulderDepth = min(tabDepth, tabDepth * 0.62)
        let apexDepth = tabDepth

        return Metrics(
            tabRadius: tabRadius,
            neckWidth: neckWidth,
            shoulderDepth: shoulderDepth,
            apexDepth: apexDepth
        )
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
