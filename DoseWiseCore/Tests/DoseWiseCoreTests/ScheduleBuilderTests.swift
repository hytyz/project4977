import DoseWiseCore
import Foundation
import Testing

private let vancouver: Calendar = {
  var calendar = Calendar(identifier: .gregorian)
  calendar.timeZone = TimeZone(identifier: "America/Vancouver")!
  return calendar
}()

private func date(_ day: Int, _ hour: Int = 0, _ minute: Int = 0, month: Int = 12) -> Date {
  vancouver.date(
    from: DateComponents(year: 2026, month: month, day: day, hour: hour, minute: minute))!
}

private func t(_ hour: Int, _ minute: Int = 0) -> TimeOfDay {
  TimeOfDay(hour: hour, minute: minute)
}

@Test(arguments: [
  (DoseFrequency.onceDaily, MealTiming.noInstruction, [t(8)]),
  (.onceDaily, .beforeFood, [t(7, 30)]),
  (.onceDaily, .afterFood, [t(8, 30)]),
  (.twiceDaily, .withFood, [t(8), t(18)]),
  (.twiceDaily, .afterFood, [t(8, 30), t(18, 30)]),
  (.threeTimesDaily, .onEmptyStomach, [t(8), t(12), t(18)]),
  (.fourTimesDaily, .beforeFood, [t(7, 30), t(11, 30), t(17, 30), t(21, 30)]),
  (.weekly, .noInstruction, [t(8)]),
  (.everyFewHours, .afterFood, []),
  (.asNeeded, .withFood, []),
  (.notStated, .noInstruction, []),
])
func defaultTimes(frequency: DoseFrequency, meal: MealTiming, expected: [TimeOfDay]) {
  #expect(ScheduleBuilder.defaultTimes(frequency: frequency, mealTiming: meal) == expected)
}

@Test(arguments: [
  (8, nil as TimeOfDay?, [t(8), t(16), t(0)]),
  (6, nil, [t(8), t(14), t(20), t(2)]),
  (4, t(6), [t(6), t(10), t(14), t(18), t(22), t(2)]),
  (5, nil, [t(8), t(13), t(18), t(23)]),
  (7, nil, [t(8), t(15), t(22)]),
  (13, nil, [t(8)]),
  (24, nil, [t(8)]),
  (0, nil, []),
  (36, nil, []),
  (48, nil, []),
])
func everyFewHoursCoversTheWholeDay(hours: Int, first: TimeOfDay?, expected: [TimeOfDay]) {
  let times = ScheduleBuilder.defaultTimes(
    frequency: .everyFewHours, mealTiming: .afterFood, intervalHours: hours, firstDose: first)
  #expect(times == expected)
}

@Test(arguments: 1...24)
func everyFewHoursNeverSchedulesDosesCloserThanTheInterval(hours: Int) {
  let times = ScheduleBuilder.defaultTimes(
    frequency: .everyFewHours, mealTiming: .noInstruction, intervalHours: hours)
  let doses = ScheduleBuilder.occurrences(
    of: times, from: date(1), until: date(4), calendar: vancouver)
  let gaps = zip(doses, doses.dropFirst()).map { $1.timeIntervalSince($0) }
  #expect(!doses.isEmpty)
  #expect(gaps.allSatisfy { $0 >= Double(hours) * 3600 })
}

@Test func weeklyUsesChosenTimeAndMealShift() {
  let times = ScheduleBuilder.defaultTimes(
    frequency: .weekly, mealTiming: .beforeFood, firstDose: t(9))
  #expect(times == [t(8, 30)])
}

@Test func timeOfDayClampsToTheSameDay() {
  #expect(t(0, 10).adding(minutes: -30) == t(0))
  #expect(t(23, 50).adding(minutes: 30) == t(23, 59))
}

@Test func occurrencesSpanDaysAndRespectBounds() {
  let doses = ScheduleBuilder.occurrences(
    of: [t(18), t(8)], from: date(1, 9), until: date(3, 9), calendar: vancouver)
  #expect(doses == [date(1, 18), date(2, 8), date(2, 18), date(3, 8)])
}

@Test func weeklyOccurrencesFallOnTheChosenWeekday() {
  let doses = ScheduleBuilder.occurrences(
    of: [t(8)], weekday: 2, from: date(1), until: date(22), calendar: vancouver)
  #expect(doses == [date(7, 8), date(14, 8), date(21, 8)])
}

