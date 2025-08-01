//
//  APIClient.swift
//  Chronix
//
//  Created by Jatin on 31/07/25.
//

import Foundation

/// A client for making network requests to the Chronix backend.
public protocol APIClient {
    func execute<T: Decodable>(_ request: URLRequest) async throws -> T
}

public final class ChronixAPIClient: APIClient {
    private let session: URLSession
    private let baseURL = URL(string: "http://127.0.0.1:8080/api")!

    public init(session: URLSession = .shared) {
        self.session = session
    }
    
    /// Executes a network request, decodes the response, and returns it.
    /// - Parameter request: The URLRequest to execute.
    /// - Returns: A decoded object of type T.
    public func execute<T: Decodable>(_ request: URLRequest) async throws -> T {
        let (data, response) = try await session.data(for: request)
        
        guard let httpResponse = response as? HTTPURLResponse, (200...299).contains(httpResponse.statusCode) else {
            // Try to decode an error response from the backend
            if let apiError = try? JSONDecoder().decode(APIError.self, from: data) {
                throw apiError
            }
            throw URLError(.badServerResponse)
        }
        
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601 // Match Vapor's date format
        return try decoder.decode(T.self, from: data)
    }
    
    func execute(_ request: URLRequest) async throws {
        let (_, response) = try await session.data(for: request)
        
        guard let httpResponse = response as? HTTPURLResponse, (200...299).contains(httpResponse.statusCode) else {
            throw URLError(.badServerResponse)
        }
    }
    
    // Helper to create requests
    public func request(for endpoint: Endpoint, method: HTTPMethod, body: (any Encodable)? = nil) throws -> URLRequest {
        var request = URLRequest(url: baseURL.appendingPathComponent(endpoint.path))
        request.httpMethod = method.rawValue
        request.addValue("application/json", forHTTPHeaderField: "Content-Type")

        if let body {
            let encoder = JSONEncoder()
            encoder.dateEncodingStrategy = .iso8601
            request.httpBody = try encoder.encode(body)
        }
        return request
    }
}

// MARK: - API Infrastructure

public struct APIError: Codable, Error {
    public let error: Bool
    public let reason: String
}

public enum HTTPMethod: String {
    case GET, POST, PUT, DELETE
}

public enum Endpoint {
    case signup
    case login
    case events
    case guests
    case custom(path: String)
    
    var path: String {
        switch self {
        case .signup: return "users/signup"
        case .login: return "users/login"
        case .events: return "events"
        case .guests: return "guests"
        case .custom(let path): return path
        }
    }
}
