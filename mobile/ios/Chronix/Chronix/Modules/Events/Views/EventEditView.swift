//
//  EventEditView.swift
//  Chronix
//
//  Created by Jatin on 31/07/25.
//

import SwiftUI
import CoreData
import MapKit

public struct EventEditView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.managedObjectContext) private var viewContext

    @StateObject private var viewModel: EventEditViewModel
    private let isNew: Bool
    @FocusState private var focus: Field?
    @State private var askingToDiscard = false
    @Namespace private var durationSelection
    @State private var showingPlaceSearch = false

    private enum Field { case name, notes }

    /// Starting points for a new event: a name and a typical length in minutes.
    private let templates = [
        (name: String(localized: "Meeting"), icon: "person.3", minutes: 60),
        (name: String(localized: "Dinner"), icon: "fork.knife", minutes: 120),
        (name: String(localized: "Birthday"), icon: "birthday.cake", minutes: 180),
        (name: String(localized: "Coffee"), icon: "cup.and.saucer", minutes: 30),
        (name: String(localized: "Workshop"), icon: "lightbulb", minutes: 180),
    ]

    // The initializer is simple and does not access viewContext.
    public init(event: EventEntity? = nil) {
        isNew = event == nil
        _viewModel = StateObject(wrappedValue: EventEditViewModel(event: event))
    }

    private var trimmedName: String { viewModel.eventName.trimmingCharacters(in: .whitespaces) }
    private var endsAfterStart: Bool { viewModel.endDate > viewModel.startDate }
    private var canSave: Bool { !trimmedName.isEmpty && endsAfterStart && !viewModel.isLoading }
    private var minutes: Int { Int((viewModel.endDate.timeIntervalSince(viewModel.startDate) / 60).rounded()) }

    private var chosenGuests: [GuestEntity] {
        viewModel.allGuests.filter { $0.id.map(viewModel.selectedGuestIDs.contains) ?? false }
    }

    private var durationText: String {
        Duration.seconds(minutes * 60).formatted(.units(allowed: [.days, .hours, .minutes], width: .abbreviated))
    }

    public var body: some View {
        ZStack {
            NavigationStack {
                ScrollView {
                    VStack(spacing: 14) {
                        hero.entrance(0)
                        if isNew { templateStrip.entrance(1) }
                        schedule.entrance(2)
                        venue.entrance(3)
                        guests.entrance(4)
                        notes.entrance(5)
                    }
                    .padding()
                }
                .scrollDismissesKeyboard(.interactively)
                .background(Color(.systemGroupedBackground))
                .safeAreaInset(edge: .bottom) { saveButton }
                // Moving the start keeps the event's length.
                .onChange(of: viewModel.startDate) { old, new in
                    let length = viewModel.endDate.timeIntervalSince(old)
                    if length > 0 { viewModel.endDate = new.addingTimeInterval(length) }
                }
                .navigationTitle(viewModel.navigationTitle)
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button {
                            if viewModel.hasChanges { askingToDiscard = true } else { dismiss() }
                        } label: { Image(systemName: "xmark") }
                            .accessibilityLabel("Cancel")
                    }
                }
                .disabled(viewModel.didSaveSuccessfully)
                .alert("Error", isPresented: .constant(viewModel.errorMessage != nil), actions: {
                    Button("OK") { viewModel.errorMessage = nil }
                }, message: {
                    Text(viewModel.errorMessage ?? "")
                })
                .task { await viewModel.loadPlace() }
                .sheet(isPresented: $showingPlaceSearch) {
                    PlaceSearchView(search: viewModel.searchPlaces) { id in
                        withAnimation(Motion.gentle) { viewModel.selectPlace(id) }
                    }
                }
                .onAppear {
                    viewModel.loadAllGuests(from: viewContext)
                    if isNew && trimmedName.isEmpty { focus = .name }
                }
            }
            .confirmsDiscarding(viewModel.hasChanges, isAsking: $askingToDiscard) { dismiss() }
            if viewModel.didSaveSuccessfully {
                Color(.systemBackground).opacity(0.92).ignoresSafeArea()
                LottieView(name: "success", onAnimationFinished: {
                    // Dismiss the sheet after the animation completes.
                    dismiss()
                })
                .frame(width: 200, height: 200)
                .transition(.scale.combined(with: .opacity))
            }
        }
        .animation(Motion.gentle, value: viewModel.didSaveSuccessfully)
        .haptic(.success, trigger: viewModel.didSaveSuccessfully) { saved in saved }
    }

    // MARK: - Sections

    /// The event as it will look, updating while you type.
    private var hero: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(alignment: .top) {
                DateTile(date: viewModel.startDate)
                    .contentTransition(.numericText())
                    .animation(Motion.snappy, value: viewModel.startDate)
                Spacer()
                if endsAfterStart {
                    Label(durationText, systemImage: "hourglass")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(Color.accentColor)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background(Color.accentColor.opacity(0.12), in: Capsule())
                        .contentTransition(.numericText())
                        .animation(Motion.snappy, value: minutes)
                }
            }
            TextField("Name your event", text: $viewModel.eventName, axis: .vertical)
                .font(.title.bold())
                .lineLimit(1...3)
                .focused($focus, equals: .name)
            Capsule()
                .fill(focus == .name ? Color.accentColor : Color(.separator))
                .frame(height: focus == .name ? 2 : 1)
                .animation(Motion.snappy, value: focus)
        }
        .card(padding: 20)
    }

    private var templateStrip: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(templates, id: \.name) { template in
                    let chosen = viewModel.eventName == template.name
                    Button {
                        withAnimation(Motion.snappy) {
                            viewModel.eventName = template.name
                            setDuration(template.minutes)
                        }
                        focus = nil
                    } label: {
                        Label(template.name, systemImage: template.icon)
                            .font(.subheadline.weight(.medium))
                            .foregroundStyle(chosen ? Color.white : Color.primary)
                            .padding(.horizontal, 14)
                            .padding(.vertical, 10)
                            .background(chosen ? Color.accentColor : Color(.secondarySystemGroupedBackground), in: Capsule())
                    }
                    .buttonStyle(PressableStyle())
                }
            }
        }
        .scrollClipDisabled()
    }

    private var schedule: some View {
        VStack(alignment: .leading, spacing: 14) {
            SectionHeader(title: "Schedule", icon: "calendar")
            DatePicker("Starts", selection: $viewModel.startDate)
            Divider()
            DatePicker("Ends", selection: $viewModel.endDate)

            HStack(spacing: 4) {
                ForEach([30, 60, 120, 180], id: \.self) { option in
                    Button {
                        withAnimation(Motion.snappy) { setDuration(option) }
                    } label: {
                        Text(option < 60 ? LocalizedStringKey("\(option) min") : "\(option / 60) hr")
                            .font(.footnote.weight(.semibold))
                            .foregroundStyle(minutes == option ? Color.white : Color.secondary)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 9)
                            .background {
                                if minutes == option {
                                    Capsule()
                                        .fill(Color.accentColor)
                                        .matchedGeometryEffect(id: "duration", in: durationSelection)
                                }
                            }
                            .contentShape(Capsule())
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(4)
            .background(Color(.tertiarySystemFill), in: Capsule())

            if !endsAfterStart {
                Label("The event must end after it starts.", systemImage: "exclamationmark.circle")
                    .font(.footnote)
                    .foregroundStyle(.red)
            }
        }
        .card()
        .haptic(.selection, trigger: minutes)
    }

    private var venue: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionHeader(title: "Location", icon: "mappin.and.ellipse")
            if viewModel.placeId == nil {
                Button {
                    focus = nil
                    showingPlaceSearch = true
                } label: {
                    HStack {
                        Image(systemName: "magnifyingglass")
                        Text("Search for a venue")
                        Spacer()
                    }
                    .foregroundStyle(.secondary)
                    .padding(12)
                    .background(Color(.tertiarySystemFill), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                }
                .buttonStyle(PressableStyle())
            } else {
                if let place = viewModel.place {
                    let coordinate = CLLocationCoordinate2D(latitude: place.latitude, longitude: place.longitude)
                    Map(initialPosition: .region(MKCoordinateRegion(center: coordinate, latitudinalMeters: 600, longitudinalMeters: 600))) {
                        Marker(place.name, coordinate: coordinate)
                    }
                    .id(place.placeId)
                    .frame(height: 140)
                    .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                    .allowsHitTesting(false)
                    .transition(.opacity)

                    VStack(alignment: .leading, spacing: 2) {
                        // Some map entries, such as street addresses, have no name.
                        Text(place.name.isEmpty ? place.formattedAddress : place.name)
                            .font(.subheadline.weight(.semibold))
                        if !place.name.isEmpty {
                            Text(place.formattedAddress)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                } else if viewModel.placeFailed {
                    Text("A venue is set, but its details could not be loaded.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                } else {
                    ProgressView().frame(maxWidth: .infinity, minHeight: 60)
                }
                HStack {
                    Button("Change") { showingPlaceSearch = true }
                    Button("Remove", role: .destructive) {
                        withAnimation(Motion.gentle) { viewModel.selectPlace(nil) }
                    }
                }
                .font(.footnote.weight(.semibold))
                .buttonStyle(.bordered)
                .buttonBorderShape(.capsule)
            }
        }
        .card()
        .animation(Motion.gentle, value: viewModel.place?.placeId)
    }

    private var guests: some View {
        VStack(alignment: .leading, spacing: 14) {
            SectionHeader(title: "Guests", icon: "person.2", detail: "\(viewModel.selectedGuestIDs.count) invited")
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(alignment: .top, spacing: 14) {
                    NavigationLink {
                        GuestSelectionView(allGuests: viewModel.allGuests, selectedGuestIDs: $viewModel.selectedGuestIDs)
                    } label: {
                        guestItem(String(localized: "Invite")) {
                            Image(systemName: "plus")
                                .font(.title3.weight(.semibold))
                                .foregroundStyle(Color.accentColor)
                                .frame(width: 52, height: 52)
                                .background(Color.accentColor.opacity(0.12), in: Circle())
                        }
                    }
                    .buttonStyle(PressableStyle())

                    ForEach(chosenGuests) { guest in
                        Button {
                            withAnimation(Motion.snappy) {
                                if let id = guest.id { viewModel.selectedGuestIDs.remove(id) }
                            }
                        } label: {
                            guestItem(guest.name?.split(separator: " ").first.map(String.init) ?? String(localized: "Guest")) {
                                Avatar(name: guest.name ?? "", size: 52)
                                    .overlay(alignment: .topTrailing) {
                                        Image(systemName: "xmark.circle.fill")
                                            .foregroundStyle(.white, .secondary)
                                    }
                            }
                        }
                        .buttonStyle(PressableStyle())
                        .accessibilityLabel("Remove \(guest.name ?? "guest")")
                        .transition(.scale.combined(with: .opacity))
                    }
                }
            }
        }
        .card()
    }

    private var notes: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionHeader(title: "Notes", icon: "text.alignleft")
            TextField("Anything your guests should know?", text: $viewModel.notes, axis: .vertical)
                .lineLimit(3...10)
                .focused($focus, equals: .notes)
                .padding(12)
                .background(Color(.tertiarySystemFill), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
            HStack(spacing: 8) {
                ForEach([String(localized: "Agenda"), String(localized: "Dress code"), String(localized: "Parking")], id: \.self) { prompt in
                    Button {
                        viewModel.notes += (viewModel.notes.isEmpty ? "" : "\n") + "\(prompt): "
                        focus = .notes
                    } label: {
                        Label(prompt, systemImage: "plus")
                            .font(.caption.weight(.medium))
                    }
                    .buttonStyle(.bordered)
                    .buttonBorderShape(.capsule)
                }
            }
        }
        .card()
    }

    private var saveButton: some View {
        Button {
            focus = nil
            Task { _ = await viewModel.saveChanges() }
        } label: {
            Group {
                if viewModel.isLoading {
                    ProgressView()
                } else {
                    Label(isNew ? LocalizedStringKey("Create event") : "Save changes", systemImage: "checkmark")
                        .fontWeight(.semibold)
                }
            }
            .frame(maxWidth: .infinity)
        }
        .buttonStyle(.borderedProminent)
        .controlSize(.large)
        .disabled(!canSave)
        .padding(.horizontal)
        .padding(.vertical, 10)
        .background(.bar)
    }

    // MARK: - Helpers

    private func guestItem(_ name: String, @ViewBuilder image: () -> some View) -> some View {
        VStack(spacing: 6) {
            image()
            Text(name)
                .font(.caption2)
                .foregroundStyle(.secondary)
                .lineLimit(1)
        }
        .frame(width: 58)
    }

    private func setDuration(_ minutes: Int) {
        viewModel.endDate = viewModel.startDate.addingTimeInterval(Double(minutes) * 60)
    }
}
