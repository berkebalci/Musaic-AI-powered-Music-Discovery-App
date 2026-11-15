//
//  MoodInputView.swift
//  NlpMusicRecomSystem
//

import SwiftUI

struct MoodInputView: View {

    @ObservedObject var viewModel: DiscoveryViewModel
    @FocusState private var isTextFieldFocused: Bool
    @State private var consentGate = AIConsentGate()

    /// The mood text goes to Gemini only after explicit consent.
    private func submitMood() {
        guard !viewModel.moodText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return }
        consentGate.run {
            Task { await viewModel.analyzeMoodAndFetchSongs() }
        }
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 0) {
                Spacer()
                    .frame(height: 60)

                // Sparkle icon
                AnimatedSparkle()
                    .frame(height: 80)
                    .padding(.bottom, 24)

                // Title
                Text(AppStrings.MoodInput.title)
                    .font(Theme.titleFont)
                    .foregroundColor(Theme.textPrimary)
                    .padding(.bottom, 8)

                // Subtitle
                Text(AppStrings.MoodInput.subtitle)
                    .font(Theme.bodyFont)
                    .foregroundColor(Theme.textSecondary)
                    .padding(.bottom, 40)

                // Mood Input Card
                moodInputCard
                    .padding(.horizontal, 24)
                    .padding(.bottom, 20)

                // Mood Presets
                moodPresetChips
                    .padding(.horizontal, 24)

                Spacer()
                    .frame(height: 120)
            }
        }
        .scrollDismissesKeyboard(.interactively)
        .aiConsentAlerts($consentGate)
    }

    // MARK: - Mood Input Card

    private var moodInputCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(AppStrings.MoodInput.yourVibeBadge)
                .font(.system(size: 11, weight: .bold))
                .foregroundColor(Theme.primary)
                .tracking(1.5)

            Text(AppStrings.MoodInput.question)
                .font(.system(size: 22, weight: .semibold))
                .foregroundColor(Theme.textPrimary)

            Spacer()
                .frame(height: 20)

            // Text field with send button
            HStack(spacing: 8) {
                TextField("", text: $viewModel.moodText,
                          prompt: Text(AppStrings.MoodInput.placeholder)
                            .foregroundColor(Theme.textTertiary)
                )
                .font(Theme.bodyFont)
                .foregroundColor(Theme.textPrimary)
                .focused($isTextFieldFocused)
                .submitLabel(.send)
                .onSubmit {
                    submitMood()
                }

                // Arrow button
                Button {
                    isTextFieldFocused = false
                    submitMood()
                } label: {
                    Image(systemName: "arrow.right")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundColor(
                            viewModel.moodText.isEmpty
                            ? Theme.textTertiary
                            : Theme.primary
                        )
                        .frame(width: 36, height: 36)
                }
                .disabled(viewModel.moodText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            }

            // Bottom divider
            Rectangle()
                .fill(Theme.cardBorder)
                .frame(height: 1)
        }
        .padding(24)
        .background(
            RoundedRectangle(cornerRadius: Theme.cardCornerRadius)
                .fill(Theme.secondaryBg)
        )
        .overlay(
            RoundedRectangle(cornerRadius: Theme.cardCornerRadius)
                .stroke(Theme.cardBorder, lineWidth: 1)
        )
    }

    // MARK: - Mood Preset Chips

    private var moodPresetChips: some View {
        FlowLayout(spacing: 10) {
            ForEach(viewModel.moodPresets, id: \.self) { preset in
                MoodChipView(title: preset) {
                    viewModel.selectPreset(preset)
                }
            }
        }
    }
}
