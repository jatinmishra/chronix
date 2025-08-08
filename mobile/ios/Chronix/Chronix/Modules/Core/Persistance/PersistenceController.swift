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
    
    /// Deletes all event and guest data from the Core Data store.
    public func deleteAllData() {
        let context = container.viewContext
        
        let entityNames = ["EventEntity", "GuestEntity"]
        
        for entityName in entityNames {
            let fetchRequest: NSFetchRequest<NSFetchRequestResult> = NSFetchRequest(entityName: entityName)
            let deleteRequest = NSBatchDeleteRequest(fetchRequest: fetchRequest)
            
            do {
                try context.execute(deleteRequest)
            } catch let error as NSError {
                print("Error deleting data for entity \(entityName): \(error), \(error.userInfo)")
            }
        }
        
        // Save the changes to persist the deletions.
        do {
            try context.save()
        } catch {
            print("Error saving context after deleting all data: \(error)")
        }
    }
}
