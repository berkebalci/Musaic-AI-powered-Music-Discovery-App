//
//  AIConsentView.swift
//  NlpMusicRecomSystem
//
//  Disclosure + permission screen shown before any message is shared with the third-party AI
//  service (App Store Guidelines 5.1.1(i) & 5.1.2(i)): what is sent, who receives it, why,
//  what is never sent, and an explicit Allow / Not Now choice.
//
//  When the meaning of these texts changes, bump `AIConsentDisclosure.currentVersion`
//  so users who allowed an older text are asked again.
//

import SwiftUI

// MARK: - Consent sheet

struct AIConsentView: View {

    let onAllow: () -> Void
    let onDecline: () -> Void

    var body: some View {
        ZStack {
            GradientBackground()

            VStack(spacing: 0) {
                ScrollView(showsIndicators: false) {
                    VStack(spacing: 20) {
                        Image(systemName: "sparkles")
                            .font(.system(size: 34, weight: .medium))
                            .foregroundStyle(Theme.primary)
                            .padding(.top, 32)
                            .accessibilityHidden(true)

                        Text(AppStrings.AIConsent.promptTitle)
                            .font(Theme.titleFont)
                            .foregroundColor(Theme.textPrimary)
                            .multilineTextAlignment(.center)
                            .accessibilityAddTraits(.isHeader)

                        Text(AppStrings.AIConsent.promptMessage)
                            .font(Theme.bodyFont)
                            .foregroundColor(Theme.textSecondary)
                            .multilineTextAlignment(.center)

                        AIConsentDetailsView()
                    }
                    .padding(.horizontal, 24)
                    .padding(.bottom, 20)
                }

                VStack(spacing: 6) {
                    Button(action: onAllow) {
                        Text(AppStrings.AIConsent.allow)
                            .font(.system(size: 17, weight: .semibold))
                            .foregroundColor(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 16)
                            .background(Capsule().fill(Theme.primary))
                    }
                    .buttonStyle(ScaleButtonStyle())

                    Button(action: onDecline) {
                        Text(AppStrings.AIConsent.notNow)
                            .font(.system(size: 17, weight: .medium))
                            .foregroundColor(Theme.textPrimary)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 14)
                            .contentShape(Rectangle())
                    }
                }
                .padding(.horizontal, 24)
                .padding(.top, 12)
                .padding(.bottom, 8)
            }
        }
        // The choice must be explicit: swiping the sheet away is not an answer.
        .interactiveDismissDisabled()
    }
}

// MARK: - Shared disclosure rows

/// What / who / why / use / never / choice rows + legal links. Used by the sheet and the locked Chat tab.
struct AIConsentDetailsView: View {

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            row("text.bubble", AppStrings.AIConsent.whatTitle, AppStrings.AIConsent.whatDetail)
            row("building.2", AppStrings.AIConsent.whoTitle, AppStrings.AIConsent.whoDetail)
            row("music.note", AppStrings.AIConsent.whyTitle, AppStrings.AIConsent.whyDetail)
            row("eye", AppStrings.AIConsent.useTitle, AppStrings.AIConsent.useDetail)
            row("hand.raised", AppStrings.AIConsent.neverTitle, AppStrings.AIConsent.neverDetail)
            row("slider.horizontal.3", AppStrings.AIConsent.choiceTitle, AppStrings.AIConsent.choiceDetail)

            VStack(alignment: .leading, spacing: 10) {
                Link(AppStrings.Profile.privacyPolicy, destination: AppLinks.privacyPolicy)
                Link(AppStrings.AIConsent.googleTerms, destination: AppLinks.geminiTerms)
            }
            .font(.system(size: 14, weight: .semibold))
            .tint(Theme.primary)
            .padding(.leading, 38)
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: Theme.cardCornerRadius)
                .fill(Theme.secondaryBg)
                .overlay(
                    RoundedRectangle(cornerRadius: Theme.cardCornerRadius)
                        .stroke(Theme.cardBorder, lineWidth: 1)
                )
        )
    }

    private func row(_ icon: String, _ title: String, _ detail: String) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 17, weight: .medium))
                .foregroundStyle(Theme.primary)
                .frame(width: 26)
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundColor(Theme.textPrimary)
                Text(detail)
                    .font(.system(size: 14))
                    .foregroundColor(Theme.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .accessibilityElement(children: .combine)
    }
}
