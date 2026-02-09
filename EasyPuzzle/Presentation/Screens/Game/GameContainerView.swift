//
//  GameContainerView.swift
//  EasyPuzzle
//
//  Created by Codex.
//

import SwiftUI
import SpriteKit
import UIKit
import AudioToolbox

/// Hosts the SpriteKit puzzle scene.
struct GameContainerView: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var progressRepository: ProgressRepository
    @EnvironmentObject private var settingsRepository: SettingsRepository
    @EnvironmentObject private var puzzleRepository: PuzzleRepository

    let puzzle: PuzzleImage
    let level: PuzzleLevel

    @State private var scene = PuzzleScene(size: CGSize(width: 700, height: 700))
    @State private var currentPuzzle: PuzzleImage
    @State private var didHandleCompletion = false
    @State private var showCelebration = false
    @State private var showUnlockBanner = false
    @State private var celebrationMessage = "Great job!"
    @State private var isFinalCelebration = false
    @State private var sparklePhase: CGFloat = 0
    @State private var pendingTransition: DispatchWorkItem?

    init(puzzle: PuzzleImage, level: PuzzleLevel) {
        self.puzzle = puzzle
        self.level = level
        _currentPuzzle = State(initialValue: puzzle)
    }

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
                    .onChange(of: currentPuzzle.id) { _ in
                        didHandleCompletion = false
                        withAnimation(.easeOut(duration: 0.2)) {
                            showCelebration = false
                            showUnlockBanner = false
                        }
                        configureScene(size: geometry.size)
                    }

                LinearGradient(
                    colors: [
                        Color.black.opacity(0.20),
                        Color.clear,
                        Color.black.opacity(0.12)
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )
                .ignoresSafeArea()
                .allowsHitTesting(false)

                VStack {
                    HStack(spacing: 12) {
                        Button {
                            cancelPendingTransition()
                            dismiss()
                        } label: {
                            Label("Back", systemImage: "chevron.left")
                        }
                        .buttonStyle(PillButtonStyle(tint: .blue, minHeight: 50))

                        Spacer()

                        if settingsRepository.settings.hintsEnabled {
                            Button {
                                scene.flashHint()
                            } label: {
                                Label("Hint", systemImage: "lightbulb.fill")
                            }
                            .buttonStyle(PillButtonStyle(tint: .orange, minHeight: 50))
                        }
                    }
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                    .background(
                        RoundedRectangle(cornerRadius: 24, style: .continuous)
                            .fill(.ultraThinMaterial)
                            .overlay(
                                RoundedRectangle(cornerRadius: 24, style: .continuous)
                                    .fill(Color.white.opacity(0.10))
                            )
                            .overlay(
                                RoundedRectangle(cornerRadius: 24, style: .continuous)
                                    .stroke(Color.white.opacity(0.4), lineWidth: 1)
                            )
                    )
                    Spacer()
                }
                .padding(.horizontal, 14)
                .padding(.top, geometry.safeAreaInsets.top + 8)

                if showUnlockBanner {
                    VStack {
                        HStack(spacing: 10) {
                            Image(systemName: "sparkles")
                                .foregroundStyle(.yellow)
                            Text("Next level unlocked!")
                                .font(.system(size: 16, weight: .bold, design: .rounded))
                            Button("Back to Puzzles") {
                                cancelPendingTransition()
                                dismiss()
                            }
                            .buttonStyle(PillButtonStyle(tint: .blue, minHeight: 38))
                        }
                        .padding(.horizontal, 16)
                        .padding(.vertical, 10)
                        .background(.ultraThinMaterial, in: Capsule(style: .continuous))
                        .overlay(
                            Capsule(style: .continuous)
                                .stroke(Color.white.opacity(0.35), lineWidth: 1)
                        )
                        Spacer()
                    }
                    .padding(.top, geometry.safeAreaInsets.top + 56)
                    .transition(.move(edge: .top).combined(with: .opacity))
                }

                if showCelebration {
                    CelebrationOverlay(
                        message: celebrationMessage,
                        isFinal: isFinalCelebration,
                        phase: sparklePhase
                    )
                    .transition(.opacity.combined(with: .scale))
                }
            }
        }
        .ignoresSafeArea(edges: .bottom)
        .navigationBarBackButtonHidden(true)
        .toolbar(.hidden, for: .navigationBar)
        .onAppear {
            didHandleCompletion = false
            showCelebration = false
            showUnlockBanner = false
            currentPuzzle = puzzle
        }
        .onDisappear {
            cancelPendingTransition()
        }
    }

    // MARK: - Scene
    private func configureScene(size: CGSize) {
        let resolvedSize = size == .zero ? CGSize(width: 700, height: 700) : size
        let puzzleId = currentPuzzle.id
        let pieceCount = level.pieceCount
        let sourceImage = puzzleRepository.loadGameImage(for: currentPuzzle)
        let hintsEnabled = settingsRepository.settings.hintsEnabled
        let rotationMode = settingsRepository.settings.rotationMode

        scene.size = resolvedSize
        scene.scaleMode = .resizeFill

        let definition = PuzzleGenerator.makeDefinition(
            puzzleId: puzzleId,
            pieceCount: pieceCount,
            sceneSize: resolvedSize,
            rotationMode: rotationMode
        )
        scene.configure(
            definition: definition,
            sourceImage: sourceImage,
            hintsEnabled: hintsEnabled,
            rotationMode: rotationMode
        )

        scene.onPiecePlaced = { _ in
            guard settingsRepository.settings.soundEnabled else { return }
            let generator = UIImpactFeedbackGenerator(style: .light)
            generator.impactOccurred()
        }

        scene.onPuzzleCompleted = {
            handlePuzzleCompleted(puzzleId: puzzleId, pieceCount: pieceCount)
        }
    }

    private func handlePuzzleCompleted(puzzleId: String, pieceCount: Int) {
        guard puzzleId == currentPuzzle.id, !didHandleCompletion else { return }
        didHandleCompletion = true

        let totalPuzzlesInLevel = puzzleRepository.getPuzzles(pieceCount: pieceCount).count
        let update = progressRepository.markCompleted(
            puzzleId: puzzleId,
            pieceCount: pieceCount,
            totalPuzzlesInLevel: totalPuzzlesInLevel
        )

        if settingsRepository.settings.soundEnabled {
            AudioServicesPlaySystemSound(1108)
        }

        isFinalCelebration = update.didReachFinalLevelCompletion
        celebrationMessage = update.didReachFinalLevelCompletion ? "Puzzle Champion!" : "Great job!"
        sparklePhase = 0

        withAnimation(.spring(response: 0.32, dampingFraction: 0.82)) {
            showCelebration = true
            showUnlockBanner = update.didUnlockNextLevel
        }

        withAnimation(.easeOut(duration: 0.8)) {
            sparklePhase = 1
        }

        scheduleNextStep()
    }

    private func scheduleNextStep() {
        cancelPendingTransition()
        let workItem = DispatchWorkItem {
            withAnimation(.easeOut(duration: 0.2)) {
                showCelebration = false
                showUnlockBanner = false
            }

            if let nextPuzzle = nextPuzzleInCurrentLevel() {
                currentPuzzle = nextPuzzle
            } else {
                dismiss()
            }
        }
        pendingTransition = workItem
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.0, execute: workItem)
    }

    private func cancelPendingTransition() {
        pendingTransition?.cancel()
        pendingTransition = nil
    }

    private func nextPuzzleInCurrentLevel() -> PuzzleImage? {
        let puzzles = puzzleRepository.getPuzzles(pieceCount: level.pieceCount)
        guard let currentIndex = puzzles.firstIndex(where: { $0.id == currentPuzzle.id }) else {
            return puzzles.first
        }
        let nextIndex = currentIndex + 1
        guard nextIndex < puzzles.count else { return nil }
        return puzzles[nextIndex]
    }
}

