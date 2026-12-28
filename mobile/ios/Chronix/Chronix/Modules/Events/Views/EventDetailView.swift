//
//  EventDetailView.swift
//  Chronix
//
//  Created by Jatin on 31/07/25.
//

import SwiftUI
import MapKit

public struct EventDetailView: View {
    @Environment(\.dismiss) private var dismiss

    @StateObject private var viewModel: EventDetailViewModel
    /// Observed directly so that edits show up straight away.
    @ObservedObject private var event: EventEntity
    @State private var confirmingDelete = false

    public init(event: EventEntity) {
        _viewModel = StateObject(wrappedValue: EventDetailViewModel(event: event))
        self.event = event
    }

    public var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                header.entrance(0)
                actions.entrance(1)

                HStack(spacing: 14) {
                    DateTile(date: event.start)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(event.start.display(Date.FormatStyle.dateTime.weekday(.wide).day().month(.wide).year()))
                            .font(.headline)
                        Text(event.timeRange).foregroundStyle(.secondary)
                    }
                }
                .card()
                .entrance(2)

                if event.placeId != nil {
                    location
                        .entrance(3)
                        .animation(Motion.gentle, value: viewModel.place?.placeId)
                }

                if let notes = event.notes, !notes.isEmpty {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Notes").font(.subheadline.weight(.semibold)).foregroundStyle(.secondary)
                        Text(notes)
                    }
                    .card()
                    .entrance(4)
                }

                guestList.entrance(5)

                Button(role: .destructive) {
                    confirmingDelete = true
                } label: {
                    Group {
                        if viewModel.isLoading { ProgressView() } else { Label("Delete event", systemImage: "trash") }
                    }
                    .frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
                .controlSize(.large)
                .disabled(viewModel.isLoading)
                .padding(.top, 8)
            }
            .padding()
        }
        .background(Color(.systemGroupedBackground))
        .navigationBarTitleDisplayMode(.inline)
        .task(id: event.placeId) { await viewModel.loadPlace() }
        .sheet(isPresented: $viewModel.showingEditSheet) {
            EventEditView(event: viewModel.event)
        }
        .confirmationDialog("Delete this event?", isPresented: $confirmingDelete, titleVisibility: .visible) {
            Button("Delete event", role: .destructive) { viewModel.deleteEvent() }
        } message: {
            Text("This cannot be undone.")
        }
        .alert("Error", isPresented: .constant(viewModel.errorMessage != nil), actions: {
            Button("OK") { viewModel.errorMessage = nil }
        }, message: {
            Text(viewModel.errorMessage ?? "")
        })
        // Listen for the signal from the ViewModel and dismiss the view.
        .onReceive(viewModel.onDeletionSuccess) {
            dismiss()
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 10) {
            EventStatusBadge(status: event.status)
            Text(event.title)
                .font(.largeTitle.bold())
            if event.status == .upcoming {
                Text("Starts \(event.start.formatted(.relative(presentation: .named)))")
                    .foregroundStyle(.secondary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var shareText: String {
        var lines = [event.title, "\(event.start.display(date: .complete, time: .omitted)), \(event.timeRange)"]
        if let place = viewModel.place { lines.append(place.formattedAddress) }
        return lines.joined(separator: "\n")
    }

    private var actions: some View {
        HStack(spacing: 10) {
            ShareLink(item: shareText) { ActionTile(title: "Share", icon: "square.and.arrow.up") }
            if let place = viewModel.place {
                Button { openInMaps(place) } label: { ActionTile(title: "Directions", icon: "arrow.triangle.turn.up.right.diamond") }
                    .transition(.scale.combined(with: .opacity))
            }
            Button { viewModel.showingEditSheet = true } label: { ActionTile(title: "Edit", icon: "pencil") }
        }
        .buttonStyle(PressableStyle())
        .animation(Motion.snappy, value: viewModel.place?.placeId)
    }

    private func openInMaps(_ place: Place) {
        let coordinate = CLLocationCoordinate2D(latitude: place.latitude, longitude: place.longitude)
        let item = MKMapItem(placemark: MKPlacemark(coordinate: coordinate))
        item.name = place.name
        item.openInMaps()
    }

    @ViewBuilder private var location: some View {
        if let place = viewModel.place {
            let coordinate = CLLocationCoordinate2D(latitude: place.latitude, longitude: place.longitude)
            VStack(alignment: .leading, spacing: 10) {
                Map(initialPosition: .region(MKCoordinateRegion(center: coordinate, latitudinalMeters: 600, longitudinalMeters: 600))) {
                    Marker(place.name, coordinate: coordinate)
                }
                .id(place.placeId)
                .frame(height: 160)
                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                .allowsHitTesting(false)

                Text(place.name).font(.headline)
                Text(place.formattedAddress).font(.subheadline).foregroundStyle(.secondary)
            }
            .card()
        } else {
            Label(viewModel.placeFailed ? "Could not load the location" : "Loading location…", systemImage: "mappin.and.ellipse")
                .foregroundStyle(.secondary)
                .card()
        }
    }

    private var guestList: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Guests (\(event.sortedGuests.count))")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.secondary)
            if event.sortedGuests.isEmpty {
                Text("No one is invited yet. Tap Edit to add guests.")
                    .foregroundStyle(.secondary)
            }
            ForEach(event.sortedGuests) { guest in
                HStack(spacing: 12) {
                    Avatar(name: guest.name ?? "")
                    VStack(alignment: .leading) {
                        Text(guest.name ?? String(localized: "Unknown Guest")).font(.body.weight(.medium))
                        Text(guest.email ?? "").font(.caption).foregroundStyle(.secondary)
                    }
                }
            }
        }
        .card()
    }
}
