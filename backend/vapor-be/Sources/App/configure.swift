import Fluent
import FluentPostgresDriver
import Vapor
import JWT
import VaporToOpenAPI

public func configure(_ app: Application) async throws {
    // Middleware
    app.middleware.use(FileMiddleware(publicDirectory: app.directory.publicDirectory))
    app.middleware.use(ErrorMiddleware.default(environment: app.environment))
    
    // Database Configuration
    if let databaseURL = Environment.get("DATABASE_URL") {
        try app.databases.use(.postgres(url: databaseURL), as: .psql)
    } else {
        app.logger.critical("DATABASE_URL not set in environment.")
        throw Abort(.internalServerError, reason: "DATABASE_URL not configured.")
    }

    // JWT Signer Configuration
    if let jwtSecret = Environment.get("JWT_SECRET") {
        app.jwt.signers.use(.hs256(key: jwtSecret))
    } else {
        app.logger.critical("JWT_SECRET not set in environment.")
        throw Abort(.internalServerError, reason: "JWT_SECRET not configured.")
    }
    
    app.middleware.use(
        FileMiddleware(
            publicDirectory: app.directory.publicDirectory,
            defaultFile: "index.html"
        )
    )

    // Migrations
    app.migrations.add(CreateUser())
    app.migrations.add(CreateGuest())
    app.migrations.add(CreateEvent())
    app.migrations.add(CreateEventGuestPivot())

    // Auto-migrate in development
    if app.environment == .development {
        try await app.autoMigrate()
    }
    
    // Routes
    try routes(app)
}
