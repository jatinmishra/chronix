import Fluent
import Vapor

/// Event operations shared by the REST and GraphQL APIs.
/// Every function is scoped to one user: other users' events look like they don't exist.
enum EventService {
    static func find(_ eventID: UUID, userID: UUID, on db: any Database) async throws -> Event {
        guard let event = try await Event.query(on: db)
            .filter(\.$id == eventID)
            .filter(\.$user.$id == userID)
            .first() else {
            throw Abort(.notFound, reason: "Event not found.")
        }
        return event
    }

    static func list(userID: UUID, on db: any Database) async throws -> [EventDTO] {
        try await Event.query(on: db)
            .filter(\.$user.$id == userID)
            .with(\.$guests)
            .sort(\.$startDateTime)
            .all()
            .map(EventDTO.init)
    }

    static func dto(_ event: Event, on db: any Database) async throws -> EventDTO {
        try await event.$guests.load(on: db)
        return try EventDTO(event)
    }

    /// `data` must already have passed `EventDTO.validations`.
    static func create(_ data: EventDTO, userID: UUID, on db: any Database) async throws -> EventDTO {
        try data.checkRules()
        let event = Event(
            name: data.name,
            startDateTime: data.startDateTime,
            endDateTime: data.endDateTime,
            notes: data.notes,
            userID: userID,
            placeId: data.placeId
        )

        try await db.transaction { db in
            let guests = try await Guest.owned(ids: data.guestIDs ?? [], by: userID, on: db)
            try await event.save(on: db)
            try await event.$guests.attach(guests, on: db)
        }

        return try await dto(event, on: db)
    }

    /// Replaces the event. `data` must already have passed `EventDTO.validations`.
    static func update(_ event: Event, with data: EventDTO, on db: any Database) async throws -> EventDTO {
        try data.checkRules()
        let userID = event.$user.id

        try await db.transaction { db in
            event.name = data.name
            event.startDateTime = data.startDateTime
            event.endDateTime = data.endDateTime
            event.notes = data.notes
            event.placeId = data.placeId
            try await event.save(on: db)

            if let guestIDs = data.guestIDs {
                let guests = try await Guest.owned(ids: guestIDs, by: userID, on: db)
                try await event.$guests.detachAll(on: db)
                try await event.$guests.attach(guests, on: db)
            }
        }

        return try await dto(event, on: db)
    }

    static func addGuest(_ guest: Guest, to event: Event, on db: any Database) async throws {
        // Attaching twice would break the unique constraint, so it is a no-op.
        try await event.$guests.attach(guest, method: .ifNotExists, on: db)
    }

    static func removeGuest(_ guest: Guest, from event: Event, on db: any Database) async throws {
        try await event.$guests.detach(guest, on: db)
    }
}
