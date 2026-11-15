//
//  DiscoveryLandingView.swift
//  NlpMusicRecomSystem
//

import SwiftUI

/// The Discovery tab landing screen showing a featured song card stack
/// with a "Start Discovering" CTA that leads to the swipe card flow.
struct DiscoveryLandingView: View {

    @ObservedObject var viewModel: DiscoveryViewModel
    @ObservedObject var audioPlayer: AudioPlayerViewModel

    var body: some View {
        ZStack {
            GradientBackground()

            ScrollView(showsIndicators: false) {
                VStack(spacing: 0) {
                    Spacer()
                        .frame(height: 20)

                    // App title
                    Text(AppStrings.Discovery.landingTitle)
                        .font(.system(size: 28, weight: .bold))
                        .foregroundStyle(
                            LinearGradient(
                                colors: [Theme.primary, Theme.accentPurple],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                        .padding(.bottom, 20)

                    // Featured card stack
                    featuredCardStack
                        .padding(.horizontal, 24)

                    Spacer()
                        .frame(height: 28)

                    // Headline
                    Text(AppStrings.Discovery.readyHeadline)
                        .font(.system(size: 28, weight: .bold))
                        .foregroundColor(Theme.textPrimary)
                        .multilineTextAlignment(.center)
                        .padding(.bottom, 10)

                    // Subtitle
                    Text(AppStrings.Discovery.readySubtitle)
                        .font(Theme.bodyFont)
                        .foregroundColor(Theme.textSecondary)
                        .multilineTextAlignment(.center)
                        .lineSpacing(2)
                        .padding(.horizontal, 32)
                        .padding(.bottom, 28)

                    // CTA Button
                    startDiscoveringButton
                        .padding(.horizontal, 40)

                    Spacer()
                        .frame(height: 100)
                }
                .frame(maxWidth: .infinity)
            }
        }
    }

    // MARK: - Featured Card Stack

    private var featuredCardStack: some View {
        ZStack {
            // Background cards (parallax/tilted with enhanced angles and visibility)
            backgroundCard(rotation: 10, offsetX: 24, opacity: 0.85)
            backgroundCard(rotation: -8, offsetX: -20, opacity: 0.90)

            // Main featured card
            mainFeaturedCard
        }
        .frame(height: 380)
    }

    private func backgroundCard(rotation: Double, offsetX: CGFloat, opacity: Double) -> some View {
        RoundedRectangle(cornerRadius: 16)
            .fill(
                LinearGradient(
                    colors: [Theme.tertiaryBg, Theme.secondaryBg],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            )
            .overlay(
                RoundedRectangle(cornerRadius: 16)
                    .stroke(Color.white.opacity(0.20), lineWidth: 1)
            )
            .shadow(color: Color.black.opacity(0.4), radius: 10, x: offsetX > 0 ? 5 : -5, y: 6)
            .frame(width: 299, height: 334)
            .rotationEffect(.degrees(rotation))
            .offset(x: offsetX)
            .opacity(opacity)
    }

    private var mainFeaturedCard: some View {
        DiscoveryFeaturedCard()
    }

    // MARK: - Start Discovering Button

    private var startDiscoveringButton: some View {
        Button {
            Task {
                await viewModel.fetchSongsWithDefaultMood()
            }
        } label: {
            Text(AppStrings.Discovery.startDiscovering)
                .font(.system(size: 17, weight: .semibold))
                .foregroundColor(.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 16)
                .background(
                    Capsule()
                        .fill(Theme.primary)
                )
        }
        .buttonStyle(ScaleButtonStyle())
    }
}

// MARK: - Discovery Featured Card

/// Dedicated custom featured card view for the Discovery landing screen.
/// Displays high-resolution artwork and song metadata.
struct DiscoveryFeaturedCard: View {

    // Scaled dimensions (+15% from base 260x320)
    private let cardWidth: CGFloat = 299
    private let cardHeight: CGFloat = 368
    private let imageSize: CGFloat = 230

    var body: some View {
        VStack(spacing: 0) {
            // Album artwork from assets
            Image("discoveryLandingFoto")
                .resizable()
                .aspectRatio(contentMode: .fill)
                .frame(width: imageSize, height: imageSize)
                .clipShape(RoundedRectangle(cornerRadius: 12))
                .shadow(color: Color.black.opacity(0.35), radius: 10, y: 5)
                .padding(.top, 16)

            Spacer()
                .frame(height: 14)

            // Song & Artist Info
            VStack(alignment: .leading, spacing: 4) {
                Text("AFTER HOURS")
                    .font(.system(size: 20, weight: .bold))
                    .foregroundColor(Theme.textPrimary)

                Text("LEA LAURENT")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundColor(Theme.textSecondary)

                // Genre tags
                HStack(spacing: 8) {
                    tagChip(text: AppStrings.Discovery.tagAlternativeRock, color: Theme.primary)
                    tagChip(text: AppStrings.Discovery.tagMelancholic, color: Theme.accentPink)
                }
                .padding(.top, 6)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 16)
            .padding(.bottom, 16)
        }
        .frame(width: cardWidth, height: cardHeight)
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(Theme.secondaryBg)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(Theme.cardBorder, lineWidth: 1)
        )
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .shadow(color: Color.black.opacity(0.45), radius: 14, y: 8)
    }

    private func tagChip(text: String, color: Color) -> some View {
        Text(text)
            .font(.system(size: 11, weight: .semibold))
            .foregroundColor(color)
            .padding(.horizontal, 10)
            .padding(.vertical, 5)
            .background(
                Capsule()
                    .fill(color.opacity(0.12))
            )
            .overlay(
                Capsule()
                    .stroke(color.opacity(0.25), lineWidth: 0.5)
            )
    }
}
