//
//  NlpMusicRecomSystemTests.swift
//  NlpMusicRecomSystemTests
//
//  Created by Berkenin Bilgisayarı on 8.04.2026.
//

import Testing
import Foundation
import Combine
import AuthenticationServices
@testable import NlpMusicRecomSystem

// MARK: - Test Doubles

private final class StubURLProtocol: URLProtocol {
    nonisolated(unsafe) static var requestHandler: ((URLRequest) throws -> (HTTPURLResponse, Data))?
    nonisolated(unsafe) static var lastRequest: URLRequest?

    override class func canInit(with request: URLRequest) -> Bool { true }
    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }

    override func startLoading() {
        Self.lastRequest = request
        guard let handler = Self.requestHandler else {
            client?.urlProtocol(self, didFailWithError: URLError(.badURL))
            return
        }
        do {
            let (response, data) = try handler(request)
            client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .allowed)
            client?.urlProtocol(self, didLoad: data)
            client?.urlProtocolDidFinishLoading(self)
        } catch {
            client?.urlProtocol(self, didFailWithError: error)
        }
    }

    override func stopLoading() {}
}

@MainActor
private final class StubAuthService: AuthServiceProtocol {
    var currentUser: AuthUser?
    var signOutCalls = 0
    private let subject = PassthroughSubject<AuthUser?, Never>()

    init(user: AuthUser?) {
        self.currentUser = user
    }

    func fetchCurrentUser() -> AuthUser? { currentUser }

    func observeAuthState(_ handler: @escaping (AuthUser?) -> Void) -> AnyCancellable {
        subject.sink(receiveValue: handler)
    }

    func signIn(email: String, password: String) async throws {}
    func signUp(email: String, password: String) async throws {}

    func signOut() throws {
        signOutCalls += 1
        currentUser = nil
        subject.send(nil)
    }

    func simulateSignIn(_ user: AuthUser) {
        currentUser = user
        subject.send(user)
    }

    func prepareAppleSignInRequest(_ request: ASAuthorizationAppleIDRequest) {}
    func signInWithApple(authorization: ASAuthorization) async throws {}
    func deleteAccount(authorization: ASAuthorization) async throws {}
    func updateDisplayName(_ name: String) async throws -> AuthUser? { nil }
    func getIDToken() async throws -> String { "stub-token" }
}

@MainActor
private final class ControllableConsentService: ConsentServiceProtocol {
    var serverState: ConsentState
    var shouldFailUpdate = false
    var updateDelay: Duration = .zero
    var updateLog: [(granted: Bool, wasSignedIn: Bool)] = []
    weak var authService: StubAuthService?

    init(serverState: ConsentState) {
        self.serverState = serverState
    }

    func fetchConsent() async throws -> ConsentState {
        serverState
    }

    func updateConsent(granted: Bool) async throws {
        if updateDelay > .zero {
            try await Task.sleep(for: updateDelay)
        }
        let isSignedIn = authService?.currentUser != nil
        updateLog.append((granted: granted, wasSignedIn: isSignedIn))
        if shouldFailUpdate {
            throw URLError(.notConnectedToInternet)
        }
        serverState = ConsentState(granted: granted, isSet: true, updatedAt: "2026-11-15T12:00:00Z")
    }
}

private struct DummyDTO: Codable, Sendable, Equatable {
    let ok: Bool
}

// MARK: - Tests

struct NlpMusicRecomSystemTests {

    private func makeIsolatedDefaults() -> (UserDefaults, String) {
        let suiteName = "NlpMusicRecomSystemTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        return (defaults, suiteName)
    }

    @MainActor
    private func simulateSignInAndWait(
        _ user: AuthUser,
        authService: StubAuthService,
        authManager: AuthManager
    ) async {
        authService.simulateSignIn(user)
        while authManager.currentUser?.uid != user.uid {
            await Task.yield()
        }
    }

    @Test
    @MainActor
    func apiClientUsesEphemeralNoCacheConfiguration() async throws {
        let config = APIClient.defaultSession.configuration
        #expect(config.urlCache == nil)
        #expect(config.requestCachePolicy == .reloadIgnoringLocalCacheData)
        #expect(config.httpCookieStorage == nil)
        #expect(config.httpShouldSetCookies == false)
        #expect(config.urlCredentialStorage == nil)

        // Verify requests ignore cache and do not write into URLCache.shared
        let testURL = URL(string: "https://example.com/api/favorites")!
        URLCache.shared.removeAllCachedResponses()

        let stubConfig = URLSessionConfiguration.ephemeral
        stubConfig.urlCache = nil
        stubConfig.requestCachePolicy = .reloadIgnoringLocalCacheData
        stubConfig.protocolClasses = [StubURLProtocol.self]

        StubURLProtocol.requestHandler = { request in
            let response = HTTPURLResponse(
                url: request.url!,
                statusCode: 200,
                httpVersion: nil,
                headerFields: ["Cache-Control": "max-age=3600"]
            )!
            let body = try JSONEncoder().encode(DummyDTO(ok: true))
            return (response, body)
        }

        let client = APIClient(session: URLSession(configuration: stubConfig))
        let decoded = try await client.get(url: testURL, responseType: DummyDTO.self)
        #expect(decoded == DummyDTO(ok: true))
        #expect(StubURLProtocol.lastRequest?.cachePolicy == .reloadIgnoringLocalCacheData)
        #expect(URLCache.shared.cachedResponse(for: URLRequest(url: testURL)) == nil)
    }

