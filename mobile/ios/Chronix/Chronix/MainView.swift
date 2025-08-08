//
//  MainView.swift
//  Chronix
//
//  Created by Jatin on 31/07/25.
//

import SwiftUI

struct MainView: View {
    @StateObject private var authState = AuthenticationState()
    @State private var isShowingSplash = true
    let dataRepository: DataRepository

    var body: some View {
        ZStack {
            if isShowingSplash {
                SplashScreenView()
            } else if authState.isAuthenticated {
                // User is logged in, show the main tab view
                AppTabView(dataRepository: dataRepository)
                                .environmentObject(authState)
            } else {
                // User is not logged in, show the login view
                LoginView(onLoginSuccess: {
                    authState.isAuthenticated = true
                })
            }
        }
        .onAppear {
            // Show the splash screen for 2 seconds, then proceed
            DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) {
                withAnimation {
                    isShowingSplash = false
                }
            }
        }
    }
}

struct AppTabView: View {
    @EnvironmentObject var authState: AuthenticationState
    let dataRepository: DataRepository
    
    var body: some View {
        TabView {
            EventsListView(dataRepository: dataRepository)
                .tabItem {
                    Label("Events", systemImage: "calendar")
                }
            
            GuestsListView(dataRepository: dataRepository)
                .tabItem {
                    Label("Guests", systemImage: "person.2.fill")
                }
            
            SettingsView(dataRepository: dataRepository, onLogout: authState.logout)
                .tabItem {
                    Label("Settings", systemImage: "gear")
                }
        }
    }
}

@MainActor
class AuthenticationState: ObservableObject {
    @Published var isAuthenticated: Bool
    
    private let keychainService: KeychainService
    private let persistenceController: PersistenceController
    
    init(keychainService: KeychainService = .shared, persistenceController: PersistenceController = .shared) {
        self.keychainService = keychainService
        self.persistenceController = persistenceController
        self.isAuthenticated = keychainService.getToken() != nil
    }
    
    func logout() {
        persistenceController.deleteAllData()
        keychainService.deleteToken()
        isAuthenticated = false
    }
}
