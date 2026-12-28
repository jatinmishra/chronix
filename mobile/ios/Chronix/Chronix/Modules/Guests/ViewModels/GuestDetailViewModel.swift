//
//  GuestDetailViewModel.swift
//  Chronix
//
//  Created by Jatin on 31/07/25.
//

import Foundation
import Combine

@MainActor
public final class GuestDetailViewModel: ObservableObject {
    @Published var guest: GuestEntity
    @Published var isLoading = false
    @Published var errorMessage: String?
    @Published var showingEditSheet = false
    
    public let onDeletionSuccess = PassthroughSubject<Void, Never>()
    
    private let dataRepository: DataRepository
    
    public init(guest: GuestEntity, dataRepository: DataRepository) {
        self.guest = guest
        self.dataRepository = dataRepository
    }
    
    public convenience init(guest: GuestEntity) {
        self.init(guest: guest, dataRepository: ChronixDataRepository())
    }
    
    func deleteGuest() {
        isLoading = true
        errorMessage = nil
        
        Task {
            do {
                try await dataRepository.deleteGuest(guest)
                onDeletionSuccess.send()
            } catch {
                errorMessage = (error as? APIError)?.reason ?? String(localized: "Failed to delete the guest.")
            }
            isLoading = false
        }
    }
}
