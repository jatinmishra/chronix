//
//  EventCards.swift
//  Chronix
//

import SwiftUI

/// Opens an event by zooming out of whatever was tapped.
struct EventLink<Label: View>: View {
    let event: EventEntity
    /// Must differ between places that show the same event.
    let source: String
    let namespace: Namespace.ID
    @ViewBuilder let label: () -> Label

    private var id: String { source + event.objectID.uriRepresentation().absoluteString }

    var body: some View {
        NavigationLink {
            EventDetailView(event: event)
                .navigationTransition(.zoom(sourceID: id, in: namespace))
        } label: {
            label().matchedTransitionSource(id: id, in: namespace)
        }
        .buttonStyle(PressableStyle())
    }
}

/// The event the host most likely came to check, with a live countdown.
struct NextEventCard: View {
    @ObservedObject var event: EventEntity

    var body: some View {
        TimelineView(.periodic(from: .now, by: 30)) { context in
            let live = event.start <= context.date && event.end > context.date
            VStack(alignment: .leading, spacing: 14) {
                HStack(spacing: 6) {
                    Image(systemName: live ? "dot.radiowaves.left.and.right" : "sparkle")
                        .symbolEffect(.pulse, isActive: live)
                    Text(live ? LocalizedStringKey("HAPPENING NOW") : "UP NEXT")
                        .tracking(1)
                    Spacer()
                    Image(systemName: "arrow.up.right")
                        .foregroundStyle(.tertiary)
                }
                .font(.caption.weight(.bold))
                .foregroundStyle(live ? Color.green : Color.accentColor)

                Text(event.title)
                    .font(.title2.weight(.bold))
                    .foregroundStyle(.primary)
                    .lineLimit(2)

                countdown(from: context.date, to: live ? event.end : event.start, suffix: live ? String(localized: "left") : String(localized: "to go"))

                Divider()

                HStack {
                    Text("\(event.start.display(Date.FormatStyle.dateTime.weekday(.abbreviated).day().month(.abbreviated))) · \(event.timeRange)")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                    Spacer()
                    if !event.sortedGuests.isEmpty {
                        AvatarStack(names: event.sortedGuests.map { $0.name ?? "" })
                    }
                }
            }
            .card(padding: 20)
            .contentShape(Rectangle())
        }
    }

    private func countdown(from now: Date, to target: Date, suffix: String) -> some View {
        let parts = Preferences.calendar.dateComponents([.day, .hour, .minute], from: now, to: max(now, target))
        let values = [(parts.day ?? 0, String(localized: "d")), (parts.hour ?? 0, String(localized: "h")), (parts.minute ?? 0, String(localized: "m"))]
        return HStack(alignment: .firstTextBaseline, spacing: 10) {
            ForEach(values, id: \.1) { value, unit in
                HStack(alignment: .firstTextBaseline, spacing: 1) {
                    Text("\(value)")
                        .font(.system(.largeTitle, weight: .semibold))
                        .monospacedDigit()
                        .contentTransition(.numericText(value: Double(value)))
                        .animation(Motion.gentle, value: value)
                    Text(unit)
                        .font(.headline)
                        .foregroundStyle(.secondary)
                }
            }
            Text(suffix)
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .foregroundStyle(.primary)
        .accessibilityElement(children: .combine)
    }
}

/// A single figure that counts up when it appears or changes.
struct StatTile: View {
    let value: Int
    let label: LocalizedStringKey
    let icon: String
    @State private var shown = 0

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Image(systemName: icon)
                .font(.footnote.weight(.semibold))
                .foregroundStyle(Color.accentColor)
            Text("\(shown)")
                .font(.title2.weight(.bold))
                .monospacedDigit()
                .contentTransition(.numericText(value: Double(shown)))
            Text(label)
                .font(.caption)
                .foregroundStyle(.secondary)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
        }
        .card(padding: 12)
        .accessibilityElement(children: .combine)
        .onAppear { withAnimation(Motion.gentle.delay(0.15)) { shown = value } }
        .onChange(of: value) { _, new in withAnimation(Motion.gentle) { shown = new } }
    }
}

struct DateTile: View {
    let date: Date
    var muted = false

    var body: some View {
        VStack(spacing: 0) {
            Text(date.display(Date.FormatStyle.dateTime.month(.abbreviated)).uppercased())
                .font(.caption2.weight(.bold))
            Text(date.display(Date.FormatStyle.dateTime.day()))
                .font(.title3.bold())
        }
        .foregroundStyle(muted ? Color.secondary : Color.accentColor)
        .frame(width: 52, height: 52)
        .background((muted ? Color.secondary : Color.accentColor).opacity(0.12), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
    }
}

struct EventRow: View {
    @ObservedObject var event: EventEntity

    var body: some View {
        HStack(spacing: 14) {
            DateTile(date: event.start, muted: event.status == .past)
            VStack(alignment: .leading, spacing: 3) {
                Text(event.title)
                    .font(.headline)
                    .foregroundStyle(.primary)
                    .lineLimit(1)
                HStack(spacing: 6) {
                    Text(event.timeRange)
                    if event.placeId != nil {
                        Image(systemName: "mappin.and.ellipse")
                            .accessibilityLabel("Has location")
                    }
                }
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .lineLimit(1)
                if event.status == .live {
                    EventStatusBadge(status: .live)
                }
            }
            Spacer(minLength: 4)
            if !event.sortedGuests.isEmpty {
                AvatarStack(names: event.sortedGuests.map { $0.name ?? "" }, max: 2)
            }
        }
        .card(padding: 12)
        .contentShape(Rectangle())
    }
}
