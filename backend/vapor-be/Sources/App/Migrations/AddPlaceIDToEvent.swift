//
//  AddPlaceIDToEvent.swift
//  vapor-be
//
//  Created by Jatin on 07/10/25.
//

import Fluent

struct AddPlaceIDToEvent: AsyncMigration {
    
    // This is called when you run `vapor run migrate`.
    func prepare(on database: Database) async throws {
        try await database.schema("events")
            // Add the new 'place_id' column, which can be null.
            .field("place_id", .string)
            .update()
    }

    // This is called when you run `vapor run migrate --revert`.
    func revert(on database: Database) async throws {
        try await database.schema("events")
            .deleteField("place_id")
            .update()
    }
}
