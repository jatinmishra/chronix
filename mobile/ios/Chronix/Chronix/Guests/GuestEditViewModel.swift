//
//  GuestEditViewModel.swift
//  Chronix
//
//  Created by Jatin on 31/07/25.
//

import Foundation
import CoreData

@MainActor
final class GuestEditViewModel: ObservableObject {
    @Published var guestName: String
    @Published var email: String
    @Published var phone: String
    
    @Published var isLoading = false
    @Published var errorMessage: String?
    
    var navigationTitle: String { guest == nil ? "New Guest" : "Edit Guest" }
    
    private var guest: GuestEntity?
    private let dataRepository: DataRepository
    
    init(guest: GuestEntity?, dataRepository: DataRepository) {
        self.guest = guest
        self.dataRepository = dataRepository
        
        self.guestName = guest?.name ?? ""
        self.email = guest?.email ?? ""
        self.phone = guest?.phone ?? ""
    }
    
    convenience init(guest: GuestEntity? = nil) {
        self.init(guest: guest, dataRepository: ChronixDataRepository())
    }
    
    func saveChanges() async -> Bool {
        isLoading = true
        errorMessage = nil
        
        let guestDetails = GuestDTO(
            name: guestName,
            email: email,
            phone: phone.isEmpty ? nil : phone
        )
        
        do {
            if let guest = self.guest {
                // Update existing guest
                try await dataRepository.updateGuest(guest, with: guestDetails)
            } else {
                // Create new guest
                try await dataRepository.createGuest(with: guestDetails)
            }
            isLoading = false
            return true // Success
        } catch {
            errorMessage = "Failed to save guest."
            isLoading = false
            return false // Failure
        }
    }
}
