// Tells you when auto-sort has moved files, with a button to put them back.

import UserNotifications

@MainActor
final class Notifier: NSObject, UNUserNotificationCenterDelegate {
    var onPutBack: (String) -> Void = { _ in }
    var onOpen: () -> Void = {}
    private let centre = UNUserNotificationCenter.current()

    override init() {
        super.init()
        centre.delegate = self
        let back = UNNotificationAction(identifier: "back", title: "Put Back")
        centre.setNotificationCategories([UNNotificationCategory(identifier: "sort", actions: [back], intentIdentifiers: [])])
    }

    // macOS shows its question once. Stow asks when you turn auto-sort on.
    func ask() { Task { _ = try? await centre.requestAuthorization(options: [.alert]) } }

    func tell(_ sort: Sorted, from place: Place) {
        let content = UNMutableNotificationContent()
        content.title = "Moved \(counted(sort.moves.count)) from \(place.called)"
        content.body = sort.moves.count == 1 ? "\(sort.moves[0].name) is in \(sort.moves[0].folder)."
            : "They are in \(Set(sort.moves.map(\.folder)).sorted().formatted(.list(type: .and)))."
        content.categoryIdentifier = "sort"
        content.userInfo = ["sort": sort.id]
        centre.add(UNNotificationRequest(identifier: sort.id, content: content, trigger: nil))
    }

    nonisolated func userNotificationCenter(_ center: UNUserNotificationCenter, didReceive response: UNNotificationResponse) async {
        let sort = response.notification.request.content.userInfo["sort"] as? String
        let action = response.actionIdentifier
        await MainActor.run {
            if action == "back", let sort { onPutBack(sort) } else if action == UNNotificationDefaultActionIdentifier { onOpen() }
        }
    }

    // Also when the Stow window is in front.
    nonisolated func userNotificationCenter(_ center: UNUserNotificationCenter, willPresent notification: UNNotification) async -> UNNotificationPresentationOptions { [.banner, .list] }
}
