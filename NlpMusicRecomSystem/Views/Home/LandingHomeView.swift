//
//  LandingHomeView.swift
//  NlpMusicRecomSystem
//
//  The app's main landing screen — introduces the app with a hero banner,
//  CTA buttons to Chat and Discovery, and a "Recommended for You" section.
//

import SwiftUI
import MusicKit
struct LandingHomeView: View {

    @Binding var selectedTab: AppTab
    let recommendationService: any RecommendationServiceProtocol
    @ObservedObject var audioPlayer: AudioPlayerViewModel

    @State private var recommendedSongs: [Song] = []
    @State private var isLoading = false
    @State private var showConsentSheet = false
    /// `false` until consent + Apple Music access are settled. Starts `true` when that already
    /// happened this session (e.g. coming back to the Home tab), so there is no flicker.
    @State private var isReady: Bool = AIConsentManager.shared.hasSyncedThisSession
        && AIConsentManager.shared.status != .notDetermined
        && MusicAuthorization.currentStatus != .notDetermined

    /// Default neutral 9D mood vector for fetching general recommendations.
    private let defaultMoodVector: [Double] = Array(repeating: 0.5, count: 9)

    var body: some View {
        ZStack(alignment: .bottom) {
            Theme.background
                .ignoresSafeArea()

            ScrollView(showsIndicators: false) {
                VStack(spacing: 0) {
                    // Navigation header
                    navigationHeader
                        .padding(.horizontal, 20)
                        .padding(.top, 8)

                    // Hero section
                    heroSection
                        .padding(.top, 20)

                    // Hero banner (card stack)
                    HeroBannerView()
                        .padding(.top, 8)

                    // CTA buttons
                    ctaButtons
                        .padding(.horizontal, 24)
                        .padding(.top, 32)

                    // Recommended for You section
                    if !recommendedSongs.isEmpty {
                        RecommendedSectionView(
                            songs: recommendedSongs,
                            audioPlayer: audioPlayer
                        )
                        .padding(.top, 36)
                    } else if isLoading {
                        loadingSection
                            .padding(.top, 36)
                    }

                    // Bottom spacing for tab bar
                    Spacer()
                        .frame(height: audioPlayer.currentSong != nil ? 180 : 120)
                }
            }

            // Mini Player
            if audioPlayer.currentSong != nil {
                MiniPlayerView(audioPlayer: audioPlayer)
                    .padding(.horizontal, 16)
                    .padding(.bottom, 90)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .animation(.spring(response: 0.35, dampingFraction: 0.85), value: audioPlayer.currentSong != nil)
        // The screen stays covered (and nothing loads) until the startup gate is done:
        // 1) AI consent answered, 2) Apple Music access requested.
        .overlay {
            if !isReady {
                ZStack {
                    Theme.background.ignoresSafeArea()
                    ProgressView().tint(Theme.primary)
                }
                .transition(.opacity)
            }
        }
        .animation(.easeInOut(duration: 0.25), value: isReady)
        .task {
            // Consent comes first: read it from the server (UserDefaults mirror), and when the
            // user was never asked, show the popup before anything else happens on this screen.
            await AIConsentManager.shared.bootstrapIfNeeded()
            if AIConsentManager.shared.status == .notDetermined {
                showConsentSheet = true   // the rest of the startup gate continues after the answer
            } else {
                await completeStartupGate()
            }
        }
        // `onDismiss`: the Apple Music system prompt must wait until the sheet is gone.
        .sheet(isPresented: $showConsentSheet, onDismiss: {
            Task { await completeStartupGate() }
        }) {
            AIConsentView(
                onAllow: {
                    AIConsentManager.shared.grant()
                    showConsentSheet = false
                },
                onDecline: {
                    AIConsentManager.shared.decline()
                    showConsentSheet = false
                }
            )
        }
    }

    // MARK: - Startup Gate

    /// Runs after the AI consent was answered: asks for Apple Music access (needed by MusicKit
    /// catalog search for album art / previews), then reveals the screen and loads recommendations.
    @MainActor
    private func completeStartupGate() async {
        await AppleMusicAccess.requestIfNeeded()
        isReady = true
        await loadRecommendations()
    }

    // MARK: - Navigation Header

    private var navigationHeader: some View {
        Text(AppStrings.Landing.appName)
            .font(.system(size: 32, weight: .bold))
            .foregroundColor(Theme.textPrimary)
            .frame(maxWidth: .infinity, alignment: .center)
            .padding(.vertical, 12)
    }

    // MARK: - Hero Section

    private var heroSection: some View {
        VStack(spacing: 12) {
            Text(AppStrings.Landing.heroHeadline)
                .font(.system(size: 20, weight: .bold))
                .foregroundColor(Theme.textPrimary)
                .multilineTextAlignment(.center)
                .lineSpacing(2)

            Text(AppStrings.Landing.heroSubheadline)
                .font(Theme.subheadlineFont)
                .foregroundColor(Theme.textSecondary)
                .multilineTextAlignment(.center)
                .lineSpacing(3)
        }
        .padding(.horizontal, 32)
    }

    // MARK: - CTA Buttons

    private var ctaButtons: some View {
        VStack(spacing: 14) {
            // Start Discovery button
            Button {
                withAnimation(.easeInOut(duration: 0.3)) {
                    selectedTab = .discovery
                }
            } label: {
                HStack(spacing: 10) {
                    Image(systemName: "play.fill")
                        .font(.system(size: 14, weight: .semibold))
                    Text(AppStrings.Landing.startDiscovery)
                        .font(.system(size: 17, weight: .semibold))
                }
                .foregroundColor(.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 16)
                .background(
                    Capsule()
                        .fill(Theme.primary)
                )
            }
            .buttonStyle(ScaleButtonStyle())

            // Chat with AI button
            Button {
                withAnimation(.easeInOut(duration: 0.3)) {
                    selectedTab = .chat
                }
            } label: {
                HStack(spacing: 10) {
                    Image(systemName: "bubble.left.and.bubble.right.fill")
                        .font(.system(size: 14, weight: .semibold))
                    Text(AppStrings.Landing.chatWithAI)
                        .font(.system(size: 17, weight: .semibold))
                }
                .foregroundColor(Theme.primary)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 16)
                .background(
                    Capsule()
                        .fill(Theme.primary.opacity(0.12))
                )
                .overlay(
                    Capsule()
                        .stroke(Theme.primary.opacity(0.3), lineWidth: 1)
                )
            }
            .buttonStyle(ScaleButtonStyle())
        }
    }

    // MARK: - Loading Section

    private var loadingSection: some View {
        VStack(spacing: 12) {
            ProgressView()
                .tint(Theme.primary)
                .scaleEffect(1.1)

            Text(AppStrings.Landing.loadingRecommendations)
                .font(Theme.captionFont)
                .foregroundColor(Theme.textSecondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 24)
    }

    // MARK: - Data Loading
    @MainActor
    private func loadRecommendations() async {
        let cachedSongs = recommendationService.getPreRecommendedSongList()
        guard cachedSongs.isEmpty else {
            await MainActor.run{
                recommendedSongs = cachedSongs
                isLoading = false
            }
            return }
        isLoading = true

        do {
#if DEBUG
            print("ana sayfa muzik recommondation istegi atiliyor")
#endif
            let songs = try await recommendationService.getRecommendations(
                for: defaultMoodVector,
                count: 10
            )
            await MainActor.run {
                recommendedSongs = songs
                isLoading = false
            }
        } catch {
#if DEBUG
            print("❌ Failed to load home recommendations: \(error)")
#endif
            await MainActor.run {
                isLoading = false
            }
        }
    }
}
