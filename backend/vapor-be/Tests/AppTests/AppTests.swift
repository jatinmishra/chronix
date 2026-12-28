@testable import App
import Fluent
import XCTVapor

final class AppTests: DatabaseTestCase {
    func testSignupThenLogin() async throws {
        let token = try await signIn("ada@example.com")
        try await app.test(.GET, "api/users/profile", headers: bearer(token)) { res async throws in
            XCTAssertEqual(res.status, .ok)
            XCTAssertEqual(try res.content.decode(UsersController.PublicUserDTO.self).email, "ada@example.com")
        }
    }

    func testProtectedRoutesNeedAToken() async throws {
        for path in ["api/events", "api/guests", "api/places/search?q=london"] {
            try await app.test(.GET, path) { res async in
                XCTAssertEqual(res.status, .unauthorized, path)
            }
        }
    }

    func testEventWithGuestAndPlace() async throws {
        let token = try await signIn("ada@example.com")
        let guest = try await createGuest(token)
        let event = try await createEvent(token, guestIDs: [guest.id!], placeId: "W123")

        XCTAssertEqual(event.placeId, "W123")
        XCTAssertEqual(event.guests?.map(\.name), ["Grace"])

        // Adding the same guest again is harmless.
        try await app.test(.POST, "api/events/\(event.id!)/guests/\(guest.id!)", headers: bearer(token)) { res async in
            XCTAssertEqual(res.status, .created)
        }
    }

    func testUsersCannotSeeOrUseEachOthersData() async throws {
        let ada = try await signIn("ada@example.com")
        let eve = try await signIn("eve@example.com")
        let guest = try await createGuest(ada)
        let event = try await createEvent(ada)

        try await app.test(.GET, "api/guests", headers: bearer(eve)) { res async throws in
            XCTAssertTrue(try res.content.decode([GuestDTO].self).isEmpty)
        }
        for path in ["api/guests/\(guest.id!)", "api/events/\(event.id!)"] {
            try await app.test(.DELETE, path, headers: bearer(eve)) { res async in
                XCTAssertEqual(res.status, .notFound, path)
            }
        }
        let body = EventDTO(name: "Borrowed", startDateTime: .now, endDateTime: .now + 3600, guestIDs: [guest.id!])
        try await app.test(.POST, "api/events", headers: bearer(eve), beforeRequest: { req in
            try req.content.encode(body)
        }, afterResponse: { res async in
            XCTAssertEqual(res.status, .badRequest)
        })
    }

    func testUpdateRejectsEndBeforeStartAndBadPlaceID() async throws {
        let token = try await signIn("ada@example.com")
        let event = try await createEvent(token)
        let invalid = [
            EventDTO(name: "Backwards", startDateTime: .now, endDateTime: .now - 3600),
            EventDTO(name: "Injected", startDateTime: .now, endDateTime: .now + 3600, placeId: "W1&q=x"),
        ]
        for body in invalid {
            try await app.test(.PUT, "api/events/\(event.id!)", headers: bearer(token), beforeRequest: { req in
                try req.content.encode(body)
            }, afterResponse: { res async in
                XCTAssertEqual(res.status, .badRequest, body.name)
            })
        }
    }

    func testDuplicateGuestEmailIsAConflictPerUser() async throws {
        let ada = try await signIn("ada@example.com")
        let eve = try await signIn("eve@example.com")
        _ = try await createGuest(ada)
        _ = try await createGuest(eve)
        try await app.test(.POST, "api/guests", headers: bearer(ada), beforeRequest: { req in
            try req.content.encode(GuestDTO(name: "Again", email: "grace@example.com"))
        }, afterResponse: { res async in
            XCTAssertEqual(res.status, .conflict)
        })
    }

    func testLoginIsRateLimited() async throws {
        var last = HTTPStatus.ok
        for _ in 1...11 {
            try await app.test(.POST, "api/users/login", beforeRequest: { req in
                try req.content.encode(UsersController.LoginRequestDTO(email: "no@example.com", password: "wrong-password"))
            }, afterResponse: { res async in
                last = res.status
            })
        }
        XCTAssertEqual(last, .tooManyRequests)
    }
}
