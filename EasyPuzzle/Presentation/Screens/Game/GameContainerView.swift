//
//  GameContainerView.swift
//  EasyPuzzle
//
//  Created by Codex.
//

import SwiftUI
import SpriteKit
import UIKit

/// Hosts the SpriteKit puzzle scene.
struct GameContainerView: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var progressRepository: ProgressRepository
    @EnvironmentObject private var settingsRepository: SettingsRepository
    @EnvironmentObject private var puzzleRepository: PuzzleRepository

    let puzzle: PuzzleImage
    let level: PuzzleLevel

    @State private var scene = PuzzleScene(size: CGSize(width: 700, height: 700))
    @State private var showCompletionBanner = false
    @State private var didHandleCompletion = false

    // MARK: - Body
    var body: some View {
        GeometryReader { geometry in
            ZStack {
                SpriteView(scene: scene)
                    .ignoresSafeArea()
                    .onAppear {
                        configureScene(size: geometry.size)
                    }
                    .onChange(of: geometry.size) { newSize in
                        configureScene(size: newSize)
                    }

                VStack {
                    HStack(spacing: 12) {
                        Button {
                            dismiss()
                        } label: {
                            Image(systemName: "chevron.left")
                                .font(.system(size: 17, weight: .bold))
                                .foregroundStyle(.white)
                                .frame(width: 40, height: 40)
                                .background(.black.opacity(0.32), in: Circle())
                        }
                        .buttonStyle(.plain)

                        Spacer()

                        if settingsRepository.settings.hintsEnabled {
                            Button {
                                scene.flashHint()
                            } label: {
                                Label("Hint", systemImage: "lightbulb.fill")
                                    .font(.system(size: 15, weight: .bold, design: .rounded))
                                    .padding(.horizontal, 14)
                                    .padding(.vertical, 10)
                                    .background(
                                        Capsule(style: .continuous)
                                            .fill(Color.yellow.opacity(0.2))
                                    )
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    Spacer()
                }
                .padding(.horizontal, 12)
                .padding(.top, geometry.safeAreaInsets.top + 8)

                if showCompletionBanner {
                    Text("Great job!")
                        .font(.system(size: 44, weight: .heavy, design: .rounded))
                        .padding(.horizontal, 28)
                        .padding(.vertical, 18)
                        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
                        .transition(.scale.combined(with: .opacity))
                }
            }
        }
        .ignoresSafeArea(edges: .bottom)
        .navigationBarBackButtonHidden(true)
        .toolbar(.hidden, for: .navigationBar)
        .onAppear {
            didHandleCompletion = false
            showCompletionBanner = false
        }
        .onReceive(NotificationCenter.default.publisher(for: .easyPuzzleDidComplete)) { notification in
            guard let completedPuzzleId = notification.object as? String, completedPuzzleId == puzzle.id else { return }
            guard !didHandleCompletion else { return }
            didHandleCompletion = true

            withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) {
                showCompletionBanner = true
            }

            DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
                withAnimation(.easeOut(duration: 0.2)) {
                    showCompletionBanner = false
                }
                dismiss()
            }
        }
    }

    // MARK: - Scene
    private func configureScene(size: CGSize) {
        let resolvedSize = size == .zero ? CGSize(width: 700, height: 700) : size
        let puzzleId = puzzle.id
        let pieceCount = level.pieceCount
        let sourceImage = puzzleRepository.loadGameImage(for: puzzle)
        let hintsEnabled = settingsRepository.settings.hintsEnabled

        scene.size = resolvedSize
        scene.scaleMode = .resizeFill

        let definition = PuzzleGenerator.makeDefinition(
            puzzleId: puzzleId,
            pieceCount: pieceCount,
            sceneSize: resolvedSize
        )
        scene.configure(definition: definition, sourceImage: sourceImage, hintsEnabled: hintsEnabled)

        scene.onPiecePlaced = { _ in
            guard settingsRepository.settings.soundEnabled else { return }
            let generator = UIImpactFeedbackGenerator(style: .light)
            generator.impactOccurred()
        }

        scene.onPuzzleCompleted = {
            progressRepository.markCompleted(puzzleId: puzzleId, pieceCount: pieceCount)
            NotificationCenter.default.post(name: .easyPuzzleDidComplete, object: puzzleId)
        }
    }
}

private extension Notification.Name {
    static let easyPuzzleDidComplete = Notification.Name("easyPuzzleDidComplete")
}

#Preview {
    let container = DependencyContainer()
    return NavigationStack {
        GameContainerView(
            puzzle: PuzzleImage(title: "Sample", source: .bundled, levelPieceCount: 4),
            level: PuzzleLevel(pieceCount: 4)
        )
        .environmentObject(container.progressRepository)
        .environmentObject(container.settingsRepository)
        .environmentObject(container.puzzleRepository)
    }
}
