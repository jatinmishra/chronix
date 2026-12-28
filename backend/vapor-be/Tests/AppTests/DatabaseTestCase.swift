@testable import App
import Fluent
import XCTVapor

/// Integration tests. They need a disposable Postgres database:
/// DATABASE_URL=postgres://localhost/chronix_test JWT_SECRET=test-secret swift test
/// Every test reverts all migrations, which DELETES ALL DATA in that database.
class DatabaseTestCase: XCTestCase {
    var app: Application!

    override func setUp() async throws {
        guard Environment.get("DATABASE_URL").flatMap(URL.init(string:))?.path.hasSuffix("_test") == true else {
            throw XCTSkip("Set DATABASE_URL to a database whose name ends in _test.")
        }
        app = try await Application.make(.testing)
        try await configure(app)
        try await app.autoRevert()
        try await app.autoMigrate()
    }

    override func tearDown() async throws {
        guard let app else { return }
        try await app.asyncShutdown()
        self.app = nil
    }

    // MARK: - Helpers

    func bearer(_ token: String) -> HTTPHeaders {
        ["Authorization": "Bearer \(token)"]
    }

    /// Creates the user directly, so that only login counts against the rate limit.
    func signIn(_ email: String) async throws -> String {
        let password = "password123"
        try await User(name: "Test", email: email, passwordHash: try Bcrypt.hash(password)).save(on: app.db)
        var token = ""
        try await app.test(.POST, "api/users/login", beforeRequest: { req in
            try req.content.encode(UsersController.LoginRequestDTO(email: email, password: password))
        }, afterResponse: { res async throws in
            token = try res.content.decode(UsersController.TokenDTO.self).token
        })
        return token
    }

    func createGuest(_ token: String) async throws -> GuestDTO {
        var created: GuestDTO?
        try await app.test(.POST, "api/guests", headers: bearer(token), beforeRequest: { req in
            try req.content.encode(GuestDTO(name: "Grace", email: "grace@example.com"))
        }, afterResponse: { res async throws in
            created = try res.content.decode(GuestDTO.self)
        })
        return try XCTUnwrap(created)
    }

    func createEvent(_ token: String, guestIDs: [UUID] = [], placeId: String? = nil) async throws -> EventDTO {
        var created: EventDTO?
        let body = EventDTO(name: "Keynote", startDateTime: .now, endDateTime: .now + 3600,
                            guestIDs: guestIDs, placeId: placeId)
        try await app.test(.POST, "api/events", headers: bearer(token), beforeRequest: { req in
            try req.content.encode(body)
        }, afterResponse: { res async throws in
            created = try res.content.decode(EventDTO.self)
        })
        return try XCTUnwrap(created)
    }
}
