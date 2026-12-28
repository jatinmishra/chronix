//
//  SettingsViewModel.swift
//  Chronix
//
//  Created by Jatin on 31/07/25.
//

import Foundation
import Combine

@MainActor
public final class SettingsViewModel: ObservableObject {
    @Published var userName: String = ""
    @Published var userEmail: String = ""
    @Published var isLoading = false
    @Published var successMessage: String?
    @Published var errorMessage: String?
    @Published var isSyncing = false
    
    private let dataRepository: DataRepository
    
    public init(dataRepository: DataRepository) {
        self.dataRepository = dataRepository
    }
    
    public convenience init() {
        self.init(dataRepository: ChronixDataRepository())
    }
    
    func loadCurrentUser() {
        Task {
            do {
                let user = try await dataRepository.fetchCurrentUser()
                self.userName = user.name
                self.userEmail = user.email
            } catch {
                self.errorMessage = String(localized: "Failed to load profile.")
            }
        }
    }
    
    func sync() async {
        isSyncing = true
        errorMessage = nil
        do {
            try await dataRepository.refreshGuests()
            try await dataRepository.refreshEvents()
            UserDefaults.standard.set(Date().timeIntervalSince1970, forKey: PreferenceKey.lastSynced)
        } catch {
            errorMessage = String(localized: "Could not reach the server.")
        }
        isSyncing = false
    }
    
    func updateProfile() {
        isLoading = true
        successMessage = nil
        errorMessage = nil
        
        Task {
            do {
                let userDetails = UpdateUserDTO(name: userName)
                let updatedUser = try await dataRepository.updateCurrentUser(with: userDetails)
                self.userName = updatedUser.name
                self.successMessage = String(localized: "Profile updated successfully!")
            } catch {
                self.errorMessage = String(localized: "Failed to update profile.")
            }
            isLoading = false
        }
    }
}
