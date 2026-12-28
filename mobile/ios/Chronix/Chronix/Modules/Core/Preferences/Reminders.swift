//
//  Reminders.swift
//  Chronix
//
//  Local notifications before upcoming events.
//

import CoreData
import UserNotifications

final class Reminders: NSObject, UNUserNotificationCenterDelegate {
    static let shared = Reminders()

    private var center: UNUserNotificationCenter { .current() }

    func requestPermission() async -> Bool {
        (try? await center.requestAuthorization(options: [.alert, .sound])) ?? false
    }

    func cancelAll() {
        center.removeAllPendingNotificationRequests()
    }

    /// Replaces every pending reminder with one for each upcoming event.
    @MainActor func reschedule() {
        center.delegate = self
        cancelAll()
        let defaults = UserDefaults.standard
        guard defaults.bool(forKey: PreferenceKey.remindersOn) else { return }
        let lead = TimeInterval((defaults.object(forKey: PreferenceKey.reminderMinutes) as? Int ?? 30) * 60)

        let request = EventEntity.fetchRequest()
        request.predicate = NSPredicate(format: "startDateTime > %@", Date().addingTimeInterval(lead) as NSDate)
        request.sortDescriptors = [NSSortDescriptor(key: "startDateTime", ascending: true)]
        // iOS keeps at most 64 pending notifications.
        request.fetchLimit = 60
        let events = (try? PersistenceController.shared.container.viewContext.fetch(request)) ?? []

        for event in events {
            guard let id = event.id, let start = event.startDateTime else { continue }
            let content = UNMutableNotificationContent()
            content.title = event.title
            content.body = String(localized: "Starts at \(start.display(date: .omitted, time: .shortened))")
            content.sound = .default
            let delay = max(1, start.timeIntervalSinceNow - lead)
            let trigger = UNTimeIntervalNotificationTrigger(timeInterval: delay, repeats: false)
            center.add(UNNotificationRequest(identifier: id.uuidString, content: content, trigger: trigger))
        }
    }

    // Show reminders while the app is open too.
    func userNotificationCenter(_ center: UNUserNotificationCenter, willPresent notification: UNNotification) async -> UNNotificationPresentationOptions {
        [.banner, .sound]
    }
}
