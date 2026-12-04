import DoseWiseCore
import Foundation
import Testing

private let utc: Calendar = {
  var calendar = Calendar(identifier: .gregorian)
  calendar.timeZone = TimeZone(identifier: "UTC")!
  return calendar
}()

private let now = utc.date(from: DateComponents(year: 2026, month: 12, day: 3, hour: 12))!

private func record(
  _ id: String, hoursAgo: Double, _ status: DoseStatus, medication: String = "m1"
) -> DoseRecord {
  DoseRecord(
    id: id, medicationID: medication, scheduledAt: now.addingTimeInterval(-hoursAgo * 3600),
    status: status)
}

@Test(arguments: [
  (DoseStatus.pending, 0.5, DoseStatus.pending),
  (.pending, 1.0, .pending),
  (.pending, 1.5, .missed),
  (.pending, -3, .pending),
  (.taken, 5, .taken),
  (.skipped, 5, .skipped),
])
func missedIsDerivedFromTheGracePeriod(stored: DoseStatus, hoursAgo: Double, expected: DoseStatus) {
  #expect(Adherence.status(of: record("a", hoursAgo: hoursAgo, stored), now: now) == expected)
}

@Test func summaryCountsAndRateExcludePending() {
  let records = [
    record("1", hoursAgo: 30, .taken),
    record("2", hoursAgo: 20, .taken),
    record("3", hoursAgo: 10, .skipped),
    record("4", hoursAgo: 5, .pending),
    record("5", hoursAgo: -2, .pending),
  ]
  let summary = Adherence.summary(
    records, in: Adherence.lastDays(7, now: now, calendar: utc), now: now)
  #expect(summary == AdherenceSummary(taken: 2, skipped: 1, missed: 1, pending: 1))
  #expect(summary.rate == 0.5)
}

@Test func emptyHistoryHasNoRate() {
  let summary = Adherence.summary(
    [], in: Adherence.lastDays(30, now: now, calendar: utc), now: now)
  #expect(summary == AdherenceSummary(taken: 0, skipped: 0, missed: 0, pending: 0))
  #expect(summary.rate == nil)
}

@Test func lastDaysIncludesTodayAndExcludesOlderRecords() {
  let interval = Adherence.lastDays(7, now: now, calendar: utc)
  let records = [record("old", hoursAgo: 24 * 8, .taken), record("today", hoursAgo: 1, .taken)]
  #expect(Adherence.summary(records, in: interval, now: now).taken == 1)
  #expect(interval.duration == 7 * 24 * 3600)
}

@Test func byDayGroupsNewestFirst() {
  let records = [
    record("1", hoursAgo: 26, .taken),
    record("2", hoursAgo: 2, .skipped),
    record("3", hoursAgo: 3, .taken),
  ]
  let days = Adherence.byDay(records, now: now, calendar: utc)
  #expect(days.map(\.day) == [utc.startOfDay(for: now), utc.startOfDay(for: now - 86_400)])
  #expect(days.first?.summary == AdherenceSummary(taken: 1, skipped: 1, missed: 0, pending: 0))
}

@Test func nextDoseIsTheEarliestStillPending() {
  let records = [
    record("missed", hoursAgo: 3, .pending),
    record("due", hoursAgo: 0.5, .pending),
    record("later", hoursAgo: -4, .pending),
    record("taken", hoursAgo: 0.2, .taken),
  ]
  #expect(Adherence.nextDose(records, now: now)?.id == "due")
  #expect(Adherence.mostRecentDue(records, now: now)?.id == "due")
}

@Test func nothingDueWhenOnlyFutureDosesRemain() {
  let records = [record("later", hoursAgo: -4, .pending)]
  #expect(Adherence.nextDose(records, now: now)?.id == "later")
  #expect(Adherence.mostRecentDue(records, now: now) == nil)
  #expect(Adherence.nextDose([], now: now) == nil)
}

@Test(arguments: [
  (DoseStatus.pending, -4.0, true),
  (.pending, -0.1, true),
  (.pending, 0, false),
  (.pending, 0.5, false),
  (.taken, -4, false),
  (.skipped, -4, false),
])
func upcomingMeansPendingAndNotYetTime(stored: DoseStatus, hoursAgo: Double, expected: Bool) {
  #expect(Adherence.isUpcoming(record("a", hoursAgo: hoursAgo, stored), now: now) == expected)
}

@Test func historyKeepsRecordedFutureDosesAndDropsUpcomingOnes() {
  let records = [
    record("past", hoursAgo: 2, .pending),
    record("takenEarly", hoursAgo: -3, .taken),
    record("skippedEarly", hoursAgo: -3, .skipped),
    record("upcoming", hoursAgo: -3, .pending),
  ]
  #expect(Adherence.history(records, now: now).map(\.id) == ["past", "takenEarly", "skippedEarly"])
  #expect(Adherence.history([], now: now).isEmpty)
}
