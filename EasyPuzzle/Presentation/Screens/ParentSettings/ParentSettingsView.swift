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

                Picker("Rotation", selection: Binding(
                    get: { settingsRepository.settings.rotationMode },
                    set: { settingsRepository.setRotationMode($0) }
                )) {
                    ForEach(RotationMode.allCases, id: \.self) { mode in
                        Text(mode.parentLabel).tag(mode)
                    }
                }
                .pickerStyle(.segmented)
            }
        }
        .navigationTitle("Parent Settings")
    }
}

private extension RotationMode {
    var parentLabel: String {
        switch self {
        case .off:
            return "Off"
        case .tap90:
            return "90°"
        case .free:
            return "Free"
        }
    }
}

#Preview {
    let container = DependencyContainer()
    return NavigationStack {
        ParentSettingsView()
            .environmentObject(container.settingsRepository)
    }
}
