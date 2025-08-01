//
//  GuestEditView.swift
//  Chronix
//
//  Created by Jatin on 31/07/25.
//

import SwiftUI

public struct GuestEditView: View {
    @Environment(\.dismiss) private var dismiss
    @StateObject private var viewModel: GuestEditViewModel
    
    public init(guest: GuestEntity?) {
        _viewModel = StateObject(wrappedValue: GuestEditViewModel(guest: guest))
    }
    
    public var body: some View {
        NavigationView {
            Form {
                Section(header: Text("Guest Info")) {
                    TextField("Full Name", text: $viewModel.guestName)
                    TextField("Email", text: $viewModel.email)
                        .keyboardType(.emailAddress)
                    TextField("Phone (Optional)", text: $viewModel.phone)
                        .keyboardType(.phonePad)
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
        }
    }
}
