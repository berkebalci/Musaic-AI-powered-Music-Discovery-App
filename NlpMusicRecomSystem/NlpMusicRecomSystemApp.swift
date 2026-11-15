//
//  NlpMusicRecomSystemApp.swift
//  NlpMusicRecomSystem
//
//  Created by Berkenin Bilgisayarı on 8.04.2026.
//

import SwiftUI
import FirebaseCore

@main
struct NlpMusicRecomSystemApp: App {

    /// DI container with real API-backed services.
    /// Swap to `.mock()` for UI development without a running server.
    private let container: DIContainer

    init() {
        // Firebase MUST be configured before any Firebase service is used
        FirebaseApp.configure()
        container = DIContainer.live()
    }

    var body: some Scene {
        WindowGroup {
            // No Apple Music authorization request: the app only uses public catalog
            // search + 30-second previews, which don't need access to the user's library.
            RootView(container: container)
                .preferredColorScheme(.dark)
        }
    }
}
