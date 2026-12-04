import DoseWiseCore
import SwiftData
import SwiftUI

struct MedicationEditorView: View {
  enum Mode {
    case add(sourceText: String?)
    case edit(Medication)
  }

  let mode: Mode
  @Environment(\.modelContext) private var context
  @Environment(\.dismiss) private var dismiss
  @Environment(Preferences.self) private var preferences
  @State private var draft: MedicationDraft
  @State private var schedule: DoseSchedule
  @State private var acknowledged: Set<Field> = []
  @State private var error: StoreError?
  @State private var duplicate: DuplicateNotice?

  init(mode: Mode) {
    self.mode = mode
    switch mode {
    case .add:
      _draft = State(initialValue: MedicationDraft())
      _schedule = State(initialValue: DoseSchedule(times: [], weekday: nil))
    case .edit(let medication):
      _draft = State(initialValue: medication.draft)
      _schedule = State(initialValue: medication.schedule)
    }
  }

  private var blockers: [ReviewBlocker] {
    ReviewGate.blockers(draft: draft, concerns: [:], acknowledged: acknowledged)
  }

  var body: some View {
    Form {
      if case .add(let sourceText?) = mode {
        LabelTextSection(text: sourceText)
      }
      MedicationForm(draft: $draft, schedule: $schedule, acknowledged: $acknowledged)
      if !blockers.isEmpty {
        Section {
          ForEach(ReviewBlocker.messages(blockers), id: \.self) { message in
            Label(message, systemImage: "info.circle")
          }
        } header: {
          Text("Before you save")
        }
      }
      Section { DisclaimerView() }
    }
    .navigationTitle(
      isAdding ? String(localized: "Add medication") : String(localized: "Edit medication")
    )
    .navigationBarTitleDisplayMode(.inline)
    .toolbar {
      ToolbarItem(placement: .cancellationAction) {
        Button("Cancel") { dismiss() }
      }
      ToolbarItem(placement: .confirmationAction) {
        Button("Save", action: save)
          .disabled(!blockers.isEmpty)
      }
    }
    .onChange(of: draft.frequency) { resetSchedule() }
    .onChange(of: draft.mealTiming) { resetSchedule() }
    .onChange(of: draft.intervalHours) { resetSchedule() }
    .storeErrorAlert($error)
    .duplicateNoticeAlert($duplicate) { dismiss() }
  }

  private var isAdding: Bool {
    if case .add = mode { true } else { false }
  }

  private func resetSchedule() {
    schedule = DoseSchedule.defaults(
      for: draft, anchors: preferences.anchors, startingOn: .now, calendar: .current)
  }

  private func save() {
    let store = MedicationStore(context: context)
    do {
      switch mode {
      case .add(let sourceText):
        let medication = try store.add(
          draft,
          schedule: schedule,
          sourceText: preferences.keepSourceText ? sourceText : nil,
          createdByAI: false
        )
        duplicate = IngredientCatalog.shared.duplicateNotice(
          for: medication, among: try store.medications())
      case .edit(let medication):
        try store.update(medication, with: draft, schedule: schedule)
      }
      if duplicate == nil { dismiss() }
    } catch {
      self.error = error
    }
  }
}

struct LabelTextSection: View {
  let text: String

  var body: some View {
    Section {
      DisclosureGroup("Show label text") {
        Text(text)
          .font(.callout.monospaced())
          .textSelection(.enabled)
      }
      .frame(minHeight: 44)
    }
  }
}

extension ReviewBlocker {
  static func messages(_ blockers: [ReviewBlocker]) -> [String] {
    blockers.map(\.message).reduce(into: []) { unique, message in
      if !unique.contains(message) { unique.append(message) }
    }
  }

  var message: String {
    switch self {
    case .unacknowledged: String(localized: "Check each highlighted field and tick it.")
    case .drugNameEmpty: String(localized: "Enter the drug name.")
    case .frequencyNotStated: String(localized: "Choose how often to take it.")
    case .intervalMissing: String(localized: "Enter the hours between doses.")
    case .intervalTooLong:
      String(
        localized:
          "DoseWise can only remind you daily or weekly. For doses less often than once a day, choose \"As needed\" and ask your pharmacist."
      )
    }
  }
}
