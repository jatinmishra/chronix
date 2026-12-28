//
//  Preferences.swift
//  Chronix
//
//  Choices stored on this device.
//

import SwiftUI
import UIKit

enum PreferenceKey {
    static let appearance = "appearance"
    static let timeZone = "timeZone"
    static let weekStart = "weekStart"
    static let defaultDuration = "defaultDuration"
    static let eventsStartOnCalendar = "eventsStartOnCalendar"
    static let hapticsOff = "hapticsOff"
    static let remindersOn = "remindersOn"
    static let reminderMinutes = "reminderMinutes"
    static let lastSynced = "lastSynced"
    static let apiProtocol = "apiProtocol"
}

enum Appearance: String, CaseIterable {
    case system, light, dark

    var title: LocalizedStringKey {
        switch self {
        case .system: return "System"
        case .light: return "Light"
        case .dark: return "Dark"
        }
    }

    /// Applied to the windows, so open sheets change too.
    @MainActor func apply() {
        let style: UIUserInterfaceStyle = self == .system ? .unspecified : self == .light ? .light : .dark
        for case let scene as UIWindowScene in UIApplication.shared.connectedScenes {
            scene.windows.forEach { $0.overrideUserInterfaceStyle = style }
        }
    }
}

enum Preferences {
    private static var defaults: UserDefaults { .standard }

    /// An empty identifier means "follow the device".
    static func timeZone(for identifier: String) -> TimeZone {
        TimeZone(identifier: identifier) ?? .autoupdatingCurrent
    }

    static var timeZone: TimeZone { timeZone(for: defaults.string(forKey: PreferenceKey.timeZone) ?? "") }

    static var calendar: Calendar {
        var calendar = Calendar.autoupdatingCurrent
        calendar.timeZone = timeZone
        let weekStart = defaults.integer(forKey: PreferenceKey.weekStart)
        if weekStart > 0 { calendar.firstWeekday = weekStart }
        return calendar
    }

    static var defaultDuration: Int {
        let minutes = defaults.integer(forKey: PreferenceKey.defaultDuration)
        return minutes > 0 ? minutes : 60
    }

    static var haptics: Bool { !defaults.bool(forKey: PreferenceKey.hapticsOff) }
}

extension Date {
    /// Formats in the time zone chosen in Settings.
    func display(_ style: Date.FormatStyle) -> String {
        var style = style
        style.timeZone = Preferences.timeZone
        return formatted(style)
    }

    func display(date: Date.FormatStyle.DateStyle, time: Date.FormatStyle.TimeStyle) -> String {
        display(Date.FormatStyle(date: date, time: time))
    }
}

extension View {
    /// Haptic feedback that respects the setting.
    func haptic<T: Equatable>(_ feedback: SensoryFeedback, trigger: T, when condition: @escaping (T) -> Bool = { _ in true }) -> some View {
        sensoryFeedback(feedback, trigger: trigger) { _, new in Preferences.haptics && condition(new) }
    }
}
