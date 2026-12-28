//
//  Event.swift
//  vapor-be
//
//  Created by Jatin on 30/07/25.
//

import Fluent
import Vapor

final class Event: Model, Content, @unchecked Sendable {
    static let schema = "events"
    
    @ID(key: .id)
    var id: UUID?
    
    @Field(key: "name")
    var name: String
    
    @Field(key: "start_date_time")
    var startDateTime: Date
    
    @Field(key: "end_date_time")
    var endDateTime: Date
    
    @Field(key: "notes")
    var notes: String?
    
    @Parent(key: "user_id")
    var user: User
    
    @OptionalField(key: "place_id")
    var placeId: String?

    @Siblings(through: EventGuest.self, from: \.$event, to: \.$guest)
    var guests: [Guest]
    
    init() { }
    
    init(id: UUID? = nil, name: String, startDateTime: Date, endDateTime: Date, notes: String?, userID: User.IDValue, placeId: String?) {
        self.id = id
        self.name = name
        self.startDateTime = startDateTime
        self.endDateTime = endDateTime
        self.notes = notes
        self.$user.id = userID
        self.placeId = placeId
    }
}
