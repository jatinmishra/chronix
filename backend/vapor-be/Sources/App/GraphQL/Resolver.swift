import Fluent
import Graphiti
import Vapor

/// One function per field of `Query` and `Mutation`. Each one checks its input
/// and hands over to the same service the REST controllers use.
struct Resolver: Sendable {
    struct IDArguments: Codable, Sendable { let id: UUID }
    struct PlaceArguments: Codable, Sendable { let placeId: String }
    struct SearchArguments: Codable, Sendable { let query: String }
    struct LoginArguments: Codable, Sendable { let email: String; let password: String }
    struct EventGuestArguments: Codable, Sendable { let eventId: UUID; let guestId: UUID }
    struct SignupArguments: Codable, Sendable { let input: SignupInput }
    struct ProfileArguments: Codable, Sendable { let input: ProfileInput }
    struct CreateEventArguments: Codable, Sendable { let input: EventInput }
    struct UpdateEventArguments: Codable, Sendable { let id: UUID; let input: EventInput }
    struct CreateGuestArguments: Codable, Sendable { let input: GuestInput }
    struct UpdateGuestArguments: Codable, Sendable { let id: UUID; let input: GuestInput }

    // MARK: - Queries

    func health(context: GraphQLContext, arguments: NoArguments) async throws -> String {
        try await checkDatabase(context.request.db)
        return "ok"
    }

    func profile(context: GraphQLContext, arguments: NoArguments) async throws -> UsersController.PublicUserDTO {
        try UserService.publicUser(try context.requireUser())
    }

    func events(context: GraphQLContext, arguments: NoArguments) async throws -> [EventDTO] {
        try await EventService.list(userID: try context.requireUserID(), on: context.request.db)
    }

    func event(context: GraphQLContext, arguments: IDArguments) async throws -> EventDTO {
        let db = context.request.db
        let event = try await EventService.find(arguments.id, userID: try context.requireUserID(), on: db)
        return try await EventService.dto(event, on: db)
    }

    func guests(context: GraphQLContext, arguments: NoArguments) async throws -> [GuestDTO] {
        try await GuestService.list(userID: try context.requireUserID(), on: context.request.db)
    }

    func guest(context: GraphQLContext, arguments: IDArguments) async throws -> GuestDTO {
        try GuestDTO(try await GuestService.find(arguments.id, userID: try context.requireUserID(),
                                                 on: context.request.db))
    }

    func searchPlaces(context: GraphQLContext, arguments: SearchArguments) async throws -> [PlaceSearchResultDTO] {
        _ = try context.requireUser()
        return try await PlaceService.search(arguments.query, on: context.request)
    }

    func place(context: GraphQLContext, arguments: PlaceArguments) async throws -> PlaceDetailsResultDTO {
        _ = try context.requireUser()
        return try await PlaceService.details(arguments.placeId, on: context.request)
    }

    // MARK: - Account mutations

    func signup(context: GraphQLContext, arguments: SignupArguments) async throws -> UsersController.PublicUserDTO {
        try await RateLimiter.check(context.request, action: "api/users/signup")
        let data = try validated(arguments.input.dto)
        return try await UserService.signup(data, on: context.request.db)
    }

    func login(context: GraphQLContext, arguments: LoginArguments) async throws -> UsersController.TokenDTO {
        try await RateLimiter.check(context.request, action: "api/users/login")
        guard let user = try await UserService.authenticate(
            email: arguments.email, password: arguments.password, on: context.request.db) else {
            throw Abort(.unauthorized)
        }
        return try UserService.token(for: user, on: context.request)
    }

    func updateProfile(context: GraphQLContext, arguments: ProfileArguments) async throws -> UsersController.PublicUserDTO {
        let user = try context.requireUser()
        let data = try validated(arguments.input.dto)
        return try await UserService.update(user, with: data, on: context.request.db)
    }

    // MARK: - Event mutations

    func createEvent(context: GraphQLContext, arguments: CreateEventArguments) async throws -> EventDTO {
        let userID = try context.requireUserID()
        let data = try validated(arguments.input.dto)
        return try await EventService.create(data, userID: userID, on: context.request.db)
    }

    func updateEvent(context: GraphQLContext, arguments: UpdateEventArguments) async throws -> EventDTO {
        let db = context.request.db
        let event = try await EventService.find(arguments.id, userID: try context.requireUserID(), on: db)
        return try await EventService.update(event, with: try validated(arguments.input.dto), on: db)
    }

    func deleteEvent(context: GraphQLContext, arguments: IDArguments) async throws -> Bool {
        let db = context.request.db
        try await EventService.find(arguments.id, userID: try context.requireUserID(), on: db).delete(on: db)
        return true
    }

    func addGuestToEvent(context: GraphQLContext, arguments: EventGuestArguments) async throws -> EventDTO {
        let (event, guest) = try await eventAndGuest(context, arguments)
        try await EventService.addGuest(guest, to: event, on: context.request.db)
        return try await EventService.dto(event, on: context.request.db)
    }

    func removeGuestFromEvent(context: GraphQLContext, arguments: EventGuestArguments) async throws -> EventDTO {
        let (event, guest) = try await eventAndGuest(context, arguments)
        try await EventService.removeGuest(guest, from: event, on: context.request.db)
        return try await EventService.dto(event, on: context.request.db)
    }

    // MARK: - Guest mutations

    func createGuest(context: GraphQLContext, arguments: CreateGuestArguments) async throws -> GuestDTO {
        let userID = try context.requireUserID()
        let data = try validated(arguments.input.dto)
        return try await GuestService.create(data, userID: userID, on: context.request.db)
    }

    func updateGuest(context: GraphQLContext, arguments: UpdateGuestArguments) async throws -> GuestDTO {
        let db = context.request.db
        let userID = try context.requireUserID()
        let guest = try await GuestService.find(arguments.id, userID: userID, on: db)
        return try await GuestService.update(guest, with: try validated(arguments.input.dto), userID: userID, on: db)
    }

    func deleteGuest(context: GraphQLContext, arguments: IDArguments) async throws -> Bool {
        let db = context.request.db
        try await GuestService.find(arguments.id, userID: try context.requireUserID(), on: db).delete(on: db)
        return true
    }

    // MARK: - Helpers

    private func eventAndGuest(_ context: GraphQLContext,
                               _ arguments: EventGuestArguments) async throws -> (Event, Guest) {
        let db = context.request.db
        let userID = try context.requireUserID()
        let event = try await EventService.find(arguments.eventId, userID: userID, on: db)
        let guest = try await GuestService.find(arguments.guestId, userID: userID, on: db)
        return (event, guest)
    }

    /// Applies the rules REST checks on a request body.
    private func validated<T: Validatable & Encodable>(_ value: T) throws -> T {
        let json = String(decoding: try JSONEncoder().encode(value), as: UTF8.self)
        try T.validate(json: json)
        return value
    }
}
