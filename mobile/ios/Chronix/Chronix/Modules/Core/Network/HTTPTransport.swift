//
//  HTTPTransport.swift
//  Chronix
//
//  What REST and GraphQL have in common: the server address, the token, the
//  JSON format and the handling of an expired session.
//

import Foundation

struct HTTPTransport {
    var session: URLSession = .shared
    var token: () -> String? = { KeychainService.shared.getToken() }

    /// Override with the launch argument `-APIBaseURL https://example.com/api`.
    let baseURL = UserDefaults.standard.url(forKey: "APIBaseURL")
        ?? URL(string: "http://127.0.0.1:8080/api")!

    /// GraphQL sits beside `/api`, not under it.
    var graphQLURL: URL {
        let root = baseURL.lastPathComponent == "api" ? baseURL.deletingLastPathComponent() : baseURL
        return root.appendingPathComponent("graphql")
    }

    static var encoder: JSONEncoder {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601 // Match Vapor's date format
        return encoder
    }

    static var decoder: JSONDecoder {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return decoder
    }

    /// Adds the token, or fails for a call that cannot work without one.
    func authorize(_ request: inout URLRequest) throws {
        guard let token = token() else {
            throw APIError(error: true, reason: "User not authenticated.")
        }
        request.addValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
    }

    func send(_ request: URLRequest) async throws -> Data {
        let (data, response) = try await session.data(for: request)

        let status = (response as? HTTPURLResponse)?.statusCode ?? 0
        guard (200...299).contains(status) else {
            if status == 401 { expireSession(request) }
            // A REST-only server would otherwise lock the user out: the switch is behind sign-in.
            if status == 404, request.url == graphQLURL {
                UserDefaults.standard.set(APIProtocol.rest.rawValue, forKey: PreferenceKey.apiProtocol)
            }
            // Try to decode an error response from the backend
            if let apiError = try? JSONDecoder().decode(APIError.self, from: data) {
                throw apiError
            }
            throw URLError(.badServerResponse)
        }
        return data
    }

    /// A rejected request that carried a token means the token is no longer valid.
    func expireSession(_ request: URLRequest) {
        guard request.value(forHTTPHeaderField: "Authorization") != nil else { return }
        NotificationCenter.default.post(name: .sessionExpired, object: nil)
    }
}

// MARK: - API Infrastructure

extension Notification.Name {
    static let sessionExpired = Notification.Name("sessionExpired")
}

public struct APIError: Codable, Error {
    public let error: Bool
    public let reason: String
}
