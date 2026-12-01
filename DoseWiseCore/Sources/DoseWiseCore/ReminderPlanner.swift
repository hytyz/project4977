import Foundation

public struct ScheduledDose: Sendable, Hashable {
  public let id: String
  public let scheduledAt: Date

  public init(id: String, scheduledAt: Date) {
    self.id = id
    self.scheduledAt = scheduledAt
  }
}

public struct DosePlan: Sendable, Equatable {
  public let toAdd: [ScheduledDose]
  public let toRemove: [String]

  public init(toAdd: [ScheduledDose], toRemove: [String]) {
    self.toAdd = toAdd
    self.toRemove = toRemove
  }
}

public enum ReminderPlanner {
  public static let systemLimit = 64
  public static let budget = 60

  public static func plan(
    upcoming: [ScheduledDose],
    pending: Set<String>,
    now: Date,
    budget: Int = budget
  ) -> DosePlan {
    let window =
      upcoming
      .filter { $0.scheduledAt > now }
      .sorted { ($0.scheduledAt, $0.id) < ($1.scheduledAt, $1.id) }
      .prefix(max(budget, 0))
    let windowIDs = Set(window.map(\.id))
    return DosePlan(
      toAdd: window.filter { !pending.contains($0.id) },
      toRemove: pending.subtracting(windowIDs).sorted()
    )
  }
}
