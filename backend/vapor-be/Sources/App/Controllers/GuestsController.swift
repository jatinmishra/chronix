import Vapor
import Fluent
import VaporToOpenAPI

/// Guests belong to the user who created them.
struct GuestsController: RouteCollection {
    func boot(routes: any RoutesBuilder) throws {
        let guests = routes.grouped("api", "guests")
        let protected = guests.grouped(UserToken.authenticator(), UserToken.guardMiddleware(), UserLoader())

        protected.post(use: create)
            .openAPI(
                summary: "Create a new guest",
                body: .type(GuestDTO.self),
                contentType: .application(.json),
                response: .type(GuestDTO.self),
                responseContentType: .application(.json),
                auth: .bearer()
            )
        protected.get(use: getAll)
            .openAPI(
                summary: "Get all guests of the current user",
                response: .type([GuestDTO].self),
                responseContentType: .application(.json),
                auth: .bearer()
            )
        protected.group(":guestID") { guest in
            guest.get(use: get)
                .openAPI(
                    summary: "Get a single guest by ID",
                    response: .type(GuestDTO.self),
                    responseContentType: .application(.json),
                    auth: .bearer()
                )
            guest.put(use: update)
                .openAPI(
                    summary: "Replace a guest",
                    body: .type(GuestDTO.self),
                    contentType: .application(.json),
                    response: .type(GuestDTO.self),
                    responseContentType: .application(.json),
                    auth: .bearer()
                )
            guest.delete(use: delete)
                .openAPI(summary: "Delete a guest", auth: .bearer())
        }
    }

    @Sendable
    func create(req: Request) async throws -> GuestDTO {
        let userID = try req.auth.require(User.self).requireID()
        return try await GuestService.create(try decode(req), userID: userID, on: req.db)
    }

    @Sendable
    func getAll(req: Request) async throws -> [GuestDTO] {
        let userID = try req.auth.require(User.self).requireID()
        return try await GuestService.list(userID: userID, on: req.db)
    }

    @Sendable
    func get(req: Request) async throws -> GuestDTO {
        try GuestDTO(try await Guest.find(for: req))
    }

    @Sendable
    func update(req: Request) async throws -> GuestDTO {
        let userID = try req.auth.require(User.self).requireID()
        let guest = try await Guest.find(for: req)
        return try await GuestService.update(guest, with: try decode(req), userID: userID, on: req.db)
    }

    @Sendable
    func delete(req: Request) async throws -> HTTPStatus {
        try await Guest.find(for: req).delete(on: req.db)
        return .noContent
    }

    private func decode(_ req: Request) throws -> GuestDTO {
        try GuestDTO.validate(content: req)
        return try req.content.decode(GuestDTO.self)
    }
}
