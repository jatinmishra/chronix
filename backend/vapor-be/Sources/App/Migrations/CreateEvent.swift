//
//  CreateEvent.swift
//  vapor-be
//
//  Created by Jatin on 30/07/25.
//

import Fluent

struct CreateEvent: AsyncMigration {
    func prepare(on database: Database) async throws {
        try await database.schema("events")
            .id()
            .field("name", .string, .required)
            .field("start_date_time", .datetime, .required)
            .field("end_date_time", .datetime, .required)
            .field("notes", .string)
            .field("user_id", .uuid, .required, .references("users", "id"))
            .create()
    }
    
    func revert(on database: Database) async throws {
        try await database.schema("events").delete()
    }
}
