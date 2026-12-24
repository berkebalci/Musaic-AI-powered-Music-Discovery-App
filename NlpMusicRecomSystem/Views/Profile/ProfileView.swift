//
//  ProfileView.swift
//  NlpMusicRecomSystem
//
//  Shows the signed-in user's display name / email, their favorite songs
//  in a horizontal row, and the Sign Out action.
//  Favorites come from the shared `FavoritesViewModel` cache, so opening this
//  tab does not hit the API unless a new song was liked since the last load.
//

import SwiftUI
import Combine
import AuthenticationServices

struct ProfileView: View {

    @ObservedObject var authManager: AuthManager
    @ObservedObject var authViewModel: AuthViewModel
    @ObservedObject var favoritesViewModel: FavoritesViewModel
    @ObservedObject var audioPlayer: AudioPlayerViewModel
    @State private var showSignOutAlert = false
    @State private var showAIConsentSheet = false
    @State private var showDeleteAccountSheet = false
    private var user: AuthUser? { authManager.currentUser }
    init(
        authManager: AuthManager,
        authViewModel: AuthViewModel,
        favoritesViewModel: FavoritesViewModel,
        audioPlayer: AudioPlayerViewModel
    ) {
        self.authManager = authManager
        self.authViewModel = authViewModel
        self.favoritesViewModel = favoritesViewModel
        self.audioPlayer = audioPlayer
    }

