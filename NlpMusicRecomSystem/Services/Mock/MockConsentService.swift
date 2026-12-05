//
//  MockConsentService.swift
//  NlpMusicRecomSystem
//

import Foundation

/// In-memory consent store for UI development without a running server.
final class MockConsentService: ConsentServiceProtocol {

    private var state = ConsentState(granted: false, isSet: false, updatedAt: nil)

    func fetchConsent() async throws -> ConsentState {
        state
    }

    func updateConsent(granted: Bool) async throws {
        state = ConsentState(
            granted: granted,
            isSet: true,
            updatedAt: ISO8601DateFormatter().string(from: Date())
        )
    }
}
