import Vapor

/// Proxies the OpenStreetMap Nominatim API.
///
/// Nominatim's usage policy requires an identifying User-Agent, at most one
/// request per second, caching, and no search-as-you-type:
/// https://operations.osmfoundation.org/policies/nominatim/
///
/// Shared by the REST and GraphQL APIs, so both use one throttle and one cache.
enum PlaceService {
    private static let baseURL = "https://nominatim.openstreetmap.org"
    private static let throttle = Throttle(interval: .seconds(1))
    private static let cacheTime = CacheExpirationTime.hours(24)

    static func search(_ query: String?, on req: Request) async throws -> [PlaceSearchResultDTO] {
        guard let query,
              (3...200).contains(query.trimmingCharacters(in: .whitespaces).count) else {
            throw Abort(.badRequest, reason: "Query 'q' must be between 3 and 200 characters.")
        }

        let results: [NominatimSearchResult] = try await fetch(
            path: "search", query: ["q": query, "format": "jsonv2"], on: req)

        return results.map {
            PlaceSearchResultDTO(
                placeId: "\($0.osm_type.prefix(1).uppercased())\($0.osm_id)",
                description: $0.display_name)
        }
    }

    static func details(_ placeId: String?, on req: Request) async throws -> PlaceDetailsResultDTO {
        guard let placeId, OSMPlaceID.isValid(placeId) else {
            throw Abort(.badRequest, reason: "Invalid placeId.")
        }

        let results: [NominatimLookupResult] = try await fetch(
            path: "lookup", query: ["osm_ids": placeId, "format": "jsonv2"], on: req)

        guard let result = results.first,
              let latitude = Double(result.lat), let longitude = Double(result.lon) else {
            throw Abort(.notFound, reason: "Place not found.")
        }

        return PlaceDetailsResultDTO(
            placeId: placeId,
            name: result.name,
            formattedAddress: result.display_name,
            latitude: latitude,
            longitude: longitude)
    }

    private static func fetch<T: Codable & Sendable>(path: String, query: [String: String], on req: Request) async throws -> T {
        var components = URLComponents(string: "\(baseURL)/\(path)")!
        components.queryItems = query.sorted { $0.key < $1.key }.map { URLQueryItem(name: $0.key, value: $0.value) }
        let url = components.string!

        if let cached = try await req.cache.get(url, as: T.self) {
            return cached
        }

        try await throttle.wait()
        let userAgent = Environment.get("NOMINATIM_USER_AGENT") ?? "ChronixApp/1.0 (Learning Project)"
        let response = try await req.client.get(URI(string: url), headers: ["User-Agent": userAgent])
        guard response.status == .ok else {
            throw Abort(.badGateway, reason: "Place lookup is temporarily unavailable.")
        }

        let value = try response.content.decode(T.self)
        try await req.cache.set(url, to: value, expiresIn: cacheTime)
        return value
    }
}

/// Spaces calls at least `interval` apart, across all requests to this server.
actor Throttle {
    private let interval: Duration
    private var nextSlot = ContinuousClock.now

    init(interval: Duration) {
        self.interval = interval
    }

    func wait() async throws {
        let slot = max(nextSlot, ContinuousClock.now)
        // A long queue would let one caller stall lookups for everyone.
        guard slot - ContinuousClock.now <= .seconds(5) else {
            throw Abort(.tooManyRequests, reason: "Place lookup is busy. Try again in a few seconds.")
        }
        nextSlot = slot + interval
        try await Task.sleep(until: slot, clock: .continuous)
    }
}
