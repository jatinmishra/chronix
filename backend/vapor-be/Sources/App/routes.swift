import Fluent
import SQLKit
import Vapor

func routes(_ app: Application) throws {
    app.get { req async in
        "Event Manager API is running!"
    }

    // For load balancers and container health checks.
    app.get("health") { req async throws -> [String: String] in
        try await checkDatabase(req.db)
        return ["status": "ok"]
    }

    try app.register(collection: UsersController())
    try app.register(collection: EventsController())
    try app.register(collection: GuestsController())
    try app.register(collection: OpenAPIController())
    try app.register(collection: PlacesController())
    try app.register(collection: GraphQLController())
}

func checkDatabase(_ db: any Database) async throws {
    if let sql = db as? any SQLDatabase {
        try await sql.raw("SELECT 1").run()
    }
}
