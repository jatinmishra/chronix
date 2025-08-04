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
        users.post("signup", use: signup)
            .openAPI(
                summary: "Register a new user",
                description: "Creates a new user account.",
                body: .type(CreateUserDTO.self),
                contentType: .application(.json),
                response: .type(PublicUserDTO.self),
                responseContentType: .application(.json)
            )
        
        let passwordProtected = users.grouped(UserAuthenticator())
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
            validations.add("name", as: String.self, is: !.empty)
            validations.add("email", as: String.self, is: .email)
            validations.add("password", as: String.self, is: .count(8...))
        }
    }
    
    // DTO for updating the user's profile (New)
    struct UpdateUserDTO: Content {
        let name: String
    }
    
    struct PublicUserDTO: Content { let id: UUID; let name: String; let email: String }
    struct LoginRequestDTO: Content { let email: String; let password: String }
    struct TokenDTO: Content { let token: String }
    
    // MARK: - Public Methods
    func signup(req: Request) async throws -> PublicUserDTO {
        try CreateUserDTO.validate(content: req)
        let createDTO = try req.content.decode(CreateUserDTO.self)
        
        guard try await User.query(on: req.db).filter(\.$email == createDTO.email).first() == nil else {
            throw Abort(.conflict, reason: "A user with this email already exists.")
        }
        
        let passwordHash = try Bcrypt.hash(createDTO.password)
        let user = User(name: createDTO.name, email: createDTO.email, passwordHash: passwordHash)
        
        try await user.save(on: req.db)
        return PublicUserDTO(id: try user.requireID(), name: user.name, email: user.email)
    }
    
    func login(req: Request) async throws -> TokenDTO {
        let user = try req.auth.require(User.self)
        let payload = UserToken(
            exp: .init(value: Date().addingTimeInterval(60 * 60 * 24)), // 24-hour token
            sub: .init(value: try user.requireID().uuidString)
        )
        let token = try req.jwt.sign(payload)
        return TokenDTO(token: token)
    }
    
    // MARK: - Protected Methods (New)
    func updateProfile(req: Request) async throws -> PublicUserDTO {
        let user = try req.auth.require(User.self)
        let updateDTO = try req.content.decode(UpdateUserDTO.self)
        
        user.name = updateDTO.name
        
        try await user.save(on: req.db)
        
        return PublicUserDTO(id: try user.requireID(), name: user.name, email: user.email)
    }
    
    func getProfile(req: Request) async throws -> PublicUserDTO {
        let user = try req.auth.require(User.self)
        return PublicUserDTO(id: try user.requireID(), name: user.name, email: user.email)
    }
}