    @Test
    @MainActor
    func signOutWaitsForPendingConsentRevocationBeforeInvalidatingToken() async throws {
        let (defaults, suiteName) = makeIsolatedDefaults()
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let userA = AuthUser(uid: "user-a", email: "a@example.com")
        let authService = StubAuthService(user: userA)
        let consentService = ControllableConsentService(
            serverState: ConsentState(granted: true, isSet: true, updatedAt: "2026-11-15T10:00:00Z")
        )
        consentService.authService = authService
        consentService.updateDelay = .milliseconds(120)

        let consentManager = AIConsentManager(userDefaults: defaults)
        consentManager.configure(service: consentService)
        let authManager = AuthManager(authService: authService, consentManager: consentManager)

        await consentManager.bootstrapIfNeeded()
        #expect(consentManager.status == .granted)

        // User revokes AI consent in Profile and immediately taps Sign Out.
        consentManager.setGranted(false)
        await authManager.signOut()

        // The PUT /api/consent request must have completed BEFORE Firebase signed out.
        #expect(authService.signOutCalls == 1)
        #expect(consentService.updateLog.count == 1)
        #expect(consentService.updateLog[0].granted == false)
        #expect(consentService.updateLog[0].wasSignedIn == true)
        #expect(consentService.serverState.granted == false)
        #expect(consentManager.status == .notDetermined)

        // Signing back in as User A keeps consent revoked.
        await simulateSignInAndWait(userA, authService: authService, authManager: authManager)
        await consentManager.bootstrapIfNeeded()
        #expect(consentManager.status == .revoked)
    }

    @Test
    @MainActor
    func offlineRevocationSurvivesSignOutAndOverridesStaleServerStateOnReLogin() async throws {
        let (defaults, suiteName) = makeIsolatedDefaults()
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let userA = AuthUser(uid: "user-a", email: "a@example.com")
        let userB = AuthUser(uid: "user-b", email: "b@example.com")
        let authService = StubAuthService(user: userA)
        let consentService = ControllableConsentService(
            serverState: ConsentState(granted: true, isSet: true, updatedAt: "2026-11-15T10:00:00Z")
        )
        consentService.authService = authService

        let consentManager = AIConsentManager(userDefaults: defaults)
        consentManager.configure(service: consentService)
        let authManager = AuthManager(authService: authService, consentManager: consentManager)

        await consentManager.bootstrapIfNeeded()
        #expect(consentManager.status == .granted)

        // Network drops while user revokes consent, then user signs out.
        consentService.shouldFailUpdate = true
        consentManager.setGranted(false)
        await authManager.signOut()

        // Signed-out in-memory state is clean.
        #expect(consentManager.status == .notDetermined)
        #expect(consentService.serverState.granted == true)

        // A different user signing in must NOT inherit User A's decision.
        consentService.shouldFailUpdate = false
        consentService.serverState = ConsentState(granted: false, isSet: false, updatedAt: nil)
        await simulateSignInAndWait(userB, authService: authService, authManager: authManager)
        await consentManager.bootstrapIfNeeded()
        #expect(consentManager.status == .notDetermined)

        await authManager.signOut()

        // Server still holds stale `granted: true` for User A when User A logs back in online.
        consentService.serverState = ConsentState(granted: true, isSet: true, updatedAt: "2026-11-15T10:00:00Z")
        await simulateSignInAndWait(userA, authService: authService, authManager: authManager)
        await consentManager.bootstrapIfNeeded()

        // Local unsynced revocation for User A must win and push `false` to the server.
        #expect(consentManager.status == .revoked)
        #expect(consentService.serverState.granted == false)
    }

    @Test
    @MainActor
    func flushPendingSyncRespectsTimeoutAndPreservesNeedsSync() async throws {
        let (defaults, suiteName) = makeIsolatedDefaults()
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let consentService = ControllableConsentService(
            serverState: ConsentState(granted: true, isSet: true, updatedAt: nil)
        )
        consentService.updateDelay = .seconds(5)

        let consentManager = AIConsentManager(userDefaults: defaults)
        consentManager.configure(service: consentService)
        consentManager.setActiveUser(uid: "user-timeout")

        consentManager.setGranted(false)
        await consentManager.flushPendingSync(timeout: .milliseconds(50))
        consentManager.reset()

        // Re-activating same user with restored network still uploads `false`.
        consentService.updateDelay = .zero
        consentManager.setActiveUser(uid: "user-timeout")
        await consentManager.bootstrapIfNeeded()
        #expect(consentManager.status == .revoked)
        #expect(consentService.serverState.granted == false)
    }

