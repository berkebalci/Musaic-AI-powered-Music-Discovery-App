//
//  DiscoverySwipeView.swift
//  NlpMusicRecomSystem
//

import SwiftUI

struct DiscoverySwipeView: View {

    @ObservedObject var viewModel: DiscoveryViewModel
    @ObservedObject var audioPlayer: AudioPlayerViewModel

    var body: some View {
        VStack(spacing: 0) {
            // Top bar
            topBar
                .padding(.horizontal, 20)
                .padding(.top, 8)

            Spacer()

            // Card Stack
            CardStackView(viewModel: viewModel)
                .frame(height: 360)

            Spacer()
                .frame(height: 20)

            // Song info
            if let song = viewModel.currentSong {
                songInfoSection(song: song)
            }

            Spacer()
                .frame(height: 16)

            // Audio progress bar
            audioProgressBar
                .padding(.horizontal, 60)

            Spacer()
                .frame(height: 12)

            // Apple Music link + attribution (required when previews are provided)
            if let song = viewModel.currentSong {
                VStack(spacing: 6) {
                    OpenInAppleMusicButton(song: song, style: .full)
                    AppleMusicAttributionLabel()
                }
                .padding(.horizontal, 32)
            }

            Spacer()
                .frame(height: 12)

            // Action buttons
            if let song = viewModel.currentSong {
                ActionButtonsView(
                    isPlaying: audioPlayer.currentSong?.id == song.id && audioPlayer.isPlaying,
                    onDislike: {
                        Task {
                            //audioPlayer.stop()
                            await viewModel.swipeLeft(on: song)
                           }
                    },
                    onPlay: {
                        audioPlayer.play(song: song)
                    },
                    onLike: {
                        Task {
                            //audioPlayer.stop()
                            await viewModel.swipeRight(on: song)
                            }
                    }
                )
            }

            Spacer()
                .frame(height: 100)
        }
    }

    // MARK: - Top Bar

    private var topBar: some View {
        HStack {
            Button {
                viewModel.goBackToMoodInput()
            } label: {
                ZStack {}
            }

            Spacer()

            // Mood indicator
            Capsule()
                
                .frame(width: 40, height: 4)

            Spacer()

           
        }
    }

    // MARK: - Song Info

    private func songInfoSection(song: Song) -> some View {
        VStack(spacing: 8) {
            HStack(alignment: .center) {
                Text(song.title)
                    .font(.system(size: 24, weight: .bold, design: .rounded))
                    .foregroundColor(Theme.textPrimary)

                Spacer()

                // Explicit label placeholder
                
            }

            HStack {
                Text(song.artistName)
                    .font(Theme.bodyFont)
                    .foregroundColor(Theme.textSecondary)
                Spacer()
            }

        }
        .padding(.horizontal, 32)
    }

    // MARK: - Tag Chip

    private func tagChip(icon: String, text: String) -> some View {
        HStack(spacing: 4) {
            Image(systemName: icon)
                .font(.system(size: 10))
            Text(text)
                .font(.system(size: 12, weight: .medium))
        }
        .foregroundColor(Theme.accentCyan)
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(
            Capsule()
                .fill(Theme.accentCyan.opacity(0.1))
        )
        .overlay(
            Capsule()
                .stroke(Theme.accentCyan.opacity(0.2), lineWidth: 0.5)
        )
    }

    // MARK: - Audio Progress

    private var audioProgressBar: some View {
        GeometryReader { geometry in
            ZStack(alignment: .leading) {
                Capsule()
                    .fill(Theme.cardSurface)
                    .frame(height: 3)

                Capsule()
                    .fill(Theme.accentCyan)
                    .frame(
                        width: geometry.size.width * audioPlayer.progressFraction,
                        height: 3
                    )
                    .animation(.linear(duration: 0.1), value: audioPlayer.progressFraction)
            }
        }
        .frame(height: 3)
    }
}
