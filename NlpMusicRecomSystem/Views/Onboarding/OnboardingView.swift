//
//  OnboardingView.swift
//  NlpMusicRecomSystem
//
//  Two-page onboarding shown before login (first launch only).
//  Page 1 — natural-language mood analysis (chat screenshot).
//  Page 2 — interactive swipe demo on a static song card.
//

import SwiftUI

struct OnboardingView: View {

    /// Called when the user finishes onboarding (RootView then shows Login).
    let onFinish: () -> Void

    @State private var currentPage = 0
    private let pageCount = 2

    private var isLastPage: Bool { currentPage == pageCount - 1 }

    var body: some View {
        ZStack {
            GradientBackground()

            // Subtle decorative glow (same language as LoginView)
            VStack {
                Circle()
                    .fill(Theme.accentCyan.opacity(0.12))
                    .frame(width: 320, height: 320)
                    .blur(radius: 80)
                    .offset(x: -80, y: -120)
                Spacer()
                Circle()
                    .fill(Theme.accentPurple.opacity(0.08))
                    .frame(width: 280, height: 280)
                    .blur(radius: 80)
                    .offset(x: 90, y: 80)
            }
            .ignoresSafeArea()
            .allowsHitTesting(false)

            VStack(spacing: 0) {
                topBar
                    .padding(.horizontal, 16)

                ZStack {
                    if currentPage == 0 {
                        OnboardingMoodPage()
                            .transition(.move(edge: .leading).combined(with: .opacity))
                            // Swipe left on page 1 also advances (page 2 uses drag for the card).
                            .gesture(
                                DragGesture(minimumDistance: 30).onEnded { value in
                                    if value.translation.width < -60 { goNext() }
                                }
                            )
                    } else {
                        OnboardingSwipePage()
                            .transition(.move(edge: .trailing).combined(with: .opacity))
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)

                primaryButton
                    .padding(.horizontal, 24)
                    .padding(.top, 16)

                progressBar
                    .padding(.horizontal, 24)
                    .padding(.top, 20)
                    .padding(.bottom, 12)
            }
        }
    }

    // MARK: - Top Bar

    private var topBar: some View {
        HStack {
            if currentPage > 0 {
                Button {
                    withAnimation(.easeInOut(duration: 0.35)) { currentPage -= 1 }
                } label: {
                    ZStack {
                        Circle()
                            .fill(Theme.secondaryBg)
                            .frame(width: 36, height: 36)
                        Image(systemName: "chevron.left")
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundColor(Theme.textSecondary)
                    }
                }
                .accessibilityLabel(AppStrings.Onboarding.backAccessibility)
                .transition(.opacity)
            }
            Spacer()
        }
        .frame(height: 44)
    }

    // MARK: - Primary Button

    private var primaryButton: some View {
        Button {
            if isLastPage {
                onFinish()
            } else {
                goNext()
            }
        } label: {
            HStack(spacing: 8) {
                Text(isLastPage ? AppStrings.Onboarding.getStartedButton : AppStrings.Onboarding.continueButton)
                    .font(.system(size: 17, weight: .semibold))
                Image(systemName: "arrow.right")
                    .font(.system(size: 14, weight: .semibold))
            }
            .foregroundColor(.white)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 16)
            .background(Capsule().fill(Theme.primary))
            .contentTransition(.opacity)
        }
        .buttonStyle(ScaleButtonStyle())
    }

    // MARK: - Progress Bar

    /// One segment per page. The segment of every page reached so far is filled
    /// (the fill animates in from the leading edge when the page is reached).
    private var progressBar: some View {
        HStack(spacing: 8) {
            ForEach(0..<pageCount, id: \.self) { index in
                Capsule()
                    .fill(Theme.tertiaryBg)
                    .overlay(alignment: .leading) {
                        GeometryReader { geo in
                            Capsule()
                                .fill(Theme.accentGradient)
                                .frame(width: index <= currentPage ? geo.size.width : 0)
                        }
                    }
                    .clipShape(Capsule())
            }
        }
        .frame(height: 6)
        .animation(.spring(response: 0.45, dampingFraction: 0.85), value: currentPage)
        .accessibilityElement()
        .accessibilityLabel(AppStrings.Onboarding.progressAccessibility(current: currentPage + 1, total: pageCount))
    }

