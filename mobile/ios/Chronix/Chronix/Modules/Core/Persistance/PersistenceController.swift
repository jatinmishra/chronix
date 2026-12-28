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

    public let container: NSPersistentContainer

    /// The one queue for background writes, so two refreshes cannot insert the same row twice.
    private(set) lazy var syncContext: NSManagedObjectContext = {
        let context = container.newBackgroundContext()
        context.mergePolicy = NSMergeByPropertyObjectTrumpMergePolicy
        return context
    }()

    /// Changes when the local data is wiped. Changed only on `syncContext`.
    private(set) var generation = 0

    private init(inMemory: Bool = false) {
        container = NSPersistentContainer(name: "Chronix")
        if inMemory {
            container.persistentStoreDescriptions.first!.url = URL(fileURLWithPath: "/dev/null")
        } else {
            let groupID = "group.com.jatin.chronix"
            guard let fileContainer = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: groupID) else {
                fatalError("Unable to create container URL for App Group ID: \(groupID)")
            }

            let storeURL = fileContainer.appendingPathComponent("Chronix.sqlite")
            let storeDescription = NSPersistentStoreDescription(url: storeURL)
            container.persistentStoreDescriptions = [storeDescription]
        }
        container.loadPersistentStores(completionHandler: { (storeDescription, error) in
            if let error = error as NSError? {
                fatalError("Unresolved error \(error), \(error.userInfo)")
            }
        })
        container.viewContext.automaticallyMergesChangesFromParent = true
        if !inMemory { Self.deleteStoreFromBeforeAppGroup() }
    }

    /// Earlier versions kept the store outside the App Group. It is never read again,
    /// and it still holds guest details, so remove it.
    private static func deleteStoreFromBeforeAppGroup() {
        let old = NSPersistentContainer.defaultDirectoryURL().appendingPathComponent("Chronix.sqlite")
        for suffix in ["", "-wal", "-shm"] {
            try? FileManager.default.removeItem(atPath: old.path + suffix)
        }
    }
    
    /// Deletes all event and guest data from the Core Data store.
    public func deleteAllData() {
        syncContext.performAndWait { generation += 1 }
        let context = container.viewContext
        do {
            for entityName in ["EventEntity", "GuestEntity"] {
                let request = NSFetchRequest<NSManagedObject>(entityName: entityName)
                try context.fetch(request).forEach(context.delete)
            }
            try context.save()
        } catch {
            print("Failed to delete local data: \(error)")
        }
    }
}
