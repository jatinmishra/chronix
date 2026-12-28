//
//  PlaceSearchResultDTO.swift
//  vapor-be
//
//  Created by Jatin on 06/10/25.
//

import Vapor

// MARK: - API Response DTOs
// These are the clean, simplified structs our API will return to the client.
// This section remains unchanged to ensure a consistent API for our clients.

/// Represents a single search result from the places search endpoint.
struct PlaceSearchResultDTO: Content {
    /// A unique identifier combining OSM type and ID (e.g., "N12345", "W67890").
    let placeId: String
    let description: String
}

/// Represents the detailed information for a specific place.
struct PlaceDetailsResultDTO: Content {
    let placeId: String
    let name: String
    let formattedAddress: String
    let latitude: Double
    let longitude: Double
}


// MARK: - OpenStreetMap Nominatim Raw Decodable Structs
// These structs are used internally to decode the raw response from the Nominatim API.

/// Represents a single search result from Nominatim's /search endpoint.
struct NominatimSearchResult: Codable, Sendable {
    let osm_type: String
    let osm_id: Int
    let display_name: String
}

/// Represents a single result from Nominatim's /lookup endpoint.
struct NominatimLookupResult: Codable, Sendable {
    let osm_type: String
    let osm_id: Int
    let display_name: String
    let lat: String // Nominatim returns lat/lon as strings
    let lon: String
    
    var name: String {
        // A simple way to get a shorter name from the full display name.
        return display_name.components(separatedBy: ",")[0]
    }
}


