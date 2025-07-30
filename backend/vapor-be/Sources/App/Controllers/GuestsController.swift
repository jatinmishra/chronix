//
//  GuestsController.swift
//  vapor-be
//
//  Created by Jatin on 30/07/25.
//

import Vapor
import Fluent

struct GuestsController: RouteCollection {
    func boot(routes: RoutesBuilder) throws {
        let guests = routes.grouped("api", "guests")
        let tokenProtected = guests.grouped(UserToken.authenticator(), UserToken.guardMiddleware())

        tokenProtected.post(use: create)
        tokenProtected.get(use: getAll)
        tokenProtected.group(":guestID") { guest in
            guest.get(use: get)
            guest.put(use: update)
            guest.delete(use: delete)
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
