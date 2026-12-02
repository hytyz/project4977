import DoseWiseCore
import Foundation
import SwiftData
import Testing

@testable import DoseWise

@MainActor
struct PersistenceTests {
  let container: ModelContainer
  let store: MedicationStore
  let now = Date(timeIntervalSince1970: 1_796_000_000)

  init() throws {
    container = try ModelContainer(
      for: Medication.self, DoseEvent.self,
      configurations: ModelConfiguration(isStoredInMemoryOnly: true)
    )
    store = MedicationStore(context: container.mainContext)
  }

  private func addTwiceDaily() throws -> Medication {
    try store.add(
      MedicationDraft(drugName: "Test", frequency: .twiceDaily),
      schedule: DoseSchedule(times: [TimeOfDay(hour: 8), TimeOfDay(hour: 18)], weekday: nil),
      sourceText: nil,
      createdByAI: false,
      now: now
    )
  }

  @Test func addingCreatesDosesForTheNextWeek() throws {
    let medication = try addTwiceDaily()
    #expect((13...15).contains(medication.doses.count))
    #expect(medication.doses.allSatisfy { $0.scheduledAt > now && $0.status == .pending })
  }

  @Test func refreshingTwiceDoesNotDuplicate() throws {
    let medication = try addTwiceDaily()
    let count = medication.doses.count
    try store.refreshDoses(now: now)
    #expect(medication.doses.count == count)
  }

  @Test func stoppingRemovesFuturePendingDosesButKeepsHistory() throws {
    let medication = try addTwiceDaily()
    let first = try #require(medication.doses.min { $0.scheduledAt < $1.scheduledAt })
    try store.record(first, as: .taken, now: first.scheduledAt)
    try store.setActive(medication, false, now: now)
    #expect(medication.doses.map(\.notificationID) == [first.notificationID])
  }

  @Test func deletingCascadesToDoses() throws {
    let medication = try addTwiceDaily()
    try store.delete(medication, now: now)
    #expect(try store.doses().isEmpty)
  }

  @Test func asNeededLogsATakenDose() throws {
    let medication = try store.add(
      MedicationDraft(drugName: "Relief", frequency: .asNeeded),
      schedule: DoseSchedule(times: [], weekday: nil),
      sourceText: nil,
      createdByAI: false,
      now: now
    )
    #expect(medication.doses.isEmpty)
    try store.logAsNeededDose(of: medication, now: now)
    #expect(medication.doses.map(\.status) == [.taken])
  }
}
