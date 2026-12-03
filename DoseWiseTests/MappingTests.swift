import DoseWiseCore
import Foundation
import Testing

@testable import DoseWise

@MainActor
struct MappingTests {
  let draft = MedicationDraft(
    drugName: "Amoxicillin",
    activeIngredients: ["amoxicillin"],
    strength: "500 mg",
    doseAmount: "1 capsule",
    frequency: .threeTimesDaily,
    mealTiming: .withFood,
    durationDays: 10,
    warnings: ["Finish all medication"]
  )

  @Test func medicationRoundTripsItsDraft() {
    let medication = Medication(
      draft: draft,
      schedule: DoseSchedule(times: [TimeOfDay(hour: 8)], weekday: nil),
      startDate: .now,
      endDate: nil,
      sourceText: "label",
      createdByAI: true
    )
    #expect(medication.draft == draft)
    #expect(medication.schedule == DoseSchedule(times: [TimeOfDay(hour: 8)], weekday: nil))
    #expect(medication.activeMedication.ingredients == ["amoxicillin"])
  }

  @Test func applyUpdatesFieldsAndEndDate() {
    let calendar = Calendar(identifier: .gregorian)
    let start = calendar.date(from: DateComponents(year: 2026, month: 12, day: 1, hour: 9))!
    let medication = Medication(
      draft: MedicationDraft(drugName: "Old", frequency: .onceDaily),
      schedule: DoseSchedule(times: [], weekday: nil),
      startDate: start,
      endDate: nil,
      sourceText: nil,
      createdByAI: false
    )
    medication.apply(
      draft, schedule: DoseSchedule(times: [TimeOfDay(hour: 9)], weekday: nil), calendar: calendar)
    #expect(medication.draft == draft)
    #expect(
      medication.endDate
        == calendar.date(from: DateComponents(year: 2026, month: 12, day: 11, hour: 9)))
  }
}
