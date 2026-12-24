//
//  AIConsentManager.swift
//  NlpMusicRecomSystem
//
//  Explicit consent for sending mood text to Google Gemini.
//  Legal basis: App Store Guideline 5.1.2(i) + KVKK m.5/1 & m.9
//  (Privacy Policy sections 3.1 & 3.5).
//
//  - `AIConsentManager` stores the decision (UserDefaults) and is `@Observable`,
//    so the Profile toggle and every gate stay in sync. It also mirrors the decision
//    to the server (`GET/PUT /api/consent`) so it survives a new device / reinstall.
//  - `AIConsentGate` + `.aiConsentAlerts(_:)` wrap any "send to AI" action:
//    granted → runs it, not asked yet → shows the consent screen (`AIConsentView`) first,
//    revoked → blocks it and tells the user where to turn it back on.
//

import SwiftUI

// MARK: - Status

enum AIConsentStatus: String {
    /// Never asked (no record locally or on the server).
    case notDetermined
    /// User tapped "Allow" (or turned the Profile toggle on).
    case granted
    /// User tapped "Not Now" or turned the Profile toggle off. Sending is blocked.
    case revoked
}

// MARK: - Disclosure version

enum AIConsentDisclosure {
    /// Version of the text the user agrees to in `AIConsentView`.
    /// 1: one-line alert. 2: full screen naming the data, the recipient (Google LLC) and the purpose.
    /// 3: adds that Google may use messages to improve its products and that people may read them
    /// (free Gemini API tier).
    nonisolated static let currentVersion = 3
}

// MARK: - Manager

@MainActor
@Observable
final class AIConsentManager {
    static let shared = AIConsentManager()

    private static let legacyStorageKey = "ai.geminiConsentStatus"
    private static let legacyNeedsSyncKey = "ai.geminiConsentNeedsSync"

    private static func storageKey(for uid: String) -> String {
        "ai.geminiConsentStatus.v\(AIConsentDisclosure.currentVersion).\(uid)"
    }

    /// Decisions made on the version 1 text.
    private static func outdatedStorageKey(for uid: String) -> String {
        "ai.geminiConsentStatus.\(uid)"
    }

    private static func needsSyncKey(for uid: String) -> String {
        "ai.geminiConsentNeedsSync.\(uid)"
    }

    private let userDefaults: UserDefaults

    private(set) var status: AIConsentStatus {
        didSet {
            guard status != oldValue else { return }
            persistStatus(status, for: currentUserId)
        }
    }

    /// Only when this is `true` may mood text leave the device for AI analysis.
    var isGranted: Bool { status == .granted }

    @ObservationIgnored private var service: (any ConsentServiceProtocol)?
    @ObservationIgnored private(set) var currentUserId: String?
    /// The server state was read (or written) successfully during this app session.
    @ObservationIgnored private(set) var hasSyncedThisSession = false
    @ObservationIgnored private var isBootstrapping = false
    /// Serializes PUT requests so rapid toggling can't land out of order.
    @ObservationIgnored private var syncTask: Task<Void, Never>?
    /// Incremented on every decision or user change so stale responses cannot overwrite newer state.
    @ObservationIgnored private var syncGeneration = 0
    /// In-memory `needsSync` fallback when no authenticated UID is active.
    @ObservationIgnored private var inMemoryNeedsSync = false

    init(userDefaults: UserDefaults = .standard) {
        self.userDefaults = userDefaults
        self.status = .notDetermined
    }

    // MARK: - Setup

    func configure(service: any ConsentServiceProtocol) {
        self.service = service
    }

    /// Binds local consent storage to the signed-in user (`uid`), or clears in-memory state on sign-out (`nil`).
    /// Per-UID storage ensures a pending offline revocation is never lost on sign-out and never leaks to another user.
    func setActiveUser(uid: String?) {
        if let uid, uid == currentUserId { return }

        syncTask?.cancel()
        syncTask = nil
        syncGeneration += 1
        isBootstrapping = false
        hasSyncedThisSession = false
        inMemoryNeedsSync = false

        // Update `currentUserId` BEFORE `status` so `didSet` never overwrites the previous user's stored decision.
        currentUserId = uid

        guard let uid else {
            status = .notDetermined
            return
        }

        migrateLegacyConsentIfNeeded(to: uid)
        migrateOutdatedConsentIfNeeded(for: uid)
        let saved = userDefaults.string(forKey: Self.storageKey(for: uid))
        status = saved.flatMap(AIConsentStatus.init(rawValue:)) ?? .notDetermined
    }

    // MARK: - Server sync

