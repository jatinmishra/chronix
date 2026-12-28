//
//  EventsView.swift
//  Chronix
//
//  Created by Jatin on 08/09/25.
//

import SwiftUI

/// The main view for the watchOS app, displaying current and upcoming events.
public struct EventsView: View {
    @EnvironmentObject var viewModel: WatchDataViewModel
    
    public var body: some View {
        NavigationView {
            List {
                // Section for the currently active event
                if let currentEvent = viewModel.currentEvent {
                    Section(header: Text("Current Event").foregroundColor(.green)) {
                        NavigationLink(destination: EventDetailView(event: currentEvent)) {
                            EventRowView(event: currentEvent)
                        }
                    }
                }
                
                // Section for all upcoming events
                if !viewModel.upcomingEvents.isEmpty {
                    Section(header: Text("Upcoming")) {
                        ForEach(viewModel.upcomingEvents) { event in
                            NavigationLink(destination: EventDetailView(event: event)) {
                                EventRowView(event: event)
                            }
                        }
                    }
                }
                
                // Show a placeholder if there are no events at all
                if viewModel.currentEvent == nil && viewModel.upcomingEvents.isEmpty {
                    Text("No upcoming events.\nOpen the iPhone app to sync.")
                        .foregroundColor(.secondary)
                        .multilineTextAlignment(.center)
                        .padding()
                }
            }
            .navigationTitle("Chronix")
            .onReceive(NotificationCenter.default.publisher(for: .watchEventsDidChange)) { _ in
                viewModel.fetchEvents()
            }
            .onAppear {
                // Refresh the event data every time the view appears.
                viewModel.fetchEvents()
            }
        }
    }
}

/// A reusable view for displaying a single event in the list.
struct EventRowView: View {
    var event: EventEntity

    private var isLive: Bool {
        guard let start = event.startDateTime, let end = event.endDateTime else { return false }
        return start <= .now && end > .now
    }

    var body: some View {
        HStack(spacing: 8) {
            Capsule()
                .fill(isLive ? Color.green : Color.indigo)
                .frame(width: 3)
            VStack(alignment: .leading, spacing: 2) {
                Text(event.name ?? "Untitled Event")
                    .font(.headline)
                    .lineLimit(2)
                Text((event.startDateTime ?? .now).formatted(.dateTime.weekday(.abbreviated).day().month(.abbreviated).hour().minute()))
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.vertical, 4)
    }
}
