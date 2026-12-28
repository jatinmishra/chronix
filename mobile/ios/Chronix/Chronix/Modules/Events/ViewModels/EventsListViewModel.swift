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
        Task { await refresh() }
    }
    
    /// Also used by pull-to-refresh, which waits for it to finish.
    func refresh() async {
        isLoading = true
        errorMessage = nil
        do {
            try await dataRepository.refreshEvents()
        } catch {
            errorMessage = (error as? APIError)?.reason ?? String(localized: "Could not reach the server. Showing saved events.")
        }
        isLoading = false
    }
}
