//
//  GraphQLAPIClient.swift
//  Chronix
//
//  Every operation is a POST to one URL. The query names the fields it wants.
//

import Foundation

struct GraphQLAPIClient: APIClient {
    let http: HTTPTransport

    private static let user = "id name email"
    private static let guest = "id name email phone notes"
    private static let event = "id name startDateTime endDateTime notes placeId guests { \(guest) }"

    func signup(name: String, email: String, password: String) async throws {
        let _: User = try await run(
            "mutation Signup($input: SignupInput!) { result: signup(input: $input) { \(Self.user) } }",
            Variables(input: ["name": name, "email": email, "password": password]), authorized: false)
    }

    func login(email: String, password: String) async throws -> TokenDTO {
        try await run(
            "mutation Login($email: String!, $password: String!) { result: login(email: $email, password: $password) { token } }",
            ["email": email, "password": password], authorized: false)
    }

    func currentUser() async throws -> User {
        try await run("query Profile { result: profile { \(Self.user) } }")
    }

    func updateCurrentUser(_ details: UpdateUserDTO) async throws -> User {
        try await run(
            "mutation UpdateProfile($input: ProfileInput!) { result: updateProfile(input: $input) { \(Self.user) } }",
            Variables(input: details))
    }

    func events() async throws -> [Event] {
        try await run("query Events { result: events { \(Self.event) } }")
    }

    func createEvent(_ details: EventDTO) async throws -> Event {
        try await run(
            "mutation CreateEvent($input: EventInput!) { result: createEvent(input: $input) { \(Self.event) } }",
            Variables(input: details))
    }

    func updateEvent(id: UUID, _ details: EventDTO) async throws -> Event {
        try await run(
            "mutation UpdateEvent($id: UUID!, $input: EventInput!) { result: updateEvent(id: $id, input: $input) { \(Self.event) } }",
            Variables(id: id, input: details))
    }

    func deleteEvent(id: UUID) async throws {
        let _: Bool = try await run("mutation DeleteEvent($id: UUID!) { result: deleteEvent(id: $id) }", ["id": id])
    }

    func guests() async throws -> [Guest] {
        try await run("query Guests { result: guests { \(Self.guest) } }")
    }

    func createGuest(_ details: GuestDTO) async throws -> Guest {
        try await run(
            "mutation CreateGuest($input: GuestInput!) { result: createGuest(input: $input) { \(Self.guest) } }",
            Variables(input: details))
    }

    func updateGuest(id: UUID, _ details: GuestDTO) async throws -> Guest {
        try await run(
            "mutation UpdateGuest($id: UUID!, $input: GuestInput!) { result: updateGuest(id: $id, input: $input) { \(Self.guest) } }",
            Variables(id: id, input: details))
    }

    func deleteGuest(id: UUID) async throws {
        let _: Bool = try await run("mutation DeleteGuest($id: UUID!) { result: deleteGuest(id: $id) }", ["id": id])
    }

    func searchPlaces(_ query: String) async throws -> [PlaceSuggestion] {
        try await run(
            "query SearchPlaces($query: String!) { result: searchPlaces(query: $query) { placeId description } }",
            ["query": query])
    }

    func place(id: String) async throws -> Place {
        try await run(
            "query Place($placeId: String!) { result: place(placeId: $placeId) { placeId name formattedAddress latitude longitude } }",
            ["placeId": id])
    }

    func isAvailable() async -> Bool {
        let health: String? = try? await run("query Health { result: health }", authorized: false)
        return health == "ok"
    }

    // MARK: - Transport

    private struct Variables<Input: Encodable>: Encodable {
        var id: UUID?
        let input: Input
    }

    private struct NoVariables: Encodable {}

    private struct Body<V: Encodable>: Encodable {
        let query: String
        let variables: V
    }

    /// Each query above aliases its one root field to `result`.
    private struct Response<T: Decodable>: Decodable {
        struct Payload: Decodable { let result: T }
        let data: Payload
    }

    private struct Failure: Decodable {
        struct Item: Decodable {
            struct Extensions: Decodable { let code: String? }
            let message: String
            let extensions: Extensions?
        }
        let errors: [Item]
    }

    private func run<T: Decodable>(_ query: String, authorized: Bool = true) async throws -> T {
        try await run(query, NoVariables(), authorized: authorized)
    }

    private func run<T: Decodable, V: Encodable>(_ query: String, _ variables: V,
                                                 authorized: Bool = true) async throws -> T {
        var request = URLRequest(url: http.graphQLURL)
        request.httpMethod = "POST"
        request.addValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try HTTPTransport.encoder.encode(Body(query: query, variables: variables))
        if authorized {
            try http.authorize(&request)
        }

        let data = try await http.send(request)
        // Errors arrive with status 200, so look for them before reading the data.
        if let error = (try? JSONDecoder().decode(Failure.self, from: data))?.errors.first {
            if error.extensions?.code == "UNAUTHENTICATED" { http.expireSession(request) }
            throw APIError(error: true, reason: error.message)
        }
        return try HTTPTransport.decoder.decode(Response<T>.self, from: data).data.result
    }
}
