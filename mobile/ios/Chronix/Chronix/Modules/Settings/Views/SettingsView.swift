//
//  SettingsView.swift
//  Chronix
//
//  Created by Jatin on 31/07/25.
//

import SwiftUI
import UIKit
import UserNotifications

public struct SettingsView: View {
    @StateObject private var viewModel: SettingsViewModel
    @State private var confirmingLogout = false
    @State private var notificationsDenied = false
    @State private var graphQLUnavailable = false

    @AppStorage(PreferenceKey.appearance) private var appearance = Appearance.system
    @AppStorage(PreferenceKey.timeZone) private var timeZone = ""
    @AppStorage(PreferenceKey.weekStart) private var weekStart = 0
    @AppStorage(PreferenceKey.defaultDuration) private var defaultDuration = 60
    @AppStorage(PreferenceKey.eventsStartOnCalendar) private var startOnCalendar = false
    @AppStorage(PreferenceKey.hapticsOff) private var hapticsOff = false
    @AppStorage(PreferenceKey.remindersOn) private var remindersOn = false
    @AppStorage(PreferenceKey.reminderMinutes) private var reminderMinutes = 30
    @AppStorage(PreferenceKey.lastSynced) private var lastSynced = 0.0
    @AppStorage(PreferenceKey.apiProtocol) private var apiProtocol = APIProtocol.rest

    @Environment(\.openURL) private var openURL
    @Environment(\.scenePhase) private var scenePhase

    // This will be passed from the MainView to handle the logout action
    let onLogout: () -> Void

    public init(dataRepository: DataRepository, onLogout: @escaping () -> Void) {
        self.onLogout = onLogout
        _viewModel = StateObject(wrappedValue: SettingsViewModel(dataRepository: dataRepository))
    }

    /// Switches to GraphQL only after the server has answered over it.
    private var protocolChoice: Binding<APIProtocol> {
        Binding(get: { apiProtocol }) { choice in
            graphQLUnavailable = false
            guard choice == .graphql else {
                apiProtocol = choice
                return
            }
            Task {
                if await ChronixAPIClient().isGraphQLAvailable() {
                    withAnimation(Motion.snappy) { apiProtocol = .graphql }
                } else {
                    graphQLUnavailable = true
                }
            }
        }
    }

    private var language: String {
        let code = Bundle.main.preferredLocalizations.first ?? "en"
        return Locale(identifier: code).localizedString(forLanguageCode: code)?.localizedCapitalized ?? code
    }

    private var version: String {
        let info = Bundle.main.infoDictionary
        return "\(info?["CFBundleShortVersionString"] as? String ?? "1.0") (\(info?["CFBundleVersion"] as? String ?? "1"))"
    }

    public var body: some View {
        NavigationStack {
            Form {
                Section {
                    NavigationLink {
                        ProfileView(viewModel: viewModel)
                    } label: {
                        HStack(spacing: 14) {
                            Avatar(name: viewModel.userName, size: 60)
                            VStack(alignment: .leading) {
                                Text(viewModel.userName).font(.title3.weight(.semibold))
                                Text(viewModel.userEmail).font(.subheadline).foregroundStyle(.secondary)
                            }
                        }
                        .padding(.vertical, 4)
                    }
                }

                Section("Appearance") {
                    VStack(alignment: .leading, spacing: 10) {
                        row("Theme", "circle.lefthalf.filled")
                        SlidingPicker(options: Appearance.allCases, selection: $appearance) { $0.title }
                    }
                    .padding(.vertical, 4)
                }

                Section {
                    Button {
                        if let url = URL(string: UIApplication.openSettingsURLString) { openURL(url) }
                    } label: {
                        LabeledContent {
                            Text(language)
                        } label: {
                            row("Language", "globe")
                        }
                    }
                    .foregroundStyle(.primary)

                    NavigationLink {
                        TimeZoneList(selection: $timeZone)
                    } label: {
                        LabeledContent {
                            Text(timeZone.isEmpty ? String(localized: "Automatic") : timeZone.replacingOccurrences(of: "_", with: " "))
                        } label: {
                            row("Time zone", "clock")
                        }
                    }

                    Picker(selection: $weekStart) {
                        Text("Automatic").tag(0)
                        Text("Sunday").tag(1)
                        Text("Monday").tag(2)
                        Text("Saturday").tag(7)
                    } label: {
                        row("Week starts on", "calendar")
                    }
                } header: {
                    Text("Language & region")
                } footer: {
                    Text("Language opens the iOS Settings app. Event times are shown in the chosen time zone.")
                }

                Section("Events") {
                    Picker(selection: $defaultDuration) {
                        Text("30 min").tag(30)
                        Text("1 hr").tag(60)
                        Text("2 hr").tag(120)
                        Text("3 hr").tag(180)
                    } label: {
                        row("Default length", "hourglass")
                    }
                    Toggle(isOn: $startOnCalendar) { row("Open on calendar", "calendar.day.timeline.left") }
                }

                Section {
                    Toggle(isOn: $remindersOn) { row("Event reminders", "bell") }
                    if remindersOn {
                        Picker(selection: $reminderMinutes) {
                            Text("At start time").tag(0)
                            Text("10 minutes before").tag(10)
                            Text("30 minutes before").tag(30)
                            Text("1 hour before").tag(60)
                            Text("1 day before").tag(1440)
                        } label: {
                            row("Remind me", "alarm")
                        }
                    }
                } header: {
                    Text("Notifications")
                } footer: {
                    if notificationsDenied {
                        Text("Notifications are turned off for Chronix. Allow them in the iOS Settings app.")
                            .foregroundStyle(.red)
                    }
                }

                Section("General") {
                    Toggle(isOn: Binding(get: { !hapticsOff }, set: { hapticsOff = !$0 })) {
                        row("Haptic feedback", "hand.tap")
                    }
                }

                Section {
                    VStack(alignment: .leading, spacing: 10) {
                        row("API protocol", "network")
                        SlidingPicker(options: APIProtocol.allCases, selection: protocolChoice) { $0.title }
                    }
                    .padding(.vertical, 4)
                } header: {
                    Text("Connection")
                } footer: {
                    if graphQLUnavailable {
                        Text("This server does not offer GraphQL.").foregroundStyle(.red)
                    } else {
                        Text("How this app talks to the server. Both do the same things.")
                    }
                }

                Section {
                    Button {
                        Task { await viewModel.sync() }
                    } label: {
                        LabeledContent {
                            if viewModel.isSyncing {
                                ProgressView()
                            } else if lastSynced > 0 {
                                Text(Date(timeIntervalSince1970: lastSynced).display(date: .abbreviated, time: .shortened))
                            }
                        } label: {
                            row("Sync now", "arrow.triangle.2.circlepath")
                        }
                    }
                    .foregroundStyle(.primary)
                    .disabled(viewModel.isSyncing)
                    LabeledContent {
                        Text(version)
                    } label: {
                        row("Version", "info.circle")
                    }
                } header: {
                    Text("Data & about")
                } footer: {
                    if let message = viewModel.errorMessage {
                        Text(message).foregroundStyle(.red)
                    }
                }

                Section {
                    Button("Log out", role: .destructive) { confirmingLogout = true }
                        .frame(maxWidth: .infinity)
                }
            }
            .animation(Motion.gentle, value: remindersOn)
            .navigationTitle("Settings")
            .confirmationDialog("Log out of Chronix?", isPresented: $confirmingLogout, titleVisibility: .visible) {
                Button("Log out", role: .destructive, action: onLogout)
            }
            .onAppear {
                viewModel.loadCurrentUser()
                checkPermission()
            }
            .onChange(of: scenePhase) { _, phase in
                if phase == .active { checkPermission() }
            }
            .onChange(of: remindersOn) { _, on in
                Task {
                    if on, await !Reminders.shared.requestPermission() {
                        remindersOn = false
                        notificationsDenied = true
                    }
                    Reminders.shared.reschedule()
                }
            }
            .onChange(of: reminderMinutes) { _, _ in Reminders.shared.reschedule() }
        }
    }

