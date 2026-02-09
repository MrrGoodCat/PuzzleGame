//
//  BigButtonLabel.swift
//  EasyPuzzle
//
//  Created by Codex.
//

import SwiftUI

/// Large, kid-friendly button label.
struct BigButtonLabel: View {
    let title: String
    let systemImageName: String?

    // MARK: - Body
    var body: some View {
        HStack(spacing: 14) {
            if let systemImageName {
                Image(systemName: systemImageName)
                    .font(.system(size: 30, weight: .black))
                    .frame(width: 44, height: 44)
                    .background(Color.white.opacity(0.24), in: Circle())
            }

            Text(title)
                .font(.system(size: 32, weight: .black, design: .rounded))

            Spacer(minLength: 0)

            Image(systemName: "chevron.right")
                .font(.system(size: 18, weight: .black))
                .opacity(0.88)
        }
        .foregroundStyle(.white)
        .padding(.horizontal, 22)
        .padding(.vertical, 20)
        .frame(maxWidth: .infinity, minHeight: 112)
        .background(
            RoundedRectangle(cornerRadius: 30, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [
                            Color(red: 0.22, green: 0.53, blue: 0.98),
                            Color(red: 0.09, green: 0.74, blue: 0.82)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 30, style: .continuous)
                        .stroke(Color.white.opacity(0.26), lineWidth: 1)
                )
        )
        .shadow(color: Color.black.opacity(0.18), radius: 16, y: 8)
    }
}

/// Bouncy press feedback for card-like controls.
struct SpringScaleButtonStyle: ButtonStyle {
    var minScale: CGFloat = 0.97

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? minScale : 1)
            .animation(.spring(response: 0.26, dampingFraction: 0.72), value: configuration.isPressed)
    }
}

/// Capsule button with material background used for overlays and secondary actions.
struct PillButtonStyle: ButtonStyle {
    var tint: Color = .blue
    var minHeight: CGFloat = 54

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 17, weight: .heavy, design: .rounded))
            .foregroundStyle(.white)
            .padding(.horizontal, 18)
            .frame(minHeight: minHeight)
            .background(
                Capsule(style: .continuous)
                    .fill(.ultraThinMaterial)
                    .overlay(
                        Capsule(style: .continuous)
                            .fill(tint.opacity(0.30))
                    )
                    .overlay(
                        Capsule(style: .continuous)
                            .stroke(Color.white.opacity(0.55), lineWidth: 1)
                    )
            )
            .shadow(color: Color.black.opacity(0.16), radius: 8, y: 4)
            .scaleEffect(configuration.isPressed ? 0.95 : 1.0)
            .animation(.spring(response: 0.24, dampingFraction: 0.70), value: configuration.isPressed)
    }
}

#Preview {
    BigButtonLabel(title: "Play", systemImageName: "play.fill")
        .padding()
}
