//
//  Event.swift
//  Chronix
//
//  Created by Jatin on 31/07/25.
//

import Foundation

// Note: These models are Codable for networking and Identifiable for SwiftUI lists.

public struct Event: Codable, Identifiable, Hashable {
    public let id: UUID
    public var name: String
    public var startDateTime: Date
    public var endDateTime: Date
    public var notes: String?
    public var guests: [Guest]?
    public var placeId: String?

    public init(id: UUID, name: String, startDateTime: Date, endDateTime: Date, notes: String? = nil, guests: [Guest]? = nil, placeId: String? = nil) {
        self.id = id
        self.name = name
        self.startDateTime = startDateTime
        self.endDateTime = endDateTime
        self.notes = notes
        self.guests = guests
        self.placeId = placeId
    }
}
