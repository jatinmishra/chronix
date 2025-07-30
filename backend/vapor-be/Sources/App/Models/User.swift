//
//  User.swift
//  vapor-be
//
//  Created by Jatin on 30/07/25.
//

import Fluent
import Vapor

final class User: Model, Content, @unchecked Sendable {
    static let schema = "users"

    @ID(key: .id)
    var id: UUID?

    @Field(key: "name")
    var name: String

    @Field(key: "email")
    var email: String

    @Field(key: "password_hash")
    var passwordHash: String

    @Children(for: \.$user)
    var events: [Event]

    init() { }

    init(id: UUID? = nil, name: String, email: String, passwordHash: String) {
        self.id = id
        self.name = name
        self.email = email
        self.passwordHash = passwordHash
    }
}

extension User: ModelAuthenticatable {
    static var usernameKey: KeyPath<User, Field<String>> {
        \User.$email
    }
    static var passwordHashKey: KeyPath<User, Field<String>> {
        \User.$passwordHash
    }
    func verify(password: String) throws -> Bool {
        print("--- DEBUG: Verifying password for user: \(self.email) ---")
        print("--- DEBUG: Stored hash is: \(self.passwordHash) ---")
        
        let result = try Bcrypt.verify(password, created: self.passwordHash)
        
        print("--- DEBUG: Bcrypt verification result: \(result) ---")
        return result
    }
}
