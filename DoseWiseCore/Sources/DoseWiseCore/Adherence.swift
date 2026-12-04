import Foundation

public enum DoseStatus: String, Sendable, Codable, CaseIterable {
  case pending
  case taken
  case skipped
  case missed
}

public struct DoseRecord: Sendable, Equatable {
  public let id: String
  public let medicationID: String
  public let scheduledAt: Date
  public let status: DoseStatus

  public init(id: String, medicationID: String, scheduledAt: Date, status: DoseStatus) {
    self.id = id
    self.medicationID = medicationID
    self.scheduledAt = scheduledAt
    self.status = status
  }
}

public struct AdherenceSummary: Sendable, Equatable {
  public let taken: Int
  public let skipped: Int
  public let missed: Int
  public let pending: Int

  public init(taken: Int, skipped: Int, missed: Int, pending: Int) {
    self.taken = taken
    self.skipped = skipped
    self.missed = missed
    self.pending = pending
  }

  public var rate: Double? {
    let due = taken + skipped + missed
    return due == 0 ? nil : Double(taken) / Double(due)
  }
}

public enum Adherence {
  public static let defaultGrace: TimeInterval = 60 * 60

  public static func status(
    of record: DoseRecord,
    now: Date,
    grace: TimeInterval = defaultGrace
  ) -> DoseStatus {
    record.status == .pending && now > record.scheduledAt.addingTimeInterval(grace)
      ? .missed : record.status
  }

  public static func isUpcoming(_ record: DoseRecord, now: Date) -> Bool {
    record.status == .pending && record.scheduledAt > now
  }

  public static func history(_ records: [DoseRecord], now: Date) -> [DoseRecord] {
    records.filter { !isUpcoming($0, now: now) }
  }

  public static func summary(
    _ records: [DoseRecord],
    in interval: DateInterval,
    now: Date,
    grace: TimeInterval = defaultGrace
  ) -> AdherenceSummary {
    let statuses =
      records
      .filter { interval.contains($0.scheduledAt) }
      .map { status(of: $0, now: now, grace: grace) }
    let count = { (wanted: DoseStatus) in statuses.filter { $0 == wanted }.count }
    return AdherenceSummary(
      taken: count(.taken),
      skipped: count(.skipped),
      missed: count(.missed),
      pending: count(.pending)
    )
  }

  public static func lastDays(_ days: Int, now: Date, calendar: Calendar) -> DateInterval {
    let endOfToday =
      calendar.date(byAdding: .day, value: 1, to: calendar.startOfDay(for: now)) ?? now
    let start = calendar.date(byAdding: .day, value: -days, to: endOfToday) ?? now
    return DateInterval(start: start, end: endOfToday)
  }

  public static func byDay(
    _ records: [DoseRecord],
    now: Date,
    calendar: Calendar,
    grace: TimeInterval = defaultGrace
  ) -> [(day: Date, summary: AdherenceSummary)] {
    Dictionary(grouping: records) { calendar.startOfDay(for: $0.scheduledAt) }
      .map { day, dayRecords in
        let end = calendar.date(byAdding: .day, value: 1, to: day) ?? day
        return (
          day: day,
          summary: summary(
            dayRecords, in: DateInterval(start: day, end: end), now: now, grace: grace)
        )
      }
      .sorted { $0.day > $1.day }
  }

  public static func nextDose(
    _ records: [DoseRecord],
    now: Date,
    grace: TimeInterval = defaultGrace
  ) -> DoseRecord? {
    records
      .filter { status(of: $0, now: now, grace: grace) == .pending }
      .min { ($0.scheduledAt, $0.id) < ($1.scheduledAt, $1.id) }
  }

  public static func mostRecentDue(
    _ records: [DoseRecord],
    now: Date,
    grace: TimeInterval = defaultGrace
  ) -> DoseRecord? {
    records
      .filter { $0.scheduledAt <= now && status(of: $0, now: now, grace: grace) == .pending }
      .max { ($0.scheduledAt, $0.id) < ($1.scheduledAt, $1.id) }
  }
}