    private func checkPermission() {
        Task {
            let status = await UNUserNotificationCenter.current().notificationSettings().authorizationStatus
            notificationsDenied = status == .denied
            if status == .denied { remindersOn = false }
        }
    }

    private func row(_ title: LocalizedStringKey, _ icon: String) -> some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.footnote.weight(.semibold))
                .foregroundStyle(.white)
                .frame(width: 28, height: 28)
                .background(Color.accentColor, in: RoundedRectangle(cornerRadius: 7, style: .continuous))
                .accessibilityHidden(true)
            Text(title)
        }
    }
}

private struct ProfileView: View {
    @ObservedObject var viewModel: SettingsViewModel

    var body: some View {
        Form {
            Section {
                TextField("Display name", text: $viewModel.userName)
                LabeledContent("Email", value: viewModel.userEmail)
                Button(action: viewModel.updateProfile) {
                    if viewModel.isLoading {
                        ProgressView()
                    } else {
                        Text("Save name")
                    }
                }
                .disabled(viewModel.isLoading || viewModel.userName.isEmpty)
            } footer: {
                if let message = viewModel.successMessage {
                    Text(message).foregroundStyle(.green)
                }
                if let message = viewModel.errorMessage {
                    Text(message).foregroundStyle(.red)
                }
            }
        }
        .navigationTitle("Profile")
        .navigationBarTitleDisplayMode(.inline)
        .onDisappear { viewModel.successMessage = nil }
    }
}

private struct TimeZoneList: View {
    @Binding var selection: String
    @Environment(\.dismiss) private var dismiss
    @State private var query = ""

    private var zones: [String] {
        TimeZone.knownTimeZoneIdentifiers.filter {
            query.isEmpty || $0.replacingOccurrences(of: "_", with: " ").localizedCaseInsensitiveContains(query)
        }
    }

    var body: some View {
        List {
            if query.isEmpty {
                option("", title: String(localized: "Automatic"))
            }
            ForEach(zones, id: \.self) { zone in
                option(zone, title: zone.replacingOccurrences(of: "_", with: " "))
            }
        }
        .searchable(text: $query, placement: .navigationBarDrawer(displayMode: .always), prompt: "City or region")
        .navigationTitle("Time zone")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func option(_ identifier: String, title: String) -> some View {
        Button {
            selection = identifier
            dismiss()
        } label: {
            HStack {
                VStack(alignment: .leading) {
                    Text(title).foregroundStyle(.primary)
                    Text(Preferences.timeZone(for: identifier).localizedName(for: .standard, locale: .current) ?? "")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                if selection == identifier {
                    Image(systemName: "checkmark").foregroundStyle(Color.accentColor)
                }
            }
        }
    }
}

private extension APIProtocol {
    /// Protocol names are the same in every language.
    var title: LocalizedStringKey {
        switch self {
        case .rest: return "REST"
        case .graphql: return "GraphQL"
        }
    }
}
