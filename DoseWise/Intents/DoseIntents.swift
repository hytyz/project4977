import AppIntents
import DoseWiseCore
import Foundation
import SwiftData

@MainActor
private struct IntentDoses {
  let store: MedicationStore
  let doses: [DoseEvent]
  let grace: TimeInterval

  init?() {
    guard let context = DataStore.container?.mainContext else { return nil }
    store = MedicationStore(context: context)
    try? store.refreshDoses()
    doses = (try? store.doses()) ?? []
    grace = Preferences().grace
  }

  func dose(for record: DoseRecord?) -> DoseEvent? {
    record.flatMap { record in doses.first { $0.notificationID == record.id } }
  }
}

private func describe(_ dose: DoseEvent) -> String {
  let name = dose.medication?.drugName ?? String(localized: "your medication")
  let time = dose.scheduledAt.formatted(date: .omitted, time: .shortened)
  return dose.medication?.doseAmount.map { "\(name), \($0), \(time)" } ?? "\(name), \(time)"
}

struct NextDoseIntent: AppIntent {
  static let title: LocalizedStringResource = "Next dose"
  static let description = IntentDescription("Tells you which medication to take next, and when.")

  @MainActor
  func perform() async throws -> some IntentResult & ProvidesDialog {
    guard let doses = IntentDoses() else {
      return .result(dialog: "DoseWise couldn't open your medications.")
    }
    let next = doses.dose(
      for: Adherence.nextDose(doses.doses.map(\.record), now: .now, grace: doses.grace))
    guard let next else {
      return .result(dialog: "You have no upcoming doses.")
    }
    return .result(dialog: "Your next dose is \(describe(next)).")
  }
}

struct MarkDoseTakenIntent: AppIntent {
  static let title: LocalizedStringResource = "Mark dose as taken"
  static let description = IntentDescription(
    "Records the dose that is due now as taken, after you confirm.")

  @MainActor
  func perform() async throws -> some IntentResult & ProvidesDialog {
    guard let doses = IntentDoses() else {
      return .result(dialog: "DoseWise couldn't open your medications.")
    }
    let due = doses.dose(
      for: Adherence.mostRecentDue(doses.doses.map(\.record), now: .now, grace: doses.grace))
    guard let due else {
      return .result(dialog: "There's no dose due right now.")
    }
    try await requestConfirmation(
      actionName: .set,
      dialog: "Mark \(describe(due)) as taken?"
    )
    try doses.store.record(due, as: .taken)
    return .result(dialog: "Done. It's marked as taken.")
  }
}

struct DoseWiseShortcuts: AppShortcutsProvider {
  static var appShortcuts: [AppShortcut] {
    AppShortcut(
      intent: NextDoseIntent(),
      phrases: [
        "What's my next dose in \(.applicationName)?",
        "Next dose in \(.applicationName)",
      ],
      shortTitle: "Next dose",
      systemImageName: "clock"
    )
    AppShortcut(
      intent: MarkDoseTakenIntent(),
      phrases: [
        "Mark my dose as taken in \(.applicationName)",
        "I took my medication in \(.applicationName)",
      ],
      shortTitle: "Mark dose taken",
      systemImageName: "checkmark.circle"
    )
  }
}
