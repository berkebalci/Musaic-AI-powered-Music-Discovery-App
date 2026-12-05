//
//  APIChatService.swift
//  NlpMusicRecomSystem
//
//  Authentication is handled by the APIClient's token provider.
//

import Foundation

final class APIChatService: ChatServiceProtocol {
    private let apiClient: APIClientProtocol

    init(apiClient: APIClientProtocol) {
        self.apiClient = apiClient
    }

    func sendMessage(_ message: String) async throws -> ChatResponseDTO {
        try await sendMessage(message, sessionVector: Array(repeating: 0.5, count: 9))
    }

    func sendMessage(_ message: String, sessionVector: [Double]) async throws -> ChatResponseDTO {
        let requestBody = ChatRequestDTO(
            message: message,
            currentSessionVector: sessionVector
        )

#if DEBUG
        print("💬 /api/chat isteği başlatıldı.")
#endif

        let response = try await apiClient.post(
            url: APIEnvironment.chatURL,
            body: requestBody,
            responseType: ChatResponseDTO.self
        )

#if DEBUG
        print("✅ /api/chat başarılı! Vektör uzunluğu: \(response.vector.count)")
#endif

        return response
    }
}

