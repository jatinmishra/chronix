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
        isLoading = true
        errorMessage = nil
        
        Task {
            do {
                try await dataRepository.refreshGuests()
            } catch {
                errorMessage = (error as? APIError)?.reason ?? "Failed to fetch guests."
            }
            isLoading = false
        }
    }
}
