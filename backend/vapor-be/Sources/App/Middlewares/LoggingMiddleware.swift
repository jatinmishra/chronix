import Vapor

/// Logs one line per request. Headers, bodies and query strings are left out on
/// purpose: they carry passwords, tokens and personal data.
struct LoggingMiddleware: AsyncMiddleware {
    func respond(to request: Request, chainingTo next: any AsyncResponder) async throws -> Response {
        let start = ContinuousClock.now
        let response = try await next.respond(to: request)
        request.logger.info("\(request.method.rawValue) \(request.url.path) \(response.status.code)",
                            metadata: ["duration": "\(start.duration(to: .now))"])
        return response
    }
}
