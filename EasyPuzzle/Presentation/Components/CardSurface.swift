//
//  CardSurface.swift
//  EasyPuzzle
//
//  Created by Codex.
//

import SwiftUI

/// Shared gradient background used across main screens.
struct AppGradientBackground: View {
    var body: some View {
        ZStack {
            LinearGradient(
                colors: [
                    Color(red: 0.80, green: 0.93, blue: 1.00),
                    Color(red: 0.74, green: 0.94, blue: 0.95),
                    Color(red: 0.88, green: 0.97, blue: 1.00)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )

            RadialGradient(
                colors: [
                    Color.white.opacity(0.50),
                    Color.clear
                ],
                center: .topTrailing,
                startRadius: 20,
                endRadius: 520
            )
        }
        .ignoresSafeArea()
    }
}

extension View {
    func easyPuzzleBackground() -> some View {
        background(AppGradientBackground())
    }
}

/// Reusable rounded surface with soft elevation and subtle border.
struct SoftCard<Content: View>: View {
    let minHeight: CGFloat
    let content: Content

    // MARK: - Init
    init(
        minHeight: CGFloat = 120,
        @ViewBuilder content: () -> Content
    ) {
        self.minHeight = minHeight
        self.content = content()
    }

    // MARK: - Body
    var body: some View {
        content
            .padding(18)
            .frame(maxWidth: .infinity, minHeight: minHeight)
            .background(
                RoundedRectangle(cornerRadius: 28, style: .continuous)
                    .fill(.ultraThinMaterial)
                    .overlay(
                        RoundedRectangle(cornerRadius: 28, style: .continuous)
                            .fill(
                                LinearGradient(
                                    colors: [
                                        Color.white.opacity(0.48),
                                        Color.white.opacity(0.18)
                                    ],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                )
                            )
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 28, style: .continuous)
                            .stroke(Color.white.opacity(0.62), lineWidth: 1)
                    )
                    .shadow(color: Color.black.opacity(0.14), radius: 14, x: 0, y: 8)
            )
    }
}

/// Backward-compatible wrapper retained for existing usages.
struct CardSurface<Content: View>: View {
    let content: Content

    init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }

    var body: some View {
        SoftCard {
            content
        }
    }
}

/// Compact status badge for puzzle items.
struct BadgeView: View {
    enum Kind {
        case done
        case new

        var title: String {
            switch self {
            case .done: "Done"
            case .new: "New"
            }
        }

        var icon: String {
            switch self {
            case .done: "checkmark.seal.fill"
            case .new: "sparkles"
            }
        }

        var tint: Color {
            switch self {
            case .done: .green
            case .new: .orange
            }
        }
    }

    let kind: Kind

    var body: some View {
        Label(kind.title, systemImage: kind.icon)
            .font(.system(size: 12, weight: .heavy, design: .rounded))
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .foregroundStyle(kind.tint)
            .background(kind.tint.opacity(0.17), in: Capsule(style: .continuous))
            .overlay(
                Capsule(style: .continuous)
                    .stroke(Color.white.opacity(0.6), lineWidth: 1)
            )
    }
}
