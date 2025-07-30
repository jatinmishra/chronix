//
//  UserLoader.swift
//  vapor-be
//
//  Created by Jatin on 31/07/25.
//

import Vapor
import Fluent

struct UserLoader: AsyncMiddleware {
    func respond(to request: Request, chainingTo next: AsyncResponder) async throws -> Response {
        // Ensure a UserToken was authenticated before this middleware.
        guard let token = try? request.auth.require(UserToken.self) else {
            throw Abort(.unauthorized, reason: "User token not found.")
        }
        
        // Get the user's ID from the token's subject claim.
        guard let userID = UUID(uuidString: token.sub.value) else {
            throw Abort(.unauthorized, reason: "Invalid user ID in token.")
        }
        
        // Find the user in the database.
        guard let user = try await User.find(userID, on: request.db) else {
            throw Abort(.unauthorized, reason: "User not found.")
        }
        
        // Log the full User model in.
        // This makes `req.auth.require(User.self)` work in the route handler.
        request.auth.login(user)
        
        // Continue to the route handler.
        return try await next.respond(to: request)
    }
}