private struct CelebrationOverlay: View {
    let message: String
    let isFinal: Bool
    let phase: CGFloat

    var body: some View {
        ZStack {
            ForEach(Array(stripeOffsets.enumerated()), id: \.offset) { index, offset in
                Image(systemName: "sparkle")
                    .font(.system(size: index % 2 == 0 ? 26 : 18, weight: .bold))
                    .foregroundStyle(index % 2 == 0 ? .yellow : .white)
                    .offset(
                        x: offset.x * (0.55 + phase * 1.1),
                        y: offset.y * (0.55 + phase * 1.1)
                    )
                    .opacity(Double(1.0 - min(phase * 0.75, 0.7)))
            }

            VStack(spacing: 8) {
                Text(message)
                    .font(.system(size: isFinal ? 42 : 38, weight: .heavy, design: .rounded))
                    .multilineTextAlignment(.center)
                if isFinal {
                    Text("All 20-piece puzzles complete!")
                        .font(.system(size: 18, weight: .bold, design: .rounded))
                }
            }
            .foregroundStyle(.white)
            .padding(.horizontal, 30)
            .padding(.vertical, 20)
            .background(.black.opacity(0.36), in: RoundedRectangle(cornerRadius: 24, style: .continuous))
        }
        .allowsHitTesting(false)
    }

    private var stripeOffsets: [CGPoint] {
        [
            CGPoint(x: -160, y: -70),
            CGPoint(x: -118, y: 20),
            CGPoint(x: -68, y: -95),
            CGPoint(x: -22, y: 84),
            CGPoint(x: 32, y: -84),
            CGPoint(x: 72, y: 70),
            CGPoint(x: 116, y: -18),
            CGPoint(x: 158, y: 58)
        ]
    }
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
