import DoseWiseCore
import Foundation
import SwiftData

@Model
final class Medication {
  var reference: UUID
  var drugName: String
  var activeIngredients: [String]
  var strength: String?
  var doseAmount: String?
  var frequency: DoseFrequency
  var intervalHours: Int?
  var mealTiming: MealTiming
  var durationDays: Int?
  var warnings: [String]
  var doseTimes: [TimeOfDay]
  var weekday: Int?
  var startDate: Date
  var endDate: Date?
  var isActive: Bool
  var sourceText: String?
  var createdByAI: Bool
  @Relationship(deleteRule: .cascade, inverse: \DoseEvent.medication)
  var doses: [DoseEvent] = []

  init(
    draft: MedicationDraft,
    schedule: DoseSchedule,
    startDate: Date,
    endDate: Date?,
    sourceText: String?,
    createdByAI: Bool
  ) {
    self.reference = UUID()
    self.drugName = draft.drugName
    self.activeIngredients = draft.activeIngredients
    self.strength = draft.strength
    self.doseAmount = draft.doseAmount
    self.frequency = draft.frequency
    self.intervalHours = draft.intervalHours
    self.mealTiming = draft.mealTiming
    self.durationDays = draft.durationDays
    self.warnings = draft.warnings
    self.doseTimes = schedule.times
    self.weekday = schedule.weekday
    self.startDate = startDate
    self.endDate = endDate
    self.isActive = true
    self.sourceText = sourceText
    self.createdByAI = createdByAI
  }
}
