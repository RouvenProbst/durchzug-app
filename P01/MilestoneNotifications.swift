import Foundation
import OSLog
import UserNotifications

struct MilestoneNotifications {
    private static let prefix = "rauchfrei.milestone."
    private static let logger = Logger(subsystem: "de.rauchfrei.p01", category: "Milestones")

    static func sync(for progress: QuitProgress?) async {
        let center = UNUserNotificationCenter.current()
        let settings = await center.notificationSettings()
        let pending = await center.pendingNotificationRequests()
        guard !Task.isCancelled else { return }
        let authorized = settings.authorizationStatus == .authorized || settings.authorizationStatus == .provisional
        let dates = authorized && progress?.milestoneNotificationsEnabled == true
            ? Set(progress?.upcomingMilestones(at: .now).map(\.date) ?? []) : []
        let desired = Dictionary(uniqueKeysWithValues: dates.map { (prefix + String($0.timeIntervalSince1970), $0) })
        let outdated = pending.map(\.identifier).filter { $0.hasPrefix(prefix) && desired[$0] == nil }
        center.removePendingNotificationRequests(withIdentifiers: outdated)
        let existing = Set(pending.map(\.identifier))

        for (identifier, date) in desired where !existing.contains(identifier) {
            let interval = date.timeIntervalSinceNow
            guard interval > 0 else { continue }
            enqueue(identifier: identifier, interval: interval, center: center)
        }
    }

    private static func enqueue(identifier: String, interval: TimeInterval, center: UNUserNotificationCenter) {
        let content = UNMutableNotificationContent()
        content.title = "Ein neuer Meilenstein"
        content.body = "Schau in der App nach deinem Fortschritt."
        content.sound = .default
        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: max(1, interval), repeats: false)
        let request = UNNotificationRequest(identifier: identifier, content: content, trigger: trigger)
        center.add(request) { error in
            if let error { logger.error("Meilenstein konnte nicht geplant werden: \(error.localizedDescription, privacy: .private)") }
        }
    }
}