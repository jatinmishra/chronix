//
//  EventDetailViewModel.swift
//  Chronix
//
//  Created by Jatin on 31/07/25.
//

import Foundation
import Combine

@MainActor
public final class EventDetailViewModel: ObservableObject {
    @Published var event: EventEntity
    @Published var isLoading = false
    @Published var errorMessage: String?
    @Published var showingEditSheet = false
    @Published var place: Place?
    @Published var placeFailed = false
    
    // This publisher will signal the view when deletion is successful.
    public let onDeletionSuccess = PassthroughSubject<Void, Never>()
    
    private let dataRepository: DataRepository
    
    // 1. Main initializer for dependency injection
    public init(event: EventEntity, dataRepository: DataRepository) {
        self.event = event
        self.dataRepository = dataRepository
    }
    
    // 2. Convenience initializer for the UI to use
    public convenience init(event: EventEntity) {
        self.init(event: event, dataRepository: ChronixDataRepository())
    }
    
    func loadPlace() async {
        placeFailed = false
        guard let placeId = event.placeId else {
            place = nil
            return
        }
        do {
            place = try await dataRepository.fetchPlace(id: placeId)
        } catch {
            place = nil
            placeFailed = true
        }
    }
    
    func deleteEvent() {
        isLoading = true
        errorMessage = nil
        
        Task {
            do {
                try await dataRepository.deleteEvent(event)
                // On success, send a signal on the publisher.
                onDeletionSuccess.send()
            } catch {
                errorMessage = (error as? APIError)?.reason ?? String(localized: "Failed to delete the event.")
            }
            isLoading = false
        }
    }
}
