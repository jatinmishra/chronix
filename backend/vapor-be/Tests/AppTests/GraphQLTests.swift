@testable import App
import XCTVapor

final class GraphQLTests: DatabaseTestCase {
    private let guestFields = "id name email phone notes"
    private var eventFields: String {
        "id name startDateTime endDateTime notes placeId guests { \(guestFields) }"
    }

    // MARK: - Flows

    func testSignupLoginAndProfile() async throws {
        let signup = try await graphql("""
            mutation { signup(input: {name: "Ada", email: "ada@example.com", password: "password123"}) { name email } }
            """)
        XCTAssertEqual(signup.data?["signup"]?["email"]?.string, "ada@example.com")

        let login = try await graphql(#"mutation { login(email: "ada@example.com", password: "password123") { token } }"#)
        let token = try XCTUnwrap(login.data?["login"]?["token"]?.string)

        let renamed = try await graphql(#"mutation { updateProfile(input: {name: "Ada L"}) { name } }"#, token: token)
        XCTAssertEqual(renamed.data?["updateProfile"]?["name"]?.string, "Ada L")

        let profile = try await graphql("{ profile { id name email } }", token: token)
        XCTAssertEqual(profile.data?["profile"]?["name"]?.string, "Ada L")
    }

    func testEventAndGuestLifecycleMatchesREST() async throws {
        let token = try await signIn("ada@example.com")

        let guest = try await graphql("""
            mutation { createGuest(input: {name: "Grace", email: "grace@example.com", phone: "123"}) { \(guestFields) } }
            """, token: token)
        let guestID = try XCTUnwrap(guest.data?["createGuest"]?["id"]?.string)

        let input: [String: JSON] = [
            "name": .string("Keynote"), "startDateTime": .string("2030-01-01T10:00:00Z"),
            "endDateTime": .string("2030-01-01T11:00:00Z"), "placeId": .string("W123"),
            "guestIDs": .array([.string(guestID)]),
        ]
        let created = try await graphql("mutation($input: EventInput!) { createEvent(input: $input) { \(eventFields) } }",
                                        variables: ["input": .object(input)], token: token)
        let event = try XCTUnwrap(created.data?["createEvent"])
        let eventID = try XCTUnwrap(event["id"]?.string)
        XCTAssertEqual(event["startDateTime"]?.string, "2030-01-01T10:00:00Z")
        XCTAssertEqual(event["guests"]?.array?.first?["name"]?.string, "Grace")
        XCTAssertEqual(event["notes"], .null)

        // REST reads back what GraphQL wrote.
        try await app.test(.GET, "api/events/\(eventID)", headers: bearer(token)) { res async throws in
            let dto = try res.content.decode(EventDTO.self)
            XCTAssertEqual(dto.name, "Keynote")
            XCTAssertEqual(dto.placeId, "W123")
            XCTAssertEqual(dto.guests?.map(\.email), ["grace@example.com"])
        }

        // Without guestIDs the guests stay; without placeId the location goes, as with PUT.
        var replacement = input
        replacement["name"] = .string("Renamed")
        replacement["guestIDs"] = nil
        replacement["placeId"] = nil
        let updated = try await graphql(
            "mutation($id: UUID!, $input: EventInput!) { updateEvent(id: $id, input: $input) { \(eventFields) } }",
            variables: ["id": .string(eventID), "input": .object(replacement)], token: token)
        XCTAssertEqual(updated.data?["updateEvent"]?["name"]?.string, "Renamed")
        XCTAssertEqual(updated.data?["updateEvent"]?["placeId"], .null)
        XCTAssertEqual(updated.data?["updateEvent"]?["guests"]?.array?.count, 1)

        let ids = #"eventId: "\#(eventID)", guestId: "\#(guestID)""#
        let removed = try await graphql("mutation { removeGuestFromEvent(\(ids)) { guests { id } } }", token: token)
        XCTAssertEqual(removed.data?["removeGuestFromEvent"]?["guests"]?.array?.count, 0)
        for _ in 1...2 { // Adding twice is harmless.
            let added = try await graphql("mutation { addGuestToEvent(\(ids)) { guests { id } } }", token: token)
            XCTAssertEqual(added.data?["addGuestToEvent"]?["guests"]?.array?.count, 1)
        }

        let renamed = try await graphql("""
            mutation { updateGuest(id: "\(guestID)", input: {name: "Grace H", email: "grace@example.com"}) { name phone } }
            """, token: token)
        XCTAssertEqual(renamed.data?["updateGuest"]?["name"]?.string, "Grace H")
        XCTAssertEqual(renamed.data?["updateGuest"]?["phone"], .null)

        let read = try await graphql("""
            { events { name } event(id: "\(eventID)") { name } guests { name } guest(id: "\(guestID)") { name } health }
            """, token: token)
        XCTAssertEqual(read.data?["events"]?.array?.count, 1)
        XCTAssertEqual(read.data?["event"]?["name"]?.string, "Renamed")
        XCTAssertEqual(read.data?["guest"]?["name"]?.string, "Grace H")
        XCTAssertEqual(read.data?["health"]?.string, "ok")

        let deleted = try await graphql("""
            mutation { deleteEvent(id: "\(eventID)") deleteGuest(id: "\(guestID)") }
            """, token: token)
        XCTAssertEqual(deleted.data?["deleteEvent"], .bool(true))
        XCTAssertEqual(deleted.data?["deleteGuest"], .bool(true))
        try await app.test(.GET, "api/events/\(eventID)", headers: bearer(token)) { res async in
            XCTAssertEqual(res.status, .notFound)
        }
    }

    // MARK: - Security

    func testProtectedFieldsNeedAValidToken() async throws {
        let id = UUID().uuidString
        let documents = [
            "{ profile { id } }", "{ events { id } }", "{ guests { id } }",
            #"{ event(id: "\#(id)") { id } }"#, #"{ guest(id: "\#(id)") { id } }"#,
            #"{ searchPlaces(query: "london") { placeId } }"#, #"{ place(placeId: "W1") { name } }"#,
            #"mutation { updateProfile(input: {name: "x"}) { id } }"#,
            #"mutation { deleteEvent(id: "\#(id)") }"#, #"mutation { deleteGuest(id: "\#(id)") }"#,
        ]
        for token in [nil, "not-a-token"] {
            for document in documents {
                let result = try await graphql(document, token: token)
                XCTAssertEqual(result.code, "UNAUTHENTICATED", document)
            }
        }
    }

    func testUsersCannotSeeOrUseEachOthersData() async throws {
        let ada = try await signIn("ada@example.com")
        let eve = try await signIn("eve@example.com")
        let guest = try await createGuest(ada)
        let event = try await createEvent(ada)
        let guestID = guest.id!.uuidString, eventID = event.id!.uuidString

        let lists = try await graphql("{ events { id } guests { id } }", token: eve)
        XCTAssertEqual(lists.data?["events"]?.array?.count, 0)
        XCTAssertEqual(lists.data?["guests"]?.array?.count, 0)

        let input = #"{name: "Mine", startDateTime: "2030-01-01T10:00:00Z", endDateTime: "2030-01-01T11:00:00Z""#
        for document in [
            #"{ event(id: "\#(eventID)") { id } }"#,
            #"{ guest(id: "\#(guestID)") { id } }"#,
            #"mutation { updateEvent(id: "\#(eventID)", input: \#(input)}) { id } }"#,
            #"mutation { deleteEvent(id: "\#(eventID)") }"#,
            #"mutation { deleteGuest(id: "\#(guestID)") }"#,
            #"mutation { addGuestToEvent(eventId: "\#(eventID)", guestId: "\#(guestID)") { id } }"#,
        ] {
            let result = try await graphql(document, token: eve)
            XCTAssertEqual(result.code, "NOT_FOUND", document)
        }

        let borrowed = try await graphql(#"mutation { createEvent(input: \#(input), guestIDs: ["\#(guestID)"]}) { id } }"#,
                                         token: eve)
        XCTAssertEqual(borrowed.code, "BAD_USER_INPUT")
    }

    func testValidationIsTheSameAsREST() async throws {
        let token = try await signIn("ada@example.com")
        _ = try await createGuest(token)

        func event(_ name: String, end: String = "11", placeId: String = "W1") -> String {
            """
            mutation { createEvent(input: {name: "\(name)", startDateTime: "2030-01-01T10:00:00Z", \
            endDateTime: "2030-01-01T\(end):00:00Z", placeId: "\(placeId)"}) { id } }
            """
        }
        let cases: [(String, String)] = [
            (event(""), "BAD_USER_INPUT"),
            (event("Backwards", end: "09"), "BAD_USER_INPUT"),
            (event("Injected", placeId: "W1&q=x"), "BAD_USER_INPUT"),
            (#"mutation { createGuest(input: {name: "G", email: "nope"}) { id } }"#, "BAD_USER_INPUT"),
            (#"mutation { createGuest(input: {name: "G", email: "grace@example.com"}) { id } }"#, "CONFLICT"),
            (#"mutation { signup(input: {name: "A", email: "b@example.com", password: "short"}) { id } }"#, "BAD_USER_INPUT"),
            (#"mutation { signup(input: {name: "A", email: "ada@example.com", password: "password123"}) { id } }"#, "CONFLICT"),
        ]
        for (document, code) in cases {
            let result = try await graphql(document, token: token)
            XCTAssertEqual(result.code, code, document)
        }
    }

    func testLoginBudgetIsSharedWithRESTAndCountsAliases() async throws {
        _ = try await signIn("ada@example.com") // The first of ten attempts.
        let right = #"login(email: "ada@example.com", password: "password123") { token }"#
        let aliases = (1...9).map { "a\($0): \(right)" }.joined(separator: " ")
        let first = try await graphql("mutation { \(aliases) }")
        XCTAssertNil(first.errors)

        let next = try await graphql("mutation { \(right) }")
        XCTAssertEqual(next.code, "TOO_MANY_REQUESTS")
        try await app.test(.POST, "api/users/login", beforeRequest: { req in
            try req.content.encode(UsersController.LoginRequestDTO(email: "no@example.com", password: "wrong-password"))
        }, afterResponse: { res async in
            XCTAssertEqual(res.status, .tooManyRequests)
        })
    }

    // MARK: - Places

    /// Answers come from the cache, so the test never calls OpenStreetMap.
    func testPlaceSearchAndDetails() async throws {
        let token = try await signIn("ada@example.com")
        let base = "https://nominatim.openstreetmap.org"
        try await app.cache.set("\(base)/search?format=jsonv2&q=london", to: [
            NominatimSearchResult(osm_type: "way", osm_id: 1, display_name: "London, UK"),
        ])
        try await app.cache.set("\(base)/lookup?format=jsonv2&osm_ids=W1".sortedQuery, to: [
            NominatimLookupResult(osm_type: "way", osm_id: 1, display_name: "London, UK", lat: "51.5", lon: "-0.1"),
        ])

        let search = try await graphql(#"{ searchPlaces(query: "london") { placeId description } }"#, token: token)
        XCTAssertEqual(search.data?["searchPlaces"]?.array?.first?["placeId"]?.string, "W1")

        let details = try await graphql(#"{ place(placeId: "W1") { name latitude } }"#, token: token)
        XCTAssertEqual(details.data?["place"]?["name"]?.string, "London")

        for document in [#"{ searchPlaces(query: "ab") { placeId } }"#, #"{ place(placeId: "1&x") { name } }"#] {
            let result = try await graphql(document, token: token)
            XCTAssertEqual(result.code, "BAD_USER_INPUT", document)
        }
    }

    // MARK: - Query limits

    func testAbusiveQueriesAreRejected() async throws {
        let manyRoots = (1...11).map { "a\($0): health" }.joined(separator: " ")
        // Each fragment spreads the next one twice: 2^20 fields if expanded blindly.
        let bomb = (0..<20).map { "fragment F\($0) on Query { ...F\($0 + 1) ...F\($0 + 1) }" }.joined(separator: " ")
        let abusive = [
            "{ events { guests { a { b { c { d { e } } } } } } }",
            "{ \(manyRoots) }",
            #"{ a: searchPlaces(query: "london") { placeId } b: searchPlaces(query: "paris") { placeId } }"#,
            "query { ...F0 } \(bomb) fragment F20 on Query { health }",
            String(repeating: "{a", count: 5000),
            "{ health " + String(repeating: " ", count: QueryLimits.maxLength) + "}",
            "{ __schema { types { fields { type { fields { type { fields { name } } } } } } } }",
        ]
        for document in abusive {
            let result = try await graphql(document)
            XCTAssertEqual(result.code, "QUERY_TOO_COMPLEX", String(document.prefix(80)))
        }
    }

    func testFragmentCyclesAndSyntaxErrorsAreReported() async throws {
        for document in ["{ ...A } fragment A on Query { ...B } fragment B on Query { ...A }", "{ health"] {
            let result = try await graphql(document)
            XCTAssertNotNil(result.errors?.first, document)
            XCTAssertNil(result.data?["health"])
        }
    }

    func testStandardIntrospectionIsAllowed() async throws {
        let result = try await graphql(Self.introspectionQuery)
        XCTAssertNil(result.errors)
        XCTAssertNotNil(result.data?["__schema"]?["types"]?.array)
    }

    // MARK: - Helpers

    private struct Result: Decodable {
        struct Failure: Decodable {
            struct Extensions: Decodable { let code: String? }
            let message: String
            let extensions: Extensions?
        }
        let data: JSON?
        let errors: [Failure]?
        var code: String? { errors?.first?.extensions?.code }
    }

    private struct Body: Content {
        let query: String
        let variables: [String: JSON]
    }

    private func graphql(_ query: String, variables: [String: JSON] = [:], token: String? = nil) async throws -> Result {
        var result: Result?
        try await app.test(.POST, "graphql", headers: token.map(bearer) ?? [:], beforeRequest: { req in
            try req.content.encode(Body(query: query, variables: variables))
        }, afterResponse: { res async throws in
            XCTAssertEqual(res.status, .ok)
            result = try res.content.decode(Result.self)
        })
        return try XCTUnwrap(result)
    }

    /// The query GraphiQL, Postman and code generators send to read the schema.
    private static let introspectionQuery = """
        query IntrospectionQuery {
          __schema {
            queryType { name } mutationType { name } subscriptionType { name }
            types { ...FullType }
            directives { name description locations args { ...InputValue } }
          }
        }
        fragment FullType on __Type {
          kind name description
          fields(includeDeprecated: true) {
            name description args { ...InputValue } type { ...TypeRef } isDeprecated deprecationReason
          }
          inputFields { ...InputValue }
          interfaces { ...TypeRef }
          enumValues(includeDeprecated: true) { name description isDeprecated deprecationReason }
          possibleTypes { ...TypeRef }
        }
        fragment InputValue on __InputValue { name description type { ...TypeRef } defaultValue }
        fragment TypeRef on __Type {
          kind name
          ofType { kind name ofType { kind name ofType { kind name ofType { kind name
            ofType { kind name ofType { kind name ofType { kind name ofType { kind name
              ofType { kind name } } } } } } } } }
        }
        """

    func testBlockStringCannotHideNesting() {
        let deep = String(repeating: "[", count: 8000) + String(repeating: "]", count: 8000)
        XCTAssertThrowsError(try QueryLimits.checkText("{ a(x: \"\"\"a\"b\"\"\", y: \(deep)) }"))
        XCTAssertNoThrow(try QueryLimits.checkText("{ a(x: \"\"\"[[[ \"quoted\" [[[\"\"\") }"))
    }
}

/// Any JSON value, so tests can read responses without a type per query.
indirect enum JSON: Codable, Equatable {
    case null, bool(Bool), number(Double), string(String), array([JSON]), object([String: JSON])

    init(from decoder: any Decoder) throws {
        let value = try decoder.singleValueContainer()
        if value.decodeNil() {
            self = .null
        } else if let bool = try? value.decode(Bool.self) {
            self = .bool(bool)
        } else if let number = try? value.decode(Double.self) {
            self = .number(number)
        } else if let string = try? value.decode(String.self) {
            self = .string(string)
        } else if let array = try? value.decode([JSON].self) {
            self = .array(array)
        } else {
            self = .object(try value.decode([String: JSON].self))
        }
    }

    func encode(to encoder: any Encoder) throws {
        var value = encoder.singleValueContainer()
        switch self {
        case .null: try value.encodeNil()
        case .bool(let bool): try value.encode(bool)
        case .number(let number): try value.encode(number)
        case .string(let string): try value.encode(string)
        case .array(let array): try value.encode(array)
        case .object(let object): try value.encode(object)
        }
    }

    subscript(key: String) -> JSON? {
        if case .object(let object) = self { return object[key] }
        return nil
    }

    var string: String? {
        if case .string(let string) = self { return string }
        return nil
    }

    var array: [JSON]? {
        if case .array(let array) = self { return array }
        return nil
    }
}

private extension String {
    /// The cache key is the URL with its query items in name order.
    var sortedQuery: String {
        var components = URLComponents(string: self)!
        components.queryItems?.sort { $0.name < $1.name }
        return components.string!
    }
}
