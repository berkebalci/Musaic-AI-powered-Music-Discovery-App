//
//  DiscoveryContainerView.swift
//  NlpMusicRecomSystem
//

import SwiftUI

struct DiscoveryContainerView: View {

    @ObservedObject var viewModel: DiscoveryViewModel
    @ObservedObject var audioPlayer: AudioPlayerViewModel

    var body: some View {
        ZStack {
            GradientBackground()

            Group {
                switch viewModel.state {
                case .landing:
                    DiscoveryLandingView(viewModel: viewModel, audioPlayer: audioPlayer)
                        .transition(.opacity)

                case .moodInput:
                    MoodInputView(viewModel: viewModel)
                        .transition(.asymmetric(
                            insertion: .move(edge: .leading).combined(with: .opacity),
                            removal: .move(edge: .leading).combined(with: .opacity)
                        ))

                case .loading:
                    LoadingView()
                        .transition(.opacity)

                case .swipeCards:
                    DiscoverySwipeView(viewModel: viewModel, audioPlayer: audioPlayer)
                        .transition(.asymmetric(
                            insertion: .move(edge: .trailing).combined(with: .opacity),
                            removal: .move(edge: .trailing).combined(with: .opacity)
                        ))

                case .empty:
                    emptyStateView
                        .transition(.opacity)

                case .error(let message):
                    errorView(message: message)
                        .transition(.opacity)
                }
            }
            .animation(.easeInOut(duration: 0.4), value: viewModel.state)
        }
    }

    // MARK: - Empty State

    private var emptyStateView: some View {
        VStack(spacing: 24) {
            Spacer()

            Image(systemName: "checkmark.circle.fill")
                .font(.system(size: 56))
                .foregroundStyle(Theme.primary)

            Text(AppStrings.Discovery.EmptyState.title)
                .font(Theme.titleFont)
                .foregroundColor(Theme.textPrimary)

            Text(AppStrings.Discovery.EmptyState.message)
                .font(Theme.bodyFont)
                .foregroundColor(Theme.textSecondary)
                .multilineTextAlignment(.center)

            Button {
                viewModel.goBackToMoodInput()
            } label: {
                Text(AppStrings.Discovery.EmptyState.button)
                    .font(Theme.captionFont)
                    .foregroundColor(.white)
                    .padding(.horizontal, 32)
                    .padding(.vertical, 14)
                    .background(Theme.primary)
                    .clipShape(Capsule())
            }
            .padding(.top, 8)

            Spacer()
            Spacer()
        }
        .padding()
    }

    // MARK: - Error State

    private func errorView(message: String) -> some View {
        VStack(spacing: 24) {
            Spacer()

            Image(systemName: "exclamationmark.triangle.fill")
                .font(.system(size: 48))
                .foregroundStyle(Theme.accentPink)

            Text(AppStrings.Discovery.ErrorState.title)
                .font(Theme.headlineFont)
                .foregroundColor(Theme.textPrimary)

            Text(message)
                .font(Theme.bodyFont)
                .foregroundColor(Theme.textSecondary)
                .multilineTextAlignment(.center)

            Button {
                viewModel.goBackToMoodInput()
            } label: {
                Text(AppStrings.Discovery.ErrorState.retryButton)
                    .font(Theme.captionFont)
                    .foregroundColor(.white)
                    .padding(.horizontal, 32)
                    .padding(.vertical, 14)
                    .background(Theme.primary)
                    .clipShape(Capsule())
            }

            Spacer()
            Spacer()
        }
        .padding()
    }
}
