//
//  defining.swift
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
    func fetchCurrentUser() async throws -> User // New
    func updateCurrentUser(with details: UpdateUserDTO) async throws -> User
}

/// The main implementation of the DataRepository.
@MainActor
public final class ChronixDataRepository: DataRepository, ObservableObject {
    private let apiClient: APIClient
    private let persistenceController: PersistenceController
    private let keychainService: KeychainService
    
    public init(apiClient: APIClient = ChronixAPIClient(),
                persistenceController: PersistenceController = .shared,
                keychainService: KeychainService = .shared) {
        self.apiClient = apiClient
        self.persistenceController = persistenceController
        self.keychainService = keychainService
    }
    
    /// Creates a new event on the backend and saves it to the local Core Data store.
    public func createEvent(with details: EventDTO) async throws {
        guard let token = keychainService.getToken() else {
            throw APIError(error: true, reason: "User not authenticated.")
        }
        
        var request = try (apiClient as! ChronixAPIClient).request(for: .events, method: .POST, body: details)
        request.addValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        
        let createdEventFromAPI: Event = try await apiClient.execute(request)
        
        // Sync the newly created event to Core Data
        let context = persistenceController.container.newBackgroundContext()
        try await context.perform {
            self.updateOrCreateEventEntity(from: createdEventFromAPI, in: context)
            try context.save()
        }
    }
    
    /// Fetches events from the backend API and syncs them with the local Core Data store.
    public func refreshEvents() async throws {
        guard let token = keychainService.getToken() else {
            throw APIError(error: true, reason: "User not authenticated.")
        }
        
        var request = try (apiClient as! ChronixAPIClient).request(for: .events, method: .GET)
        request.addValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        
        let remoteEvents: [Event] = try await apiClient.execute(request)
        
        let context = persistenceController.container.newBackgroundContext()
        try await context.perform {
            for eventData in remoteEvents {
                self.updateOrCreateEventEntity(from: eventData, in: context)
            }
            try context.save()
        }
    }
    
    /// Fetches all guests from the backend and syncs them with the local Core Data store.
    public func refreshGuests() async throws {
        guard let token = keychainService.getToken() else {
            throw APIError(error: true, reason: "User not authenticated.")
        }
        
        var request = try (apiClient as! ChronixAPIClient).request(for: .guests, method: .GET)
        request.addValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        
        let remoteGuests: [Guest] = try await apiClient.execute(request)
        
        let context = persistenceController.container.newBackgroundContext()
        try await context.perform {
            for guestData in remoteGuests {
                self.updateOrCreateGuestEntity(from: guestData, in: context)
            }
            try context.save()
        }
    }
    
    /// Updates a specific event on the backend and then syncs the changes to Core Data.
    public func updateEvent(_ event: EventEntity, with details: EventDTO) async throws {
        guard let token = keychainService.getToken(), let eventID = event.id else {
            throw APIError(error: true, reason: "Cannot update event: missing token or ID.")
        }
        
        let endpointPath = "events/\(eventID.uuidString)"
        var request = try (apiClient as! ChronixAPIClient).request(for: .custom(path: endpointPath), method: .PUT, body: details)
        request.addValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        
        let updatedEventFromAPI: Event = try await apiClient.execute(request)
        
        let context = persistenceController.container.viewContext
        event.name = updatedEventFromAPI.name
        event.notes = updatedEventFromAPI.notes
        event.startDateTime = updatedEventFromAPI.startDateTime
        event.endDateTime = updatedEventFromAPI.endDateTime
        
        // This is the crucial sync logic on the iOS side
        if let remoteGuests = updatedEventFromAPI.guests, !remoteGuests.isEmpty {
            let guestIDs = remoteGuests.map { $0.id }
            let fetchRequest = GuestEntity.fetchRequest()
            fetchRequest.predicate = NSPredicate(format: "id IN %@", guestIDs)
            
            let localGuestEntities = try context.fetch(fetchRequest)
            event.guests = NSSet(array: localGuestEntities)
        } else {
            event.guests = []
        }
        
        try context.save()
    }
    
