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
    @Published var email = ""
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
                let loginRequest = LoginRequestDTO(email: email, password: password)
                let request = try (apiClient as! ChronixAPIClient).request(for: .login, method: .POST, body: loginRequest)
                
                let tokenDTO: TokenDTO = try await apiClient.execute(request)
                keychainService.saveToken(tokenDTO.token)
                
                // Switch back to the main thread to call the completion handler
                onLoginSuccess()
                
            } catch {
                errorMessage = (error as? APIError)?.reason ?? "An unknown error occurred."
            }
            isLoading = false
        }
    }
}

// DTO for login request body
private struct LoginRequestDTO: Encodable {
    let email: String
    let password: String
}
