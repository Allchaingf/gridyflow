//
//  NotificationManager.swift
//  GridyFlow
//
//  Thin wrapper around UNUserNotificationCenter for real local reminders
//  (check level, coordinate light, buy tiles/profile, re-inspect). No push,
//  no server — purely local, so the app needs no special entitlement.
//

import Foundation
import UserNotifications

final class NotificationManager: ObservableObject {
    static let shared = NotificationManager()

    @Published var authorized: Bool = false

    private init() { refreshStatus() }

    func requestAuthorization(_ completion: ((Bool) -> Void)? = nil) {
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge]) { granted, _ in
            DispatchQueue.main.async {
                self.authorized = granted
                completion?(granted)
            }
        }
    }

    func refreshStatus() {
        UNUserNotificationCenter.current().getNotificationSettings { settings in
            DispatchQueue.main.async {
                self.authorized = settings.authorizationStatus == .authorized ||
                                  settings.authorizationStatus == .provisional
            }
        }
    }

    /// Schedule a reminder. Requests permission first if needed.
    func schedule(_ reminder: CeilingReminder) {
        let body: (UNAuthorizationStatus) -> Void = { _ in
            let content = UNMutableNotificationContent()
            content.title = "Gridy Flow"
            content.subtitle = reminder.type.label
            content.body = reminder.ceilingTitle.isEmpty
                ? "Reminder for your suspended ceiling."
                : "Ceiling: \(reminder.ceilingTitle)"
            content.sound = .default

            let comps = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: reminder.date)
            let trigger = UNCalendarNotificationTrigger(dateMatching: comps, repeats: false)
            let request = UNNotificationRequest(identifier: reminder.notificationId, content: content, trigger: trigger)
            UNUserNotificationCenter.current().add(request, withCompletionHandler: nil)
        }

        UNUserNotificationCenter.current().getNotificationSettings { settings in
            if settings.authorizationStatus == .notDetermined {
                self.requestAuthorization { granted in if granted { body(.authorized) } }
            } else if settings.authorizationStatus == .authorized || settings.authorizationStatus == .provisional {
                body(.authorized)
            } else {
                // Not allowed — still request so the user gets the system prompt.
                self.requestAuthorization { granted in if granted { body(.authorized) } }
            }
        }
    }

    func cancel(id: String) {
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: [id])
    }

    func cancelAll() {
        UNUserNotificationCenter.current().removeAllPendingNotificationRequests()
    }
}
