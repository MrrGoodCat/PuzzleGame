//
//  ContentView.swift
//  EasyPuzzle
//
//  Created by Олександр Вишневський on 09.02.2026.
//

import SwiftUI

/// Legacy entry view kept for previews.
struct ContentView: View {
    private let container = DependencyContainer()

    var body: some View {
        NavigationStack {
            HomeView()
        }
        .environmentObject(container.settingsRepository)
        .environmentObject(container.progressRepository)
        .environmentObject(container.puzzleRepository)
    }
}

#Preview {
    ContentView()
}
