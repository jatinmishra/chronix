import Vapor

/// The JSON shape of a guest. Keeps the database model out of the public API.
struct GuestDTO: Content, Validatable {
    var id: UUID?
    var name: String
    var phone: String?
    var email: String
    var notes: String?

    static func validations(_ validations: inout Validations) {
        validations.add("name", as: String.self, is: !.empty && .count(...200))
        validations.add("email", as: String.self, is: .email)
        validations.add("phone", as: String.self, is: .count(...50), required: false)
        validations.add("notes", as: String.self, is: .count(...5000), required: false)
    }

    init(id: UUID? = nil, name: String, phone: String? = nil, email: String, notes: String? = nil) {
        self.id = id
        self.name = name
        self.phone = phone
        self.email = email
        self.notes = notes
    }

    init(_ guest: Guest) throws {
        self.init(id: try guest.requireID(), name: guest.name, phone: guest.phone,
                  email: guest.email, notes: guest.notes)
    }
}
