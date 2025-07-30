//
//  UserAuthenticator.swift
//  vapor-be
//
//  Created by Jatin on 30/07/25.
//

import Vapor
import Fluent

struct UserAuthenticator: AsyncRequestAuthenticator {
    typealias User = App.User

    func authenticate(request: Request) async throws {
        // Check if user is already logged in.
        if request.auth.has(User.self) {
            return
        }

        // Decode the login information from the request body.
        let loginDTO = try request.content.decode(UsersController.LoginRequestDTO.self)

        // Find the user by email.
        guard let user = try await User.query(on: request.db)
            .filter(\.$email == loginDTO.email)
            .first() else {
            return // User not found, do not authenticate.
        }

        // Verify password.
        guard try user.verify(password: loginDTO.password) else {
            return // Password incorrect, do not authenticate.
        }

        // Log the user in.
        request.auth.login(user)
    }
}
