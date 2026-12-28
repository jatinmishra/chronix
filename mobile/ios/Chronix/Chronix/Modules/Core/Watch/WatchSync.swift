//
//  WatchSync.swift
//  Chronix
//
//  The watch has its own storage: App Groups do not reach across devices.
//  The phone sends a snapshot of upcoming events over WatchConnectivity and the
//  watch replaces its local copy with it.
//

import CoreData
import WatchConnectivity

/// The event fields the watch needs.
struct WatchEvent: Codable {
    let id: UUID
    let name: String
    let startDateTime: Date
    let endDateTime: Date
    let notes: String?
}

extension Notification.Name {
    /// Posted on the watch after new events were stored.
    static let watchEventsDidChange = Notification.Name("watchEventsDidChange")
}

final class WatchSync: NSObject, WCSessionDelegate {
    static let shared = WatchSync()

    private static let payloadKey = "events"

    func activate() {
        guard WCSession.isSupported() else { return }
        WCSession.default.delegate = self
        WCSession.default.activate()
    }

    #if os(iOS)
    /// Call after local events change. Only the latest snapshot is delivered.
    func push() {
        guard WCSession.isSupported(), WCSession.default.activationState == .activated else { return }

        let context = PersistenceController.shared.container.newBackgroundContext()
        context.perform {
            let request = EventEntity.fetchRequest()
            request.predicate = NSPredicate(format: "endDateTime > %@", Date().addingTimeInterval(-3 * 3600) as NSDate)
            request.sortDescriptors = [NSSortDescriptor(keyPath: \EventEntity.startDateTime, ascending: true)]
            // The application context has a size limit, so send only the next events.
            request.fetchLimit = 50

            do {
                let events = try context.fetch(request).compactMap { event -> WatchEvent? in
                    guard let id = event.id, let start = event.startDateTime, let end = event.endDateTime else { return nil }
                    return WatchEvent(id: id, name: event.name ?? "", startDateTime: start, endDateTime: end,
                                      notes: event.notes.map { String($0.prefix(500)) })
                }
                let data = try JSONEncoder().encode(events)
                try WCSession.default.updateApplicationContext([Self.payloadKey: data])
            } catch {
                print("Failed to send events to the watch: \(error)")
            }
        }
    }

    func sessionDidBecomeInactive(_ session: WCSession) {}

    func sessionDidDeactivate(_ session: WCSession) {
        // The user switched watches.
        session.activate()
    }
    #endif

    #if os(watchOS)
    func session(_ session: WCSession, didReceiveApplicationContext applicationContext: [String: Any]) {
        store(applicationContext)
    }

    private func store(_ applicationContext: [String: Any]) {
        guard let data = applicationContext[Self.payloadKey] as? Data,
              let events = try? JSONDecoder().decode([WatchEvent].self, from: data) else { return }

        let context = PersistenceController.shared.container.newBackgroundContext()
        context.perform {
            do {
                try context.fetch(EventEntity.fetchRequest()).forEach(context.delete)
                for event in events {
                    let entity = EventEntity(context: context)
                    entity.id = event.id
                    entity.name = event.name
                    entity.startDateTime = event.startDateTime
                    entity.endDateTime = event.endDateTime
                    entity.notes = event.notes
                }
                try context.save()
                DispatchQueue.main.async {
                    NotificationCenter.default.post(name: .watchEventsDidChange, object: nil)
                }
            } catch {
                print("Failed to store events from the phone: \(error)")
            }
        }
    }
    #endif

    func session(_ session: WCSession, activationDidCompleteWith activationState: WCSessionActivationState, error: Error?) {
        #if os(iOS)
        push()
        #else
        store(session.receivedApplicationContext)
        #endif
    }
}
