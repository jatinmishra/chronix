//
//  CalendarMonthView.swift
//  Chronix
//

import SwiftUI

/// A month grid with a dot on busy days. The chosen day's events are listed below it.
struct CalendarMonthView: View {
    let events: [EventEntity]
    let zoom: Namespace.ID
    @Namespace private var selection
    @State private var slideFrom = Edge.trailing
    @State private var month = Date()
    @State private var selected = Date()

    private var calendar: Calendar { Preferences.calendar }
    private let columns = Array(repeating: GridItem(.flexible(), spacing: 0), count: 7)

    /// Six weeks starting on the locale's first weekday.
    private var days: [Date] {
        guard let first = calendar.dateInterval(of: .month, for: month)?.start else { return [] }
        let offset = (calendar.component(.weekday, from: first) - calendar.firstWeekday + 7) % 7
        return (0..<42).compactMap { calendar.date(byAdding: .day, value: $0 - offset, to: first) }
    }

    private var weekdays: [String] {
        let symbols = calendar.veryShortStandaloneWeekdaySymbols
        let first = calendar.firstWeekday - 1
        return Array(symbols[first...] + symbols[..<first])
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            VStack(spacing: 12) {
                HStack {
                    Text(month.display(Date.FormatStyle.dateTime.month(.wide).year()))
                        .font(.headline)
                    Spacer()
                    Button { move(-1) } label: { Image(systemName: "chevron.left").frame(width: 36, height: 36) }
                        .accessibilityLabel("Previous month")
                    Button { move(1) } label: { Image(systemName: "chevron.right").frame(width: 36, height: 36) }
                        .accessibilityLabel("Next month")
                }
                LazyVGrid(columns: columns, spacing: 6) {
                    ForEach(Array(weekdays.enumerated()), id: \.offset) { _, symbol in
                        Text(symbol).font(.caption2.weight(.semibold)).foregroundStyle(.secondary)
                    }
                    ForEach(days, id: \.self) { day in dayCell(day) }
                }
                .id(month)
                .transition(.asymmetric(
                    insertion: .move(edge: slideFrom).combined(with: .opacity),
                    removal: .move(edge: slideFrom == .trailing ? .leading : .trailing).combined(with: .opacity)))
            }
            .card()
            .clipShape(RoundedRectangle(cornerRadius: Theme.cornerRadius, style: .continuous))
            .gesture(DragGesture(minimumDistance: 30).onEnded { drag in
                guard abs(drag.translation.width) > abs(drag.translation.height) else { return }
                move(drag.translation.width < 0 ? 1 : -1)
            })
            .haptic(.selection, trigger: selected)

            Text(selected.display(Date.FormatStyle.dateTime.weekday(.wide).day().month(.wide)))
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.secondary)
            let onDay = events.filter { $0.occurs(on: selected, calendar: calendar) }
            if onDay.isEmpty {
                Text("Nothing planned.").foregroundStyle(.secondary).card()
            }
            ForEach(Array(onDay.enumerated()), id: \.element.objectID) { index, event in
                EventLink(event: event, source: "day", namespace: zoom) { EventRow(event: event) }
                    .entrance(index)
                    .id("\(selected.timeIntervalSince1970)-\(event.objectID)")
            }
        }
    }

    private func dayCell(_ day: Date) -> some View {
        let isSelected = calendar.isDate(day, inSameDayAs: selected)
        let inMonth = calendar.isDate(day, equalTo: month, toGranularity: .month)
        let busy = events.contains { $0.occurs(on: day, calendar: calendar) }
        return Button {
            withAnimation(Motion.snappy) { selected = day }
        } label: {
            VStack(spacing: 2) {
                Text(day.display(Date.FormatStyle.dateTime.day()))
                    .font(.callout.weight(calendar.isDateInToday(day) ? .bold : .regular))
                    .foregroundStyle(isSelected ? .white : calendar.isDateInToday(day) ? .accentColor : inMonth ? .primary : .secondary.opacity(0.5))
                    .frame(width: 34, height: 34)
                    .background {
                        if isSelected {
                            Circle()
                                .fill(Color.accentColor)
                                .matchedGeometryEffect(id: "day", in: selection)
                        }
                    }
                Circle()
                    .fill(busy ? Color.accentColor : .clear)
                    .frame(width: 5, height: 5)
            }
        }
        .buttonStyle(.plain)
        .accessibilityLabel(day.display(date: .long, time: .omitted) + (busy ? String(localized: ", has events") : ""))
    }

    private func move(_ by: Int) {
        guard let next = calendar.date(byAdding: .month, value: by, to: month),
              let first = calendar.dateInterval(of: .month, for: next)?.start else { return }
        slideFrom = by > 0 ? .trailing : .leading
        withAnimation(Motion.gentle) {
            month = next
            selected = calendar.isDate(next, equalTo: .now, toGranularity: .month) ? .now : first
        }
    }
}
