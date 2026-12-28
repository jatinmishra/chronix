//
//  GuestDetailView.swift
//  Chronix
//
//  Created by Jatin on 31/07/25.
//

import SwiftUI

public struct GuestDetailView: View {
    @Environment(\.dismiss) private var dismiss
    @StateObject private var viewModel: GuestDetailViewModel
    @ObservedObject private var guest: GuestEntity
    @State private var confirmingDelete = false

    public init(guest: GuestEntity) {
        _viewModel = StateObject(wrappedValue: GuestDetailViewModel(guest: guest))
        self.guest = guest
    }

    private var invitations: [EventEntity] {
        (guest.events as? Set<EventEntity> ?? []).sorted { $0.start > $1.start }
    }

    public var body: some View {
        List {
            Section {
                VStack(spacing: 10) {
                    Avatar(name: guest.name ?? "", size: 88)
                    Text(guest.name ?? "Guest").font(.title2.bold())
                    Text("Events invited to: \(invitations.count)")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity)
                .listRowBackground(Color.clear)
                .entrance(0)
            }

            Section("Contact") {
                if let email = guest.email, !email.isEmpty {
                    contact(email, icon: "envelope", url: URL(string: "mailto:\(email)"))
                }
                if let phone = guest.phone, !phone.isEmpty {
                    contact(phone, icon: "phone", url: URL(string: "tel:\(phone.filter { !$0.isWhitespace })"))
                }
            }

            if let notes = guest.notes, !notes.isEmpty {
                Section("Notes") { Text(notes) }
            }

            Section("Invited to") {
                if invitations.isEmpty {
                    Text("No events yet").foregroundStyle(.secondary)
                }
                ForEach(invitations) { event in
                    VStack(alignment: .leading) {
                        Text(event.title)
                        Text(event.start.display(date: .abbreviated, time: .shortened))
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
            }

            Section {
                Button(role: .destructive) {
                    confirmingDelete = true
                } label: {
                    if viewModel.isLoading { ProgressView() } else { Text("Delete guest") }
                }
                .frame(maxWidth: .infinity)
                .disabled(viewModel.isLoading)
            }
        }
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Button("Edit") { viewModel.showingEditSheet = true }
            }
        }
        .sheet(isPresented: $viewModel.showingEditSheet) {
            GuestEditView(guest: viewModel.guest)
        }
        .confirmationDialog("Delete this guest?", isPresented: $confirmingDelete, titleVisibility: .visible) {
            Button("Delete guest", role: .destructive) { viewModel.deleteGuest() }
        } message: {
            Text("They will be removed from every event.")
        }
        .onReceive(viewModel.onDeletionSuccess) {
            dismiss()
        }
        .alert("Error", isPresented: .constant(viewModel.errorMessage != nil), actions: {
            Button("OK") { viewModel.errorMessage = nil }
        }, message: {
            Text(viewModel.errorMessage ?? "")
        })
    }

    @ViewBuilder private func contact(_ text: String, icon: String, url: URL?) -> some View {
        if let url {
            Link(destination: url) { Label(text, systemImage: icon) }
        } else {
            Label(text, systemImage: icon)
        }
    }
}
