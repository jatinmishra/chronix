//
//  PlaceSearchView.swift
//  Chronix
//

import SwiftUI

/// Venue search. It runs when submitted, not on every keystroke, because the
/// map service behind the backend does not allow search-as-you-type.
struct PlaceSearchView: View {
    let search: (String) async throws -> [PlaceSuggestion]
    let onSelect: (String) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var query = ""
    @State private var results: [PlaceSuggestion]?
    @State private var isSearching = false
    @State private var errorMessage: String?
    @State private var searchPresented = true

    var body: some View {
        NavigationStack {
            List(results ?? []) { suggestion in
                Button {
                    onSelect(suggestion.placeId)
                    dismiss()
                } label: {
                    // The description reads "Name, street, city, …".
                    let parts = suggestion.description.split(separator: ",", maxSplits: 1).map(String.init)
                    HStack(spacing: 12) {
                        Image(systemName: "mappin.circle.fill")
                            .font(.title2)
                            .foregroundStyle(Color.accentColor)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(parts.first ?? suggestion.description)
                                .font(.headline)
                                .foregroundStyle(.primary)
                            if parts.count > 1 {
                                Text(parts[1].trimmingCharacters(in: .whitespaces))
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                    .lineLimit(2)
                            }
                        }
                    }
                }
            }
            .overlay {
                if isSearching {
                    ProgressView()
                } else if let errorMessage {
                    ContentUnavailableView("Search failed", systemImage: "wifi.exclamationmark", description: Text(errorMessage))
                } else if results == nil {
                    ContentUnavailableView("Find a venue", systemImage: "map", description: Text("Type at least 3 characters, then press Search."))
                } else if results?.isEmpty == true {
                    ContentUnavailableView.search(text: query)
                }
            }
            .searchable(text: $query, isPresented: $searchPresented, placement: .navigationBarDrawer(displayMode: .always), prompt: "Venue or address")
            .onSubmit(of: .search) { Task { await run() } }
            .navigationTitle("Location")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button { dismiss() } label: { Image(systemName: "xmark") }
                        .accessibilityLabel("Cancel")
                }
            }
        }
    }

    private func run() async {
        let text = query.trimmingCharacters(in: .whitespaces)
        guard text.count >= 3, !isSearching else { return }
        isSearching = true
        errorMessage = nil
        do {
            results = try await search(text)
        } catch {
            results = nil
            errorMessage = (error as? APIError)?.reason ?? String(localized: "Could not reach the server.")
        }
        isSearching = false
    }
}
