import Vapor

/// What every resolver receives. The token is checked once, before execution,
/// so that concurrent resolvers never write to the request.
struct GraphQLContext: Sendable {
    let request: Request
    /// Nil without a valid token. `signup` and `login` work either way.
    let user: User?

    init(_ request: Request) async throws {
        self.request = request

        guard let bearer = request.headers.bearerAuthorization,
              let token = try? request.jwt.verify(bearer.token, as: UserToken.self),
              let userID = UUID(uuidString: token.sub.value) else {
            self.user = nil
            return
        }
        self.user = try await User.find(userID, on: request.db)
    }

    func requireUser() throws -> User {
        guard let user else { throw Abort(.unauthorized) }
        return user
    }

    func requireUserID() throws -> UUID {
        try requireUser().requireID()
    }
}