    /// Reads the consent state from the server once per session and mirrors it into UserDefaults.
    /// - Server has a record → it wins (new device / reinstall / profile toggle initial value).
    /// - Server has no record but this device already has a decision → that decision is uploaded.
    /// - Neither has a record → `status` stays `.notDetermined` and the caller should ask the user.
    /// Network failures keep the local value.
    func bootstrapIfNeeded() async {
        guard !hasSyncedThisSession, !isBootstrapping, let service else { return }
        isBootstrapping = true
        defer { isBootstrapping = false }

        let targetUid = currentUserId

        // Let any already-queued local toggle finish before reconciling with the server.
        await awaitPendingTasks()
        guard currentUserId == targetUid, !Task.isCancelled else { return }
        if hasSyncedThisSession { return }

        // A local decision the server never received takes priority over the server's older state.
        if needsSync(for: targetUid), status != .notDetermined {
            let generation = syncGeneration
            if await push(granted: status == .granted, for: targetUid, expectedGeneration: generation),
               currentUserId == targetUid,
               syncGeneration == generation {
                hasSyncedThisSession = true
            }
            return
        }

        let initialGeneration = syncGeneration
        do {
            let remote = try await service.fetchConsent()
            guard currentUserId == targetUid,
                  !Task.isCancelled,
                  syncGeneration == initialGeneration,
                  !needsSync(for: targetUid) else {
                return
            }

            // Permission given to an older disclosure text doesn't count: the user is asked again.
            // A refusal is always respected.
            let isOutdatedGrant = remote.granted && remote.version < AIConsentDisclosure.currentVersion

            if remote.isSet, !isOutdatedGrant {
                status = remote.granted ? .granted : .revoked
                hasSyncedThisSession = true
            } else if status != .notDetermined {
                if await push(granted: status == .granted, for: targetUid, expectedGeneration: initialGeneration),
                   currentUserId == targetUid,
                   syncGeneration == initialGeneration {
                    hasSyncedThisSession = true
                }
            } else {
                hasSyncedThisSession = true
            }
        } catch {
#if DEBUG
            print("⚠️ [AIConsent] Could not read consent from server, using local value: \(error)")
#endif
        }
    }

    // MARK: - Decisions

    func grant() { record(.granted) }

    /// "Not Now" in the first-launch popup: an explicit refusal, stored like the toggle being off.
    func decline() { record(.revoked) }

    /// Profile toggle: on → granted, off → revoked.
    func setGranted(_ granted: Bool) { record(granted ? .granted : .revoked) }

    /// Waits for any in-flight (or unsynced) consent update to reach the server before sign-out
    /// revokes the Firebase ID token. Bounded by `timeout` so an unreachable network cannot stall sign-out;
    /// any unsynced decision remains persisted per-UID and retries on the next sign-in.
    func flushPendingSync(timeout: Duration = .seconds(3)) async {
        let targetUid = currentUserId
        guard targetUid != nil || syncTask != nil else { return }

        if syncTask == nil, needsSync(for: targetUid), status != .notDetermined {
            syncGeneration += 1
            enqueueSyncTask(for: targetUid)
        }

        guard syncTask != nil else { return }

        await withTaskGroup(of: Void.self) { group in
            group.addTask { @MainActor [weak self] in
                await self?.awaitPendingTasks()
            }
            group.addTask {
                try? await Task.sleep(for: timeout)
            }
            await group.next()
            group.cancelAll()
        }

        // Cancel any task still running after timeout before Firebase clears the user's token.
        syncTask?.cancel()
        syncTask = nil
    }

    /// Cancels an in-flight consent sync without clearing persisted state (used before account deletion).
    func cancelPendingSync() {
        syncTask?.cancel()
        syncTask = nil
        syncGeneration += 1
    }

    /// Clears in-memory session state on sign out so the next account starts clean,
    /// while preserving any unsynced per-UID decision in UserDefaults.
    func reset() {
        setActiveUser(uid: nil)
    }

    /// Permanently removes persisted consent data for a deleted account.
    func clearPersistedData(for uid: String) {
        userDefaults.removeObject(forKey: Self.storageKey(for: uid))
        userDefaults.removeObject(forKey: Self.outdatedStorageKey(for: uid))
        userDefaults.removeObject(forKey: Self.needsSyncKey(for: uid))
        userDefaults.removeObject(forKey: Self.legacyStorageKey)
        userDefaults.removeObject(forKey: Self.legacyNeedsSyncKey)
        if currentUserId == uid {
            reset()
        }
    }

    // MARK: - Private

    private func record(_ newStatus: AIConsentStatus) {
        let targetUid = currentUserId
        syncGeneration += 1
        status = newStatus
        setNeedsSync(true, for: targetUid)
        enqueueSyncTask(for: targetUid, after: syncTask)
    }

