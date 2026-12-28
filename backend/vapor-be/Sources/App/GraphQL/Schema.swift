import Foundation
import Graphiti

/// The GraphQL schema. Compare it with the routes in `Controllers/`.
func makeGraphQLSchema() throws -> Graphiti.Schema<Resolver, GraphQLContext> {
    // Dates are ISO 8601 strings, as in the REST API.
    let coders = Coders()
    coders.decoder.dateDecodingStrategy = .iso8601
    coders.encoder.dateEncodingStrategy = .iso8601

    return try Graphiti.Schema<Resolver, GraphQLContext>(coders: coders) {
        Scalar(Date.self, as: "DateTime")
        Scalar(UUID.self, as: "UUID")

        Type(UsersController.PublicUserDTO.self, as: "User") {
            Field("id", at: \.id)
            Field("name", at: \.name)
            Field("email", at: \.email)
        }
        Type(UsersController.TokenDTO.self, as: "Token") {
            Field("token", at: \.token)
        }
        Type(GuestDTO.self, as: "Guest") {
            Field("id", at: GuestDTO.graphID)
            Field("name", at: \.name)
            Field("email", at: \.email)
            Field("phone", at: \.phone)
            Field("notes", at: \.notes)
        }
        Type(EventDTO.self, as: "Event") {
            Field("id", at: EventDTO.graphID)
            Field("name", at: \.name)
            Field("startDateTime", at: \.startDateTime)
            Field("endDateTime", at: \.endDateTime)
            Field("notes", at: \.notes)
            Field("placeId", at: \.placeId)
            Field("guests", at: EventDTO.graphGuests)
        }
        Type(PlaceSearchResultDTO.self, as: "PlaceSearchResult") {
            Field("placeId", at: \.placeId)
            Field("description", at: \.description)
        }
        Type(PlaceDetailsResultDTO.self, as: "PlaceDetails") {
            Field("placeId", at: \.placeId)
            Field("name", at: \.name)
            Field("formattedAddress", at: \.formattedAddress)
            Field("latitude", at: \.latitude)
            Field("longitude", at: \.longitude)
        }

        Input(SignupInput.self) {
            InputField("name", at: \.name)
            InputField("email", at: \.email)
            InputField("password", at: \.password)
        }
        Input(ProfileInput.self) {
            InputField("name", at: \.name)
        }
        Input(EventInput.self) {
            InputField("name", at: \.name)
            InputField("startDateTime", at: \.startDateTime)
            InputField("endDateTime", at: \.endDateTime)
            InputField("notes", at: \.notes)
            InputField("guestIDs", at: \.guestIDs)
                .description("Leave out to keep the guest list, send [] to clear it.")
            InputField("placeId", at: \.placeId)
                .description("Leave out to remove the location.")
        }
        Input(GuestInput.self) {
            InputField("name", at: \.name)
            InputField("email", at: \.email)
            InputField("phone", at: \.phone)
            InputField("notes", at: \.notes)
        }

        Query {
            Field("health", at: Resolver.health)
            Field("profile", at: Resolver.profile)
            Field("events", at: Resolver.events)
            Field("event", at: Resolver.event) {
                Argument("id", at: \.id)
            }
            Field("guests", at: Resolver.guests)
            Field("guest", at: Resolver.guest) {
                Argument("id", at: \.id)
            }
            Field("searchPlaces", at: Resolver.searchPlaces) {
                Argument("query", at: \.query)
            }
            .description("Calls the OpenStreetMap geocoder. Run it only when the user asks to search.")
            Field("place", at: Resolver.place) {
                Argument("placeId", at: \.placeId)
            }
        }

        Mutation {
            Field("signup", at: Resolver.signup) {
                Argument("input", at: \.input)
            }
            Field("login", at: Resolver.login) {
                Argument("email", at: \.email)
                Argument("password", at: \.password)
            }
            Field("updateProfile", at: Resolver.updateProfile) {
                Argument("input", at: \.input)
            }
            Field("createEvent", at: Resolver.createEvent) {
                Argument("input", at: \.input)
            }
            Field("updateEvent", at: Resolver.updateEvent) {
                Argument("id", at: \.id)
                Argument("input", at: \.input)
            }
            Field("deleteEvent", at: Resolver.deleteEvent) {
                Argument("id", at: \.id)
            }
            Field("addGuestToEvent", at: Resolver.addGuestToEvent) {
                Argument("eventId", at: \.eventId)
                Argument("guestId", at: \.guestId)
            }
            Field("removeGuestFromEvent", at: Resolver.removeGuestFromEvent) {
                Argument("eventId", at: \.eventId)
                Argument("guestId", at: \.guestId)
            }
            Field("createGuest", at: Resolver.createGuest) {
                Argument("input", at: \.input)
            }
            Field("updateGuest", at: Resolver.updateGuest) {
                Argument("id", at: \.id)
                Argument("input", at: \.input)
            }
            Field("deleteGuest", at: Resolver.deleteGuest) {
                Argument("id", at: \.id)
            }
        }
    }
}

extension EventDTO {
    /// Responses always have an ID; it is optional only for request bodies.
    func graphID(context: GraphQLContext, arguments: NoArguments) throws -> UUID {
        guard let id else { throw GraphQLFieldError.missing("id") }
        return id
    }

    func graphGuests(context: GraphQLContext, arguments: NoArguments) -> [GuestDTO] {
        guests ?? []
    }
}

extension GuestDTO {
    func graphID(context: GraphQLContext, arguments: NoArguments) throws -> UUID {
        guard let id else { throw GraphQLFieldError.missing("id") }
        return id
    }
}

enum GraphQLFieldError: Error {
    case missing(String)
}
