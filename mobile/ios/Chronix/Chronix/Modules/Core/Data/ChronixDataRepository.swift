//
//  DataRepository.swift
//  Chronix
//
//  Created by Jatin on 31/07/25.
//

import Foundation
import CoreData

/// A protocol defining the contract for data operations in the app.
public protocol DataRepository {
    func createEvent(with details: EventDTO) async throws
    func refreshEvents() async throws
    func refreshGuests() async throws
    func updateEvent(_ event: EventEntity, with details: EventDTO) async throws
    func deleteEvent(_ event: EventEntity) async throws
    func createGuest(with details: GuestDTO) async throws
    func updateGuest(_ guest: GuestEntity, with details: GuestDTO) async throws
    func deleteGuest(_ guest: GuestEntity) async throws
    func fetchCurrentUser() async throws -> User
    func fetchPlace(id: String) async throws -> Place
    func searchPlaces(_ query: String) async throws -> [PlaceSuggestion]
    func updateCurrentUser(with details: UpdateUserDTO) async throws -> User
}

@MainActor
public final class ChronixDataRepository: ObservableObject, DataRepository {
    private let apiClient: APIClient
    private let persistenceController: PersistenceController
    
    public init(apiClient: APIClient = ChronixAPIClient(),
                persistenceController: PersistenceController = .shared) {
        self.apiClient = apiClient
        self.persistenceController = persistenceController
    }
    
    // MARK: - Event Methods
    
    public func createEvent(with details: EventDTO) async throws {
        let generation = persistenceController.generation
        let createdEventFromAPI = try await apiClient.createEvent(details)
        
        let context = persistenceController.syncContext
        try await context.perform {
            guard generation == self.persistenceController.generation else { return }
            self.updateOrCreateEventEntity(from: createdEventFromAPI, in: context)
            try context.save()
        }
        WatchSync.shared.push()
    }
    
    public func refreshEvents() async throws {
        let generation = persistenceController.generation
        let remoteEvents = try await apiClient.events()
        
        let context = persistenceController.syncContext
        try await context.perform {
            guard generation == self.persistenceController.generation else { return }
            for eventData in remoteEvents {
                self.updateOrCreateEventEntity(from: eventData, in: context)
            }
            // Remove events that were deleted elsewhere.
            let remoteIDs = Set(remoteEvents.map(\.id))
            for entity in try context.fetch(EventEntity.fetchRequest())
            where entity.id.map({ !remoteIDs.contains($0) }) ?? true {
                context.delete(entity)
            }
            try context.save()
        }
        WatchSync.shared.push()
    }
    
    public func updateEvent(_ event: EventEntity, with details: EventDTO) async throws {
        guard let eventID = event.id else {
            throw APIError(error: true, reason: "Cannot update event: missing ID.")
        }
        
        let updatedEventFromAPI = try await apiClient.updateEvent(id: eventID, details)
        
        let context = persistenceController.container.viewContext
        self.updateOrCreateEventEntity(from: updatedEventFromAPI, in: context)
        try context.save()
        WatchSync.shared.push()
    }
    
    public func deleteEvent(_ event: EventEntity) async throws {
        guard let eventID = event.id else {
            throw APIError(error: true, reason: "Cannot delete event: missing ID.")
        }
        
        try await apiClient.deleteEvent(id: eventID)
        
        let context = persistenceController.container.viewContext
        context.delete(event)
        try context.save()
        WatchSync.shared.push()
    }
    
    // MARK: - Guest Methods
    
    public func refreshGuests() async throws {
        let generation = persistenceController.generation
        let remoteGuests = try await apiClient.guests()
        
        let context = persistenceController.syncContext
        try await context.perform {
            guard generation == self.persistenceController.generation else { return }
            for guestData in remoteGuests {
                _ = self.updateOrCreateGuestEntity(from: guestData, in: context)
            }
            let remoteIDs = Set(remoteGuests.map(\.id))
            for entity in try context.fetch(GuestEntity.fetchRequest())
            where entity.id.map({ !remoteIDs.contains($0) }) ?? true {
                context.delete(entity)
            }
            try context.save()
        }
    }
    
    public func createGuest(with details: GuestDTO) async throws {
        let generation = persistenceController.generation
        let createdGuest = try await apiClient.createGuest(details)
        
        let context = persistenceController.syncContext
        try await context.perform {
            guard generation == self.persistenceController.generation else { return }
            self.updateOrCreateGuestEntity(from: createdGuest, in: context)
            try context.save()
        }
    }
    
    public func updateGuest(_ guest: GuestEntity, with details: GuestDTO) async throws {
        guard let guestID = guest.id else {
            throw APIError(error: true, reason: "Cannot update guest: missing ID.")
        }
        
        let updatedGuest = try await apiClient.updateGuest(id: guestID, details)
        
        let context = persistenceController.container.viewContext
        self.updateOrCreateGuestEntity(from: updatedGuest, in: context)
        try context.save()
    }
    
    public func deleteGuest(_ guest: GuestEntity) async throws {
        guard let guestID = guest.id else {
            throw APIError(error: true, reason: "Cannot delete guest: missing ID.")
        }
        
        try await apiClient.deleteGuest(id: guestID)
        
        let context = persistenceController.container.viewContext
        context.delete(guest)
        try context.save()
    }
    
    // MARK: - Places
    
    public func fetchPlace(id: String) async throws -> Place {
        try await apiClient.place(id: id)
    }
    
    public func searchPlaces(_ query: String) async throws -> [PlaceSuggestion] {
        try await apiClient.searchPlaces(query)
    }
    
    // MARK: - User Methods
    
    public func fetchCurrentUser() async throws -> User {
        try await apiClient.currentUser()
    }
    
    public func updateCurrentUser(with details: UpdateUserDTO) async throws -> User {
        try await apiClient.updateCurrentUser(details)
    }
    
    // MARK: - Private Sync Helpers
    
    private func updateOrCreateEventEntity(from eventData: Event, in context: NSManagedObjectContext) {
        let fetchRequest = EventEntity.fetchRequest()
        fetchRequest.predicate = NSPredicate(format: "id == %@", eventData.id as CVarArg)
        
        let entity: EventEntity
        if let existingEntity = try? context.fetch(fetchRequest).first {
            entity = existingEntity
        } else {
            entity = EventEntity(context: context)
            entity.id = eventData.id
        }
        
        entity.name = eventData.name
        entity.notes = eventData.notes
        entity.placeId = eventData.placeId
        entity.startDateTime = eventData.startDateTime
        entity.endDateTime = eventData.endDateTime
        
        if let remoteGuests = eventData.guests {
            var guestEntities = Set<GuestEntity>()
            for guestData in remoteGuests {
                let guestEntity = self.updateOrCreateGuestEntity(from: guestData, in: context)
                guestEntities.insert(guestEntity)
            }
            entity.guests = guestEntities as NSSet
        }
    }
    
    @discardableResult
    private func updateOrCreateGuestEntity(from guestData: Guest, in context: NSManagedObjectContext) -> GuestEntity {
        let fetchRequest = GuestEntity.fetchRequest()
        fetchRequest.predicate = NSPredicate(format: "id == %@", guestData.id as CVarArg)
        
        let entity: GuestEntity
        if let existingEntity = try? context.fetch(fetchRequest).first {
            entity = existingEntity
        } else {
            entity = GuestEntity(context: context)
            entity.id = guestData.id
        }
        
        entity.name = guestData.name
        entity.email = guestData.email
        entity.phone = guestData.phone
        entity.notes = guestData.notes
        
        return entity
    }
}