    private func goNext() {
        guard currentPage < pageCount - 1 else { return }
        withAnimation(.easeInOut(duration: 0.35)) { currentPage += 1 }
    }
}

// MARK: - Page Header

/// Headline + subheadline shown at the top of every onboarding page.
private struct OnboardingPageHeader: View {
    let headline: String
    let subheadline: String

    var body: some View {
        VStack(spacing: 10) {
            Text(headline)
                .font(.system(size: 28, weight: .bold, design: .rounded))
                .foregroundColor(Theme.textPrimary)
                .multilineTextAlignment(.center)

            Text(subheadline)
                .font(Theme.subheadlineFont)
                .foregroundColor(Theme.textSecondary)
                .multilineTextAlignment(.center)
                .lineSpacing(3)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.horizontal, 28)
    }
}

// MARK: - Page 1: Mood Analysis

private struct OnboardingMoodPage: View {

    /// Add the chat screenshot to Assets.xcassets with this name.
    static let chatImageName = "onboardingFoto"

    var body: some View {
        VStack(spacing: 24) {
            OnboardingPageHeader(
                headline: AppStrings.Onboarding.MoodPage.headline,
                subheadline: AppStrings.Onboarding.MoodPage.subheadline
            )
            .padding(.top, 8)

            chatImage
                .padding(.horizontal, 32)
                .frame(maxHeight: .infinity)
        }
    }

    @ViewBuilder
    private var chatImage: some View {
        if UIImage(named: Self.chatImageName) != nil {
            Image(Self.chatImageName)
                .resizable()
                .scaledToFit()
                .clipShape(RoundedRectangle(cornerRadius: 20))
                .overlay(
                    RoundedRectangle(cornerRadius: 20)
                        .stroke(Theme.cardBorder, lineWidth: 1)
                )
                .shadow(color: Theme.primary.opacity(0.25), radius: 24, y: 10)
        } else {
            // Placeholder until the screenshot is added to the asset catalog.
            RoundedRectangle(cornerRadius: 20)
                .fill(Theme.secondaryBg)
                .overlay(
                    RoundedRectangle(cornerRadius: 20)
                        .strokeBorder(Theme.cardBorder, style: StrokeStyle(lineWidth: 1, dash: [6]))
                )
                .overlay(
                    VStack(spacing: 10) {
                        Image(systemName: "bubble.left.and.bubble.right.fill")
                            .font(.system(size: 36))
                            .foregroundStyle(Theme.primary)
                        Text(AppStrings.Onboarding.MoodPage.imagePlaceholder)
                            .font(Theme.captionFont)
                            .foregroundColor(Theme.textTertiary)
                    }
                )
        }
    }
}

// MARK: - Page 2: Swipe Demo

private struct OnboardingSwipePage: View {

    private enum Feedback {
        case liked, disliked
    }

    /// Always the same static song; no playback / like buttons, just the swipe gesture.
    private let demoSong = Song(
        id: -1,
        title: AppStrings.Onboarding.SwipePage.demoSongTitle,
        artistName: AppStrings.Onboarding.SwipePage.demoArtist,
        genre: "Alternative Rock",
        imageUrl: nil,
        popularity: nil,
        score: nil,
        durationInMillis: 214_000
    )

    /// SwipeCardView's fixed size (+ some room for rotation while dragging).
    private let cardSize = CGSize(width: 300, height: 400)

    @State private var feedback: Feedback?
    @State private var feedbackToken = 0
    @State private var isCardVisible = true

