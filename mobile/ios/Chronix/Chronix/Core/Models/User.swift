//
//  User.swift
//  Chronix
//
//  Created by Jatin on 31/07/25.
//

import Foundation

public struct User: Codable, Identifiable {
    public let id: UUID
    public var name: String
    public var email: String
}
