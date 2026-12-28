import Fluent
import Vapor

/// Account operations shared by the REST and GraphQL APIs.
enum UserService {
    /// `data` must already have passed `CreateUserDTO.validations`.
    static func signup(_ data: UsersController.CreateUserDTO,
                       on db: any Database) async throws -> UsersController.PublicUserDTO {
        guard try await User.query(on: db).filter(\.$email == data.email).first() == nil else {
            throw Abort(.conflict, reason: "A user with this email already exists.")
        }

        let user = User(name: data.name, email: data.email, passwordHash: try Bcrypt.hash(data.password))
        try await user.save(on: db)
        return try publicUser(user)
    }

    /// The user with these credentials, or nil.
    static func authenticate(email: String, password: String, on db: any Database) async throws -> User? {
        guard let user = try await User.query(on: db).filter(\.$email == email).first(),
              try user.verify(password: password) else {
            return nil
        }
        return user
    }

    static func token(for user: User, on req: Request) throws -> UsersController.TokenDTO {
        let payload = UserToken(
            exp: .init(value: Date().addingTimeInterval(60 * 60 * 24)), // 24-hour token
            sub: .init(value: try user.requireID().uuidString)
        )
        return UsersController.TokenDTO(token: try req.jwt.sign(payload))
    }

    /// `data` must already have passed `UpdateUserDTO.validations`.
    static func update(_ user: User, with data: UsersController.UpdateUserDTO,
                       on db: any Database) async throws -> UsersController.PublicUserDTO {
        user.name = data.name
        try await user.save(on: db)
        return try publicUser(user)
    }

    static func publicUser(_ user: User) throws -> UsersController.PublicUserDTO {
        .init(id: try user.requireID(), name: user.name, email: user.email)
    }
}
