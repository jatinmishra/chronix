//
//  APIClient.swift
//  Chronix
//
//  Created by Jatin on 31/07/25.
//

import Foundation

/// Everything the app asks of the Chronix backend. `RESTAPIClient` and
/// `GraphQLAPIClient` both implement it, so screens do not know which is in use.
public protocol APIClient {
    func signup(name: String, email: String, password: String) async throws
    func login(email: String, password: String) async throws -> TokenDTO
    func currentUser() async throws -> User
    func updateCurrentUser(_ details: UpdateUserDTO) async throws -> User
    func events() async throws -> [Event]
    func createEvent(_ details: EventDTO) async throws -> Event
    func updateEvent(id: UUID, _ details: EventDTO) async throws -> Event
    func deleteEvent(id: UUID) async throws
    func guests() async throws -> [Guest]
    func createGuest(_ details: GuestDTO) async throws -> Guest
    func updateGuest(id: UUID, _ details: GuestDTO) async throws -> Guest
    func deleteGuest(id: UUID) async throws
    func searchPlaces(_ query: String) async throws -> [PlaceSuggestion]
    func place(id: String) async throws -> Place
}

/// The protocol chosen in Settings.
public enum APIProtocol: String, CaseIterable {
    case rest, graphql

    static var selected: APIProtocol {
        UserDefaults.standard.string(forKey: PreferenceKey.apiProtocol).flatMap(APIProtocol.init) ?? .rest
    }
}

/// The client the app uses. It reads the setting on every call, so a change
/// applies at once.
public final class ChronixAPIClient: APIClient {
    private let rest: RESTAPIClient
    private let graphql: GraphQLAPIClient

    public init(session: URLSession = .shared) {
        let http = HTTPTransport(session: session)
        rest = RESTAPIClient(http: http)
        graphql = GraphQLAPIClient(http: http)
    }

    private var client: APIClient { APIProtocol.selected == .graphql ? graphql : rest }

    public func signup(name: String, email: String, password: String) async throws {
        try await client.signup(name: name, email: email, password: password)
    }
    public func login(email: String, password: String) async throws -> TokenDTO {
        try await client.login(email: email, password: password)
    }
    public func currentUser() async throws -> User { try await client.currentUser() }
    public func updateCurrentUser(_ details: UpdateUserDTO) async throws -> User {
        try await client.updateCurrentUser(details)
    }
    public func events() async throws -> [Event] { try await client.events() }
    public func createEvent(_ details: EventDTO) async throws -> Event { try await client.createEvent(details) }
    public func updateEvent(id: UUID, _ details: EventDTO) async throws -> Event {
        try await client.updateEvent(id: id, details)
    }
    public func deleteEvent(id: UUID) async throws { try await client.deleteEvent(id: id) }
    public func guests() async throws -> [Guest] { try await client.guests() }
    public func createGuest(_ details: GuestDTO) async throws -> Guest { try await client.createGuest(details) }
    public func updateGuest(id: UUID, _ details: GuestDTO) async throws -> Guest {
        try await client.updateGuest(id: id, details)
    }
    public func deleteGuest(id: UUID) async throws { try await client.deleteGuest(id: id) }
    public func searchPlaces(_ query: String) async throws -> [PlaceSuggestion] {
        try await client.searchPlaces(query)
    }
    public func place(id: String) async throws -> Place { try await client.place(id: id) }

    /// Older servers only speak REST, so the app checks before switching.
    public func isGraphQLAvailable() async -> Bool { await graphql.isAvailable() }
}
