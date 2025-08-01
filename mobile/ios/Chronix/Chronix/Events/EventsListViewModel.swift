//
//  EventsListViewModel.swift
//  Chronix
//
//  Created by Jatin on 31/07/25.
//

import Foundation
import Combine

@MainActor
public final class EventsListViewModel: ObservableObject {
    @Published var isLoading = false
    @Published var errorMessage: String?
    
    private let dataRepository: DataRepository
    
    // 1. Main initializer for dependency injection
    public init(dataRepository: DataRepository) {
        self.dataRepository = dataRepository
    }
    
    // 2. Convenience initializer for the UI to use
    public convenience init() {
        self.init(dataRepository: ChronixDataRepository())
    }
    
    /// Triggers a data refresh from the backend.
    func refreshData() {
        isLoading = true
        errorMessage = nil
        
        Task {
            do {
                try await dataRepository.refreshEvents()
            } catch {
                errorMessage = (error as? APIError)?.reason ?? "Failed to fetch events."
            }
            isLoading = false
        }
    }
}