    /// Deletes a specific event from the backend and then from the local Core Data store.
    public func deleteEvent(_ event: EventEntity) async throws {
        guard let token = keychainService.getToken(), let eventID = event.id else {
            throw APIError(error: true, reason: "Cannot delete event: missing token or ID.")
        }
        
        let endpointPath = "events/\(eventID.uuidString)"
        var request = try (apiClient as! ChronixAPIClient).request(for: .custom(path: endpointPath), method: .DELETE)
        request.addValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        
        try await (apiClient as! ChronixAPIClient).execute(request)
        
        let context = persistenceController.container.viewContext
        context.delete(event)
        try context.save()
    }
    
    public func createGuest(with details: GuestDTO) async throws {
        guard let token = keychainService.getToken() else {
            throw APIError(error: true, reason: "User not authenticated.")
        }
        
        var request = try (apiClient as! ChronixAPIClient).request(for: .guests, method: .POST, body: details)
        request.addValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        
        let createdGuest: Guest = try await apiClient.execute(request)
        
        let context = persistenceController.container.newBackgroundContext()
        try await context.perform {
            self.updateOrCreateGuestEntity(from: createdGuest, in: context)
            try context.save()
        }
    }
    
    public func updateGuest(_ guest: GuestEntity, with details: GuestDTO) async throws {
        guard let token = keychainService.getToken(), let guestID = guest.id else {
            throw APIError(error: true, reason: "Cannot update guest: missing token or ID.")
        }
        
        let endpointPath = "guests/\(guestID.uuidString)"
        var request = try (apiClient as! ChronixAPIClient).request(for: .custom(path: endpointPath), method: .PUT, body: details)
        request.addValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        
        let updatedGuest: Guest = try await apiClient.execute(request)
        
        let context = persistenceController.container.viewContext
        self.updateOrCreateGuestEntity(from: updatedGuest, in: context)
        try context.save()
    }
    
    /// Deletes a specific guest from the backend and then from the local Core Data store.
    public func deleteGuest(_ guest: GuestEntity) async throws {
        guard let token = keychainService.getToken(), let guestID = guest.id else {
            throw APIError(error: true, reason: "Cannot delete guest: missing token or ID.")
        }
        
        let endpointPath = "guests/\(guestID.uuidString)"
        var request = try (apiClient as! ChronixAPIClient).request(for: .custom(path: endpointPath), method: .DELETE)
        request.addValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        
        try await (apiClient as! ChronixAPIClient).execute(request)
        
        let context = persistenceController.container.viewContext
        context.delete(guest)
        try context.save()
    }
    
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
        entity.startDateTime = eventData.startDateTime
        entity.endDateTime = eventData.endDateTime
    }
    
    private func updateOrCreateGuestEntity(from guestData: Guest, in context: NSManagedObjectContext) {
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
    }
    
    public func fetchCurrentUser() async throws -> User {
        guard let token = keychainService.getToken() else {
            throw APIError(error: true, reason: "User not authenticated.")
        }
        
        // The endpoint for the user profile is "users/profile"
        var request = try (apiClient as! ChronixAPIClient).request(for: .custom(path: "users/profile"), method: .GET)
        request.addValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        
        // Execute the request and decode the response into our local User model.
        // The backend's PublicUserDTO has the same structure, so it decodes correctly.
        let user: User = try await apiClient.execute(request)
        return user
    }
    
    public func updateCurrentUser(with details: UpdateUserDTO) async throws -> User {
        guard let token = keychainService.getToken() else {
            throw APIError(error: true, reason: "User not authenticated.")
        }
        
        var request = try (apiClient as! ChronixAPIClient).request(for: .custom(path: "users/profile"), method: .PUT, body: details)
        request.addValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        
        let updatedUser: User = try await apiClient.execute(request)
        return updatedUser
    }
}
