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
    @State private var sceneKey = UUID()
    @State private var activePuzzleId: String
    @State private var activePuzzle: PuzzleImage
    @State private var activePieceCount: Int
    @State private var sessionStreakInLevel: Int
    @State private var didHandleCompletion = false
    @State private var showCelebration = false
    @State private var showUnlockBanner = false
    @State private var unlockBannerMessage = "Next level unlocked!"
    @State private var celebrationMessage = "Great job!"
    @State private var isFinalCelebration = false
    @State private var sparklePhase: CGFloat = 0
    @State private var pendingTransition: DispatchWorkItem?

    init(puzzle: PuzzleImage, level: PuzzleLevel) {
        self.puzzle = puzzle
        self.level = level
        _activePuzzleId = State(initialValue: puzzle.id)
        _activePuzzle = State(initialValue: puzzle)
        _activePieceCount = State(initialValue: level.pieceCount)
        _sessionStreakInLevel = State(initialValue: 0)
    }

    // MARK: - Body
    var body: some View {
        GeometryReader { geometry in
            ZStack {
                SpriteView(scene: scene)
                    .id(sceneKey)
                    .ignoresSafeArea()
                    .onAppear {
                        rebuildScene(size: geometry.size)
                    }
                    .onChange(of: geometry.size) { newSize in
                        rebuildScene(size: newSize)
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
                        .buttonStyle(GameFloatingCapsuleButtonStyle(tint: .blue))

                        Spacer()

                        if settingsRepository.settings.hintsEnabled {
                            Button {
                                scene.flashHint()
                            } label: {
                                Label("Hint", systemImage: "lightbulb.fill")
                            }
                            .buttonStyle(GameFloatingCapsuleButtonStyle(tint: .orange))
                        }
                    }
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                    Spacer()
                }
                .padding(.horizontal, 14)
                .padding(.top, geometry.safeAreaInsets.top + 8)
                .zIndex(2)

                if showUnlockBanner {
                    VStack {
                        HStack(spacing: 10) {
                            Image(systemName: "sparkles")
                                .foregroundStyle(.yellow)
                            Text(unlockBannerMessage)
                                .font(.system(size: 16, weight: .bold, design: .rounded))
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
        .onDisappear {
            cancelPendingTransition()
        }
    }

    // MARK: - Scene
    private func rebuildScene(size: CGSize) {
        scene = makeScene(size: size)
    }

    private func makeScene(size: CGSize) -> PuzzleScene {
        let resolvedSize = size == .zero ? CGSize(width: 700, height: 700) : size
        let pieceCount = activePieceCount
        let puzzleId = activePuzzleId
        let sourceImage = puzzleRepository.loadGameImage(for: activePuzzle)
        let hintsEnabled = settingsRepository.settings.hintsEnabled
        let rotationMode = settingsRepository.settings.rotationMode

        let nextScene = PuzzleScene(size: resolvedSize)
        nextScene.scaleMode = .resizeFill

        let definition = PuzzleGenerator.makeDefinition(
            puzzleId: puzzleId,
            pieceCount: pieceCount,
            sceneSize: resolvedSize,
            rotationMode: rotationMode
        )
        nextScene.configure(
            definition: definition,
            sourceImage: sourceImage,
            hintsEnabled: hintsEnabled,
            rotationMode: rotationMode
        )

        nextScene.onPiecePlaced = { _ in
            guard settingsRepository.settings.soundEnabled else { return }
            let generator = UIImpactFeedbackGenerator(style: .light)
            generator.impactOccurred()
        }

        nextScene.onPuzzleCompleted = {
            handlePuzzleCompleted(puzzleId: puzzleId, pieceCount: pieceCount)
        }

        return nextScene
    }

    private func prepareForNextPuzzleTransition(size: CGSize) {
        didHandleCompletion = false
        withAnimation(.easeOut(duration: 0.2)) {
            showCelebration = false
            showUnlockBanner = false
        }
        rebuildScene(size: size)
    }

    private func handlePuzzleCompleted(puzzleId: String, pieceCount: Int) {
        guard puzzleId == activePuzzleId, pieceCount == activePieceCount, !didHandleCompletion else { return }
        didHandleCompletion = true

        let totalPuzzlesInLevel = puzzleRepository.getPuzzles(pieceCount: pieceCount).count
        _ = progressRepository.markCompleted(
            puzzleId: puzzleId,
            pieceCount: pieceCount,
            totalPuzzlesInLevel: totalPuzzlesInLevel
        )

        if settingsRepository.settings.soundEnabled {
            AudioServicesPlaySystemSound(1108)
        }

        sparklePhase = 0
        let nextSessionStreakInLevel = sessionStreakInLevel + 1
        sessionStreakInLevel = nextSessionStreakInLevel
        let nextAction = decideNextAfterCompletion(
            currentPieceCount: pieceCount,
            completedPuzzleId: puzzleId,
            sessionStreakInCurrentLevel: nextSessionStreakInLevel
        )

        switch nextAction {
        case .finishedLastLevel:
            isFinalCelebration = true
            celebrationMessage = "Puzzle Champion!"
            withAnimation(.spring(response: 0.32, dampingFraction: 0.82)) {
                showCelebration = true
                showUnlockBanner = false
            }
            withAnimation(.easeOut(duration: 0.8)) {
                sparklePhase = 1
            }
        case .levelUp(let nextPieceCount, _):
            isFinalCelebration = false
            celebrationMessage = "Great job!"
            unlockBannerMessage = "Level Up! \(nextPieceCount) Pieces"
            withAnimation(.spring(response: 0.32, dampingFraction: 0.82)) {
                showCelebration = true
                showUnlockBanner = true
            }
            withAnimation(.easeOut(duration: 0.8)) {
                sparklePhase = 1
            }
            scheduleNextStep(action: nextAction)
        case .continueSameLevel:
            isFinalCelebration = false
            celebrationMessage = "Great job!"
            withAnimation(.spring(response: 0.32, dampingFraction: 0.82)) {
                showCelebration = true
                showUnlockBanner = false
            }
            withAnimation(.easeOut(duration: 0.8)) {
                sparklePhase = 1
            }
            scheduleNextStep(action: nextAction)
        }
    }

    private func decideNextAfterCompletion(
        currentPieceCount: Int,
        completedPuzzleId: String,
        sessionStreakInCurrentLevel: Int
    ) -> NextAction {
        if currentPieceCount == lastLevelPieceCount {
            let allPuzzles = puzzleRepository.getPuzzles(pieceCount: currentPieceCount)
            let completedIds = progressRepository.completedPuzzleIds(pieceCount: currentPieceCount)
            let isLastLevelCompleted = !allPuzzles.isEmpty && allPuzzles.allSatisfy { completedIds.contains($0.id) }
            if isLastLevelCompleted {
                return .finishedLastLevel
            }

            if let nextPuzzleId = randomPuzzleId(pieceCount: currentPieceCount, excludingPuzzleId: completedPuzzleId) {
                return .continueSameLevel(nextPuzzleId: nextPuzzleId)
            }

            return .finishedLastLevel
        }

        if sessionStreakInCurrentLevel >= 3,
           let nextPieceCount = progressRepository.nextLevel(after: currentPieceCount),
           let nextPuzzleId = randomPuzzleId(pieceCount: nextPieceCount, excludingPuzzleId: nil) {
            return .levelUp(nextPieceCount: nextPieceCount, nextPuzzleId: nextPuzzleId)
        }

        if let nextPuzzleId = randomPuzzleId(pieceCount: currentPieceCount, excludingPuzzleId: completedPuzzleId) {
            return .continueSameLevel(nextPuzzleId: nextPuzzleId)
        }

        if let nextPuzzleId = randomPuzzleId(pieceCount: currentPieceCount, excludingPuzzleId: nil) {
            return .continueSameLevel(nextPuzzleId: nextPuzzleId)
        }

        return .finishedLastLevel
    }

    private func scheduleNextStep(action: NextAction) {
        if case .finishedLastLevel = action {
            return
        }

        cancelPendingTransition()
        let delay: TimeInterval
        switch action {
        case .levelUp:
            delay = 1.05
        case .continueSameLevel:
            delay = 0.85
        case .finishedLastLevel:
            delay = 0.85
        }

        let workItem = DispatchWorkItem {
            withAnimation(.easeOut(duration: 0.2)) {
                showCelebration = false
                showUnlockBanner = false
            }

            switch action {
            case .continueSameLevel(let nextPuzzleId):
                guard let nextPuzzle = puzzleForLevel(pieceCount: activePieceCount, puzzleId: nextPuzzleId) else {
                    didHandleCompletion = false
                    return
                }
                activePuzzle = nextPuzzle
                activePuzzleId = nextPuzzle.id
            case .levelUp(let nextPieceCount, let nextPuzzleId):
                guard let nextPuzzle = puzzleForLevel(pieceCount: nextPieceCount, puzzleId: nextPuzzleId) else {
                    didHandleCompletion = false
                    return
                }
                activePieceCount = nextPieceCount
                sessionStreakInLevel = 0
                activePuzzle = nextPuzzle
                activePuzzleId = nextPuzzle.id
            case .finishedLastLevel:
                didHandleCompletion = false
                return
            }

            sceneKey = UUID()
            prepareForNextPuzzleTransition(size: scene.size)
        }

        pendingTransition = workItem
        DispatchQueue.main.asyncAfter(deadline: .now() + delay, execute: workItem)
    }

    private func randomPuzzleId(pieceCount: Int, excludingPuzzleId: String?) -> String? {
        let puzzles = puzzleRepository.getPuzzles(pieceCount: pieceCount)
        guard !puzzles.isEmpty else { return nil }

        let completedIds = progressRepository.completedPuzzleIds(pieceCount: pieceCount)
        let uncompleted = puzzles.filter { puzzle in
            !completedIds.contains(puzzle.id) && puzzle.id != excludingPuzzleId
        }
        if let randomUncompleted = uncompleted.randomElement() {
            return randomUncompleted.id
        }

        let fallbackCandidates = puzzles.filter { $0.id != excludingPuzzleId }
        return (fallbackCandidates.isEmpty ? puzzles : fallbackCandidates).randomElement()?.id
    }

    private func puzzleForLevel(pieceCount: Int, puzzleId: String) -> PuzzleImage? {
        puzzleRepository.getPuzzles(pieceCount: pieceCount).first(where: { $0.id == puzzleId })
    }

    private func cancelPendingTransition() {
        pendingTransition?.cancel()
        pendingTransition = nil
    }

    private var lastLevelPieceCount: Int {
        PuzzleLevel.allLevels.map(\.pieceCount).max() ?? 20
    }

    private enum NextAction {
        case continueSameLevel(nextPuzzleId: String)
        case levelUp(nextPieceCount: Int, nextPuzzleId: String)
        case finishedLastLevel
    }
}

private struct GameFloatingCapsuleButtonStyle: ButtonStyle {
    let tint: Color

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 15, weight: .heavy, design: .rounded))
            .foregroundStyle(.white)
            .padding(.horizontal, 14)
            .frame(minHeight: 40)
            .background(
                Capsule(style: .continuous)
                    .fill(.ultraThinMaterial)
                    .overlay(
                        Capsule(style: .continuous)
                            .fill(tint.opacity(0.20))
                    )
                    .overlay(
                        Capsule(style: .continuous)
                            .stroke(Color.white.opacity(0.35), lineWidth: 1)
                    )
            )
            .shadow(color: Color.black.opacity(0.12), radius: 6, y: 3)
            .scaleEffect(configuration.isPressed ? 0.95 : 1.0)
            .animation(.spring(response: 0.24, dampingFraction: 0.72), value: configuration.isPressed)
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
