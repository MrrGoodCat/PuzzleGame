//
//  CardSurface.swift
//  EasyPuzzle
//
//  Created by Codex.
//

import SwiftUI

/// Rounded card background used in grids.
struct CardSurface<Content: View>: View {
    let content: Content

    // MARK: - Init
    init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }

    // MARK: - Body
    var body: some View {
        content
            .padding(16)
            .frame(maxWidth: .infinity, minHeight: 120)
            .background(
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .fill(Color(.systemBackground))
                    .shadow(color: Color.black.opacity(0.1), radius: 6, x: 0, y: 4)
            )
    }
}
