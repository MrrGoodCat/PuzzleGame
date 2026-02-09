//
//  EasyPuzzleApp.swift
//  EasyPuzzle
//
//  Created by Олександр Вишневський on 09.02.2026.
//

import SwiftUI

@main
struct EasyPuzzleApp: App {
    private let container = DependencyContainer()

    var body: some Scene {
        WindowGroup {
            NavigationStack {
                HomeView()
            }
            .environmentObject(container.settingsRepository)
            .environmentObject(container.progressRepository)
            .environmentObject(container.puzzleRepository)
        }
    }
}
