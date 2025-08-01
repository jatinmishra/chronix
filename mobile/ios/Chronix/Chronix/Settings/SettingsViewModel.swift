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
    @Published var isLoading = false
    @Published var successMessage: String?
    @Published var errorMessage: String?
    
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
            } catch {
                self.errorMessage = "Failed to load profile."
            }
        }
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
                self.successMessage = "Profile updated successfully!"
            } catch {
                self.errorMessage = "Failed to update profile."
            }
            isLoading = false
        }
    }
}
