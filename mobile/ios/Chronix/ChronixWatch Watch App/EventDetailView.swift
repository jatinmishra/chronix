//
//  EventDetailView.swift
//  Chronix
//
//  Created by Jatin on 08/09/25.
//

import SwiftUI

/// A view that displays the detailed information for a single event on watchOS.
public struct EventDetailView: View {
    /// The Core Data managed object for the event to display.
    public var event: EventEntity

    private var start: Date { event.startDateTime ?? .now }
    private var end: Date { event.endDateTime ?? start }

    public var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 10) {
                Text(event.name ?? "Untitled Event")
                    .font(.headline)

                Divider()

                Label(start.formatted(.dateTime.weekday(.wide).day().month()), systemImage: "calendar")
                Label {
                    Text("\(start.formatted(date: .omitted, time: .shortened)) – \(end.formatted(date: .omitted, time: .shortened))")
                } icon: {
                    Image(systemName: "clock")
                }

                if let notes = event.notes, !notes.isEmpty {
                    Divider()
                    Text(notes)
                        .foregroundStyle(.secondary)
                }
            }
            .font(.footnote)
            .padding(.horizontal, 4)
        }
    }
}
