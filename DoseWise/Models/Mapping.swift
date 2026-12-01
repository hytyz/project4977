import DoseWiseCore
import Foundation

extension Medication {
  var draft: MedicationDraft {
    MedicationDraft(
      drugName: drugName,
      activeIngredients: activeIngredients,
      strength: strength,
      doseAmount: doseAmount,
      frequency: frequency,
      intervalHours: intervalHours,
      mealTiming: mealTiming,
      durationDays: durationDays,
      warnings: warnings
    )
  }

  var schedule: DoseSchedule {
    DoseSchedule(times: doseTimes, weekday: weekday)
  }

  var activeMedication: ActiveMedication {
    ActiveMedication(id: reference.uuidString, name: drugName, ingredients: activeIngredients)
  }

  func apply(_ draft: MedicationDraft, schedule: DoseSchedule, calendar: Calendar) {
    drugName = draft.drugName
    activeIngredients = draft.activeIngredients
    strength = draft.strength
    doseAmount = draft.doseAmount
    frequency = draft.frequency
    intervalHours = draft.intervalHours
    mealTiming = draft.mealTiming
    durationDays = draft.durationDays
    warnings = draft.warnings
    doseTimes = schedule.times
    weekday = schedule.weekday
    endDate = ScheduleBuilder.endDate(
      start: startDate, durationDays: draft.durationDays, calendar: calendar)
  }
}

extension DoseEvent {
  var record: DoseRecord {
    DoseRecord(
      id: notificationID,
      medicationID: medication?.reference.uuidString ?? "",
      scheduledAt: scheduledAt,
      status: status
    )
  }

  var scheduledDose: ScheduledDose {
    ScheduledDose(id: notificationID, scheduledAt: scheduledAt)
  }
}
