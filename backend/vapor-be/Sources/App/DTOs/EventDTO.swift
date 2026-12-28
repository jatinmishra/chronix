import Vapor

/// The JSON shape of an event, used for both requests and responses.
struct EventDTO: Content, Validatable {
    var id: UUID?
    var name: String
    var startDateTime: Date
    var endDateTime: Date
    var notes: String?
    /// Request only. `nil` leaves the guest list unchanged, `[]` clears it.
    var guestIDs: [UUID]?
    /// Response only.
    var guests: [GuestDTO]?
    /// OpenStreetMap identifier such as `W12345`. `nil` means no location.
    var placeId: String?

    static func validations(_ validations: inout Validations) {
        validations.add("name", as: String.self, is: !.empty && .count(...200))
        validations.add("notes", as: String.self, is: .count(...5000), required: false)
    }

    /// Checks the rules that involve more than one field or a custom format.
    func checkRules() throws {
        guard endDateTime > startDateTime else {
            throw Abort(.badRequest, reason: "Event end time must be after the start time.")
        }
        if let placeId, !OSMPlaceID.isValid(placeId) {
            throw Abort(.badRequest, reason: "Invalid placeId.")
        }
    }

    /// Requires `event.guests` to be loaded.
    init(_ event: Event) throws {
        self.id = try event.requireID()
        self.name = event.name
        self.startDateTime = event.startDateTime
        self.endDateTime = event.endDateTime
        self.notes = event.notes
        self.guests = try event.guests.map(GuestDTO.init)
        self.placeId = event.placeId
    }

    init(name: String, startDateTime: Date, endDateTime: Date, notes: String? = nil,
         guestIDs: [UUID]? = nil, placeId: String? = nil) {
        self.name = name
        self.startDateTime = startDateTime
        self.endDateTime = endDateTime
        self.notes = notes
        self.guestIDs = guestIDs
        self.placeId = placeId
    }
}
