//
//  GuestsListView.swift
//  Chronix
//
//  Created by Jatin on 31/07/25.
//

import SwiftUI
import CoreData

public struct GuestsListView: View {
    @Environment(\.managedObjectContext) private var viewContext
    @StateObject private var viewModel: GuestsListViewModel

    @FetchRequest(
        sortDescriptors: [NSSortDescriptor(keyPath: \GuestEntity.name, ascending: true)],
        animation: .default)
    private var guests: FetchedResults<GuestEntity>

    @State private var showingAddGuestSheet = false

    public init(dataRepository: DataRepository) {
        _viewModel = StateObject(wrappedValue: GuestsListViewModel(dataRepository: dataRepository))
    }

    public var body: some View {
        NavigationView {
            ZStack {
                List {
                    ForEach(guests) { guest in
                        NavigationLink(destination: GuestDetailView(guest: guest)) {
                            VStack(alignment: .leading) {
                                Text(guest.name ?? "Unknown Guest").font(.headline)
                                Text(guest.email ?? "No email")
                                    .font(.subheadline)
                                    .foregroundColor(.secondary)
                            }
                        }
                    }
                }
                
                if viewModel.isLoading {
                    ProgressView()
                }
            }
            .navigationTitle("Guests")
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button(action: { showingAddGuestSheet = true }) {
                        Image(systemName: "plus")
                    }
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