    var body: some View {
        ZStack(alignment: .bottom) {
            GradientBackground()

            ScrollView(showsIndicators: false) {
                VStack(spacing: 28) {
                    profileHeader
                        .padding(.top, 32)

                    favoritesSection

                    languageSwitcher
                        .padding(.horizontal, 24)

                    aiDataSharingToggle
                        .padding(.horizontal, 24)

                    signOutButton
                        .padding(.horizontal, 24)
                        .padding(.top, 12)

                    legalLinks
                    
                    
                    deleteAccountButton
                        .padding(.horizontal, 24)

                    // Bottom spacing for tab bar / mini player
                    Spacer()
                        .frame(height: audioPlayer.currentSong != nil ? 160 : 100)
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
        // No-op unless favorites were never loaded or a like was synced since.
        .task {
            // Toggle's initial value comes from the server (no-op once synced this session).
            await AIConsentManager.shared.bootstrapIfNeeded()
        }
        .task { await favoritesViewModel.loadFavoritesIfNeeded() }
        .sheet(isPresented: $showAIConsentSheet) {
            AIConsentView(
                onAllow: {
                    AIConsentManager.shared.grant()
                    showAIConsentSheet = false
                },
                onDecline: { showAIConsentSheet = false }
            )
        }
        .alert(AppStrings.Profile.signOut, isPresented: $showSignOutAlert) {
            Button(AppStrings.Profile.cancel, role: .cancel) {}
            Button(AppStrings.Profile.signOut, role: .destructive) {
                audioPlayer.stop()
                Task {
                    await authViewModel.signOut()
                }
            }
        } message: {
            Text(AppStrings.Profile.signOutConfirmation)
        }
        .sheet(isPresented: $showDeleteAccountSheet) {
            deleteAccountSheet
                .presentationDetents([.height(310)])
                .presentationDragIndicator(.visible)
        }
        .alert(AppStrings.Common.error, isPresented: Binding(
            get: { authViewModel.errorMessage != nil },
            set: { if !$0 { authViewModel.errorMessage = nil } }
        )) {
            Button(AppStrings.Common.ok, role: .cancel) {}
        } message: {
            if let error = authViewModel.errorMessage {
                Text(error)
            }
        }
    }

    // MARK: - Header

    private var displayName: String {
        if let name = user?.displayName, !name.trimmingCharacters(in: .whitespaces).isEmpty {
            return name
        }
        return AppStrings.Profile.defaultDisplayName
    }

    private var profileHeader: some View {
        VStack(spacing: 14) {
            ZStack {
                Circle()
                    .fill(Theme.primary.opacity(0.12))
                    .frame(width: 60, height: 60)
                Image("musaiclogo")
                    .resizable()
                    .scaledToFit()
                    .frame(width: 60,height: 60)
                    .font(.system(size: 72))
                    .foregroundStyle(
                        LinearGradient(
                            colors: [Theme.primary, Theme.accentPurple],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
            }

            VStack(spacing: 6) {
                Text(displayName)
                    .font(Theme.titleFont)
                    .foregroundColor(Theme.textPrimary)
                    .multilineTextAlignment(.center)

                if let email = user?.email {
                    Text(email)
                        .font(Theme.bodyFont)
                        .foregroundColor(Theme.textSecondary)
                }
            }
            .padding(.horizontal, 24)
        }
    }

    // MARK: - Favorites

    @ViewBuilder
    private var favoritesSection: some View {
        if !favoritesViewModel.favorites.isEmpty {
            RecommendedSectionView(
                songs: favoritesViewModel.favorites,
                audioPlayer: audioPlayer,
                title: AppStrings.Profile.favoritesSectionTitle,
                limit: 20
            )
        } else if favoritesViewModel.isLoading {
            VStack(spacing: 12) {
                ProgressView()
                    .tint(Theme.primary)
                Text(AppStrings.Favorites.loading)
                    .font(Theme.captionFont)
                    .foregroundColor(Theme.textSecondary)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 24)
        } else {
            VStack(spacing: 8) {
                Image(systemName: "heart.slash")
                    .font(.system(size: 28))
                    .foregroundColor(Theme.textTertiary)
                Text(AppStrings.Profile.noFavorites)
                    .font(Theme.bodyFont)
                    .foregroundColor(Theme.textSecondary)
                Text(AppStrings.Profile.likeSongsHint)
                    .font(Theme.captionFont)
                    .foregroundColor(Theme.textTertiary)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 24)
        }
    }

    // MARK: - Language

    /// ENG / TR switch. Strings re-render instantly (see `LanguageManager`), no restart or sign-out needed.
    private var languageSwitcher: some View {
        let manager = LanguageManager.shared
        return HStack(spacing: 12) {
            Image(systemName: "globe")
                .foregroundColor(Theme.textSecondary)
            Text(AppStrings.Profile.language)
                .font(.system(size: 16, weight: .medium))
                .foregroundColor(Theme.textPrimary)

            Spacer()

            HStack(spacing: 4) {
                ForEach(AppLanguage.allCases) { lang in
                    let isSelected = manager.language == lang
                    Button {
                        withAnimation(.easeInOut(duration: 0.2)) {
                            manager.language = lang
                        }
                    } label: {
                        Text(lang.shortLabel)
                            .font(.system(size: 13, weight: .bold))
                            .foregroundColor(isSelected ? .white : Theme.textSecondary)
                            .frame(width: 48, height: 32)
                            .background(
                                Capsule().fill(isSelected ? Theme.primary : Color.clear)
                            )
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(3)
            .background(Capsule().fill(Theme.secondaryBg))
            .overlay(Capsule().stroke(Theme.cardBorder, lineWidth: 1))
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .background(
            RoundedRectangle(cornerRadius: Theme.cornerRadius)
                .fill(Theme.cardSurface)
                .overlay(
                    RoundedRectangle(cornerRadius: Theme.cornerRadius)
                        .stroke(Theme.cardBorder, lineWidth: 1)
                )
        )
    }

    // MARK: - AI Data Sharing

    /// KVKK / App Store 5.1.2(i): lets the user withdraw (or give) Gemini consent at any time.
    /// When off, chat / mood messages are blocked before reaching the server.
    private var aiDataSharingToggle: some View {
        let consent = AIConsentManager.shared
        // Read here (inside body) so the view re-renders when the consent changes.
        let isGranted = consent.isGranted
        return HStack(alignment: .top, spacing: 12) {
            Image(systemName: "sparkles")
                .foregroundColor(Theme.textSecondary)
                .padding(.top, 2)

            VStack(alignment: .leading, spacing: 4) {
                Text(AppStrings.AIConsent.toggleTitle)
                    .font(.system(size: 16, weight: .medium))
                    .foregroundColor(Theme.textPrimary)
                Text(AppStrings.AIConsent.toggleDescription)
                    .font(Theme.captionFont)
                    .foregroundColor(Theme.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Spacer(minLength: 8)

            Toggle("", isOn: Binding(
                get: { isGranted },
                set: { isOn in
                    // Turning it on goes through the full disclosure; turning it off is immediate.
                    if isOn { showAIConsentSheet = true } else { consent.setGranted(false) }
                }
            ))
            .labelsHidden()
            .tint(Theme.primary)
            .disabled(authViewModel.isSigningOut || authViewModel.isDeletingAccount)
            .accessibilityLabel(AppStrings.AIConsent.toggleTitle)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 14)
        .background(
            RoundedRectangle(cornerRadius: Theme.cornerRadius)
                .fill(Theme.cardSurface)
                .overlay(
                    RoundedRectangle(cornerRadius: Theme.cornerRadius)
                        .stroke(Theme.cardBorder, lineWidth: 1)
                )
        )
    }

    // MARK: - Sign Out

    private var signOutButton: some View {
        Button {
            showSignOutAlert = true
        } label: {
            HStack(spacing: 10) {
                if authViewModel.isSigningOut {
                    ProgressView()
                        .tint(Color(hex: "#FF6B6B"))
                } else {
                    Image(systemName: "rectangle.portrait.and.arrow.right")
                }
                Text(AppStrings.Profile.signOut)
                    .font(.system(size: 16, weight: .semibold))
            }
            .foregroundColor(Color(hex: "#FF6B6B"))
            .frame(maxWidth: .infinity)
            .frame(height: 52)
            .background(
                RoundedRectangle(cornerRadius: Theme.cornerRadius)
                    .fill(Color(hex: "#FF6B6B").opacity(0.12))
                    .overlay(
                        RoundedRectangle(cornerRadius: Theme.cornerRadius)
                            .stroke(Color(hex: "#FF6B6B").opacity(0.3), lineWidth: 1)
                    )
            )
        }
        .disabled(authViewModel.isSigningOut || authViewModel.isDeletingAccount)
        .buttonStyle(ScaleButtonStyle())
    }

    // MARK: - Legal Links

    private var legalLinks: some View {
        VStack(spacing: 8) {
            AppleMusicAttributionLabel()
                .padding(.horizontal, 24)
                .padding(.bottom, 4)

            HStack(spacing: 8) {
                Link(AppStrings.Profile.privacyPolicy, destination: AppLinks.privacyPolicy)

                Text("•")
                    .foregroundColor(Theme.textTertiary)

                Link(AppStrings.Profile.termsOfUse, destination: AppLinks.termsOfUse)
            }

            HStack(spacing: 8) {
                Link(AppStrings.Profile.contactAndSupport, destination: AppLinks.contactAndSupport)

                Text("•")
                    .foregroundColor(Theme.textTertiary)

                Link(AppStrings.Profile.kvkk, destination: AppLinks.kvkk)
            }
        }
        .font(Theme.captionFont)
        .foregroundColor(Theme.textSecondary)
    }

    // MARK: - Delete Account

    private var deleteAccountButton: some View {
        Button {
            showDeleteAccountSheet = true
        } label: {
            Text(AppStrings.Profile.deleteAccount)
                .font(.system(size: 14, weight: .medium))
                .foregroundColor(Color(hex: "#FF6B6B").opacity(0.8))
                .frame(maxWidth: .infinity)
                .frame(height: 44)
        }
        .disabled(authViewModel.isSigningOut || authViewModel.isDeletingAccount)
        .buttonStyle(ScaleButtonStyle())
    }

    private var deleteAccountSheet: some View {
        ZStack {
            Theme.background
                .ignoresSafeArea()

            VStack(spacing: 20) {
                Image(systemName: "trash.circle.fill")
                    .font(.system(size: 48))
                    .foregroundColor(Color(hex: "#FF6B6B"))
                    .padding(.top, 16)

                VStack(spacing: 8) {
                    Text(AppStrings.Profile.deleteAccountPermanentTitle)
                        .font(Theme.headlineFont)
                        .foregroundColor(Theme.textPrimary)

                    Text(AppStrings.Profile.deleteAccountWarning)
                        .font(Theme.bodyFont)
                        .foregroundColor(Theme.textSecondary)
                        .multilineTextAlignment(.center)
                }
                .padding(.horizontal, 24)

                SignInWithAppleButton(.continue) { request in
                    audioPlayer.stop()
                    authViewModel.handlewithSignInWithAppleRequest(request: request)
                } onCompletion: { result in
                    showDeleteAccountSheet = false
                    authViewModel.handleDeleteAccountWithAppleCompletion(result: result)
                }
                .signInWithAppleButtonStyle(.whiteOutline)
                .frame(height: 52)
                .clipShape(RoundedRectangle(cornerRadius: Theme.cornerRadius))
                .padding(.horizontal, 24)

                Button(AppStrings.Profile.cancel) {
                    showDeleteAccountSheet = false
                }
                .font(.system(size: 15, weight: .medium))
                .foregroundColor(Theme.textSecondary)
                .padding(.bottom, 12)
            }
        }
    }
}
