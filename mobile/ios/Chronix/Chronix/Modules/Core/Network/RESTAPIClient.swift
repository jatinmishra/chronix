//
//  RESTAPIClient.swift
//  Chronix
//
//  One URL and HTTP method per operation.
//

import Foundation

struct RESTAPIClient: APIClient {
    let http: HTTPTransport

    private enum Method: String {
        case GET, POST, PUT, DELETE
    }

    func signup(name: String, email: String, password: String) async throws {
        let body = ["name": name, "email": email, "password": password]
        _ = try await data(.POST, "users/signup", body: body, authorized: false)
    }

    func login(email: String, password: String) async throws -> TokenDTO {
        let body = ["email": email, "password": password]
        return try decode(try await data(.POST, "users/login", body: body, authorized: false))
    }

    func currentUser() async throws -> User { try await fetch(.GET, "users/profile") }

    func updateCurrentUser(_ details: UpdateUserDTO) async throws -> User {
        try await fetch(.PUT, "users/profile", body: details)
    }

    func events() async throws -> [Event] { try await fetch(.GET, "events") }

    func createEvent(_ details: EventDTO) async throws -> Event {
        try await fetch(.POST, "events", body: details)
    }

    func updateEvent(id: UUID, _ details: EventDTO) async throws -> Event {
        try await fetch(.PUT, "events/\(id.uuidString)", body: details)
    }

    func deleteEvent(id: UUID) async throws {
        _ = try await data(.DELETE, "events/\(id.uuidString)")
    }

    func guests() async throws -> [Guest] { try await fetch(.GET, "guests") }

    func createGuest(_ details: GuestDTO) async throws -> Guest {
        try await fetch(.POST, "guests", body: details)
    }

    func updateGuest(id: UUID, _ details: GuestDTO) async throws -> Guest {
        try await fetch(.PUT, "guests/\(id.uuidString)", body: details)
    }

    func deleteGuest(id: UUID) async throws {
        _ = try await data(.DELETE, "guests/\(id.uuidString)")
    }

    func searchPlaces(_ query: String) async throws -> [PlaceSuggestion] {
        try await fetch(.GET, "places/search", query: [URLQueryItem(name: "q", value: query)])
    }

    func place(id: String) async throws -> Place { try await fetch(.GET, "places/details/\(id)") }

    private func fetch<T: Decodable>(_ method: Method, _ path: String, query: [URLQueryItem] = [],
                                     body: (any Encodable)? = nil) async throws -> T {
        try decode(try await data(method, path, query: query, body: body))
    }

    private func decode<T: Decodable>(_ data: Data) throws -> T {
        try HTTPTransport.decoder.decode(T.self, from: data)
    }

    private func data(_ method: Method, _ path: String, query: [URLQueryItem] = [],
                      body: (any Encodable)? = nil, authorized: Bool = true) async throws -> Data {
        var url = http.baseURL.appendingPathComponent(path)
        if !query.isEmpty { url.append(queryItems: query) }

        var request = URLRequest(url: url)
        request.httpMethod = method.rawValue
        request.addValue("application/json", forHTTPHeaderField: "Content-Type")
        if let body {
            request.httpBody = try HTTPTransport.encoder.encode(body)
        }
        if authorized {
            try http.authorize(&request)
        }
        return try await http.send(request)
    }
}
