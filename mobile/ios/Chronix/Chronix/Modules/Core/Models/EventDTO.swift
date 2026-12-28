//
//  EventDTO.swift
//  Chronix
//
//  Created by Jatin on 31/07/25.
//

import Foundation

public struct EventDTO: Codable {
    public var name: String
    public var startDateTime: Date
    public var endDateTime: Date
    public var notes: String?
    public var guestIDs: [UUID]?
    /// The server replaces the whole event, so omitting this would erase the location.
    public var placeId: String?

    // A public initializer is needed for it to be accessible from other modules.
    public init(name: String, startDateTime: Date, endDateTime: Date, notes: String?, guestIDs: [UUID]? = nil, placeId: String? = nil) {
        self.name = name
        self.startDateTime = startDateTime
        self.endDateTime = endDateTime
        self.notes = notes
        self.guestIDs = guestIDs
        self.placeId = placeId
    }
}
