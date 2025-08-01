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

    public init(guest: GuestEntity) {
        _viewModel = StateObject(wrappedValue: GuestDetailViewModel(guest: guest))
    }

    public var body: some View {
        Form {
            Section(header: Text("Contact Info")) {
                LabeledContent("Name", value: viewModel.guest.name ?? "N/A")
                LabeledContent("Email", value: viewModel.guest.email ?? "N/A")
                if let phone = viewModel.guest.phone, !phone.isEmpty {
                    LabeledContent("Phone", value: phone)
                }
            }
        }
        .navigationTitle(viewModel.guest.name ?? "Guest Details")
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                HStack {
                    Button("Edit") {
                        viewModel.showingEditSheet = true
                    }
                    
                    Button(role: .destructive) {
                        viewModel.deleteGuest()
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
            GuestEditView(guest: viewModel.guest)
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
}
