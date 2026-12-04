import DoseWiseCore
import SwiftData
import SwiftUI

struct MedicationDetailView: View {
  let medication: Medication
  @Environment(\.modelContext) private var context
  @Environment(\.dismiss) private var dismiss
  @State private var isEditing = false
  @State private var isConfirmingDelete = false
  @State private var error: StoreError?

  var body: some View {
    if medication.isDeleted || medication.modelContext == nil {
      Color.clear
    } else {
      details
    }
  }

  private var details: some View {
    List {
      Section {
        NavigationLink("History") { HistoryView(medication: medication) }
          .frame(minHeight: 44)
      }
      Section("Dose") {
        LabeledContent("Strength", value: medication.strength ?? "—")
        LabeledContent("Dose", value: medication.doseAmount ?? "—")
        LabeledContent("How often", value: medication.frequency.label)
        if let hours = medication.intervalHours {
          LabeledContent("Hours between doses", value: "\(hours)")
        }
        LabeledContent("Food", value: medication.mealTiming.label)
      }
      if !medication.doseTimes.isEmpty {
        Section("Dose times") {
          ForEach(medication.doseTimes, id: \.self) { Text($0.formatted) }
        }
      }
      Section("Duration") {
        LabeledContent(
          "Started", value: medication.startDate.formatted(date: .abbreviated, time: .omitted))
        LabeledContent(
          "Ends",
          value: medication.endDate?.formatted(date: .abbreviated, time: .omitted)
            ?? String(localized: "Until you stop it")
        )
      }
      if !medication.activeIngredients.isEmpty {
        Section("Active ingredients") {
          ForEach(medication.activeIngredients, id: \.self) { Text($0) }
        }
      }
      if !medication.warnings.isEmpty {
        Section("Warnings") {
          ForEach(medication.warnings, id: \.self) { warning in
            Label(warning, systemImage: "exclamationmark.triangle")
          }
        }
      }
      if let sourceText = medication.sourceText {
        LabelTextSection(text: sourceText)
      }
      Section {
        Label(
          medication.createdByAI
            ? String(localized: "Read from the label on this iPhone and confirmed by you")
            : String(localized: "Entered by hand"),
          systemImage: medication.createdByAI ? "text.viewfinder" : "hand.raised"
        )
        .foregroundStyle(.secondary)
      }
      Section {
        Button(
          medication.isActive
            ? String(localized: "Stop taking") : String(localized: "Start taking again"),
          systemImage: medication.isActive ? "stop.circle" : "play.circle"
        ) {
          perform { (store) throws(StoreError) in
            try store.setActive(medication, !medication.isActive)
          }
        }
        .frame(minHeight: 44)
        Button("Delete", systemImage: "trash", role: .destructive) { isConfirmingDelete = true }
          .frame(minHeight: 44)
      }
    }
    .navigationTitle(medication.drugName)
    .toolbar {
      Button("Edit") { isEditing = true }
    }
    .sheet(isPresented: $isEditing) {
      NavigationStack { MedicationEditorView(mode: .edit(medication)) }
    }
    .confirmationDialog(
      "Delete \(medication.drugName) and its history?",
      isPresented: $isConfirmingDelete,
      titleVisibility: .visible
    ) {
      Button("Delete", role: .destructive) {
        if perform({ (store) throws(StoreError) in try store.delete(medication) }) {
          dismiss()
        }
      }
    }
    .storeErrorAlert($error)
  }

  @discardableResult
  private func perform(_ action: (MedicationStore) throws(StoreError) -> Void) -> Bool {
    do {
      try action(MedicationStore(context: context))
      return true
    } catch {
      self.error = error
      return false
    }
  }
}
