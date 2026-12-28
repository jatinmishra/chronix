import Fluent
import Vapor

/// Guest operations shared by the REST and GraphQL APIs, scoped to one user.
enum GuestService {
    static func find(_ guestID: UUID, userID: UUID, on db: any Database) async throws -> Guest {
        guard let guest = try await Guest.owned(ids: [guestID], by: userID, on: db, orFail: .notFound).first else {
            throw Abort(.notFound, reason: "Guest not found.")
        }
        return guest
    }

    static func list(userID: UUID, on db: any Database) async throws -> [GuestDTO] {
        try await Guest.query(on: db)
            .filter(\.$user.$id == userID)
            .sort(\.$name)
            .all()
            .map(GuestDTO.init)
    }

    /// `data` must already have passed `GuestDTO.validations`.
    static func create(_ data: GuestDTO, userID: UUID, on db: any Database) async throws -> GuestDTO {
        try await ensureEmailIsFree(data.email, for: userID, excluding: nil, on: db)

        let guest = Guest(name: data.name, phone: data.phone, email: data.email,
                          notes: data.notes, userID: userID)
        try await guest.save(on: db)
        return try GuestDTO(guest)
    }

    /// Replaces the guest. `data` must already have passed `GuestDTO.validations`.
    static func update(_ guest: Guest, with data: GuestDTO, userID: UUID, on db: any Database) async throws -> GuestDTO {
        try await ensureEmailIsFree(data.email, for: userID, excluding: try guest.requireID(), on: db)

        guest.name = data.name
        guest.email = data.email
        guest.phone = data.phone
        guest.notes = data.notes
        try await guest.save(on: db)
        return try GuestDTO(guest)
    }

    private static func ensureEmailIsFree(_ email: String, for userID: UUID, excluding guestID: UUID?,
                                          on db: any Database) async throws {
        let query = Guest.query(on: db).filter(\.$user.$id == userID).filter(\.$email == email)
        if let guestID {
            query.filter(\.$id != guestID)
        }
        guard try await query.first() == nil else {
            throw Abort(.conflict, reason: "You already have a guest with this email.")
        }
    }
}
