import DoseWiseCore
import Foundation
import SwiftData

@Model
final class DoseEvent {
  var scheduledAt: Date
  var status: DoseStatus
  var actedAt: Date?
  var notificationID: String
  var medication: Medication?

  init(scheduledAt: Date, status: DoseStatus = .pending, medication: Medication) {
    self.scheduledAt = scheduledAt
    self.status = status
    self.actedAt = nil
    self.notificationID = UUID().uuidString
    self.medication = medication
  }
}
