//
//  ConsentServiceProtocol.swift
//  NlpMusicRecomSystem
//
//  Server-side record of the user's Gemini AI data-sharing consent.
//

import Foundation

/// Consent state as stored on the server.
struct ConsentState: Equatable {
    /// Whether the user allows sending mood text to Gemini.
    let granted: Bool
    /// `false` = the user has never been asked (no record on the server yet).
    let isSet: Bool
    /// ISO8601 timestamp of the last change (`nil` when `isSet` is `false`).
    let updatedAt: String?
    /// Version of the disclosure text the decision was made on (see `AIConsentDisclosure`).
    var version: Int = AIConsentDisclosure.currentVersion
}

protocol ConsentServiceProtocol {
    /// `GET /api/consent` — current consent state of the signed-in user.
    func fetchConsent() async throws -> ConsentState
    /// `PUT /api/consent` — stores the user's decision.
    func updateConsent(granted: Bool) async throws
}
