import DoseWiseCore
import Foundation
import UserNotifications

enum ReminderAction {
  static let category = "DOSE"
  static let taken = "TAKEN"
  static let skip = "SKIP"
}

@MainActor
struct ReminderService {
  private var center: UNUserNotificationCenter { .current() }

  static func registerCategory() {
    let taken = UNNotificationAction(
      identifier: ReminderAction.taken, title: String(localized: "Taken"), options: [])
    let skip = UNNotificationAction(
      identifier: ReminderAction.skip, title: String(localized: "Skip"), options: [])
    UNUserNotificationCenter.current().setNotificationCategories([
      UNNotificationCategory(
        identifier: ReminderAction.category, actions: [taken, skip], intentIdentifiers: [])
    ])
  }

  func isAllowed() async -> Bool {
    let status = await center.notificationSettings().authorizationStatus
    return status == .authorized || status == .provisional || status == .ephemeral
  }

  func sync(doses: [DoseEvent], leadMinutes: Int, now: Date = .now) async {
    let upcoming = doses.filter { $0.status == .pending && $0.medication?.isActive == true }
    let pending = await pendingIDs()
    guard !upcoming.isEmpty || !pending.isEmpty else { return }
    if await center.notificationSettings().authorizationStatus == .notDetermined {
      _ = try? await center.requestAuthorization(options: [.alert, .sound, .badge])
    }
    let lead = TimeInterval(leadMinutes * 60)
    let byID = Dictionary(upcoming.map { ($0.notificationID, $0) }, uniquingKeysWith: { a, _ in a })
    let plan = ReminderPlanner.plan(
      upcoming: upcoming.map {
        ScheduledDose(id: $0.notificationID, scheduledAt: $0.scheduledAt.addingTimeInterval(-lead))
      },
      pending: pending,
      now: now
    )
    center.removePendingNotificationRequests(withIdentifiers: plan.toRemove)
    for scheduled in plan.toAdd {
      guard let dose = byID[scheduled.id] else { continue }
      try? await center.add(request(for: dose, firingAt: scheduled.scheduledAt))
    }
  }

  private func pendingIDs() async -> Set<String> {
    Set(await center.pendingNotificationRequests().map(\.identifier))
  }

  private func request(for dose: DoseEvent, firingAt date: Date) -> UNNotificationRequest {
    let content = UNMutableNotificationContent()
    content.title = dose.medication?.drugName ?? String(localized: "Medication")
    content.body = [
      dose.medication?.doseAmount,
      dose.medication.map { $0.mealTiming == .noInstruction ? nil : $0.mealTiming.label } ?? nil,
      dose.scheduledAt.formatted(date: .omitted, time: .shortened),
    ]
    .compactMap { $0 }
    .joined(separator: " · ")
    content.sound = .default
    content.categoryIdentifier = ReminderAction.category
    let components = Calendar.current.dateComponents(
      [.year, .month, .day, .hour, .minute], from: date)
    return UNNotificationRequest(
      identifier: dose.notificationID,
      content: content,
      trigger: UNCalendarNotificationTrigger(dateMatching: components, repeats: false)
    )
  }
}
