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

        if let user = try await UserService.authenticate(email: loginDTO.email, password: loginDTO.password,
                                                        on: request.db) {
            request.auth.login(user)
        }
    }
}
