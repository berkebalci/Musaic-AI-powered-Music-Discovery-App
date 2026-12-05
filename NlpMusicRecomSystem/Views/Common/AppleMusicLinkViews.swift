//
//  AppleMusicLinkViews.swift
//  NlpMusicRecomSystem
//
//  "Open in Apple Music" button + attribution used wherever a 30-second preview is played
//  (App Store Review Guideline 5.2.3 / Apple Music identity guidelines).
//

import SwiftUI

/// Opens the song in the Apple Music app (falls back to the web page if the app isn't installed).
/// Renders nothing when the song has no Apple Music link.
struct OpenInAppleMusicButton: View {
    enum Style {
        /// Icon-only (compact rows / mini player).
        case icon
        /// Full "Listen on Apple Music" capsule.
        case full
    }

    let song: Song
    var style: Style = .full

    @Environment(\.openURL) private var openURL

    /// Stored link, or a fallback built from the catalog ID (e.g. favorites saved before the link was stored).
    private var url: URL? {
        if let url = song.appleMusicURL { return url }
        guard let id = song.appleMusicId, !id.isEmpty else { return nil }
        return URL(string: "https://music.apple.com/song/\(id)")
    }

    var body: some View {
        if let url {
            Button {
                openURL(url)
            } label: {
                switch style {
                case .icon:
                    Image(systemName: "arrow.up.forward.app")
                        .font(.system(size: 18))
                        .foregroundColor(Theme.textSecondary)
                        .frame(width: 32, height: 32)
                case .full:
                    HStack(spacing: 6) {
                        Image(systemName: "applelogo")
                        Text(AppStrings.AppleMusic.openInAppleMusic)
                    }
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundColor(Theme.textPrimary)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 8)
                    .background(Capsule().fill(Color.white.opacity(0.12)))
                    .overlay(Capsule().stroke(Color.white.opacity(0.25), lineWidth: 1))
                }
            }
            .buttonStyle(.plain)
            .accessibilityLabel(AppStrings.AppleMusic.openInAppleMusic)
        }
    }
}

/// Small text attribution shown with previews.
struct AppleMusicAttributionLabel: View {
    var body: some View {
        Text(AppStrings.AppleMusic.previewAttribution)
            .font(.system(size: 11))
            .foregroundColor(Theme.textTertiary)
            .multilineTextAlignment(.center)
    }
}
