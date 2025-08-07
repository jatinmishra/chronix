//
//  EventEditView.swift
//  Chronix
//
//  Created by Jatin on 31/07/25.
//

import SwiftUI

public struct EventEditView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.managedObjectContext) private var viewContext
    
    @StateObject private var viewModel: EventEditViewModel
    
    // The initializer is simple and does not access viewContext.
    public init(event: EventEntity? = nil) {
        _viewModel = StateObject(wrappedValue: EventEditViewModel(event: event))
    }
    
    public var body: some View {
        NavigationView {
            Form {
                Section(header: Text("Event Info")) {
                    TextField("Event Name", text: $viewModel.eventName)
                    DatePicker("Starts", selection: $viewModel.startDate)
                    DatePicker("Ends", selection: $viewModel.endDate)
                }
                
                Section(header: Text("Guests")) {
                    NavigationLink(destination: GuestSelectionView(allGuests: viewModel.allGuests, selectedGuestIDs: $viewModel.selectedGuestIDs)) {
                        HStack {
                            Text("Select Guests")
                            Spacer()
                            Text("\(viewModel.selectedGuestIDs.count) selected")
                                .foregroundColor(.secondary)
                        }
                    }
                }
                
                Section(header: Text("Notes")) {
                    TextEditor(text: $viewModel.notes)
                        .frame(height: 100)
                }
            }
            .navigationTitle(viewModel.navigationTitle)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        Task {
                            if await viewModel.saveChanges() {
                                dismiss()
                            }
                        }
                    }
                }
            }
            .overlay {
                if viewModel.isLoading {
                    ProgressView("Saving...").tint(.primary)
                }
            }
            .alert("Error", isPresented: .constant(viewModel.errorMessage != nil), actions: {
                Button("OK") { viewModel.errorMessage = nil }
            }, message: {
                Text(viewModel.errorMessage ?? "")
            })
            .onAppear {
                // We pass the view's context to the ViewModel here,
                // after the view has been properly initialized.
                viewModel.loadAllGuests(from: viewContext)
            }
        }
    }
}
