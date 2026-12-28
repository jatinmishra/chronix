//
//  GuestsListView.swift
//  Chronix
//
//  Created by Jatin on 31/07/25.
//

import SwiftUI
import CoreData

public struct GuestsListView: View {
    @StateObject private var viewModel: GuestsListViewModel

    @FetchRequest(
        sortDescriptors: [NSSortDescriptor(keyPath: \GuestEntity.name, ascending: true)],
        animation: .default)
    private var guests: FetchedResults<GuestEntity>

    @State private var showingAddGuestSheet = false
    @State private var query = ""
    @Namespace private var zoom
    @Environment(\.openURL) private var openURL

    public init(dataRepository: DataRepository) {
        _viewModel = StateObject(wrappedValue: GuestsListViewModel(dataRepository: dataRepository))
    }

    private var matches: [GuestEntity] {
        guests.filter { query.isEmpty || "\($0.name ?? "") \($0.email ?? "") \($0.phone ?? "")".localizedCaseInsensitiveContains(query) }
    }

    private var sections: [(letter: String, guests: [GuestEntity])] {
        Dictionary(grouping: matches) { String(($0.name ?? "#").prefix(1)).uppercased() }
            .sorted { $0.key < $1.key }
            .map { ($0.key, $0.value) }
    }

    private func row(_ guest: GuestEntity) -> some View {
        NavigationLink {
            GuestDetailView(guest: guest)
                .navigationTransition(.zoom(sourceID: guest.objectID, in: zoom))
        } label: {
            HStack(spacing: 12) {
                Avatar(name: guest.name ?? "", size: 44)
                VStack(alignment: .leading, spacing: 2) {
                    Text(guest.name ?? String(localized: "Unknown Guest")).font(.headline)
                    Text(guest.email ?? String(localized: "No email"))
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
            }
            .padding(.vertical, 2)
            .matchedTransitionSource(id: guest.objectID, in: zoom)
        }
        .swipeActions(edge: .leading) {
            if let phone = guest.phone, !phone.isEmpty, let url = URL(string: "tel:\(phone.filter { !$0.isWhitespace })") {
                Button { openURL(url) } label: { Label("Call", systemImage: "phone.fill") }.tint(.green)
            }
            if let email = guest.email, let url = URL(string: "mailto:\(email)") {
                Button { openURL(url) } label: { Label("Email", systemImage: "envelope.fill") }.tint(.accentColor)
            }
        }
    }

    public var body: some View {
        NavigationStack {
            List {
                if let error = viewModel.errorMessage {
                    Label(error, systemImage: "wifi.exclamationmark").font(.footnote).foregroundStyle(.red)
                }
                ForEach(sections, id: \.letter) { section in
                    Section(section.letter) {
                        ForEach(section.guests) { row($0) }
                    }
                }
            }
            .animation(Motion.gentle, value: query)
            .navigationTitle("Guests")
            .searchable(text: $query, prompt: "Name, email or phone")
            .refreshable { await viewModel.refresh() }
            .overlay {
                if viewModel.isLoading && guests.isEmpty {
                    ProgressView()
                } else if guests.isEmpty {
                    ContentUnavailableView {
                        Label("No guests yet", systemImage: "person.2")
                    } description: {
                        Text("Add the people you invite, then pick them for each event.")
                    } actions: {
                        Button("Add guest") { showingAddGuestSheet = true }.buttonStyle(.borderedProminent)
                    }
                } else if matches.isEmpty {
                    ContentUnavailableView.search(text: query)
                }
            }
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button { showingAddGuestSheet = true } label: { Image(systemName: "plus.circle.fill").font(.title2) }
                        .accessibilityLabel("Add guest")
                }
            }
            .sheet(isPresented: $showingAddGuestSheet) {
                GuestEditView(guest: nil)
            }
            .onAppear {
                viewModel.refreshData()
            }
        }
    }
}
