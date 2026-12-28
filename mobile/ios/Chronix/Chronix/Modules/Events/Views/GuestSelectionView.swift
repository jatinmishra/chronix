//
//  GuestSelectionView.swift
//  Chronix
//
//  Created by Jatin on 31/07/25.
//

import SwiftUI

struct GuestSelectionView: View {
    let allGuests: [GuestEntity]
    @Binding var selectedGuestIDs: Set<UUID>
    @State private var query = ""

    private var matches: [GuestEntity] {
        allGuests.filter { query.isEmpty || "\($0.name ?? "") \($0.email ?? "")".localizedCaseInsensitiveContains(query) }
    }

    var body: some View {
        List {
            if !chosen.isEmpty {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 14) {
                        ForEach(chosen) { guest in
                            Button { toggle(guest) } label: {
                                VStack(spacing: 4) {
                                    Avatar(name: guest.name ?? "", size: 48)
                                        .overlay(alignment: .topTrailing) {
                                            Image(systemName: "xmark.circle.fill")
                                                .foregroundStyle(.white, .secondary)
                                        }
                                    Text(guest.name?.split(separator: " ").first.map(String.init) ?? "")
                                        .font(.caption2)
                                        .foregroundStyle(.secondary)
                                }
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel("Remove \(guest.name ?? "guest")")
                            .transition(.scale.combined(with: .opacity))
                        }
                    }
                    .padding(.vertical, 4)
                }
            }
            ForEach(matches) { guest in
            let selected = guest.id.map(selectedGuestIDs.contains) ?? false
            Button {
                toggle(guest)
            } label: {
                HStack(spacing: 12) {
                    Avatar(name: guest.name ?? "", size: 36)
                    VStack(alignment: .leading) {
                        Text(guest.name ?? String(localized: "Unknown Guest")).foregroundStyle(.primary)
                        Text(guest.email ?? "").font(.caption).foregroundStyle(.secondary)
                    }
                    Spacer()
                    Image(systemName: selected ? "checkmark.circle.fill" : "circle")
                        .font(.title3)
                        .foregroundStyle(selected ? Color.accentColor : Color.secondary)
                        .contentTransition(.symbolEffect(.replace))
                }
            }
            .accessibilityAddTraits(selected ? .isSelected : [])
            }
        }
        .haptic(.selection, trigger: selectedGuestIDs)
        .searchable(text: $query, prompt: "Find a guest")
        .overlay {
            if allGuests.isEmpty {
                ContentUnavailableView("No guests yet", systemImage: "person.2", description: Text("Add people in the Guests tab first."))
            }
        }
        .navigationTitle("Invite guests")
        .navigationBarTitleDisplayMode(.inline)
    }

    private var chosen: [GuestEntity] {
        allGuests.filter { $0.id.map(selectedGuestIDs.contains) ?? false }
    }

    private func toggle(_ guest: GuestEntity) {
        guard let id = guest.id else { return }
        withAnimation(Motion.snappy) {
            if selectedGuestIDs.remove(id) == nil {
                selectedGuestIDs.insert(id)
            }
        }
    }
}
