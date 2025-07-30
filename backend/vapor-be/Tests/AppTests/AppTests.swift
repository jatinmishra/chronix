@testable import App
import XCTVapor

final class AppTests: XCTestCase {
    var app: Application!

    // Hold onto the token for multi-step tests
    var testUserToken: String?
    var testUser: User?

    override func setUp() async throws {
        self.app = try await Application.testable()
        // Create and log in a user for protected route tests
        try await self.createAndLoginUser()
    }

    override func tearDown() async throws {
        await self.app.asyncShutdown()
        self.app = nil
    }

    func testUserSignup() async throws {
        let signupDTO = UsersController.CreateUserDTO(name: "Test User 2", email: "test2@example.com", password: "password")
        try await app.test(.POST, "api/users/signup", beforeRequest: { req in
            try req.content.encode(signupDTO)
        }, afterResponse: { res in
            XCTAssertEqual(res.status, .ok)
            let publicUser = try res.content.decode(UsersController.PublicUserDTO.self)
            XCTAssertEqual(publicUser.name, "Test User 2")
            XCTAssertEqual(publicUser.email, "test2@example.com")
        })
    }

    func testLogin() async throws {
        // The user was already logged in via setUp
        XCTAssertNotNil(self.testUserToken)
    }

    func testCreateEventFailsWithoutAuth() async throws {
        let eventDTO = EventsController.EventDTO(name: "Secret Meetup", startDateTime: Date(), endDateTime: Date().addingTimeInterval(3600), notes: "No token!")
        try await app.test(.POST, "api/events", beforeRequest: { req in
            try req.content.encode(eventDTO)
        }, afterResponse: { res in
            XCTAssertEqual(res.status, .unauthorized)
        })
    }
    
    func testEventAndGuestFlow() async throws {
        guard let token = self.testUserToken else {
            XCTFail("Authentication token not found."); return
        }
        
        // 1. Create a Guest
        let guest = Guest(name: "John Appleseed", phone: "1234567890", email: "john@apple.com", notes: "First guest")
        let createdGuest: Guest = try await app.test(.POST, "api/guests", headers: ["Authorization": "Bearer \(token)"]) { req in
            try req.content.encode(guest)
        }.content.decode()
        
        XCTAssertEqual(createdGuest.name, "John Appleseed")
        
        // 2. Create an Event
        let eventDTO = EventsController.EventDTO(name: "WWDC Keynote", startDateTime: Date(), endDateTime: Date().addingTimeInterval(7200), notes: "Swift announcements")
        let createdEvent: EventsController.EventDTO = try await app.test(.POST, "api/events", headers: ["Authorization": "Bearer \(token)"]) { req in
            try req.content.encode(eventDTO)
        }.content.decode()

        XCTAssertEqual(createdEvent.name, "WWDC Keynote")
        guard let eventID = createdEvent.id, let guestID = createdGuest.id else {
            XCTFail("Could not get IDs from created models"); return
        }

        // 3. Add Guest to Event
        try await app.test(.POST, "api/events/\(eventID)/guests/\(guestID)", headers: ["Authorization": "Bearer \(token)"]) { res in
            XCTAssertEqual(res.status, .created)
        }
        
        // 4. Verify Guest is in Event
        let finalEvent: EventsController.EventDTO = try await app.test(.GET, "api/events/\(eventID)", headers: ["Authorization": "Bearer \(token)"])
            .content.decode()
        
        XCTAssertEqual(finalEvent.guests?.count, 1)
        XCTAssertEqual(finalEvent.guests?.first?.name, "John Appleseed")
    }
    
    // Helper function to create and login a user for tests
    private func createAndLoginUser() async throws {
        let password = "password123"
        let user = User(name: "Test User", email: "test@example.com", passwordHash: try Bcrypt.hash(password))
        try await user.save(on: app.db)
        self.testUser = user
        
        let loginDTO = UsersController.LoginRequestDTO(email: user.email, password: password)
        let res = try await app.test(.POST, "api/users/login", beforeRequest: { req in
            try req.content.encode(loginDTO)
        })
        
        let tokenDTO = try res.content.decode(UsersController.TokenDTO.self)
        self.testUserToken = tokenDTO.token
    }
}
