//
//  ConsentDTO.swift
//  NlpMusicRecomSystem
//
//  Data Transfer Objects for the /api/consent endpoint (Gemini AI data-sharing consent).
//  APIClient converts snake_case <-> camelCase, so `updated_at` / `is_set` map to `updatedAt` / `isSet`.
//

import Foundation

/// Response from `GET /api/consent`.
/// - No record yet: `{"granted": false, "updated_at": null, "is_set": false}`
/// - Record exists: `{"granted": <bool>, "updated_at": "<ISO8601>", "is_set": true}`
nonisolated struct ConsentResponseDTO: Decodable, Sendable {
    let granted: Bool
    let updatedAt: String?
    let isSet: Bool
}

/// Body of `PUT /api/consent`: `{"granted": true}` or `{"granted": false}`.
nonisolated struct ConsentRequestDTO: Encodable, Sendable {
    let granted: Bool
}

/// Response from `PUT /api/consent` (`{"status": "success", "granted": true}`).
/// Fields are optional so extra/missing fields never fail decoding.
nonisolated struct ConsentUpdateResponseDTO: Decodable, Sendable {
    let status: String?
    let granted: Bool?
}
