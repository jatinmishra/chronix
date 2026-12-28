//
//  Place.swift
//  Chronix
//

import Foundation

public struct Place: Codable {
    public let placeId: String
    public let name: String
    public let formattedAddress: String
    public let latitude: Double
    public let longitude: Double
}

/// One search result. Coordinates come from a follow-up details request.
public struct PlaceSuggestion: Codable, Identifiable {
    public let placeId: String
    public let description: String
    public var id: String { placeId }
}
