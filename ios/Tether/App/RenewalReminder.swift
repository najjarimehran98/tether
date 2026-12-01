import Foundation
import UserNotifications

/// Local reminders before a free 7-day signature runs out (the app stops opening then). Replaced on every return to
/// the app, so a renewal removes the old ones; never for longer signatures (a paid account's, TestFlight, App Store).
enum RenewalReminder {
    static let prefix = "renew."

    /// 09:00 local on each of the last two days before expiry, only times still ahead and before expiry; empty for a
    /// signature that lasts longer than 8 days.
    static func dates(expiry: Date?, created: Date?, now: Date, calendar: Calendar = .current) -> [Date] {
        guard let expiry, let created, expiry.timeIntervalSince(created) <= 8 * 86_400 else { return [] }
        let lastDay = calendar.startOfDay(for: expiry)
        return [2, 1].compactMap { back -> Date? in
            guard let day = calendar.date(byAdding: .day, value: -back, to: lastDay),
                  let at = calendar.date(bySettingHour: 9, minute: 0, second: 0, of: day) else { return nil }
            return at > now && at < expiry ? at : nil
        }
    }

    /// Replaces the pending reminders with those for this build's signature.
    static func refresh() {
        let center = UNUserNotificationCenter.current()
        let wanted = dates(expiry: Signing.expiry, created: Signing.created, now: Date())
        center.getPendingNotificationRequests { requests in
            center.removePendingNotificationRequests(withIdentifiers: requests.map(\.identifier).filter { $0.hasPrefix(prefix) })
            guard let expiry = Signing.expiry else { return }
            for at in wanted {
                let content = UNMutableNotificationContent()
                let days = max(1, Int(ceil(expiry.timeIntervalSince(at) / 86_400)))
                content.title = String(localized: "Renew the app soon")
                content.body = String(format: String(localized: "It stops opening in %lld day(s). Install it again from your Mac or your sideloading app; your data is kept."), days)
                let when = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: at)
                center.add(UNNotificationRequest(identifier: prefix + String(Int(at.timeIntervalSince1970)), content: content,
                                                 trigger: UNCalendarNotificationTrigger(dateMatching: when, repeats: false)))
            }
        }
    }
}
