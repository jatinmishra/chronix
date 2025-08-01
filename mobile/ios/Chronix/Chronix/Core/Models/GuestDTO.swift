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
    
    public init(name: String, email: String, phone: String?) {
        self.name = name
        self.email = email
        self.phone = phone
    }
}
