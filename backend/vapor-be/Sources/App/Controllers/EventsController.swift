import Vapor
import Fluent
import VaporToOpenAPI

struct EventsController: RouteCollection {
    func boot(routes: any RoutesBuilder) throws {
        let events = routes.grouped("api", "events")
        let protected = events.grouped(UserToken.authenticator(), UserToken.guardMiddleware(), UserLoader())

        protected.post(use: create)
            .openAPI(
                summary: "Create a new event",
                body: .type(EventDTO.self),
                contentType: .application(.json),
                response: .type(EventDTO.self),
                responseContentType: .application(.json),
                auth: .bearer()
            )
        protected.get(use: getAll)
            .openAPI(
                summary: "Get all events for the current user",
                response: .type([EventDTO].self),
                responseContentType: .application(.json),
                auth: .bearer()
            )
        protected.group(":eventID") { event in
            event.get(use: get)
                .openAPI(
                    summary: "Get a single event by ID",
                    response: .type(EventDTO.self),
                    responseContentType: .application(.json),
                    auth: .bearer()
                )
            event.put(use: update)
                .openAPI(
                    summary: "Replace an event",
                    body: .type(EventDTO.self),
                    contentType: .application(.json),
                    response: .type(EventDTO.self),
                    responseContentType: .application(.json),
                    auth: .bearer()
                )
            event.delete(use: delete)
                .openAPI(summary: "Delete an event", auth: .bearer())
            event.get("guests", use: getGuests)
            event.post("guests", ":guestID", use: addGuest)
            event.delete("guests", ":guestID", use: removeGuest)
        }
    }

    @Sendable
    func create(req: Request) async throws -> EventDTO {
        let userID = try req.auth.require(User.self).requireID()
        return try await EventService.create(try decode(req), userID: userID, on: req.db)
    }

    @Sendable
    func getAll(req: Request) async throws -> [EventDTO] {
        let userID = try req.auth.require(User.self).requireID()
        return try await EventService.list(userID: userID, on: req.db)
    }

    @Sendable
    func get(req: Request) async throws -> EventDTO {
        try await EventService.dto(try await findEvent(req), on: req.db)
    }

    @Sendable
    func update(req: Request) async throws -> EventDTO {
        let event = try await findEvent(req)
        return try await EventService.update(event, with: try decode(req), on: req.db)
    }

    @Sendable
    func delete(req: Request) async throws -> HTTPStatus {
        let event = try await findEvent(req)
        try await event.delete(on: req.db)
        return .noContent
    }

    @Sendable
    func getGuests(req: Request) async throws -> [GuestDTO] {
        let event = try await findEvent(req)
        try await event.$guests.load(on: req.db)
        return try event.guests.map(GuestDTO.init)
    }

    @Sendable
    func addGuest(req: Request) async throws -> HTTPStatus {
        let event = try await findEvent(req)
        let guest = try await Guest.find(for: req)
        try await EventService.addGuest(guest, to: event, on: req.db)
        return .created
    }

    @Sendable
    func removeGuest(req: Request) async throws -> HTTPStatus {
        let event = try await findEvent(req)
        let guest = try await Guest.find(for: req)
        try await EventService.removeGuest(guest, from: event, on: req.db)
        return .noContent
    }

    private func decode(_ req: Request) throws -> EventDTO {
        try EventDTO.validate(content: req)
        return try req.content.decode(EventDTO.self)
    }

    /// The event named by the `:eventID` path parameter, if the current user owns it.
    private func findEvent(_ req: Request) async throws -> Event {
        let userID = try req.auth.require(User.self).requireID()
        guard let eventID = req.parameters.get("eventID", as: UUID.self) else {
            throw Abort(.badRequest, reason: "Invalid event ID.")
        }
        return try await EventService.find(eventID, userID: userID, on: req.db)
    }
}
