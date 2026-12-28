//
//  EventsListView.swift
//  Chronix
//
//  Created by Jatin on 31/07/25.
//

import SwiftUI
import CoreData

public struct EventsListView: View {
    private enum Scope: String, CaseIterable {
        case upcoming, past, calendar

        var title: LocalizedStringKey {
            switch self {
            case .upcoming: return "Upcoming"
            case .past: return "Past"
            case .calendar: return "Calendar"
            }
        }
    }

    @StateObject private var viewModel: EventsListViewModel

    @FetchRequest(
        sortDescriptors: [NSSortDescriptor(keyPath: \EventEntity.startDateTime, ascending: true)],
        animation: .default)
    private var events: FetchedResults<EventEntity>

    @State private var showingAddEventSheet = false
    @State private var scope = UserDefaults.standard.bool(forKey: PreferenceKey.eventsStartOnCalendar) ? Scope.calendar : .upcoming
    @State private var query = ""
    /// Which side new content slides in from when the tab changes.
    @State private var slideFrom = Edge.trailing
    @Namespace private var zoom
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    public init(dataRepository: DataRepository) {
        _viewModel = StateObject(wrappedValue: EventsListViewModel(dataRepository: dataRepository))
    }

    private var matching: [EventEntity] {
        events.filter { query.isEmpty || $0.title.localizedCaseInsensitiveContains(query) }
    }

    private var listed: [EventEntity] {
        scope == .past
            ? matching.filter { $0.status == .past }.reversed()
            : matching.filter { $0.status != .past }
    }

    /// Month headings in the order the events appear.
    private var months: [(title: String, events: [EventEntity])] {
        listed.reduce(into: []) { groups, event in
            let title = event.start.display(Date.FormatStyle.dateTime.month(.wide).year())
            if groups.last?.title == title {
                groups[groups.count - 1].events.append(event)
            } else {
                groups.append((title, [event]))
            }
        }
    }

    private var scopeBinding: Binding<Scope> {
        Binding(get: { scope }) { new in
            let all = Scope.allCases
            slideFrom = (all.firstIndex(of: new) ?? 0) > (all.firstIndex(of: scope) ?? 0) ? .trailing : .leading
            scope = new
        }
    }

    private var slide: AnyTransition {
        guard !reduceMotion else { return .opacity }
        return .asymmetric(insertion: .move(edge: slideFrom).combined(with: .opacity), removal: .opacity)
    }

    private var upcoming: [EventEntity] { events.filter { $0.status != .past } }

    private var thisWeek: Int {
        upcoming.filter { Preferences.calendar.isDate($0.start, equalTo: .now, toGranularity: .weekOfYear) }.count
    }

    private var invited: Int { Set(upcoming.flatMap { $0.sortedGuests.map(\.objectID) }).count }

    public var body: some View {
        NavigationStack {
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 12) {
                    Text(Date.now.display(Date.FormatStyle.dateTime.weekday(.wide).day().month(.wide)))
                        .font(.subheadline)
                        .foregroundStyle(.secondary)

                    if let error = viewModel.errorMessage {
                        Label(error, systemImage: "wifi.exclamationmark")
                            .font(.footnote)
                            .foregroundStyle(.red)
                            .card()
                            .transition(.move(edge: .top).combined(with: .opacity))
                    }

                    if query.isEmpty {
                        if let next = upcoming.first {
                            EventLink(event: next, source: "next", namespace: zoom) { NextEventCard(event: next) }
                                .entrance(0)
                        }
                        HStack(spacing: 10) {
                            StatTile(value: upcoming.count, label: "Upcoming", icon: "calendar")
                            StatTile(value: thisWeek, label: "This week", icon: "clock")
                            StatTile(value: invited, label: "Invited", icon: "person.2")
                        }
                        .entrance(1)
                    }

                    SlidingPicker(options: Scope.allCases, selection: scopeBinding) { $0.title }
                        .padding(.vertical, 6)
                        .entrance(2)

                    Group {
                        if scope == .calendar {
                            CalendarMonthView(events: matching, zoom: zoom)
                        } else if listed.isEmpty {
                            emptyState.frame(maxWidth: .infinity)
                        } else {
                            LazyVStack(alignment: .leading, spacing: 12) {
                                ForEach(months, id: \.title) { month in
                                    Text(month.title)
                                        .font(.subheadline.weight(.semibold))
                                        .foregroundStyle(.secondary)
                                        .padding(.top, 4)
                                    ForEach(Array(month.events.enumerated()), id: \.element.objectID) { index, event in
                                        EventLink(event: event, source: "row", namespace: zoom) { EventRow(event: event) }
                                            .entrance(index + 3)
                                            .scrollTransition { content, phase in
                                                content
                                                    .opacity(phase.isIdentity ? 1 : 0.5)
                                                    .scaleEffect(phase.isIdentity ? 1 : 0.95)
                                            }
                                    }
                                }
                            }
                        }
                    }
                    .id(scope)
                    .transition(slide)
                }
                .padding(.horizontal)
                .padding(.bottom, 24)
                .animation(Motion.gentle, value: query)
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("Events")
            .searchable(text: $query, prompt: "Search events")
            .refreshable { await viewModel.refresh() }
            .overlay {
                if viewModel.isLoading && events.isEmpty { ProgressView() }
            }
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button { showingAddEventSheet = true } label: {
                        Image(systemName: "plus.circle.fill")
                            .font(.title2)
                            .symbolEffect(.bounce, value: showingAddEventSheet)
                    }
                    .accessibilityLabel("New event")
                }
            }
            .haptic(.impact(weight: .light), trigger: showingAddEventSheet) { shown in shown }
            .sheet(isPresented: $showingAddEventSheet) {
                // Present the edit view in "create" mode by passing nil
                EventEditView(event: nil)
            }
            .onAppear {
                viewModel.refreshData()
            }
        }
    }

    @ViewBuilder private var emptyState: some View {
        if !query.isEmpty {
            ContentUnavailableView.search(text: query)
        } else if scope == .past {
            ContentUnavailableView("No past events", systemImage: "clock.arrow.circlepath", description: Text("Events move here once they end."))
        } else {
            ContentUnavailableView {
                Label("Plan your first event", systemImage: "calendar.badge.plus")
            } description: {
                Text("Pick a date and invite your guests.")
            } actions: {
                Button("Create event") { showingAddEventSheet = true }
                    .buttonStyle(.borderedProminent)
            }
        }
    }
}
