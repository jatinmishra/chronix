//
//  EventGuest.swift
//  vapor-be
//
//  Created by Jatin on 30/07/25.
//

import Fluent
import Vapor

final class EventGuest: Model, @unchecked Sendable {
    static let schema = "event_guest_pivot"
    
    @ID(key: .id)
    var id: UUID?
    
    @Parent(key: "event_id")
    var event: Event
    
    @Parent(key: "guest_id")
    var guest: Guest
    
    init() { }
    
    init(id: UUID? = nil, event: Event, guest: Guest) throws {
        self.id = id
        self.$event.id = try event.requireID()
        self.$guest.id = try guest.requireID()
    }
}
