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
    
    private var event: EventEntity?
    private let dataRepository: DataRepository
    
    // The initializer no longer takes viewContext.
    init(event: EventEntity? = nil, dataRepository: DataRepository) {
        self.event = event
        self.dataRepository = dataRepository
        
        self.eventName = event?.name ?? ""
        self.notes = event?.notes ?? ""
        self.startDate = event?.startDateTime ?? .now
        self.endDate = event?.endDateTime ?? .now.addingTimeInterval(3600)
        
        if let guests = event?.guests as? Set<GuestEntity> {
            self.selectedGuestIDs = Set(guests.compactMap { $0.id })
        }
        
        self.navigationTitle = event == nil ? "New Event" : "Edit Event"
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
            } catch {
                self.errorMessage = "Failed to load guests."
            }
        }
    }
    
    func saveChanges() async -> Bool {
        isLoading = true
        errorMessage = nil
        
        let eventDetails = EventDTO(
            name: eventName,
            startDateTime: startDate,
            endDateTime: endDate,
            notes: notes.isEmpty ? nil : notes,
            guestIDs: Array(selectedGuestIDs)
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
            errorMessage = "Failed to save event."
            isLoading = false
            return false
        }
    }
}
