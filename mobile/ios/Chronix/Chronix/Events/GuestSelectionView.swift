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

    var body: some View {
        List(allGuests) { guest in
            Button(action: {
                toggleSelection(for: guest)
            }) {
                HStack {
                    Text(guest.name ?? "Unknown Guest")
                    Spacer()
                    if isSelected(guest: guest) {
                        Image(systemName: "checkmark")
                            .foregroundColor(.accentColor)
                    }
                }
            }
            .foregroundColor(.primary)
        }
        .navigationTitle("Select Guests")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func isSelected(guest: GuestEntity) -> Bool {
        guard let guestID = guest.id else { return false }
        return selectedGuestIDs.contains(guestID)
    }

    private func toggleSelection(for guest: GuestEntity) {
        guard let guestID = guest.id else { return }
        if selectedGuestIDs.contains(guestID) {
            selectedGuestIDs.remove(guestID)
        } else {
            selectedGuestIDs.insert(guestID)
        }
    }
}
