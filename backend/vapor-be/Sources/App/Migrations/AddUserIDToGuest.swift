import Fluent
import SQLKit

/// Gives every guest an owner. A guest that several users had invited is copied,
/// so each user keeps their own. Guests that were never invited have no known
/// owner: they stay in the table but are no longer visible through the API.
struct AddUserIDToGuest: AsyncMigration {
    func prepare(on database: any Database) async throws {
        try await database.transaction { try await migrate(on: $0) }
    }

    private func migrate(on database: any Database) async throws {
        try await database.schema("guests")
            .field("user_id", .uuid, .references("users", "id", onDelete: .cascade))
            .deleteUnique(on: "email")
            .update()

        guard let sql = database as? any SQLDatabase else { return }

        try await sql.raw("""
            UPDATE guests SET user_id = (
                SELECT e.user_id FROM event_guest_pivot p
                JOIN events e ON e.id = p.event_id
                WHERE p.guest_id = guests.id
                ORDER BY e.start_date_time, e.id
                LIMIT 1
            )
            """).run()

        // One copy per additional (guest, user) pair, then move that user's invitations to it.
        try await sql.raw("""
            CREATE TEMPORARY TABLE guest_copies ON COMMIT DROP AS
            SELECT DISTINCT p.guest_id AS old_id, e.user_id, NULL::uuid AS new_id
            FROM event_guest_pivot p
            JOIN events e ON e.id = p.event_id
            JOIN guests g ON g.id = p.guest_id
            WHERE e.user_id <> g.user_id
            """).run()
        try await sql.raw("UPDATE guest_copies SET new_id = gen_random_uuid()").run()
        try await sql.raw("""
            INSERT INTO guests (id, name, phone, email, notes, user_id)
            SELECT c.new_id, g.name, g.phone, g.email, g.notes, c.user_id
            FROM guest_copies c JOIN guests g ON g.id = c.old_id
            """).run()
        try await sql.raw("""
            UPDATE event_guest_pivot p SET guest_id = c.new_id
            FROM guest_copies c, events e
            WHERE p.guest_id = c.old_id AND e.id = p.event_id AND e.user_id = c.user_id
            """).run()

        try await database.schema("guests")
            .unique(on: "user_id", "email")
            .update()
    }

    func revert(on database: any Database) async throws {
        // The global unique email constraint is not restored: copies may share an email.
        try await database.schema("guests")
            .deleteUnique(on: "user_id", "email")
            .update()
        // A separate statement: dropping the column first would take the constraint with it.
        try await database.schema("guests")
            .deleteField("user_id")
            .update()
    }
}
