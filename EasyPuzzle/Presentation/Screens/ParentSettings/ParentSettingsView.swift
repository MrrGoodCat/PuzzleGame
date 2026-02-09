//
//  ParentSettingsView.swift
//  EasyPuzzle
//
//  Created by Codex.
//

import SwiftUI

/// Parent settings protected by a long-press gate.
struct ParentSettingsView: View {
    @EnvironmentObject private var settingsRepository: SettingsRepository

    // MARK: - Body
    var body: some View {
        Form {
            Section(header: Text("Game Options")) {
                Toggle("Sound", isOn: Binding(
                    get: { settingsRepository.settings.soundEnabled },
                    set: { settingsRepository.setSoundEnabled($0) }
                ))
                Toggle("Hints", isOn: Binding(
                    get: { settingsRepository.settings.hintsEnabled },
                    set: { settingsRepository.setHintsEnabled($0) }
                ))
                Toggle("Rotation", isOn: Binding(
                    get: { settingsRepository.settings.rotationEnabled },
                    set: { settingsRepository.setRotationEnabled($0) }
                ))
            }
        }
        .navigationTitle("Parent Settings")
    }
}

#Preview {
    let container = DependencyContainer()
    return NavigationStack {
        ParentSettingsView()
            .environmentObject(container.settingsRepository)
    }
}