    var body: some View {
        VStack(spacing: 20) {
            OnboardingPageHeader(
                headline: AppStrings.Onboarding.SwipePage.headline,
                subheadline: AppStrings.Onboarding.SwipePage.subheadline
            )
            .padding(.top, 8)

            GeometryReader { geo in
                let scale = min(1, (geo.size.height - 44) / cardSize.height, geo.size.width / (cardSize.width + 40))

                VStack(spacing: 16) {
                    ZStack {
                        SwipeCardView(
                            song: demoSong,
                            isTopCard: isCardVisible,
                            onSwipeLeft: { handleSwipe(.disliked) },
                            onSwipeRight: { handleSwipe(.liked) },
                            localArtworkName: "discoveryLandingFoto"
                        )
                        .scaleEffect(isCardVisible ? 1 : 0.85)
                        .opacity(isCardVisible ? 1 : 0)

                        // Big heart / X pops in while the card is away, the text stays a bit longer.
                        if let feedback, !isCardVisible {
                            feedbackBadge(feedback)
                                .transition(.scale(scale: 0.5).combined(with: .opacity))
                        }
                    }
                    .frame(width: cardSize.width, height: cardSize.height)
                    .scaleEffect(scale)
                    .frame(width: cardSize.width * scale, height: cardSize.height * scale)

                    bottomHint
                        .frame(height: 28)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .sensoryFeedback(.impact(weight: .light), trigger: feedbackToken)
    }

    // MARK: Hint / Feedback text

    @ViewBuilder
    private var bottomHint: some View {
        if let feedback {
            Text(feedback == .liked
                 ? AppStrings.Onboarding.SwipePage.likedFeedback
                 : AppStrings.Onboarding.SwipePage.dislikedFeedback)
                .font(.system(size: 14, weight: .semibold))
                .foregroundColor(feedback == .liked ? Theme.accentPink : Theme.textSecondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 24)
                .transition(.opacity)
                .id(feedbackToken)
        } else {
            HStack(spacing: 28) {
                Label(AppStrings.Onboarding.SwipePage.hintSkip, systemImage: "arrow.left")
                    .foregroundColor(Theme.textSecondary)
                Label {
                    Text(AppStrings.Onboarding.SwipePage.hintLike)
                } icon: {
                    Image(systemName: "arrow.right")
                }
                .labelStyle(TrailingIconLabelStyle())
                .foregroundColor(Theme.primary)
            }
            .font(.system(size: 14, weight: .semibold))
            .transition(.opacity)
        }
    }

    private func feedbackBadge(_ feedback: Feedback) -> some View {
        let isLiked = feedback == .liked
        return ZStack {
            Circle()
                .fill(isLiked ? Theme.primary : Theme.tertiaryBg)
                .frame(width: 110, height: 110)
                .shadow(color: (isLiked ? Theme.primary : .black).opacity(0.45), radius: 20, y: 8)
            Image(systemName: isLiked ? "heart.fill" : "xmark")
                .font(.system(size: isLiked ? 50 : 44, weight: .bold))
                .foregroundColor(.white)
        }
    }

    // MARK: Swipe handling

    private func handleSwipe(_ result: Feedback) {
        // SwipeCardView resets its offset right before calling us; hide the card in the
        // same update so it doesn't snap back into view, then bring the same song back.
        isCardVisible = false
        feedbackToken += 1
        let token = feedbackToken

        withAnimation(.spring(response: 0.35, dampingFraction: 0.7)) {
            feedback = result
        }

        Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(700))
            withAnimation(.spring(response: 0.45, dampingFraction: 0.8)) {
                isCardVisible = true
            }
            try? await Task.sleep(for: .milliseconds(900))
            guard token == feedbackToken else { return }
            withAnimation(.easeOut(duration: 0.3)) {
                feedback = nil
            }
        }
    }
}

// MARK: - Label style

private struct TrailingIconLabelStyle: LabelStyle {
    func makeBody(configuration: Configuration) -> some View {
        HStack(spacing: 6) {
            configuration.title
            configuration.icon
        }
    }
}

#Preview {
    OnboardingView(onFinish: {})
        .preferredColorScheme(.dark)
}