    @Test
    @MainActor
    func clearPersistedDataRemovesDeletedUsersConsent() async throws {
        let (defaults, suiteName) = makeIsolatedDefaults()
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let consentService = ControllableConsentService(
            serverState: ConsentState(granted: false, isSet: false, updatedAt: nil)
        )
        let consentManager = AIConsentManager(userDefaults: defaults)
        consentManager.configure(service: consentService)
        consentManager.setActiveUser(uid: "deleted-uid")
        consentManager.setGranted(false)

        consentManager.clearPersistedData(for: "deleted-uid")
        #expect(consentManager.status == .notDetermined)
        #expect(defaults.string(forKey: "ai.geminiConsentStatus.deleted-uid") == nil)
        #expect(defaults.object(forKey: "ai.geminiConsentNeedsSync.deleted-uid") == nil)
    }

    @Test
    @MainActor
    func legacyUnscopedConsentMigratesToFirstActiveUserAndIsCleared() async throws {
        let (defaults, suiteName) = makeIsolatedDefaults()
        defer { defaults.removePersistentDomain(forName: suiteName) }

        defaults.set(AIConsentStatus.revoked.rawValue, forKey: "ai.geminiConsentStatus")
        defaults.set(true, forKey: "ai.geminiConsentNeedsSync")

        let consentService = ControllableConsentService(
            serverState: ConsentState(granted: true, isSet: true, updatedAt: nil)
        )
        let consentManager = AIConsentManager(userDefaults: defaults)
        consentManager.configure(service: consentService)

        consentManager.setActiveUser(uid: "migrated-user")
        await consentManager.bootstrapIfNeeded()

        #expect(consentManager.status == .revoked)
        #expect(consentService.serverState.granted == false)
        #expect(defaults.object(forKey: "ai.geminiConsentStatus") == nil)
        #expect(defaults.object(forKey: "ai.geminiConsentNeedsSync") == nil)

        // Switching to a second user does not inherit migrated state.
        consentService.serverState = ConsentState(granted: false, isSet: false, updatedAt: nil)
        consentManager.setActiveUser(uid: "other-user")
        await consentManager.bootstrapIfNeeded()
        #expect(consentManager.status == .notDetermined)
    }

    // MARK: - Consent disclosure version

    @Test
    @MainActor
    func permissionGivenToOlderDisclosureIsAskedAgainButRefusalIsKept() async throws {
        let (defaults, suiteName) = makeIsolatedDefaults()
        defer { defaults.removePersistentDomain(forName: suiteName) }
        defaults.set(AIConsentStatus.granted.rawValue, forKey: "ai.geminiConsentStatus.old-grant")
        defaults.set(AIConsentStatus.revoked.rawValue, forKey: "ai.geminiConsentStatus.old-refusal")

        let consentService = ControllableConsentService(
            serverState: ConsentState(granted: true, isSet: true, updatedAt: nil, version: 1)
        )
        let consentManager = AIConsentManager(userDefaults: defaults)
        consentManager.configure(service: consentService)

        consentManager.setActiveUser(uid: "old-grant")
        await consentManager.bootstrapIfNeeded()
        #expect(consentManager.status == .notDetermined)
        #expect(consentService.updateLog.isEmpty)

        // Allowing the current text is stored and uploaded.
        consentManager.grant()
        await consentManager.flushPendingSync()
        #expect(consentManager.status == .granted)
        #expect(consentService.serverState.version == AIConsentDisclosure.currentVersion)

        consentService.serverState = ConsentState(granted: false, isSet: true, updatedAt: nil, version: 1)
        consentManager.setActiveUser(uid: "old-refusal")
        #expect(consentManager.status == .revoked)
        await consentManager.bootstrapIfNeeded()
        #expect(consentManager.status == .revoked)
    }

    // MARK: - Content filter

    @Test
    @MainActor
    func chatResponseDecodesWithAndWithoutFilteredFlag() throws {
        let decoder = JSONDecoder()
        let old = try decoder.decode(ChatResponseDTO.self, from: Data(#"{"reply":"a","vector":[0.5]}"#.utf8))
        #expect(old.filtered == nil)
        let new = try decoder.decode(
            ChatResponseDTO.self,
            from: Data(#"{"reply":"a","vector":[0.5],"filtered":true}"#.utf8)
        )
        #expect(new.filtered == true)
    }
}
