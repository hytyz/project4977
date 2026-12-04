import DoseWiseCore
import SwiftData
import SwiftUI

struct ReviewView: View {
  let lines: [OCRLine]
  let createdByAI: Bool
  let notice: String?
  let onSaved: () -> Void
  private let sourceText: String
  @Environment(\.modelContext) private var context
  @Environment(Preferences.self) private var preferences
  @State private var draft: MedicationDraft
  @State private var schedule = DoseSchedule(times: [], weekday: nil)
  @State private var acknowledged: Set<Field> = []
  @State private var error: StoreError?
  @State private var duplicate: DuplicateNotice?

  init(
    result: ExtractionResult,
    lines: [OCRLine],
    createdByAI: Bool,
    notice: String?,
    onSaved: @escaping () -> Void
  ) {
    self.lines = lines
    self.createdByAI = createdByAI
    self.notice = notice
    self.onSaved = onSaved
    self.sourceText = result.sourceText
    _draft = State(initialValue: result.draft)
  }

  private var concerns: FieldConcerns {
    Grounding.validate(draft, against: lines)
  }

  private var blockers: [ReviewBlocker] {
    ReviewGate.blockers(draft: draft, concerns: concerns, acknowledged: acknowledged)
  }

  var body: some View {
    Form {
      if let notice {
        Section {
          Label(notice, systemImage: "info.circle")
        }
      }
      Section {
        Text(
          createdByAI
            ? String(
              localized:
                "Check every detail against your label. Highlighted fields need your attention.")
            : String(
              localized:
                "Enter the details from your label. The label text is below for reference.")
        )
      }
      LabelTextSection(text: sourceText)
      MedicationForm(
        draft: $draft, schedule: $schedule, concerns: concerns, acknowledged: $acknowledged)
      if !blockers.isEmpty {
        Section("Before you confirm") {
          ForEach(ReviewBlocker.messages(blockers), id: \.self) { message in
            Label(message, systemImage: "info.circle")
          }
        }
      }
      Section { DisclaimerView() }
      Section {
        Button("Confirm and save", action: save)
          .font(.headline)
          .frame(maxWidth: .infinity, minHeight: 50)
          .disabled(!blockers.isEmpty)
          .accessibilityHint(
            blockers.isEmpty ? "" : String(localized: "Check the highlighted fields first"))
      }
    }
    .navigationTitle("Review")
    .onAppear { if schedule.times.isEmpty { resetSchedule() } }
    .onChange(of: draft) { old, new in
      acknowledged = ReviewGate.acknowledgements(acknowledged, keptFrom: old, to: new)
    }
    .onChange(of: draft.frequency) { resetSchedule() }
    .onChange(of: draft.mealTiming) { resetSchedule() }
    .onChange(of: draft.intervalHours) { resetSchedule() }
    .storeErrorAlert($error)
    .duplicateNoticeAlert($duplicate, onDismiss: onSaved)
  }

  private func resetSchedule() {
    schedule = DoseSchedule.defaults(
      for: draft, anchors: preferences.anchors, startingOn: .now, calendar: .current)
  }

  private func save() {
    do {
      let store = MedicationStore(context: context)
      let medication = try store.add(
        draft,
        schedule: schedule,
        sourceText: preferences.keepSourceText ? sourceText : nil,
        createdByAI: createdByAI
      )
      duplicate = IngredientCatalog.shared.duplicateNotice(
        for: medication, among: try store.medications())
      if duplicate == nil { onSaved() }
    } catch {
      self.error = error
    }
  }
}
