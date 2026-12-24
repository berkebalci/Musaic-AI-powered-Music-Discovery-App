//
//  AppleMusicService.swift
//  NlpMusicRecomSystem
//

import Foundation
import MusicKit

/// MusicKit requires an authorization decision before catalog searches work
/// (otherwise they fail with `.permissionDenied`). The app never reads the user's library.
/// Requested once, right after the AI consent popup — see `LandingHomeView`.
enum AppleMusicAccess {
    static func requestIfNeeded() async {
        guard MusicAuthorization.currentStatus == .notDetermined else { return }
        let status = await MusicAuthorization.request()
#if DEBUG
        print("Apple Music Authorization Status: \(status)")
#endif
    }

    /// Searches fired before the first-launch gate finished (e.g. the favorites list loading in the
    /// background) wait here instead of failing with `.permissionDenied`.
    static func waitUntilDetermined() async {
        while MusicAuthorization.currentStatus == .notDetermined, !Task.isCancelled {
            try? await Task.sleep(for: .milliseconds(300))
        }
    }
}

final class AppleMusicService: AppleMusicServiceProtocol {
    
    init() {}
    
    func searchSong(title: String, artist: String) async throws -> MusicKit.Song? {
        await AppleMusicAccess.waitUntilDetermined()
        if Task.isCancelled { return nil }
        // Clean dataset noise (e.g. semicolons separating artists, slashes) for better search matching
        let sanitizedArtist = artist.replacingOccurrences(of: ";", with: " ")
            .replacingOccurrences(of: "/\\", with: " ")
            .replacingOccurrences(of: "/", with: " ")
        let searchTerm = "\(title) \(sanitizedArtist)".trimmingCharacters(in: .whitespaces)
        var request = MusicCatalogSearchRequest(term: searchTerm, types: [MusicKit.Song.self])
        request.limit = 5
        
        do {
            let response = try await request.response()
            guard let best = response.songs.first else { return nil }
            guard best.contentRating == .explicit else { return best }
            // Never use an explicit recording: take the clean version of the same track, or nothing.
            return response.songs.first {
                $0.contentRating != .explicit
                    && $0.title.caseInsensitiveCompare(best.title) == .orderedSame
                    && $0.artistName.caseInsensitiveCompare(best.artistName) == .orderedSame
            }
        } catch {
            // If the task was cancelled (e.g., user navigated away or view dismissed), don't log as an error
            if Task.isCancelled || (error as? URLError)?.code == .cancelled {
                return nil
            }
#if DEBUG
            print("❌ AppleMusicService search error for \(searchTerm): \(error)")
#endif
            return nil
        }
    }
}
