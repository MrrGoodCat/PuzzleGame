//
//  PuzzleSelectView.swift
//  EasyPuzzle
//
//  Created by Codex.
//

import SwiftUI
import PhotosUI
import UIKit

/// Grid of puzzles for a selected level.
struct PuzzleSelectView: View {
    @EnvironmentObject private var puzzleRepository: PuzzleRepository
    @EnvironmentObject private var progressRepository: ProgressRepository

    let level: PuzzleLevel

    @State private var selectedPhotoItem: PhotosPickerItem?
    @State private var isImportingPhoto = false
    @State private var errorAlertTitle = "Error"
    @State private var errorMessage: String?
    @State private var selectedPuzzleForGame: PuzzleImage?
    @State private var isShowingGame = false
    @State private var puzzlePendingDeletion: PuzzleImage?

    private let columns = [
        GridItem(.flexible(), spacing: 16),
        GridItem(.flexible(), spacing: 16)
    ]
    private let cardAspectRatio: CGFloat = 0.82

    private var puzzles: [PuzzleImage] {
        puzzleRepository.getPuzzles(pieceCount: level.pieceCount)
    }

    // MARK: - Body
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                HStack {
                    Text("\(progressRepository.completionCount(pieceCount: level.pieceCount)) completed")
                        .font(.system(size: 20, weight: .heavy, design: .rounded))
                        .foregroundStyle(.secondary)

                    Spacer()
                }
                .padding(.horizontal, 20)
                .padding(.top, 8)

