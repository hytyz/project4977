import DoseWiseCore
import SwiftData
import UIKit
import UserNotifications

final class AppDelegate: NSObject, UIApplicationDelegate, UNUserNotificationCenterDelegate {
  func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil
  ) -> Bool {
    UNUserNotificationCenter.current().delegate = self
    ReminderService.registerCategory()
    return true
  }

  nonisolated func userNotificationCenter(
    _ center: UNUserNotificationCenter,
    willPresent notification: UNNotification
  ) async -> UNNotificationPresentationOptions {
    [.banner, .list, .sound]
  }

  nonisolated func userNotificationCenter(
    _ center: UNUserNotificationCenter,
    didReceive response: UNNotificationResponse
  ) async {
    let id = response.notification.request.identifier
    let status: DoseStatus? =
      switch response.actionIdentifier {
      case ReminderAction.taken: .taken
      case ReminderAction.skip: .skipped
      default: nil
      }
    guard let status else { return }
    await Self.record(id, as: status)
  }

  @MainActor
  private static func record(_ notificationID: String, as status: DoseStatus) {
    guard let context = DataStore.container?.mainContext else { return }
    let store = MedicationStore(context: context)
    guard let dose = try? store.doses().first(where: { $0.notificationID == notificationID })
    else { return }
    try? store.record(dose, as: status)
  }
}
