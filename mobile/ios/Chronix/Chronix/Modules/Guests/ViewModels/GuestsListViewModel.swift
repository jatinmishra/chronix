//
//  GuestsListViewModel.swift
//  Chronix
//
//  Created by Jatin on 31/07/25.
//

import Foundation
import Combine

@MainActor
public final class GuestsListViewModel: ObservableObject {
    @Published var isLoading = false
    @Published var errorMessage: String?
    
    private let dataRepository: DataRepository

    public init(dataRepository: DataRepository) {
        self.dataRepository = dataRepository
    }
    
    public convenience init() {
        self.init(dataRepository: ChronixDataRepository())
    }
    
    func refreshData() {
        Task { await refresh() }
    }
    
    func refresh() async {
        isLoading = true
        errorMessage = nil
        do {
            try await dataRepository.refreshGuests()
        } catch {
            errorMessage = (error as? APIError)?.reason ?? String(localized: "Could not reach the server. Showing saved guests.")
        }
        isLoading = false
    }
}
