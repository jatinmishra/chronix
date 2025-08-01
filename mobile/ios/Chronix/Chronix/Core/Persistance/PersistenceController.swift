//
//  PersistenceController.swift
//  Chronix
//
//  Created by Jatin on 31/07/25.
//

import CoreData

/// Manages the CoreData stack for the application.
public class PersistenceController {
    public static let shared = PersistenceController()

    public let container: NSPersistentCloudKitContainer

    private init(inMemory: Bool = false) {
        container = NSPersistentCloudKitContainer(name: "Chronix")
        if inMemory {
            container.persistentStoreDescriptions.first!.url = URL(fileURLWithPath: "/dev/null")
        }
        container.loadPersistentStores(completionHandler: { (storeDescription, error) in
            if let error = error as NSError? {
                fatalError("Unresolved error \(error), \(error.userInfo)")
            }
        })
        container.viewContext.automaticallyMergesChangesFromParent = true
    }
    
    /// A specific controller for SwiftUI previews, using an in-memory store.
    public static var preview: PersistenceController = {
        let result = PersistenceController(inMemory: true)
        let viewContext = result.container.viewContext
        // Add sample data for previews here if needed
        return result
    }()
}
