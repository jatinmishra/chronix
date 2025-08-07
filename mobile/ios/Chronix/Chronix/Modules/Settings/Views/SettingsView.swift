//
//  SettingsView.swift
//  Chronix
//
//  Created by Jatin on 31/07/25.
//

import SwiftUI

public struct SettingsView: View {
    @StateObject private var viewModel: SettingsViewModel
    
    // This will be passed from the MainView to handle the logout action
    let onLogout: () -> Void
    
    public init(dataRepository: DataRepository, onLogout: @escaping () -> Void) {
        self.onLogout = onLogout
        _viewModel = StateObject(wrappedValue: SettingsViewModel(dataRepository: dataRepository))
    }
    
    public var body: some View {
        NavigationView {
            Form {
                Section(header: Text("User Profile")) {
                    TextField("Name", text: $viewModel.userName)
                    
                    Button(action: viewModel.updateProfile) {
                        if viewModel.isLoading {
                            ProgressView()
                        } else {
                            Text("Update Profile")
                        }
                    }
                    .disabled(viewModel.isLoading)
                }
                
                Section {
                    Button(role: .destructive, action: onLogout) {
                        Text("Logout")
                    }
                }
                
                if let message = viewModel.successMessage {
                    Text(message).foregroundStyle(.green)
                }
                if let message = viewModel.errorMessage {
                    Text(message).foregroundStyle(.red)
                }
            }
            .navigationTitle("Settings")
            .onAppear(perform: viewModel.loadCurrentUser)
        }
    }
}
