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
    @State private var importErrorMessage: String?

    private let columns = [
        GridItem(.flexible(), spacing: 16),
        GridItem(.flexible(), spacing: 16)
    ]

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
                        SoftCard(minHeight: 190) {
                            VStack(spacing: 10) {
                                Image(systemName: isImportingPhoto ? "hourglass" : "photo.badge.plus")
                                    .font(.system(size: 36, weight: .black))
                                    .foregroundStyle(Color.blue.opacity(0.86))
                                Text(isImportingPhoto ? "Importing..." : "Add Photo")
                                    .font(.system(size: 22, weight: .black, design: .rounded))
                                    .foregroundStyle(.primary)
                                Text("Use your own picture")
                                    .font(.system(size: 14, weight: .semibold, design: .rounded))
                                    .foregroundStyle(.secondary)
                            }
                            .frame(maxWidth: .infinity)
                        }
                    }
                    .disabled(isImportingPhoto)

                    ForEach(puzzles) { puzzle in
                        NavigationLink {
                            GameContainerView(puzzle: puzzle, level: level)
                        } label: {
                            SoftCard(minHeight: 190) {
                                VStack(alignment: .leading, spacing: 10) {
                                    PuzzlePreviewView(puzzle: puzzle)
                                        .environmentObject(puzzleRepository)

                                    HStack(alignment: .top, spacing: 8) {
                                        Text(puzzle.title)
                                            .font(.system(size: 18, weight: .heavy, design: .rounded))
                                            .foregroundStyle(.primary)
                                            .lineLimit(2)

                                        Spacer(minLength: 6)

                                        if progressRepository.isCompleted(puzzleId: puzzle.id, pieceCount: level.pieceCount) {
                                            BadgeView(kind: .done)
                                        }
                                    }
                                }
                            }
                        }
                        .buttonStyle(SpringScaleButtonStyle())
                    }
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 20)
            }
        }
        .easyPuzzleBackground()
        .navigationTitle("Pick a Puzzle")
        .task(id: selectedPhotoItem?.itemIdentifier) {
            await importSelectedPhotoIfNeeded()
        }
        .alert(
            "Import Failed",
            isPresented: Binding(
                get: { importErrorMessage != nil },
                set: { isPresented in
                    if !isPresented { importErrorMessage = nil }
                }
            )
        ) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(importErrorMessage ?? "")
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
                importErrorMessage = "The selected photo could not be loaded."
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
            importErrorMessage = "Unable to import photo right now. Please try again."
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
                .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        }
        .frame(maxWidth: .infinity)
        .frame(height: 108)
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
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        } else if let bundledName = puzzle.bundledResourceName, UIImage(named: bundledName) != nil {
            Image(bundledName)
                .resizable()
                .scaledToFill()
                .frame(maxWidth: .infinity, maxHeight: .infinity)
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
