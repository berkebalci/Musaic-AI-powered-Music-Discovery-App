//
//  MainTabView.swift
//  NlpMusicRecomSystem
//

import SwiftUI

struct MainTabView: View {

    // MARK: - Dependencies

    private let container: DIContainer
    /// Shared with RootView so profile actions (sign out, delete account) go through the ViewModel.
    private let authViewModel: AuthViewModel

    // MARK: - State

    @State private var selectedTab: AppTab = .home
    @State private var isChatActive: Bool = false
    @StateObject private var discoveryViewModel: DiscoveryViewModel
    @StateObject private var favoritesViewModel: FavoritesViewModel
    @StateObject private var audioPlayerViewModel: AudioPlayerViewModel
    @StateObject private var chatViewModel: ChatViewModel

    // MARK: - Init

    init(container: DIContainer, authViewModel: AuthViewModel) {
        self.container = container
        self.authViewModel = authViewModel
        let player = AudioPlayerViewModel()
            _audioPlayerViewModel = StateObject(wrappedValue: player)
        _chatViewModel = StateObject(wrappedValue: ChatViewModel(
            chatService: container.chatService,
            recommendationService: container.recommendationService
        ))
        
        // Favorites cache is shared by the Library and Profile tabs.
        // Discovery tells it to refetch only after liked songs were actually synced to the server.
        let favoritesVM = FavoritesViewModel(
            favoritesService: container.favoritesService,
            appleMusicService: AppleMusicService()
        )
        _favoritesViewModel = StateObject(wrappedValue: favoritesVM)
        
        _discoveryViewModel = StateObject(wrappedValue: DiscoveryViewModel(
            recommendationService: container.recommendationService,
            feedbackService: container.feedbackService,
            audioPlayer: player,
            onLikedSongsSynced: { [weak favoritesVM] in
                favoritesVM?.markStale()
            }
        ))
        
    }

    // MARK: - Body

    var body: some View {
        ZStack(alignment: .bottom) {
            // Tab content
            Group {
                switch selectedTab {
                case .home:
                    LandingHomeView(
                        selectedTab: $selectedTab,
                        recommendationService: container.recommendationService,
                        audioPlayer: audioPlayerViewModel
                    )
                case .chat:
                    // Chat and swipe both send data to Gemini: locked until the user consents.
                    if AIConsentManager.shared.isGranted {
                        HomeView(
                            chatViewModel: chatViewModel,
                            audioPlayer: audioPlayerViewModel,
                            isChatActive: $isChatActive
                        )
                    } else {
                        AIConsentRequiredView()
                    }
                case .discovery:
                    if AIConsentManager.shared.isGranted {
                        DiscoveryContainerView(
                            viewModel: discoveryViewModel,
                            audioPlayer: audioPlayerViewModel
                        )
                    } else {
                        AIConsentRequiredView()
                    }
                case .yourMusic:
                    FavoritesView(
                        viewModel: favoritesViewModel,
                        audioPlayer: audioPlayerViewModel
                    )
                case .profile:
                    ProfileView(
                        authManager: container.authManager,
                        authViewModel: authViewModel,
                        favoritesViewModel: favoritesViewModel,
                        audioPlayer: audioPlayerViewModel
                    )
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)

            // Custom Tab Bar — hidden when chat is active
            if !isChatActive {
                CustomTabBar(selectedTab: $selectedTab)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .animation(.easeInOut(duration: 0.25), value: isChatActive)
        .ignoresSafeArea(.keyboard)
        // One shared favorites state for every heart button (mini player, chat cards, now playing).
        .environmentObject(favoritesViewModel)
        // Load once up-front so hearts show the right state on every tab. No-op when already cached.
        .task { await favoritesViewModel.loadFavoritesIfNeeded() }
    }
}
