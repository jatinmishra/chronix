//
//  MainView.swift
//  Chronix
//
//  Created by Jatin on 31/07/25.
//

import SwiftUI

struct MainView: View {
    @StateObject private var authState = AuthenticationState()
    
    var body: some View {
        if authState.isAuthenticated {
            AppTabView()
                .environmentObject(authState)
        } else {
            LoginView(onLoginSuccess: {
                authState.isAuthenticated = true
            })
        }
    }
}

struct AppTabView: View {
    @EnvironmentObject var authState: AuthenticationState
    
    var body: some View {
        TabView {
            EventsListView()
                .tabItem {
                    Label("Events", systemImage: "calendar")
                }
            
            GuestsListView()
                .tabItem {
                    Label("Guests", systemImage: "person.2.fill")
                }
            
            // Placeholder for Settings
            SettingsView(onLogout: authState.logout)
                .tabItem {
                    Label("Settings", systemImage: "gear")
                }
        }
    }
}

// A simple observable object to manage the global authentication state
@MainActor
class AuthenticationState: ObservableObject {
    @Published var isAuthenticated: Bool
    
    private let keychainService: KeychainService
    
    init(keychainService: KeychainService = .shared) {
        self.keychainService = keychainService
        self.isAuthenticated = keychainService.getToken() != nil
    }
    
    func logout() {
        keychainService.deleteToken()
        isAuthenticated = false
    }
}
