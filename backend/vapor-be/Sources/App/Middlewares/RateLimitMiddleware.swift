import Vapor

/// A fixed-window limit per client IP and action, held in memory.
/// Run several instances behind a load balancer and you would move this to Redis.
///
/// The counters live on the application, so REST and GraphQL draw from the same
/// budget: switching protocol does not buy more login attempts.
actor RateLimiter {
    struct Key: StorageKey {
        typealias Value = RateLimiter
    }

    private var hits: [String: (start: Date, window: TimeInterval, count: Int)] = [:]

    private func allow(_ key: String, limit: Int, window: TimeInterval) -> Bool {
        let now = Date()
        // Drop finished windows so the dictionary does not grow forever.
        hits = hits.filter { now.timeIntervalSince($0.value.start) < $0.value.window }
        var entry = hits[key] ?? (now, window, 0)
        entry.count += 1
        hits[key] = entry
        return entry.count <= limit
    }

    /// Counts one attempt at `action` by this client and throws when there are too many.
    static func check(_ request: Request, action: String, limit: Int = 10, window: TimeInterval = 60) async throws {
        guard let limiter = request.application.storage[Key.self] else {
            throw Abort(.internalServerError, reason: "The rate limiter is not configured.")
        }
        let client = request.remoteAddress?.ipAddress ?? "unknown"
        guard await limiter.allow("\(client) \(action)", limit: limit, window: window) else {
            throw Abort(.tooManyRequests, reason: "Too many attempts. Try again in a minute.")
        }
    }
}

struct RateLimitMiddleware: AsyncMiddleware {
    let limit: Int
    let window: TimeInterval

    func respond(to request: Request, chainingTo next: any AsyncResponder) async throws -> Response {
        try await RateLimiter.check(request, // The matched route, not the raw path: "/login/" and "//login" reach the same handler.
                                    action: request.route?.path.string ?? request.url.path, limit: limit, window: window)
        return try await next.respond(to: request)
    }
}
