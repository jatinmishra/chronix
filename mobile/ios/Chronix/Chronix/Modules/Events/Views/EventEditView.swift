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
        ZStack {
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
                                await viewModel.saveChanges()
                            }
                        }
                    }
                }
                .disabled(viewModel.didSaveSuccessfully)
                .alert("Error", isPresented: .constant(viewModel.errorMessage != nil), actions: {
                    Button("OK") { viewModel.errorMessage = nil }
                }, message: {
                    Text(viewModel.errorMessage ?? "")
                })
                .onAppear {
                    viewModel.loadAllGuests(from: viewContext)
                }
            }
            if viewModel.didSaveSuccessfully {
                Color.white.opacity(0.9).edgesIgnoringSafeArea(.all)
                LottieView(name: "success", onAnimationFinished: {
                    // Dismiss the sheet after the animation completes.
                    dismiss()
                })
                .frame(width: 200, height: 200)
            }
        }
    }
}
