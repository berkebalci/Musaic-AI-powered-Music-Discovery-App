//
//  SwipeCardView.swift
//  NlpMusicRecomSystem
//

import SwiftUI

struct SwipeCardView: View {

    let song: Song
    let isTopCard: Bool
    let onSwipeLeft: () -> Void
    let onSwipeRight: () -> Void
    /// Optional asset-catalog artwork (used by the onboarding demo card, no network needed).
    var localArtworkName: String? = nil
    /// When true the card shows only the artwork (no grey container, no title/artist text).
    var imageOnly: Bool = false

    @State private var offset: CGSize = .zero
    @State private var isDragging = false

    private let swipeThreshold: CGFloat = 120

    // MARK: - Computed

    private var dragProgress: CGFloat {
        min(abs(offset.width) / swipeThreshold, 1.0)
    }

    private var isSwipingRight: Bool {
        offset.width > 0
    }

    // MARK: - Body

    var body: some View {
        ZStack {
            cardContent

            if isTopCard && isDragging {
                swipeOverlay
            }
        }
        .offset(x: isTopCard ? offset.width : 0,
                y: isTopCard ? offset.height * 0.3 : 0)
        .rotationEffect(.degrees(isTopCard ? Double(offset.width / 25) : 0))
        .gesture(isTopCard ? dragGesture : nil)
    }

    // MARK: - Card Content

    @ViewBuilder
    private var cardContent: some View {
        if imageOnly {
            imageOnlyContent
        } else {
            containerContent
        }
    }

    /// Artwork (from `song.imageUrl`) only — no container background, border or text.
    private var imageOnlyContent: some View {
        Group {
            if let artworkURL = song.artworkURL {
                AsyncImage(url: artworkURL) { phase in
                    switch phase {
                    case .success(let image):
                        image
                            .resizable()
                            .aspectRatio(contentMode: .fill)
                    case .empty:
                        ProgressView()
                    case .failure:
                        AlbumArtPlaceholder(songId: song.id, size: 300, cornerRadius: 0)
                    @unknown default:
                        AlbumArtPlaceholder(songId: song.id, size: 300, cornerRadius: 0)
                    }
                }
            } else {
                AlbumArtPlaceholder(songId: song.id, size: 300, cornerRadius: 0)
            }
        }
        .frame(width: 330, height: 330)
        .clipShape(RoundedRectangle(cornerRadius: Theme.cardCornerRadius))
        .shadow(color: .black.opacity(0.3), radius: 12, y: 8)
    }

    private var containerContent: some View {
        VStack(spacing: 16) {
            if let localArtworkName {
                Image(localArtworkName)
                    .resizable()
                    .aspectRatio(contentMode: .fill)
                    .frame(width: 260, height: 260)
                    .cornerRadius(16)
                    .shadow(color: .black.opacity(0.3), radius: 12, y: 8)
            } else if let artworkURL = song.artworkURL {
                AsyncImage(url: artworkURL) { phase in
                    switch phase {
                    case .empty:
                        ProgressView()
                            .frame(width: 260, height: 260)
                    case .success(let image):
                        image
                            .resizable()
                            .aspectRatio(contentMode: .fill)
                            .frame(width: 260, height: 260)
                            .cornerRadius(16)
                    case .failure:
                        AlbumArtPlaceholder(songId: song.id, size: 260, cornerRadius: 16)
                    @unknown default:
                        AlbumArtPlaceholder(songId: song.id, size: 260, cornerRadius: 16)
                    }
                }
                .shadow(color: .black.opacity(0.3), radius: 12, y: 8)
            } else {
                AlbumArtPlaceholder(songId: song.id, size: 260, cornerRadius: 16)
                    .shadow(color: .black.opacity(0.3), radius: 12, y: 8)
            }
            
            VStack(spacing: 4) {
                Text(song.title)
                    .font(.system(size: 22, weight: .bold))
                    .foregroundColor(Theme.textPrimary)
                    .lineLimit(1)
                
                Text(song.artistName)
                    .font(.system(size: 16, weight: .medium))
                    .foregroundColor(Theme.textSecondary)
                    .lineLimit(1)
                
                if let duration = song.durationString {
                    Text(duration)
                        .font(.system(size: 14, weight: .regular))
                        .foregroundColor(Theme.textSecondary.opacity(0.8))
                }
            }
        }
        .padding(20)
        .frame(width: 300, height: 400)
        .background(
            RoundedRectangle(cornerRadius: Theme.cardCornerRadius)
                .fill(.ultraThinMaterial)
        )
        .background(
            RoundedRectangle(cornerRadius: Theme.cardCornerRadius)
                .fill(Theme.cardGradient)
        )
        .background(
            RoundedRectangle(cornerRadius: Theme.cardCornerRadius)
                .fill(Theme.backgroundPrimary)
        )
        .overlay(
            RoundedRectangle(cornerRadius: Theme.cardCornerRadius)
                .stroke(Theme.cardBorder, lineWidth: 1)
        )
        .clipShape(RoundedRectangle(cornerRadius: Theme.cardCornerRadius))
    }

    // MARK: - Swipe Overlay

    private var swipeOverlay: some View {
        ZStack {
            if isSwipingRight {
                // Heart overlay (right side)
                Image(systemName: "heart.fill")
                    .font(.system(size: 64))
                    .foregroundColor(.white)
                    .opacity(Double(dragProgress) * 0.8)
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .trailing)
                    .padding(.trailing, 40)
            } else {
                // X overlay (left side)
                Image(systemName: "xmark")
                    .font(.system(size: 56, weight: .bold))
                    .foregroundColor(.white.opacity(0.8))
                    .opacity(Double(dragProgress) * 0.8)
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
                    .padding(.leading, 40)
            }
        }
        .frame(width: 300, height: imageOnly ? 300 : 400)
    }

    // MARK: - Drag Gesture

    private var dragGesture: some Gesture {
        DragGesture()
            .onChanged { value in
                offset = value.translation
                isDragging = true
            }
            .onEnded { value in
                isDragging = false
                if value.translation.width > swipeThreshold {
                    performSwipeRight()
                } else if value.translation.width < -swipeThreshold {
                    performSwipeLeft()
                } else {
                    withAnimation(.spring(response: 0.4, dampingFraction: 0.7)) {
                        offset = .zero
                    }
                }
            }
    }

    // MARK: - Swipe Actions

    private func performSwipeRight() {
        withAnimation(.easeOut(duration: 0.3)) {
            offset = CGSize(width: 500, height: offset.height)
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
            offset = .zero
            onSwipeRight()
        }
    }

    private func performSwipeLeft() {
        withAnimation(.easeOut(duration: 0.3)) {
            offset = CGSize(width: -500, height: offset.height)
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
            offset = .zero
            onSwipeLeft()
        }
    }
}
