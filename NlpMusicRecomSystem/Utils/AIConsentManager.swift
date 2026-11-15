//
//  AIConsentManager.swift
//  NlpMusicRecomSystem
//
//  Explicit consent for sending mood text to Google Gemini.
//  Legal basis: App Store Guideline 5.1.2(i) + KVKK m.5/1 & m.9
//  (Privacy Policy sections 3.1 & 3.5).
//
//  - `AIConsentManager` stores the decision (UserDefaults) and is `@Observable`,
//    so the Profile toggle and every gate stay in sync.
//  - `AIConsentGate` + `.aiConsentAlerts(_:)` wrap any "send to AI" action:
//    granted → runs it, not asked yet → shows the consent alert first,
//    revoked → blocks it and tells the user where to turn it back on.
//

import SwiftUI

// MARK: - Status

enum AIConsentStatus: String {
    /// Never asked, or the user tapped "Not Now". Ask again on the next send.
    case notDetermined
    /// User tapped "Allow" (or turned the Profile toggle on).
    case granted
    /// User turned the Profile toggle off. Sending is blocked.
    case revoked
}

// MARK: - Manager

@Observable
final class AIConsentManager {
    static let shared = AIConsentManager()

    private static let storageKey = "ai.geminiConsentStatus"

    private(set) var status: AIConsentStatus {
        didSet {
            guard status != oldValue else { return }
            UserDefaults.standard.set(status.rawValue, forKey: Self.storageKey)
        }
    }

    /// Only when this is `true` may mood text leave the device for AI analysis.
    var isGranted: Bool { status == .granted }

    private init() {
        let saved = UserDefaults.standard.string(forKey: Self.storageKey)
        status = saved.flatMap(AIConsentStatus.init(rawValue:)) ?? .notDetermined
    }

    func grant() { status = .granted }

    /// Profile toggle: on → granted, off → revoked.
    func setGranted(_ granted: Bool) { status = granted ? .granted : .revoked }

    /// Consent belongs to the person, not the device: cleared on sign out / account deletion.
    func reset() { status = .notDetermined }
}

// MARK: - Gate

/// Keep one per screen as `@State` and route every AI-bound send through `run(_:)`.
struct AIConsentGate {
    var showConsentPrompt = false
    var showDisabledNotice = false
    private var pendingAction: (() -> Void)?

    mutating func run(_ action: @escaping () -> Void) {
        switch AIConsentManager.shared.status {
        case .granted:
            action()
        case .notDetermined:
            pendingAction = action
            showConsentPrompt = true
        case .revoked:
            pendingAction = nil
            showDisabledNotice = true
        }
    }

    fileprivate mutating func allow() {
        AIConsentManager.shared.grant()
        let action = pendingAction
        pendingAction = nil
        action?()
    }

    fileprivate mutating func decline() {
        pendingAction = nil
    }
}

// MARK: - Alerts

private struct AIConsentAlertsModifier: ViewModifier {
    @Binding var gate: AIConsentGate

    func body(content: Content) -> some View {
        content
            .alert(AppStrings.AIConsent.promptTitle, isPresented: $gate.showConsentPrompt) {
                Button(AppStrings.AIConsent.notNow, role: .cancel) { gate.decline() }
                Button(AppStrings.AIConsent.allow) { gate.allow() }
            } message: {
                Text(AppStrings.AIConsent.promptMessage)
            }
            .alert(AppStrings.AIConsent.disabledTitle, isPresented: $gate.showDisabledNotice) {
                Button(AppStrings.Common.ok, role: .cancel) {}
            } message: {
                Text(AppStrings.AIConsent.disabledMessage)
            }
    }
}

extension View {
    /// Attaches the consent / "sharing is off" alerts driven by `gate`.
    func aiConsentAlerts(_ gate: Binding<AIConsentGate>) -> some View {
        modifier(AIConsentAlertsModifier(gate: gate))
    }
}
