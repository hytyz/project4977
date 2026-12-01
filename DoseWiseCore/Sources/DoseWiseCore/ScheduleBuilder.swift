import Foundation

public struct TimeOfDay: Sendable, Hashable, Codable, Comparable {
  public let minutes: Int

  public init(hour: Int, minute: Int = 0) {
    self.init(minutes: hour * 60 + minute)
  }

  public init(minutes: Int) {
    self.minutes = min(max(minutes, 0), Self.lastMinute)
  }

  public var hour: Int { minutes / 60 }
  public var minute: Int { minutes % 60 }

  public func adding(minutes delta: Int) -> TimeOfDay {
    TimeOfDay(minutes: minutes + delta)
  }

  public static func < (lhs: TimeOfDay, rhs: TimeOfDay) -> Bool {
    lhs.minutes < rhs.minutes
  }

  static let lastMinute = 24 * 60 - 1
}

public struct DailyAnchors: Sendable, Equatable, Codable {
  public var breakfast: TimeOfDay
  public var lunch: TimeOfDay
  public var dinner: TimeOfDay
  public var bedtime: TimeOfDay

  public init(breakfast: TimeOfDay, lunch: TimeOfDay, dinner: TimeOfDay, bedtime: TimeOfDay) {
    self.breakfast = breakfast
    self.lunch = lunch
    self.dinner = dinner
    self.bedtime = bedtime
  }

  public static let standard = DailyAnchors(
    breakfast: TimeOfDay(hour: 8),
    lunch: TimeOfDay(hour: 12),
    dinner: TimeOfDay(hour: 18),
    bedtime: TimeOfDay(hour: 22)
  )
}

public enum ScheduleBuilder {
  public static let mealOffsetMinutes = 30

  public static func defaultTimes(
    frequency: DoseFrequency,
    mealTiming: MealTiming,
    anchors: DailyAnchors = .standard,
    intervalHours: Int? = nil,
    firstDose: TimeOfDay? = nil
  ) -> [TimeOfDay] {
    let shift = { (times: [TimeOfDay]) in
      times.map { $0.adding(minutes: mealOffset(mealTiming)) }
    }
    switch frequency {
    case .onceDaily:
      return shift([anchors.breakfast])
    case .twiceDaily:
      return shift([anchors.breakfast, anchors.dinner])
    case .threeTimesDaily:
      return shift([anchors.breakfast, anchors.lunch, anchors.dinner])
    case .fourTimesDaily:
      return shift([anchors.breakfast, anchors.lunch, anchors.dinner, anchors.bedtime])
    case .weekly:
      return shift([firstDose ?? anchors.breakfast])
    case .everyFewHours:
      guard let intervalHours, intervalHours > 0 else { return [] }
      let start = firstDose ?? anchors.breakfast
      return stride(from: start.minutes, through: anchors.bedtime.minutes, by: intervalHours * 60)
        .map(TimeOfDay.init(minutes:))
    case .asNeeded, .notStated:
      return []
    }
  }

  public static func occurrences(
    of times: [TimeOfDay],
    weekday: Int? = nil,
    from start: Date,
    until end: Date,
    calendar: Calendar
  ) -> [Date] {
    guard start < end, !times.isEmpty else { return [] }
    let firstDay = calendar.startOfDay(for: start)
    let days = sequence(first: firstDay) { calendar.date(byAdding: .day, value: 1, to: $0) }
      .prefix { $0 < end }
      .filter { weekday == nil || calendar.component(.weekday, from: $0) == weekday }
    return days.flatMap { day in
      Set(times).sorted().compactMap { time in
        calendar.date(bySettingHour: time.hour, minute: time.minute, second: 0, of: day)
      }
    }
    .filter { $0 >= start && $0 < end }
  }

  public static func endDate(start: Date, durationDays: Int?, calendar: Calendar) -> Date? {
    durationDays.flatMap {
      calendar.date(byAdding: .day, value: $0, to: calendar.startOfDay(for: start))
    }
  }

  public static func newOccurrences(wanted: [Date], existing: [Date]) -> [Date] {
    let known = Set(existing)
    return wanted.filter { !known.contains($0) }
  }

  private static func mealOffset(_ timing: MealTiming) -> Int {
    switch timing {
    case .beforeFood: -mealOffsetMinutes
    case .afterFood: mealOffsetMinutes
    case .withFood, .onEmptyStomach, .noInstruction: 0
    }
  }
}
