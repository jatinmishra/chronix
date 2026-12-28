import Foundation

// GraphQL needs input types that are separate from output types. Each one
// converts to the DTO that the REST API accepts.

struct SignupInput: Codable, Sendable {
    let name: String
    let email: String
    let password: String

    var dto: UsersController.CreateUserDTO { .init(name: name, email: email, password: password) }
}

struct ProfileInput: Codable, Sendable {
    let name: String

    var dto: UsersController.UpdateUserDTO { .init(name: name) }
}

struct EventInput: Codable, Sendable {
    let name: String
    let startDateTime: Date
    let endDateTime: Date
    let notes: String?
    let guestIDs: [UUID]?
    let placeId: String?

    var dto: EventDTO {
        EventDTO(name: name, startDateTime: startDateTime, endDateTime: endDateTime,
                 notes: notes, guestIDs: guestIDs, placeId: placeId)
    }
}

struct GuestInput: Codable, Sendable {
    let name: String
    let email: String
    let phone: String?
    let notes: String?

    var dto: GuestDTO { GuestDTO(name: name, phone: phone, email: email, notes: notes) }
}
