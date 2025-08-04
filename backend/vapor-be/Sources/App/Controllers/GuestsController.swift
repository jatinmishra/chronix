//
//  GuestsController.swift
//  vapor-be
//
//  Created by Jatin on 30/07/25.
//

import Vapor
import Fluent
import VaporToOpenAPI

struct GuestsController: RouteCollection {
    func boot(routes: RoutesBuilder) throws {
        let guests = routes.grouped("api", "guests")
        let tokenProtected = guests.grouped(UserToken.authenticator(), UserToken.guardMiddleware())

        tokenProtected.post(use: create)
            .openAPI(
                summary: "Create a new guest",
                body: .type(Guest.self),
                contentType: .application(.json),
                response: .type(Guest.self),
                responseContentType: .application(.json),
                auth: .bearer()
            )
        tokenProtected.get(use: getAll)
            .openAPI(
                summary: "Get all guests.",
                contentType: .application(.json),
                response: .type([Guest].self),
                responseContentType: .application(.json),
                auth: .bearer()
            )
        tokenProtected.group(":guestID") { guest in
            guest.get(use: get)
                .openAPI(
                    summary: "Get a single guest by ID.",
                    contentType: .application(.json),
                    response: .type(Guest.self),
                    responseContentType: .application(.json),
                    auth: .bearer()
                )
            guest.put(use: update)
                .openAPI(
                    summary: "Update a guest",
                    body: .type(Guest.self),
                    contentType: .application(.json),
                    response: .type(Guest.self),
                    responseContentType: .application(.json),
                    auth: .bearer()
                )
            guest.delete(use: delete)
                .openAPI(
                    summary: "Delete a guest.",
                    contentType: .application(.json),
                    response: .type(Guest.self),
                    responseContentType: .application(.json),
                    auth: .bearer()
                )
        }
    }

    // Since guests aren't owned by users directly, we just check auth.
    // In a real app, you might scope this so only users who have events
    // with a guest can see/edit them. For now, any auth'd user can manage guests.

    func create(req: Request) async throws -> Guest {
        let guest = try req.content.decode(Guest.self)
        try await guest.save(on: req.db)
        return guest
    }

    func getAll(req: Request) async throws -> [Guest] {
        try await Guest.query(on: req.db).all()
    }

    func get(req: Request) async throws -> Guest {
        guard let guest = try await Guest.find(req.parameters.get("guestID"), on: req.db) else {
            throw Abort(.notFound)
        }
        return guest
    }

    func update(req: Request) async throws -> Guest {
        let updatedGuestData = try req.content.decode(Guest.self)
        guard let guest = try await Guest.find(req.parameters.get("guestID"), on: req.db) else {
            throw Abort(.notFound)
        }
        guest.name = updatedGuestData.name
        guest.email = updatedGuestData.email
        guest.phone = updatedGuestData.phone
        guest.notes = updatedGuestData.notes
        try await guest.save(on: req.db)
        return guest
    }

    func delete(req: Request) async throws -> HTTPStatus {
        guard let guest = try await Guest.find(req.parameters.get("guestID"), on: req.db) else {
            throw Abort(.notFound)
        }
        try await guest.delete(on: req.db)
        return .noContent
    }
}
