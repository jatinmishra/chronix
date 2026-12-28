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

    @AppStorage(PreferenceKey.appearance) private var appearance = Appearance.system
    @AppStorage(PreferenceKey.timeZone) private var timeZone = ""
    @AppStorage(PreferenceKey.weekStart) private var weekStart = 0
    @Environment(\.scenePhase) private var scenePhase

    private var calendar: Calendar {
        var calendar = Calendar.autoupdatingCurrent
        calendar.timeZone = Preferences.timeZone(for: timeZone)
        if weekStart > 0 { calendar.firstWeekday = weekStart }
        return calendar
    }

    var body: some View {
        ZStack {
            if isShowingSplash {
                SplashScreenView()
                    .transition(.opacity.combined(with: .scale(scale: 1.08)))
            } else if authState.isAuthenticated {
                // User is logged in, show the main tab view
                AppTabView(dataRepository: dataRepository)
                    .environmentObject(authState)
                    .transition(.opacity.combined(with: .scale(scale: 0.96)))
            } else {
                // User is not logged in, show the login view
                LoginView(onLoginSuccess: {
                    authState.isAuthenticated = true
                })
                .transition(.opacity.combined(with: .move(edge: .bottom)))
            }
        }
        .animation(Motion.gentle, value: isShowingSplash)
        .animation(Motion.gentle, value: authState.isAuthenticated)
        .environment(\.timeZone, Preferences.timeZone(for: timeZone))
        .environment(\.calendar, calendar)
        .onAppear { appearance.apply() }
        .onChange(of: appearance) { _, new in new.apply() }
        .onChange(of: timeZone) { _, _ in Reminders.shared.reschedule() }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { Reminders.shared.reschedule() }
        }
        // Keep reminders in step with events as they are added, moved or removed.
        .onReceive(NotificationCenter.default
            .publisher(for: .NSManagedObjectContextObjectsDidChange, object: PersistenceController.shared.container.viewContext)
            .debounce(for: .seconds(1), scheduler: RunLoop.main)) { _ in
            Reminders.shared.reschedule()
        }
        .onReceive(NotificationCenter.default.publisher(for: .sessionExpired).receive(on: RunLoop.main)) { _ in
            authState.logout()
        }
        .onAppear {
            // Show the splash screen for 2 seconds, then proceed
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.4) {
                isShowingSplash = false
            }
        }
    }
}

struct AppTabView: View {
    @EnvironmentObject var authState: AuthenticationState
    let dataRepository: DataRepository

    private enum Tab { case events, guests, settings }
    @State private var tab = Tab.events
    @AppStorage(PreferenceKey.timeZone) private var timeZone = ""
    @AppStorage(PreferenceKey.weekStart) private var weekStart = 0

    var body: some View {
        TabView(selection: $tab) {
            EventsListView(dataRepository: dataRepository)
                // Rebuilt when date settings change, so every time is redrawn.
                .id("\(timeZone)-\(weekStart)")
                .tag(Tab.events)
                .tabItem {
                    Label("Events", systemImage: "calendar")
                }
            
            GuestsListView(dataRepository: dataRepository)
                .id(timeZone)
                .tag(Tab.guests)
                .tabItem {
                    Label("Guests", systemImage: "person.2.fill")
                }
            
            SettingsView(dataRepository: dataRepository, onLogout: authState.logout)
                .tag(Tab.settings)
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
        Reminders.shared.cancelAll()
        WatchSync.shared.push()
        keychainService.deleteToken()
        isAuthenticated = false
    }
}
