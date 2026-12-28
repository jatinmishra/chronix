//
//  EventEditViewModel.swift
//  Chronix
//
//  Created by Jatin on 31/07/25.
//

import Foundation
import CoreData
import Combine

@MainActor
final class EventEditViewModel: ObservableObject {
    @Published var navigationTitle: String = ""
    @Published var eventName: String
    @Published var notes: String
    @Published var startDate: Date
    @Published var endDate: Date
    
    @Published var isLoading = false
    @Published var errorMessage: String?
    
    @Published var allGuests: [GuestEntity] = []
    @Published var selectedGuestIDs: Set<UUID> = []
    
    @Published var didSaveSuccessfully = false
    
    @Published private(set) var placeId: String?
    @Published private(set) var place: Place?
    @Published private(set) var placeFailed = false
    
    private var event: EventEntity?
    private var original: Snapshot?
    
    private struct Snapshot: Equatable {
        let name, notes: String
        let start, end: Date
        var guests: Set<UUID>
        let placeId: String?
    }
    
    private var snapshot: Snapshot {
        Snapshot(name: eventName, notes: notes, start: startDate, end: endDate, guests: selectedGuestIDs, placeId: placeId)
    }
    
    var hasChanges: Bool { snapshot != original && !didSaveSuccessfully }
    private let dataRepository: DataRepository
    
    // The initializer no longer takes viewContext.
    init(event: EventEntity? = nil, dataRepository: DataRepository) {
        self.event = event
        self.dataRepository = dataRepository
        
        self.eventName = event?.name ?? ""
        self.notes = event?.notes ?? ""
        self.startDate = event?.startDateTime ?? .now
        self.endDate = event?.endDateTime ?? .now.addingTimeInterval(Double(Preferences.defaultDuration) * 60)
        
        if let guests = event?.guests as? Set<GuestEntity> {
            self.selectedGuestIDs = Set(guests.compactMap { $0.id })
        }
        
        self.placeId = event?.placeId
        
        self.navigationTitle = event == nil ? String(localized: "New Event") : String(localized: "Edit Event")
        self.original = snapshot
    }
    
    // 2. A convenience initializer for the UI to use.
    // It calls the main initializer, providing the default DataRepository.
    // This call is now inside a MainActor-isolated context, which is safe.
    convenience init(event: EventEntity? = nil) {
        self.init(event: event, dataRepository: ChronixDataRepository())
    }
    
    // The method now accepts the context it needs to perform the fetch.
    func loadAllGuests(from context: NSManagedObjectContext) {
        Task {
            do {
                try await dataRepository.refreshGuests()
                let fetchRequest = GuestEntity.fetchRequest()
                fetchRequest.sortDescriptors = [NSSortDescriptor(key: "name", ascending: true)]
                self.allGuests = try context.fetch(fetchRequest)
                // A guest deleted elsewhere would make every save fail.
                let existing = Set(self.allGuests.compactMap(\.id))
                self.selectedGuestIDs.formIntersection(existing)
                self.original?.guests.formIntersection(existing)
            } catch {
                self.errorMessage = String(localized: "Failed to load guests.")
            }
        }
    }
    
    func selectPlace(_ id: String?) {
        placeId = id
        place = nil
        placeFailed = false
        Task { await loadPlace() }
    }
    
    /// Fetches the name and coordinates for the chosen venue.
    func loadPlace() async {
        guard let id = placeId, place == nil else { return }
        do {
            let found = try await dataRepository.fetchPlace(id: id)
            // The choice may have changed while this was loading.
            if placeId == id { place = found }
        } catch {
            if placeId == id { placeFailed = true }
        }
    }
    
    func searchPlaces(_ query: String) async throws -> [PlaceSuggestion] {
        try await dataRepository.searchPlaces(query)
    }
    
    func saveChanges() async -> Bool {
        isLoading = true
        errorMessage = nil
        
        let eventDetails = EventDTO(
            name: eventName,
            startDateTime: startDate,
            endDateTime: endDate,
            notes: notes.isEmpty ? nil : notes,
            guestIDs: Array(selectedGuestIDs),
            placeId: placeId
        )
        
        do {
            if let event = self.event {
                try await dataRepository.updateEvent(event, with: eventDetails)
            } else {
                try await dataRepository.createEvent(with: eventDetails)
            }
            
            isLoading = false
            didSaveSuccessfully = true
            return true
        } catch {
            errorMessage = (error as? APIError)?.reason ?? String(localized: "Failed to save event.")
            isLoading = false
            return false
        }
    }
}
