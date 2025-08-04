import Fluent
import Vapor

func routes(_ app: Application) throws {
    app.get { req async in
        "Event Manager API is running!"
    }

    // Register controllers
    try app.register(collection: UsersController())
    try app.register(collection: EventsController())
    try app.register(collection: GuestsController())
    try app.register(collection: OpenAPIController())
}
