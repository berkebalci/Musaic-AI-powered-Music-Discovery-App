//
//  AIConsentRequiredView.swift
//  NlpMusicRecomSystem
//
//  Shown in place of the Chat and Discovery (swipe) tabs while the user has not allowed
//  AI data sharing. Both features send data to Google Gemini, so they stay locked until consent.
//

import SwiftUI

struct AIConsentRequiredView: View {

    var body: some View {
        ZStack {
            GradientBackground()

            VStack(spacing: 20) {
                Spacer()

                ZStack {
                    Circle()
                        .fill(Theme.primary.opacity(0.12))
                        .frame(width: 96, height: 96)
                    Image(systemName: "lock.fill")
                        .font(.system(size: 38, weight: .medium))
                        .foregroundStyle(Theme.primary)
                }

                VStack(spacing: 10) {
                    Text(AppStrings.AIConsent.lockedTitle)
                        .font(Theme.titleFont)
                        .foregroundColor(Theme.textPrimary)
                        .multilineTextAlignment(.center)

                    Text(AppStrings.AIConsent.lockedMessage)
                        .font(Theme.bodyFont)
                        .foregroundColor(Theme.textSecondary)
                        .multilineTextAlignment(.center)
                        .lineSpacing(3)
                }
                .padding(.horizontal, 32)

                Button {
                    AIConsentManager.shared.grant()
                } label: {
                    Text(AppStrings.AIConsent.lockedAllowButton)
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 16)
                        .background(Capsule().fill(Theme.primary))
                }
                .buttonStyle(ScaleButtonStyle())
                .padding(.horizontal, 40)
                .padding(.top, 8)

                Text(AppStrings.AIConsent.lockedHint)
                    .font(Theme.captionFont)
                    .foregroundColor(Theme.textTertiary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 40)

                Spacer()
                Spacer()
                    .frame(height: Theme.tabBarHeight)
            }
        }
    }
}
