import Fluent
import Vapor

final class Guest: Model, @unchecked Sendable {
    static let schema = "guests"

    @ID(key: .id)
    var id: UUID?

    @Field(key: "name")
    var name: String

    @Field(key: "phone")
    var phone: String?

    @Field(key: "email")
    var email: String

    @Field(key: "notes")
    var notes: String?

    /// Optional only for rows created before guests had owners.
    @OptionalParent(key: "user_id")
    var user: User?

    @Siblings(through: EventGuest.self, from: \.$guest, to: \.$event)
    var events: [Event]

    init() { }

    init(id: UUID? = nil, name: String, phone: String?, email: String, notes: String?, userID: User.IDValue) {
        self.id = id
        self.name = name
        self.phone = phone
        self.email = email
        self.notes = notes
        self.$user.id = userID
    }
}

extension Guest {
    /// The guest named by the `:guestID` path parameter, if the current user owns it.
    static func find(for req: Request) async throws -> Guest {
        let userID = try req.auth.require(User.self).requireID()
        guard let guestID = req.parameters.get("guestID", as: UUID.self) else {
            throw Abort(.badRequest, reason: "Invalid guest ID.")
        }
        return try await GuestService.find(guestID, userID: userID, on: req.db)
    }

    /// Loads guests by ID, failing if any of them is missing or belongs to someone else.
    static func owned(ids: [UUID], by userID: UUID, on db: any Database,
                      orFail status: HTTPResponseStatus = .badRequest) async throws -> [Guest] {
        let unique = Set(ids)
        guard !unique.isEmpty else { return [] }

        let guests = try await Guest.query(on: db)
            .filter(\.$id ~~ Array(unique))
            .filter(\.$user.$id == userID)
            .all()

        guard guests.count == unique.count else {
            throw Abort(status, reason: "Guest not found.")
        }
        return guests
    }
}
