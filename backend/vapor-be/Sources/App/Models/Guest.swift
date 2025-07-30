//
//  Guest.swift
//  vapor-be
//
//  Created by Jatin on 30/07/25.
//

import Fluent
import Vapor

final class Guest: Model, Content, @unchecked Sendable {
    static let schema = "guests"
    
    @ID(key: .id)
    var id: UUID?
    
    @Field(key: "name")
    var name: String
    
    @Field(key: "phone")
    var phone: String?
    
    @Field(key: "email")
    var email: String
    
    @Field(key: "notes")
    var notes: String?

    @Siblings(through: EventGuest.self, from: \.$guest, to: \.$event)
    var events: [Event]
    
    init() { }
    
    init(id: UUID? = nil, name: String, phone: String?, email: String, notes: String?) {
        self.id = id
        self.name = name
        self.phone = phone
        self.email = email
        self.notes = notes
    }
}
