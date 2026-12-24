//
//  AIConsentRequiredView.swift
//  NlpMusicRecomSystem
//
//  Shown in place of the Chat tab while the user has not allowed AI data sharing.
//  Only chat messages go to Google Gemini, so only that tab is locked.
//

import SwiftUI

struct AIConsentRequiredView: View {

    var body: some View {
        ZStack {
            GradientBackground()

            ScrollView(showsIndicators: false) {
                VStack(spacing: 20) {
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

                    AIConsentDetailsView()
                        .padding(.horizontal, 24)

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

                    Spacer()
                        .frame(height: Theme.tabBarHeight + 40)
                }
                .padding(.top, 40)
            }
        }
    }
}
