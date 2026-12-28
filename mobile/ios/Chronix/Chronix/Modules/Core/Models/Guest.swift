//
//  Guest.swift
//  Chronix
//
//  Created by Jatin on 31/07/25.
//

import Foundation

public struct Guest: Codable, Identifiable, Hashable {
    public let id: UUID
    public var name: String
    public var email: String
    public var phone: String?
    public var notes: String?

    public init(id: UUID, name: String, email: String, phone: String? = nil, notes: String? = nil) {
        self.id = id
        self.name = name
        self.email = email
        self.phone = phone
        self.notes = notes
    }
}
