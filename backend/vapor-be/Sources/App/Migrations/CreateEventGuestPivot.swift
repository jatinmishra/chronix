//
//  CreateEventGuestPivot.swift
//  vapor-be
//
//  Created by Jatin on 30/07/25.
//


import Fluent

struct CreateEventGuestPivot: AsyncMigration {
    func prepare(on database: Database) async throws {
        try await database.schema("event_guest_pivot")
            .id()
            .field("event_id", .uuid, .required, .references("events", "id", onDelete: .cascade))
            .field("guest_id", .uuid, .required, .references("guests", "id", onDelete: .cascade))
            .unique(on: "event_id", "guest_id")
            .create()
    }

    func revert(on database: Database) async throws {
        try await database.schema("event_guest_pivot").delete()
    }
}