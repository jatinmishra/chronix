import Vapor
import VaporToOpenAPI

struct PlacesController: RouteCollection {
    func boot(routes: any RoutesBuilder) throws {
        let places = routes.grouped("api", "places")
        let protected = places.grouped(UserToken.authenticator(), UserToken.guardMiddleware())

        protected.get("search", use: search)
            .openAPI(
                summary: "Search for a place using a query string",
                response: .type([PlaceSearchResultDTO].self),
                responseContentType: .application(.json),
                auth: .bearer()
            )
        protected.get("details", ":placeId", use: details)
            .openAPI(
                summary: "Get details for a place by its ID",
                response: .type(PlaceDetailsResultDTO.self),
                responseContentType: .application(.json),
                auth: .bearer()
            )
    }

    @Sendable
    func search(req: Request) async throws -> [PlaceSearchResultDTO] {
        try await PlaceService.search(req.query["q"], on: req)
    }

    @Sendable
    func details(req: Request) async throws -> PlaceDetailsResultDTO {
        try await PlaceService.details(req.parameters.get("placeId"), on: req)
    }
}
