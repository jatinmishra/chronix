//
//  CreateGuest.swift
//  vapor-be
//
//  Created by Jatin on 30/07/25.
//


import Fluent

struct CreateGuest: AsyncMigration {
    func prepare(on database: Database) async throws {
        try await database.schema("guests")
            .id()
            .field("name", .string, .required)
            .field("phone", .string)
            .field("email", .string, .required)
            .field("notes", .string)
            .unique(on: "email")
            .create()
    }

    func revert(on database: Database) async throws {
        try await database.schema("guests").delete()
    }
}