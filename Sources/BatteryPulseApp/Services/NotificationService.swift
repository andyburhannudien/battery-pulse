import Foundation
import UserNotifications

enum NotificationService {
    static func requestPermissionIfBundled() {
        guard AppEnvironment.isBundled else { return }
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound]) { _, _ in }
    }

    static func send(title: String, body: String) {
        guard AppEnvironment.isBundled else { return }
        let content = UNMutableNotificationContent()
        content.title = title
        content.body = body
        content.sound = .default

        let request = UNNotificationRequest(
            identifier: UUID().uuidString,
            content: content,
            trigger: nil
        )
        UNUserNotificationCenter.current().add(request)
    }

    static func authorizationStatusString(completion: @escaping (String) -> Void) {
        guard AppEnvironment.isBundled else {
            completion("Unavailable (unbundled)")
            return
        }
        UNUserNotificationCenter.current().getNotificationSettings { settings in
            let text: String
            switch settings.authorizationStatus {
            case .authorized: text = "Authorized"
            case .denied: text = "Denied"
            case .notDetermined: text = "Not Requested"
            case .provisional: text = "Provisional"
            case .ephemeral: text = "Ephemeral"
            @unknown default: text = "Unknown"
            }
            DispatchQueue.main.async {
                completion(text)
            }
        }
    }
}
