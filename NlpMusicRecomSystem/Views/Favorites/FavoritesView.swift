//
//  FavoritesView.swift
//  NlpMusicRecomSystem
//

import SwiftUI

struct FavoritesView: View {

    @ObservedObject var viewModel: FavoritesViewModel
    @ObservedObject var audioPlayer: AudioPlayerViewModel
    @State private var showSearch = false

    var body: some View {
        ZStack(alignment: .bottom) {
            GradientBackground()

            VStack(spacing: 0) {
                // Header
                header
                    .padding(.horizontal, 20)
                    .padding(.top, 8)

                // Search bar
                if showSearch {
                    searchBar
                        .padding(.horizontal, 20)
                        .padding(.top, 12)
                        .transition(.move(edge: .top).combined(with: .opacity))
                }

                // Loading indicator
                if viewModel.isLoading && viewModel.favorites.isEmpty {
                    Spacer()
                    ProgressView()
                        .tint(Theme.primary)
                        .scaleEffect(1.2)
                    Text(AppStrings.Favorites.loading)
                        .font(Theme.bodyFont)
                        .foregroundColor(Theme.textSecondary)
                        .padding(.top, 12)
                    Spacer()
                } else if viewModel.filteredFavorites.isEmpty {
                    // Empty state
                    emptyState
                } else {
                    // Song list
                    songList
                }

                Spacer()
                    .frame(height: 0)
            }

            // Mini Player
            if audioPlayer.currentSong != nil {
                MiniPlayerView(audioPlayer: audioPlayer)
                    .padding(.horizontal, 16)
                    .padding(.bottom, 90)
                    .transition(.move(edge: .bottom))
            }
        }
        .task {
            // No-op unless favorites were never loaded or a like was submitted since.
            await viewModel.loadFavoritesIfNeeded()
        }
    }

    // MARK: - Header

    private var header: some View {
        HStack {
            

            Spacer()

            Text(AppStrings.Favorites.title)
                .font(Theme.headlineFont)
                .foregroundColor(Theme.textPrimary)

            Spacer()

            Button {
                withAnimation(.spring(response: 0.3)) {
                    showSearch.toggle()
                }
            } label: {
                Image(systemName: "magnifyingglass")
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundColor(Theme.textPrimary)
            }
        }
        .padding(.vertical, 12)
    }

    // MARK: - Search Bar

    private var searchBar: some View {
        HStack(spacing: 8) {
            Image(systemName: "magnifyingglass")
                .foregroundColor(Theme.textTertiary)

            TextField("", text: $viewModel.searchText,
                      prompt: Text(AppStrings.Favorites.searchPlaceholder)
                        .foregroundColor(Theme.textTertiary)
            )
            .foregroundColor(Theme.textPrimary)

            if !viewModel.searchText.isEmpty {
                Button {
                    viewModel.searchText = ""
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundColor(Theme.textTertiary)
                }
            }
        }
        .padding(12)
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(Theme.secondaryBg)
        )
    }

    // MARK: - Song List

    private var songList: some View {
        ScrollView {
            LazyVStack(spacing: 4) {
                ForEach(viewModel.filteredFavorites) { song in
                    SongRowView(
                        song: song,
                        isPlaying: audioPlayer.currentSong?.id == song.id && audioPlayer.isPlaying,
                        onPlay: {
                            Task {
                                await viewModel.playSong(song, audioPlayer: audioPlayer)
                            }
                        }
                    )
                }
            }
            .padding(.horizontal, 12)
            .padding(.top, 8)
            .padding(.bottom, audioPlayer.currentSong != nil ? 160 : 100)
        }
    }

    // MARK: - Empty State

    private var emptyState: some View {
        VStack(spacing: 16) {
            Spacer()

            Image(systemName: "heart.slash")
                .font(.system(size: 48))
                .foregroundColor(Theme.textTertiary)

            Text(AppStrings.Favorites.emptyTitle)
                .font(Theme.headlineFont)
                .foregroundColor(Theme.textSecondary)

            Text(AppStrings.Favorites.emptyMessage)
                .font(Theme.bodyFont)
                .foregroundColor(Theme.textTertiary)
                .multilineTextAlignment(.center)

            Spacer()
            Spacer()
        }
    }
}
