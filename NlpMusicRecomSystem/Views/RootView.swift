import SwiftUI

struct RootView: View {

    let container: DIContainer

    /// The one shared auth state. Every sign in / sign out / account deletion ends up here on MainActor.
    @ObservedObject private var authManager: AuthManager
    @StateObject private var authViewModel: AuthViewModel

    private let errorManager = GlobalErrorManager.shared

    /// Onboarding is shown once, before login. Signed-in users never see it.
    @AppStorage("hasCompletedOnboarding") private var hasCompletedOnboarding = false

    init(container: DIContainer) {
        self.container = container
        _authManager = ObservedObject(wrappedValue: container.authManager)
        _authViewModel = StateObject(wrappedValue: AuthViewModel(authManager: container.authManager))
        // Consent decisions are mirrored to `/api/consent` through this service.
        AIConsentManager.shared.configure(service: container.consentService)
    }

    var body: some View {
        ZStack(alignment: .top) {
            // MARK: - Onboarding → Auth flow
            Group {
                if authManager.isAuthenticated {
                    MainTabView(container: container, authViewModel: authViewModel)
                        .transition(.opacity)
                } else if !hasCompletedOnboarding {
                    OnboardingView {
                        hasCompletedOnboarding = true
                    }
                    .transition(.opacity)
                } else {
                    NavigationStack {
                        LoginView(viewModel: authViewModel)
                    }
                    .transition(.opacity)
                }
            }
            .animation(.easeInOut(duration: 0.35), value: authManager.isAuthenticated)
            .animation(.easeInOut(duration: 0.35), value: hasCompletedOnboarding)
            
            // MARK: - Account deletion progress
            if authViewModel.isDeletingAccount {
                accountDeletionOverlay
                    .transition(.opacity)
                    .zIndex(2)
            }

            // MARK: - Global error banner
            if errorManager.hasError {
                ErrorBanner(message: errorManager.displayMessage) {
                    errorManager.clear()
                }
                .padding(.horizontal, 16)
                .padding(.top, 8)
                .transition(.move(edge: .top).combined(with: .opacity))
                .zIndex(1)
            }
        }
        .animation(.easeInOut(duration: 0.25), value: authViewModel.isDeletingAccount)
        .onChange(of: authViewModel.errorMessage) { _, message in
            // Login-screen auth errors use the global banner (Profile keeps its own alert)
            if let message, !authManager.isAuthenticated {
                errorManager.handle(message: message)
                authViewModel.errorMessage = nil
            }
        }
        .onAppear {
            // Already signed in (e.g. existing users after an update): never show onboarding.
            if authManager.isAuthenticated { hasCompletedOnboarding = true }
        }
        .onChange(of: authManager.isAuthenticated) { _, isAuthenticated in
            if isAuthenticated {
                hasCompletedOnboarding = true
            } else {
                // Signed out or account deleted: drop per-user cached data, HTTP caches,
                // form state and in-memory AI consent, so the next account starts clean.
                container.recommendationService.clearCache()
                URLCache.shared.removeAllCachedResponses()
                APIClient.resetDefaultSession()
                authViewModel.clearFields()
                AIConsentManager.shared.reset()
            }
        }
    }

    // MARK: - Account Deletion Overlay

    /// Full-screen blocking progress shown after the Apple re-authentication while the account is deleted.
    private var accountDeletionOverlay: some View {
        ZStack {
            Color.black.opacity(0.75)
                .ignoresSafeArea()

            VStack(spacing: 16) {
                ProgressView()
                    .progressViewStyle(.circular)
                    .controlSize(.large)
                    .tint(.white)

                Text(AppStrings.Profile.deletingAccount)
                    .font(Theme.headlineFont)
                    .foregroundColor(Theme.textPrimary)

                Text(AppStrings.Profile.deletingAccountHint)
                    .font(Theme.captionFont)
                    .foregroundColor(Theme.textSecondary)
            }
            .padding(.horizontal, 36)
            .padding(.vertical, 28)
            .background(
                RoundedRectangle(cornerRadius: Theme.cardCornerRadius + 4)
                    .fill(Theme.secondaryBg)
                    .overlay(
                        RoundedRectangle(cornerRadius: Theme.cardCornerRadius + 4)
                            .stroke(Theme.cardBorder, lineWidth: 1)
                    )
            )
        }
        // Swallow all touches so nothing can be tapped while the deletion runs.
        .contentShape(Rectangle())
        .onTapGesture {}
        .accessibilityElement(children: .combine)
        .accessibilityLabel(AppStrings.Profile.deletingAccount)
    }
}