    private func enqueueSyncTask(for targetUid: String?, after previous: Task<Void, Never>? = nil) {
        let generation = syncGeneration
        syncTask = Task { [weak self] in
            await previous?.value
            guard let self else { return }
            defer {
                if self.syncGeneration == generation {
                    self.syncTask = nil
                }
            }
            guard !Task.isCancelled,
                  self.currentUserId == targetUid,
                  self.needsSync(for: targetUid) else {
                return
            }

            // Always send the latest decision, even if the user changed it again meanwhile.
            let latestStatus = self.status
            let sendGeneration = self.syncGeneration
            if await self.push(
                granted: latestStatus == .granted,
                for: targetUid,
                expectedGeneration: sendGeneration
            ) {
                if self.currentUserId == targetUid, self.syncGeneration == sendGeneration {
                    self.hasSyncedThisSession = true
                }
            }
        }
    }

    private func awaitPendingTasks() async {
        while let task = syncTask {
            await task.value
            if Task.isCancelled || syncTask == task { return }
        }
    }

    /// `PUT /api/consent`. Returns `true` on success; on failure the decision stays queued (`needsSync`).
    @discardableResult
    private func push(granted: Bool, for uid: String?, expectedGeneration: Int) async -> Bool {
        guard let service else { return false }
        setNeedsSync(true, for: uid)
        do {
            try await service.updateConsent(granted: granted)
            if syncGeneration == expectedGeneration {
                setNeedsSync(false, for: uid)
            }
            return true
        } catch {
#if DEBUG
            print("⚠️ [AIConsent] Could not save consent to server, will retry later: \(error)")
#endif
            return false
        }
    }

    private func persistStatus(_ status: AIConsentStatus, for uid: String?) {
        guard let uid else { return }
        userDefaults.set(status.rawValue, forKey: Self.storageKey(for: uid))
    }

    private func needsSync(for uid: String?) -> Bool {
        guard let uid else { return inMemoryNeedsSync }
        return userDefaults.bool(forKey: Self.needsSyncKey(for: uid))
    }

    private func setNeedsSync(_ value: Bool, for uid: String?) {
        guard let uid else {
            inMemoryNeedsSync = value
            return
        }
        userDefaults.set(value, forKey: Self.needsSyncKey(for: uid))
    }

    private func migrateLegacyConsentIfNeeded(to uid: String) {
        let perUserKey = Self.outdatedStorageKey(for: uid)
        if userDefaults.string(forKey: perUserKey) == nil,
           let legacyRaw = userDefaults.string(forKey: Self.legacyStorageKey) {
            let legacyStatus = AIConsentStatus(rawValue: legacyRaw) ?? .notDetermined
            if legacyStatus != .notDetermined {
                userDefaults.set(legacyStatus.rawValue, forKey: perUserKey)
                let legacyNeedsSync = userDefaults.bool(forKey: Self.legacyNeedsSyncKey)
                userDefaults.set(legacyNeedsSync, forKey: Self.needsSyncKey(for: uid))
            }
        }
        userDefaults.removeObject(forKey: Self.legacyStorageKey)
        userDefaults.removeObject(forKey: Self.legacyNeedsSyncKey)
    }

    /// Carries an earlier refusal over to the current disclosure version, but drops an earlier permission.
    private func migrateOutdatedConsentIfNeeded(for uid: String) {
        let outdatedKey = Self.outdatedStorageKey(for: uid)
        guard let outdated = userDefaults.string(forKey: outdatedKey) else { return }
        if userDefaults.string(forKey: Self.storageKey(for: uid)) == nil {
            if outdated == AIConsentStatus.revoked.rawValue {
                userDefaults.set(outdated, forKey: Self.storageKey(for: uid))
            } else {
                userDefaults.removeObject(forKey: Self.needsSyncKey(for: uid))
            }
        }
        userDefaults.removeObject(forKey: outdatedKey)
    }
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
        showConsentPrompt = false
    }

    /// Runs the waiting send once the consent screen is gone (it may push a new screen).
    fileprivate mutating func consentScreenDismissed() {
        let action = pendingAction
        pendingAction = nil
        action?()
    }

    /// "Not Now" only cancels this send; the user is asked again on the next one.
    fileprivate mutating func decline() {
        pendingAction = nil
        showConsentPrompt = false
    }
}

// MARK: - Alerts

private struct AIConsentAlertsModifier: ViewModifier {
    @Binding var gate: AIConsentGate

    func body(content: Content) -> some View {
        content
            .sheet(isPresented: $gate.showConsentPrompt, onDismiss: { gate.consentScreenDismissed() }) {
                AIConsentView(onAllow: { gate.allow() }, onDecline: { gate.decline() })
            }
            .alert(AppStrings.AIConsent.disabledTitle, isPresented: $gate.showDisabledNotice) {
                Button(AppStrings.Common.ok, role: .cancel) {}
            } message: {
                Text(AppStrings.AIConsent.disabledMessage)
            }
    }
}

extension View {
    /// Attaches the consent screen / "sharing is off" alert driven by `gate`.
    func aiConsentAlerts(_ gate: Binding<AIConsentGate>) -> some View {
        modifier(AIConsentAlertsModifier(gate: gate))
    }
}
