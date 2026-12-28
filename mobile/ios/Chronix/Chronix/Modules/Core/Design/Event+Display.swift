//
//  Event+Display.swift
//  Chronix
//

import Foundation

enum EventStatus {
    case live, upcoming, past
}

extension EventEntity {
    var title: String { name ?? String(localized: "Untitled Event") }
    var start: Date { startDateTime ?? .now }
    var end: Date { endDateTime ?? start }

    var status: EventStatus {
        let now = Date()
        if now > end { return .past }
        return now >= start ? .live : .upcoming
    }

    var sortedGuests: [GuestEntity] {
        (guests as? Set<GuestEntity> ?? []).sorted { ($0.name ?? "") < ($1.name ?? "") }
    }

    var timeRange: String {
        let from = start.display(date: .omitted, time: .shortened)
        let sameDay = Preferences.calendar.isDate(start, inSameDayAs: end)
        let to = end.display(date: sameDay ? .omitted : .abbreviated, time: .shortened)
        return "\(from) – \(to)"
    }

    /// True if any part of the event falls on that day.
    func occurs(on day: Date, calendar: Calendar) -> Bool {
        let dayStart = calendar.startOfDay(for: day)
        guard let next = calendar.date(byAdding: .day, value: 1, to: dayStart) else { return false }
        return start < next && end > dayStart
    }
}
