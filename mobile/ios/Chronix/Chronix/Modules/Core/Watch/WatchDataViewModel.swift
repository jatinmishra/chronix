//
//  WatchDataViewModel.swift
//  Chronix
//
//  Created by Jatin on 08/09/25.
//

import Foundation
import CoreData

/// An ObservableObject that provides filtered event data for the watchOS app.
@MainActor
public class WatchDataViewModel: ObservableObject {
    /// The currently active event, if one exists.
    @Published public var currentEvent: EventEntity?
    
    /// A list of upcoming events (which also includes recently-ended events).
    @Published public var upcomingEvents: [EventEntity] = []

    private let viewContext: NSManagedObjectContext

    public init(context: NSManagedObjectContext = PersistenceController.shared.container.viewContext) {
        self.viewContext = context
        fetchEvents()
    }
    
    /// Splits stored events into the running one and the rest. Events that
    /// ended in the last three hours are still listed.
    public func fetchEvents() {
        let now = Date()
        let request = EventEntity.fetchRequest()
        request.sortDescriptors = [NSSortDescriptor(keyPath: \EventEntity.startDateTime, ascending: true)]
        request.predicate = NSPredicate(format: "endDateTime > %@", now.addingTimeInterval(-3 * 3600) as NSDate)

        do {
            let events = try viewContext.fetch(request)
            currentEvent = events.first { event in
                guard let start = event.startDateTime, let end = event.endDateTime else { return false }
                return start <= now && end > now
            }
            upcomingEvents = events.filter { $0.objectID != currentEvent?.objectID }
        } catch {
            print("Failed to fetch events for watch: \(error)")
            currentEvent = nil
            upcomingEvents = []
        }
    }
}
