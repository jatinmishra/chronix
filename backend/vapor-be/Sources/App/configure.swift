import Fluent
import FluentPostgresDriver
import Vapor
import JWT

public func configure(_ app: Application) async throws {
    let allowedOrigins = (Environment.get("ALLOWED_ORIGINS") ?? "http://localhost:3000")
        .split(separator: ",")
        .map { $0.trimmingCharacters(in: .whitespaces) }

    let cors = CORSMiddleware(configuration: .init(
        allowedOrigin: .any(allowedOrigins),
        allowedMethods: [.GET, .POST, .PUT, .DELETE, .OPTIONS],
        allowedHeaders: [.accept, .authorization, .contentType, .origin]
    ))

    // Order matters: CORS and logging wrap the error handler so they also see error responses.
    app.middleware = .init()
    app.middleware.use(cors)
    app.middleware.use(LoggingMiddleware())
    app.middleware.use(ErrorMiddleware.default(environment: app.environment))
    app.middleware.use(FileMiddleware(publicDirectory: app.directory.publicDirectory))

    let databaseURL = try requiredEnvironment("DATABASE_URL")
    try app.databases.use(.postgres(url: databaseURL), as: .psql)

    let jwtSecret = try requiredEnvironment("JWT_SECRET")
    if app.environment == .production && jwtSecret.utf8.count < 32 {
        throw ConfigurationError("JWT_SECRET must be at least 32 bytes in production.")
    }
    app.jwt.signers.use(.hs256(key: jwtSecret))

    app.migrations.add(CreateUser())
    app.migrations.add(CreateGuest())
    app.migrations.add(CreateEvent())
    app.migrations.add(CreateEventGuestPivot())
    app.migrations.add(AddPlaceIDToEvent())
    app.migrations.add(AddUserIDToGuest())

    // In production, run `vapor-be migrate` as a deliberate deployment step.
    if app.environment != .production {
        try await app.autoMigrate()
    }

    app.storage[RateLimiter.Key.self] = RateLimiter()
    // Long notes in a multi-byte script exceed Vapor's 16 KB default. GraphQL allows the same.
    app.routes.defaultMaxBodySize = "32kb"

    try routes(app)
}

struct ConfigurationError: Error, CustomStringConvertible {
    let description: String
    init(_ description: String) { self.description = description }
}

private func requiredEnvironment(_ key: String) throws -> String {
    guard let value = Environment.get(key), !value.isEmpty else {
        throw ConfigurationError("\(key) is not set. Copy .env.example to .env and fill it in.")
    }
    return value
}
