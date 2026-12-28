//
//  LoginViewModel.swift
//  Chronix
//
//  Created by Jatin on 31/07/25.
//

import Foundation
import Combine

@MainActor
final class LoginViewModel: ObservableObject {
    @Published var name = ""
    @Published var email = ""
    @Published var isSigningUp = false
    @Published var password = ""
    @Published var errorMessage: String?
    @Published var isLoading = false
    
    // Dependencies
    private let apiClient: APIClient
    private let keychainService: KeychainService
    
    // Callback to notify the app of successful login
    private let onLoginSuccess: () -> Void
    
    init(apiClient: APIClient = ChronixAPIClient(),
         keychainService: KeychainService = .shared,
         onLoginSuccess: @escaping () -> Void) {
        self.apiClient = apiClient
        self.keychainService = keychainService
        self.onLoginSuccess = onLoginSuccess
    }
    
    func login() {
        isLoading = true
        errorMessage = nil
        
        Task {
            do {
                if isSigningUp {
                    try await apiClient.signup(name: name, email: email, password: password)
                    // The account exists now, so a failed login below should not try to create it again.
                    isSigningUp = false
                }
                let tokenDTO = try await apiClient.login(email: email, password: password)
                keychainService.saveToken(tokenDTO.token)
                
                // Switch back to the main thread to call the completion handler
                onLoginSuccess()
                
            } catch {
                errorMessage = (error as? APIError)?.reason ?? String(localized: "An unknown error occurred.")
            }
            isLoading = false
        }
    }
}
