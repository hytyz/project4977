import DoseWiseCore
import Foundation
import Testing

private let now = Date(timeIntervalSince1970: 1_000_000)

private func doses(_ count: Int, startingAt offset: Int = 1) -> [ScheduledDose] {
  (0..<count).map {
    ScheduledDose(id: "d\($0)", scheduledAt: now.addingTimeInterval(Double(offset + $0) * 3600))
  }
}

@Test func budgetStaysUnderTheSystemLimit() {
  #expect(ReminderPlanner.budget < ReminderPlanner.systemLimit)
}

@Test(arguments: [(0, 0), (59, 59), (60, 60), (61, 60), (200, 60)])
func windowNeverExceedsTheBudget(count: Int, expected: Int) {
  let plan = ReminderPlanner.plan(upcoming: doses(count), pending: [], now: now)
  #expect(plan.toAdd.count == expected)
  #expect(plan.toRemove.isEmpty)
}

@Test func earliestDosesWinAndOrderIsStable() {
  let plan = ReminderPlanner.plan(upcoming: doses(5).reversed(), pending: [], now: now, budget: 3)
  #expect(plan.toAdd.map(\.id) == ["d0", "d1", "d2"])
}

@Test func pastDosesAreNeverScheduled() {
  let past = ScheduledDose(id: "past", scheduledAt: now.addingTimeInterval(-60))
  let atNow = ScheduledDose(id: "now", scheduledAt: now)
  let plan = ReminderPlanner.plan(upcoming: [past, atNow] + doses(1), pending: [], now: now)
  #expect(plan.toAdd.map(\.id) == ["d0"])
}

@Test func replanningAddsOnlyWhatIsMissingAndRemovesStale() {
  let plan = ReminderPlanner.plan(
    upcoming: doses(4), pending: ["d0", "d1", "stopped"], now: now, budget: 3)
  #expect(plan.toAdd.map(\.id) == ["d2"])
  #expect(plan.toRemove == ["stopped"])
}

@Test func dosesPushedOutOfTheWindowAreRemoved() {
  let earlier = ScheduledDose(id: "new", scheduledAt: now.addingTimeInterval(60))
  let plan = ReminderPlanner.plan(
    upcoming: doses(2) + [earlier], pending: ["d0", "d1"], now: now, budget: 2)
  #expect(plan.toAdd.map(\.id) == ["new"])
  #expect(plan.toRemove == ["d1"])
}

@Test func noActiveMedicationsClearsEverything() {
  let plan = ReminderPlanner.plan(upcoming: [], pending: ["a", "b"], now: now)
  #expect(plan.toAdd.isEmpty)
  #expect(plan.toRemove == ["a", "b"])
}
