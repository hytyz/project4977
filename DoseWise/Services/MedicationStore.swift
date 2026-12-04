import DoseWiseCore
import Foundation
import SwiftData

enum StoreError: Error {
  case saveFailed
  case loadFailed

  var message: String {
    switch self {
    case .saveFailed: String(localized: "Your change couldn't be saved. Please try again.")
    case .loadFailed: String(localized: "Your medications couldn't be loaded.")
    }
  }
}

@MainActor
struct MedicationStore {
  let context: ModelContext
  var calendar: Calendar = .current

  @discardableResult
  func add(
    _ draft: MedicationDraft,
    schedule: DoseSchedule,
    sourceText: String?,
    createdByAI: Bool,
    now: Date = .now
  ) throws(StoreError) -> Medication {
    let medication = Medication(
      draft: draft,
      schedule: schedule,
      startDate: now,
      endDate: ScheduleBuilder.endDate(
        start: now, durationDays: draft.durationDays, calendar: calendar),
      sourceText: sourceText,
      createdByAI: createdByAI
    )
    context.insert(medication)
    try refreshDoses(now: now)
    return medication
  }

  func update(
    _ medication: Medication,
    with draft: MedicationDraft,
    schedule: DoseSchedule,
    now: Date = .now
  ) throws(StoreError) {
    medication.apply(draft, schedule: schedule, calendar: calendar)
    try refreshDoses(now: now)
  }

  func setActive(_ medication: Medication, _ isActive: Bool, now: Date = .now) throws(StoreError) {
    medication.isActive = isActive
    try refreshDoses(now: now)
  }

  func delete(_ medication: Medication, now: Date = .now) throws(StoreError) {
    for dose in medication.doses {
      context.delete(dose)
    }
    context.delete(medication)
    try refreshDoses(now: now)
  }

  func record(_ dose: DoseEvent, as status: DoseStatus, now: Date = .now) throws(StoreError) {
    dose.status = status
    dose.actedAt = status == .pending ? nil : now
    try save()
  }

  func logAsNeededDose(of medication: Medication, now: Date = .now) throws(StoreError) {
    let dose = DoseEvent(scheduledAt: now, status: .taken, medication: medication)
    dose.actedAt = now
    context.insert(dose)
    try save()
  }

  func medications() throws(StoreError) -> [Medication] {
    do {
      return try context.fetch(FetchDescriptor<Medication>(sortBy: [SortDescriptor(\.drugName)]))
    } catch {
      throw .loadFailed
    }
  }

  func doses() throws(StoreError) -> [DoseEvent] {
    do {
      return try context.fetch(FetchDescriptor<DoseEvent>(sortBy: [SortDescriptor(\.scheduledAt)]))
    } catch {
      throw .loadFailed
    }
  }

  func refreshDoses(now: Date = .now) throws(StoreError) {
    for medication in try medications() {
      let wanted =
        medication.isActive
        ? ScheduleBuilder.window(
          start: medication.startDate, end: medication.endDate, now: now, calendar: calendar
        )
        .map {
          medication.schedule.occurrences(from: $0.start, until: $0.end, calendar: calendar)
        } ?? []
        : []
      let stale = Set(
        ScheduleBuilder.staleDoseIDs(
          existing: medication.doses.map(\.record), wanted: wanted, now: now))
      for dose in medication.doses where stale.contains(dose.notificationID) {
        context.delete(dose)
      }
      let existing = medication.doses.map(\.scheduledAt)
      for date in ScheduleBuilder.newOccurrences(wanted: wanted, existing: existing) {
        context.insert(DoseEvent(scheduledAt: date, medication: medication))
      }
    }
    try save()
  }

  private func save() throws(StoreError) {
    do {
      try context.save()
    } catch {
      throw .saveFailed
    }
  }
}