@Test func occurrencesKeepLocalTimeAcrossDaylightSaving() {
  let doses = ScheduleBuilder.occurrences(
    of: [t(8)], from: date(7, month: 3), until: date(10, month: 3), calendar: vancouver)
  #expect(doses.map { vancouver.component(.hour, from: $0) } == [8, 8, 8])
  #expect(doses[1].timeIntervalSince(doses[0]) == 23 * 3600)
}

@Test func occurrencesAreEmptyForEmptyOrBackwardRanges() {
  #expect(
    ScheduleBuilder.occurrences(of: [], from: date(1), until: date(5), calendar: vancouver)
      .isEmpty)
  #expect(
    ScheduleBuilder.occurrences(of: [t(8)], from: date(5), until: date(1), calendar: vancouver)
      .isEmpty)
}

@Test(arguments: [(10, date(11, 15)), (nil, nil)] as [(Int?, Date?)])
func endDateKeepsTheStartTime(days: Int?, expected: Date?) {
  #expect(
    ScheduleBuilder.endDate(start: date(1, 15), durationDays: days, calendar: vancouver)
      == expected)
}

@Test(arguments: [7, 10, 20])
func courseGivesEveryDoseWhateverTimeItStarts(startHour: Int) {
  let start = date(1, startHour)
  let end = ScheduleBuilder.endDate(start: start, durationDays: 10, calendar: vancouver)
  let doses = ScheduleBuilder.occurrences(
    of: ScheduleBuilder.defaultTimes(frequency: .threeTimesDaily, mealTiming: .noInstruction),
    from: start, until: end ?? start, calendar: vancouver)
  #expect(doses.count == 30)
}

@Test func newOccurrencesSkipsKnownDates() {
  let wanted = [date(1, 8), date(1, 18), date(2, 8)]
  #expect(
    ScheduleBuilder.newOccurrences(wanted: wanted, existing: [date(1, 8)])
      == [date(1, 18), date(2, 8)])
}

@Test(arguments: DoseFrequency.allCases)
func defaultScheduleSetsAWeekdayOnlyForWeekly(frequency: DoseFrequency) {
  let draft = MedicationDraft(frequency: frequency, intervalHours: 8)
  let schedule = DoseSchedule.defaults(
    for: draft, anchors: .standard, startingOn: date(1, 10), calendar: vancouver)
  #expect(schedule.weekday == (frequency == .weekly ? 3 : nil))
  #expect(
    schedule.times
      == ScheduleBuilder.defaultTimes(
        frequency: frequency, mealTiming: .noInstruction, intervalHours: 8))
}

@Test func windowLooksBackAWeekAndAheadAWeek() {
  let now = date(15, 12)
  #expect(
    ScheduleBuilder.window(start: date(1), end: nil, now: now, calendar: vancouver)
      == DateInterval(start: date(8, 12), end: date(22, 12)))
  #expect(
    ScheduleBuilder.window(start: date(14, 9), end: date(18), now: now, calendar: vancouver)
      == DateInterval(start: date(14, 9), end: date(18)))
  #expect(
    ScheduleBuilder.window(start: date(1), end: date(5), now: now, calendar: vancouver) == nil)
}

@Test func staleDosesAreFuturePendingOnesNoLongerWanted() {
  let now = date(15, 12)
  let existing = [
    DoseRecord(id: "past", medicationID: "m", scheduledAt: date(15, 8), status: .pending),
    DoseRecord(id: "kept", medicationID: "m", scheduledAt: date(15, 18), status: .pending),
    DoseRecord(id: "moved", medicationID: "m", scheduledAt: date(15, 20), status: .pending),
    DoseRecord(id: "taken", medicationID: "m", scheduledAt: date(15, 21), status: .taken),
  ]
  #expect(
    ScheduleBuilder.staleDoseIDs(existing: existing, wanted: [date(15, 18)], now: now)
      == ["moved"])
}

@Test(arguments: DoseFrequency.allCases)
func onlyAsNeededAndNotStatedHaveNoScheduledDoses(frequency: DoseFrequency) {
  #expect(frequency.hasScheduledDoses == ![.asNeeded, .notStated].contains(frequency))
}
