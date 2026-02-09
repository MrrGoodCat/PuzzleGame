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
        HStack(spacing: 16) {
            if let systemImageName {
                Image(systemName: systemImageName)
                    .font(.system(size: 30, weight: .bold))
            }
            Text(title)
                .font(.system(size: 28, weight: .bold, design: .rounded))
        }
        .foregroundStyle(.white)
        .padding(.vertical, 20)
        .frame(maxWidth: .infinity)
        .background(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .fill(LinearGradient(colors: [Color.blue, Color.cyan], startPoint: .topLeading, endPoint: .bottomTrailing))
        )
        .shadow(radius: 6, y: 4)
    }
}

#Preview {
    BigButtonLabel(title: "Play", systemImageName: "play.fill")
        .padding()
}
