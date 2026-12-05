//
//  APIConsentService.swift
//  NlpMusicRecomSystem
//
//  Server-side implementation of ConsentServiceProtocol (`/api/consent`).
//

import Foundation

final class APIConsentService: ConsentServiceProtocol {

    private let apiClient: APIClientProtocol

    init(apiClient: APIClientProtocol) {
        self.apiClient = apiClient
    }

    /// `GET /api/consent`
    func fetchConsent() async throws -> ConsentState {
        let response = try await apiClient.get(
            url: APIEnvironment.consentURL,
            responseType: ConsentResponseDTO.self
        )
        return ConsentState(
            granted: response.granted,
            isSet: response.isSet,
            updatedAt: response.updatedAt
        )
    }

    /// `PUT /api/consent` with `{"granted": true|false}` (rate limit: 20/minute).
    func updateConsent(granted: Bool) async throws {
        _ = try await apiClient.put(
            url: APIEnvironment.consentURL,
            body: ConsentRequestDTO(granted: granted),
            responseType: ConsentUpdateResponseDTO.self
        )
    }
}
