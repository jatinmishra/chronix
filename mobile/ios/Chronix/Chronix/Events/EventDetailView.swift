//
//  EventDetailView.swift
//  Chronix
//
//  Created by Jatin on 31/07/25.
//

import SwiftUI

public struct EventDetailView: View {
    @Environment(\.dismiss) private var dismiss
    
    @StateObject private var viewModel: EventDetailViewModel

    public init(event: EventEntity) {
        // The initializer is now simpler, without the escaping closure.
        _viewModel = StateObject(wrappedValue: EventDetailViewModel(event: event))
    }

    public var body: some View {
        Form {
            Section(header: Text("Event Details")) {
                LabeledContent("Name", value: viewModel.event.name ?? "N/A")
                LabeledContent("Starts", value: viewModel.event.startDateTime?.formatted(date: .abbreviated, time: .shortened) ?? "N/A")
                LabeledContent("Ends", value: viewModel.event.endDateTime?.formatted(date: .abbreviated, time: .shortened) ?? "N/A")
            }
            
            if let notes = viewModel.event.notes, !notes.isEmpty {
                Section(header: Text("Notes")) {
                    Text(notes)
                }
            }
            
            Section(header: Text("Guests")) {
                let guests = viewModel.event.guests as? Set<GuestEntity> ?? []
                let sortedGuests = guests.sorted {
                    ($0.name ?? "") < ($1.name ?? "")
                }

                if sortedGuests.isEmpty {
                    Text("No guests have been added yet.")
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(sortedGuests) { guest in
                        Text(guest.name ?? "Unknown Guest")
                    }
                }
            }
        }
        .navigationTitle("Event Details")
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                HStack {
                    Button {
                        viewModel.showingEditSheet = true
                    } label: {
                        Image(systemName: "pencil")
                    }
                    
                    Button(role: .destructive) {
                        viewModel.deleteEvent()
                    } label: {
                        if viewModel.isLoading {
                            ProgressView()
                        } else {
                            Image(systemName: "trash")
                        }
                    }
                    .disabled(viewModel.isLoading)
                }
            }
        }
        .sheet(isPresented: $viewModel.showingEditSheet) {
            EventEditView(event: viewModel.event)
        }
        .alert("Error", isPresented: .constant(viewModel.errorMessage != nil), actions: {
            Button("OK") { viewModel.errorMessage = nil }
        }, message: {
            Text(viewModel.errorMessage ?? "")
        })
        // Listen for the signal from the ViewModel and dismiss the view.
        .onReceive(viewModel.onDeletionSuccess) {
            dismiss()
        }
    }
}
