import DoseWiseCore
import SwiftData
import SwiftUI

struct MedicationListView: View {
  @Query(sort: [SortDescriptor(\Medication.drugName)]) private var medications: [Medication]
  @State private var isAddingManually = false
  @State private var isScanning = false

  var body: some View {
    let active = medications.filter(\.isActive)
    let stopped = medications.filter { !$0.isActive }
    List {
      if !active.isEmpty {
        Section("Taking now") {
          ForEach(active) { MedicationRow(medication: $0) }
        }
      }
      if !stopped.isEmpty {
        Section("Stopped") {
          ForEach(stopped) { MedicationRow(medication: $0) }
        }
      }
    }
    .overlay {
      if medications.isEmpty {
        ContentUnavailableView(
          "No medications yet",
          systemImage: "pills",
          description: Text("Scan a pharmacy label or enter a medication by hand.")
        )
      }
    }
    .navigationTitle("Medications")
    .navigationDestination(for: Medication.self) { MedicationDetailView(medication: $0) }
    .toolbar {
      ToolbarItem(placement: .topBarLeading) {
        NavigationLink("History") { HistoryView() }
      }
      ToolbarItem(placement: .primaryAction) {
        Menu("Add", systemImage: "plus") {
          Button("Scan a label", systemImage: "doc.viewfinder") { isScanning = true }
          Button("Enter by hand", systemImage: "keyboard") { isAddingManually = true }
        }
      }
    }
    .sheet(isPresented: $isAddingManually) {
      NavigationStack { MedicationEditorView(mode: .add(sourceText: nil)) }
    }
    .sheet(isPresented: $isScanning) {
      NavigationStack { ScanFlowView() }
        .interactiveDismissDisabled()
    }
  }
}

struct MedicationRow: View {
  let medication: Medication

  var body: some View {
    NavigationLink(value: medication) {
      VStack(alignment: .leading, spacing: 4) {
        Text(medication.drugName).font(.headline)
        Text(
          [medication.strength, medication.frequency.label]
            .compactMap { $0 }
            .joined(separator: " · ")
        )
        .foregroundStyle(.secondary)
      }
      .padding(.vertical, 4)
    }
  }
}
