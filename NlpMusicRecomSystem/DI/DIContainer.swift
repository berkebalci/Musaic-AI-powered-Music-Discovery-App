//
//  DIContainer.swift
//  NlpMusicRecomSystem
//

import Foundation

/// Dependency Injection container that holds all service instances.
/// Services are created once and injected into ViewModels via initializers.
final class DIContainer {
    let recommendationService: any RecommendationServiceProtocol
    let favoritesService: any FavoritesServiceProtocol
    let feedbackService: any FeedbackServiceProtocol
    /// Single owner of auth state, shared by every screen.
    let authManager: AuthManager
    let chatService: any ChatServiceProtocol
    let consentService: any ConsentServiceProtocol

    init(
        recommendationService: any RecommendationServiceProtocol,
        favoritesService: any FavoritesServiceProtocol,
        feedbackService: any FeedbackServiceProtocol,
        authManager: AuthManager,
        chatService: any ChatServiceProtocol,
        consentService: any ConsentServiceProtocol
    ) {
        self.recommendationService = recommendationService
        self.favoritesService = favoritesService
        self.feedbackService = feedbackService
        self.authManager = authManager
        self.chatService = chatService
        self.consentService = consentService
    }

    /// Creates a container with all mock services for UI development.
    static func mock() -> DIContainer {
        DIContainer(
            recommendationService: MockRecommendationService(),
            favoritesService: MockFavoritesService(),
            feedbackService: MockFeedbackService(),
            authManager: AuthManager(authService: FirebaseAuthService()),
            chatService: MockChatService(),
            consentService: MockConsentService()
        )
    }

    /// Creates a container with real API-backed services for production.
    /// Authentication tokens are provided by FirebaseAuthService and injected
    /// into the APIClient, which attaches them to every request automatically.
    static func live() -> DIContainer {
        let authService = FirebaseAuthService()

        // Create APIClient with Firebase token provider
        // Every API request will automatically include the Authorization header
        let apiClient = APIClient(authTokenProvider: {
            try await authService.getIDToken()
        })

        return DIContainer(
            recommendationService: APIRecommendationService(apiClient: apiClient, appleMusicService: AppleMusicService()),
            favoritesService: APIFavoritesService(apiClient: apiClient),
            feedbackService: APIFeedbackService(apiClient: apiClient),
            authManager: AuthManager(authService: authService),
            chatService: APIChatService(apiClient: apiClient),
            consentService: APIConsentService(apiClient: apiClient)
        )
    }
}