                LazyVGrid(columns: columns, spacing: 16) {
                    PhotosPicker(selection: $selectedPhotoItem, matching: .images, photoLibrary: .shared()) {
                        SoftCard(minHeight: 0) {
                            VStack(alignment: .leading, spacing: 8) {
                                RoundedRectangle(cornerRadius: 16, style: .continuous)
                                    .fill(Color.white.opacity(0.38))
                                    .overlay {
                                        Image(systemName: isImportingPhoto ? "hourglass" : "photo.badge.plus")
                                            .font(.system(size: 30, weight: .black))
                                            .foregroundStyle(Color.blue.opacity(0.86))
                                    }
                                    .aspectRatio(4.0 / 3.0, contentMode: .fit)

                                Text(isImportingPhoto ? "Importing..." : "Add Photo")
                                    .font(.system(size: 13, weight: .semibold, design: .rounded))
                                    .foregroundStyle(.secondary)
                                    .lineLimit(1)
                            }
                        }
                        .frame(maxWidth: .infinity)
                        .aspectRatio(cardAspectRatio, contentMode: .fit)
                    }
                    .disabled(isImportingPhoto)

                    ForEach(puzzles) { puzzle in
                        puzzleCard(for: puzzle)
                    }
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 20)
            }
        }
        .easyPuzzleBackground()
        .navigationTitle("Pick a Puzzle")
        .navigationDestination(isPresented: $isShowingGame) {
            if let selectedPuzzleForGame {
                GameContainerView(puzzle: selectedPuzzleForGame, level: level)
            } else {
                EmptyView()
            }
        }
        .task(id: selectedPhotoItem?.itemIdentifier) {
            await importSelectedPhotoIfNeeded()
        }
        .alert(
            errorAlertTitle,
            isPresented: Binding(
                get: { errorMessage != nil },
                set: { isPresented in
                    if !isPresented { errorMessage = nil }
                }
            )
        ) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(errorMessage ?? "")
        }
    }

    // MARK: - Import
    @MainActor
    private func importSelectedPhotoIfNeeded() async {
        guard let selectedPhotoItem else { return }

        isImportingPhoto = true
        defer {
            isImportingPhoto = false
            self.selectedPhotoItem = nil
        }

        do {
            guard let imageData = try await selectedPhotoItem.loadTransferable(type: Data.self),
                  !imageData.isEmpty,
                  UIImage(data: imageData) != nil else {
                showError(title: "Import Failed", message: "The selected photo could not be loaded.")
                return
            }

            let userPuzzleCount = puzzles.filter { $0.source == .user }.count + 1
            let title = "Photo \(userPuzzleCount)"
            _ = try puzzleRepository.addUserPuzzle(
                imageData: imageData,
                title: title,
                pieceCount: level.pieceCount
            )
        } catch {
            showError(title: "Import Failed", message: "Unable to import photo right now. Please try again.")
        }
    }

    private func showError(title: String, message: String) {
        errorAlertTitle = title
        errorMessage = message
    }

    @ViewBuilder
    private func puzzleCard(for puzzle: PuzzleImage) -> some View {
        if puzzle.source == .user {
            puzzleCardButton(for: puzzle)
                .contextMenu {
                    Button("Delete", role: .destructive) {
                        puzzlePendingDeletion = puzzle
                    }
                }
                .alert("Delete Puzzle?", isPresented: deleteAlertBinding(for: puzzle)) {
                    Button("Delete", role: .destructive) {
                        deletePuzzle(puzzle)
                    }
                    Button("Cancel", role: .cancel) {
                        puzzlePendingDeletion = nil
                    }
                } message: {
                    Text("This photo puzzle will be removed permanently.")
                }
        } else {
            puzzleCardButton(for: puzzle)
        }
    }

    private func puzzleCardButton(for puzzle: PuzzleImage) -> some View {
        Button {
            selectedPuzzleForGame = puzzle
            isShowingGame = true
        } label: {
            SoftCard(minHeight: 0) {
                VStack(alignment: .leading, spacing: 8) {
                    PuzzlePreviewView(puzzle: puzzle)
                        .environmentObject(puzzleRepository)

                    HStack(spacing: 6) {
                        Text(puzzle.title)
                            .font(.system(size: 13, weight: .semibold, design: .rounded))
                            .foregroundStyle(.secondary)
                            .lineLimit(1)

                        Spacer(minLength: 6)

                        if progressRepository.isCompleted(puzzleId: puzzle.id, pieceCount: level.pieceCount) {
                            Image(systemName: "checkmark.seal.fill")
                                .font(.system(size: 14, weight: .bold))
                                .foregroundStyle(.green)
                        }
                    }
                }
            }
            .frame(maxWidth: .infinity)
            .aspectRatio(cardAspectRatio, contentMode: .fit)
        }
        .buttonStyle(SpringScaleButtonStyle())
    }

    private func deleteAlertBinding(for puzzle: PuzzleImage) -> Binding<Bool> {
        Binding(
            get: { puzzlePendingDeletion?.id == puzzle.id },
            set: { isPresented in
                if !isPresented, puzzlePendingDeletion?.id == puzzle.id {
                    puzzlePendingDeletion = nil
                }
            }
        )
    }

    private func deletePuzzle(_ puzzle: PuzzleImage) {
        defer { puzzlePendingDeletion = nil }

        do {
            try puzzleRepository.deleteUserPuzzle(id: puzzle.id)
            progressRepository.removePuzzleFromProgress(puzzleId: puzzle.id, pieceCount: puzzle.levelPieceCount)

            if selectedPuzzleForGame?.id == puzzle.id {
                selectedPuzzleForGame = nil
                isShowingGame = false
            }
        } catch {
            showError(title: "Delete Failed", message: "Unable to delete this puzzle right now. Please try again.")
        }
    }
}

private struct PuzzlePreviewView: View {
    @EnvironmentObject private var puzzleRepository: PuzzleRepository

    let puzzle: PuzzleImage

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(Color.white.opacity(0.35))

            previewContent
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .clipped()
                .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        }
        .frame(maxWidth: .infinity)
        .aspectRatio(4.0 / 3.0, contentMode: .fit)
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .stroke(Color.white.opacity(0.75), lineWidth: 1)
        )
    }

    @ViewBuilder
    private var previewContent: some View {
        if let preview = puzzleRepository.previewImage(for: puzzle) {
            Image(uiImage: preview)
                .resizable()
                .scaledToFill()
        } else if let bundledName = puzzle.bundledResourceName, UIImage(named: bundledName) != nil {
            Image(bundledName)
                .resizable()
                .scaledToFill()
        } else {
            Image(systemName: puzzle.systemImageName ?? "photo")
                .font(.system(size: 34, weight: .bold))
                .foregroundStyle(.orange)
        }
    }
}

#Preview {
    let container = DependencyContainer()
    return NavigationStack {
        PuzzleSelectView(level: PuzzleLevel(pieceCount: 4))
            .environmentObject(container.puzzleRepository)
            .environmentObject(container.progressRepository)
            .environmentObject(container.settingsRepository)
    }
}
