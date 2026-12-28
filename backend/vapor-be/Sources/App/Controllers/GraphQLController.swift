import GraphQL
import Vapor

/// Serves the whole API at `POST /graphql`, next to the REST routes.
struct GraphQLController: RouteCollection {
    func boot(routes: any RoutesBuilder) throws {
        let schema = try makeGraphQLSchema()

        routes.on(.POST, "graphql", body: .collect(maxSize: "32kb")) { req async throws -> Response in
            let body = try req.content.decode(GraphQLRequest.self)

            do {
                try QueryLimits.checkText(body.query)
                try QueryLimits.check(try parse(source: body.query))
            } catch let exceeded as QueryLimits.Exceeded {
                return try respond(GraphQLResult(errors: [
                    GraphQLError(message: exceeded.message, extensions: ["code": "QUERY_TOO_COMPLEX"]),
                ]))
            } catch let error as GraphQLError {
                return try respond(GraphQLResult(errors: [error])) // A syntax error.
            }

            var result = try await schema.execute(
                request: body.query,
                resolver: Resolver(),
                context: try await GraphQLContext(req),
                variables: body.variables,
                operationName: body.operationName
            )
            result.errors = result.errors.map { present($0, on: req) }
            return try respond(result)
        }
        .excludeFromOpenAPI()
    }

    /// Errors raised on purpose keep their message and gain a code. Anything else
    /// is logged and hidden, so database details never reach a client.
    private func present(_ error: GraphQLError, on req: Request) -> GraphQLError {
        // No original error: a problem with the query itself, found by the GraphQL library.
        guard let original = error.originalError, !(original is GraphQLError) else { return error }

        let message: String, code: String, status: HTTPResponseStatus
        if let abort = original as? any AbortError {
            status = abort.status
            message = abort.reason
            code = Self.code(for: status)
        } else if original is DecodingError {
            status = .badRequest
            message = "Invalid argument."
            code = Self.code(for: status)
        } else {
            req.logger.report(error: original)
            status = .internalServerError
            message = "Something went wrong."
            code = Self.code(for: status)
        }

        return GraphQLError(
            message: message,
            locations: error.locations,
            path: error.path,
            extensions: ["code": .string(code), "status": .int(Int(status.code))]
        )
    }

    private static func code(for status: HTTPResponseStatus) -> String {
        switch status {
        case .badRequest: return "BAD_USER_INPUT"
        case .unauthorized: return "UNAUTHENTICATED"
        case .notFound: return "NOT_FOUND"
        case .conflict: return "CONFLICT"
        case .tooManyRequests: return "TOO_MANY_REQUESTS"
        case .badGateway: return "BAD_GATEWAY"
        default: return "INTERNAL_SERVER_ERROR"
        }
    }

    private func respond(_ result: GraphQLResult) throws -> Response {
        // Keeps the fields in the order the query asked for them.
        let data = try GraphQLJSONEncoder().encode(result)
        return Response(status: .ok, headers: ["Content-Type": "application/json; charset=utf-8"],
                        body: .init(data: data))
    }
}
