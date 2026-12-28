//
//  UsersController.swift
//  vapor-be
//
//  Created by Jatin on 30/07/25.
//

import Vapor
import Fluent
import VaporToOpenAPI

struct UsersController: RouteCollection {
    func boot(routes: RoutesBuilder) throws {
        let users = routes.grouped("api", "users")
        
        // --- Public Routes ---
        let publicRoutes = users.grouped(RateLimitMiddleware(limit: 10, window: 60))
        publicRoutes.post("signup", use: signup)
            .openAPI(
                summary: "Register a new user",
                description: "Creates a new user account.",
                body: .type(CreateUserDTO.self),
                contentType: .application(.json),
                response: .type(PublicUserDTO.self),
                responseContentType: .application(.json)
            )
        
        let passwordProtected = publicRoutes.grouped(UserAuthenticator())
        passwordProtected.post("login", use: login)
            .openAPI(
                summary: "Log in a user",
                description: "Authenticates a user and returns a JWT.",
                body: .type(LoginRequestDTO.self),
                contentType: .application(.json),
                response: .type(TokenDTO.self),
                responseContentType: .application(.json)
            )
        
        let tokenProtected = users.grouped(UserToken.authenticator(), UserToken.guardMiddleware(), UserLoader())
        tokenProtected.get("profile", use: getProfile)
            .openAPI(
                summary: "Get current user's profile",
                description: "Fetches the profile information for the authenticated user.",
                contentType: .application(.json),
                response: .type(PublicUserDTO.self),
                responseContentType: .application(.json),
                auth: .bearer()
            )
        tokenProtected.put("profile", use: updateProfile)
            .openAPI(
                summary: "Update current user's profile",
                description: "Updates the name of the authenticated user.",
                body: .type(UpdateUserDTO.self),
                contentType: .application(.json),
                response: .type(PublicUserDTO.self),
                responseContentType: .application(.json),
                auth: .bearer()
            )
    }
    
    // MARK: - DTOs
    struct CreateUserDTO: Content, Validatable {
        let name: String
        let email: String
        let password: String
        
        static func validations(_ validations: inout Validations) {
            validations.add("name", as: String.self, is: !.empty && .count(...200))
            validations.add("email", as: String.self, is: .email)
            // bcrypt ignores everything past 72 bytes.
            validations.add("password", as: String.self, is: .count(8...72))
        }
    }
    
    // DTO for updating the user's profile (New)
    struct UpdateUserDTO: Content, Validatable {
        let name: String

        static func validations(_ validations: inout Validations) {
            validations.add("name", as: String.self, is: !.empty && .count(...200))
        }
    }
    
    struct PublicUserDTO: Content { let id: UUID; let name: String; let email: String }
    struct LoginRequestDTO: Content { let email: String; let password: String }
    struct TokenDTO: Content { let token: String }
    
    // MARK: - Public Methods
    func signup(req: Request) async throws -> PublicUserDTO {
        try CreateUserDTO.validate(content: req)
        return try await UserService.signup(try req.content.decode(CreateUserDTO.self), on: req.db)
    }

    func login(req: Request) async throws -> TokenDTO {
        try UserService.token(for: try req.auth.require(User.self), on: req)
    }

    // MARK: - Protected Methods (New)
    func updateProfile(req: Request) async throws -> PublicUserDTO {
        let user = try req.auth.require(User.self)
        try UpdateUserDTO.validate(content: req)
        return try await UserService.update(user, with: try req.content.decode(UpdateUserDTO.self), on: req.db)
    }

    func getProfile(req: Request) async throws -> PublicUserDTO {
        try UserService.publicUser(try req.auth.require(User.self))
    }
}
