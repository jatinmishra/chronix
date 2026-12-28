//
//  GuestDTO.swift
//  Chronix
//
//  Created by Jatin on 31/07/25.
//

public struct GuestDTO: Codable {
    public var name: String
    public var email: String
    public var phone: String?
    public var notes: String?
    
    public init(name: String, email: String, phone: String?, notes: String? = nil) {
        self.name = name
        self.email = email
        self.phone = phone
        self.notes = notes
    }
}
