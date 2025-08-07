//
//  EventsListView.swift
//  Chronix
//
//  Created by Jatin on 31/07/25.
//

import SwiftUI
import CoreData

public struct EventsListView: View {
    @Environment(\.managedObjectContext) private var viewContext
    
    @StateObject private var viewModel: EventsListViewModel

    @FetchRequest(
        sortDescriptors: [NSSortDescriptor(keyPath: \EventEntity.startDateTime, ascending: true)],
        animation: .default)
    private var events: FetchedResults<EventEntity>

    @State private var showingAddEventSheet = false

    public init(dataRepository: DataRepository) {
        _viewModel = StateObject(wrappedValue: EventsListViewModel(dataRepository: dataRepository))
    }

    public var body: some View {
        NavigationView {
            ZStack {
                List {
                    ForEach(events) { event in
                        NavigationLink(destination: EventDetailView(event: event)) {
                            HStack {
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(event.name ?? "Untitled Event")
                                        .font(.headline)
                                    Text(event.startDateTime ?? .now, style: .date)
                                        .font(.subheadline)
                                        .foregroundColor(.secondary)
                                }
                                
                                Spacer()
                                
                                EventStatusBadge(event: event)
                            }
                            .padding(.vertical, 4)
                        }
                    }
                }
                
                if viewModel.isLoading {
                    ProgressView()
                }
            }
            .navigationTitle("Events")
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button(action: { showingAddEventSheet = true }) {
                        Image(systemName: "plus")
                    }
                }
            }
            .sheet(isPresented: $showingAddEventSheet) {
                // Present the edit view in "create" mode by passing nil
                EventEditView(event: nil)
            }
            .onAppear {
                viewModel.refreshData()
            }
        }
    }
}
