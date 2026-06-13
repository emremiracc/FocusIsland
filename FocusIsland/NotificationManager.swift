import Foundation
import UserNotifications
import AppKit

final class NotificationManager: NSObject, UNUserNotificationCenterDelegate {
    static let shared = NotificationManager()

    private override init() {
        super.init()
        UNUserNotificationCenter.current().delegate = self
    }

    func requestPermission() {
        let center = UNUserNotificationCenter.current()
        center.delegate = self

        center.getNotificationSettings { settings in
            print("Notification status:", settings.authorizationStatus.rawValue)

            if settings.authorizationStatus != .authorized {
                center.requestAuthorization(options: [.alert, .sound, .badge]) { granted, error in
                    print("Notification permission granted:", granted)
                    if let error {
                        print("Notification permission error:", error)
                    }
                }
            }
        }
    }

    func send(title: String, body: String) {
        let center = UNUserNotificationCenter.current()

        center.getNotificationSettings { settings in
            print("Before sending notification status:", settings.authorizationStatus.rawValue)

            let content = UNMutableNotificationContent()
            content.title = title
            content.body = body
            content.sound = .default

            let trigger = UNTimeIntervalNotificationTrigger(timeInterval: 0.1, repeats: false)

            let request = UNNotificationRequest(
                identifier: UUID().uuidString,
                content: content,
                trigger: trigger
            )

            center.add(request) { error in
                if let error {
                    print("Notification send error:", error)
                } else {
                    print("Notification request added")
                }
            }

            DispatchQueue.main.async {
                NSSound.beep()
            }
        }
    }

    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification,
        withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void
    ) {
        print("willPresent notification")
        completionHandler([.banner, .list, .sound])
    }
}
