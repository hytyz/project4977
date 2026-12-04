import DoseWiseCore
import SwiftData
import SwiftUI

struct TodayView: View {
  @Environment(\.modelContext) private var context
  @Environment(Preferences.self) private var preferences
  @Query(sort: [SortDescriptor(\DoseEvent.scheduledAt)]) private var doses: [DoseEvent]
  @Query(sort: [SortDescriptor(\Medication.drugName)]) private var medications: [Medication]
  @State private var error: StoreError?
  @State private var isScanning = false
  @State private var remindersAllowed = true
  @Environment(\.scenePhase) private var scenePhase
  @Environment(\.openURL) private var openURL

  var body: some View {
    TimelineView(.everyMinute) { context in
      content(now: context.date)
    }
    .navigationTitle("Today")
    .task(id: scenePhase) { remindersAllowed = await ReminderService().isAllowed() }
    .toolbar {
      Button("Scan a label", systemImage: "doc.viewfinder") { isScanning = true }
    }
    .sheet(isPresented: $isScanning) {
      NavigationStack { ScanFlowView() }
        .interactiveDismissDisabled()
    }
    .storeErrorAlert($error)
  }

  private func content(now: Date) -> some View {
    let calendar = Calendar.current
    let today = doses.filter { calendar.isDate($0.scheduledAt, inSameDayAs: now) }
    let next = Adherence.nextDose(doses.map(\.record), now: now, grace: preferences.grace)
      .flatMap { record in doses.first { $0.notificationID == record.id } }
    let asNeeded = medications.filter { $0.isActive && !$0.frequency.hasScheduledDoses }
    return List {
      if !remindersAllowed && !medications.isEmpty {
        Section {
          Label(
            "Reminders are off. Allow notifications for DoseWise to be reminded of each dose.",
            systemImage: "bell.slash"
          )
          Button("Open Settings", systemImage: "gear") {
            if let url = URL(string: UIApplication.openNotificationSettingsURLString) {
              openURL(url)
            }
          }
          .frame(minHeight: 44)
        }
      }
      if let next {
        Section("Next dose") {
          DoseRow(dose: next, now: now, grace: preferences.grace, onRecord: record)
        }
      }
      if !medications.isEmpty {
        Section("Today's doses") {
          if today.isEmpty {
            Text("No doses scheduled today.")
              .foregroundStyle(.secondary)
          }
          ForEach(today) { dose in
            DoseRow(dose: dose, now: now, grace: preferences.grace, onRecord: record)
          }
        }
      }
      if !asNeeded.isEmpty {
        Section("Take as needed") {
          ForEach(asNeeded) { medication in
            AsNeededRow(medication: medication) { logAsNeeded(medication) }
          }
        }
      }
    }
    .overlay {
      if medications.isEmpty {
        ContentUnavailableView(
          "No medications yet",
          systemImage: "pills",
          description: Text("Add a medication from the Medications tab.")
        )
      }
    }
  }

  private func record(_ dose: DoseEvent, _ status: DoseStatus) {
    do {
      try MedicationStore(context: context).record(dose, as: status)
    } catch {
      self.error = error
    }
  }

  private func logAsNeeded(_ medication: Medication) {
    do {
      try MedicationStore(context: context).logAsNeededDose(of: medication)
    } catch {
      self.error = error
    }
  }
}

struct AsNeededRow: View {
  let medication: Medication
  let onTook: () -> Void

  var body: some View {
    ViewThatFits(in: .horizontal) {
      HStack {
        details
        Spacer()
        button
      }
      VStack(alignment: .leading, spacing: 8) {
        details
        button
      }
    }
  }

  private var details: some View {
    VStack(alignment: .leading) {
      Text(medication.drugName).font(.headline)
      if let dose = medication.doseAmount {
        Text(dose).foregroundStyle(.secondary)
      }
    }
  }

  private var button: some View {
    Button("Took a dose", systemImage: "plus.circle", action: onTook)
      .buttonStyle(.bordered)
      .frame(minHeight: 44)
      .accessibilityHint("Records that you took \(medication.drugName) now")
  }
}
