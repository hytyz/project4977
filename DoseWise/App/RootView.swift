import SwiftData
import SwiftUI

struct RootView: View {
  @Environment(\.modelContext) private var context
  @Environment(\.scenePhase) private var scenePhase
  @Environment(Preferences.self) private var preferences
  @State private var loadError: StoreError?
  @State private var syncTask: Task<Void, Never>?

  var body: some View {
    TabView {
      Tab("Today", systemImage: "calendar") {
        NavigationStack { TodayView() }
      }
      Tab("Medications", systemImage: "pills") {
        NavigationStack { MedicationListView() }
      }
      Tab("Settings", systemImage: "gearshape") {
        NavigationStack { SettingsView() }
      }
    }
    .onChange(of: scenePhase, initial: true) { _, phase in
      guard phase == .active else { return }
      refresh()
    }
    .onReceive(NotificationCenter.default.publisher(for: ModelContext.didSave)) { _ in
      syncReminders()
    }
    .onChange(of: preferences.leadMinutes) { syncReminders() }
    .storeErrorAlert($loadError)
    #if DEBUG
      .evaluationOnLaunch()
    #endif
  }

  private func refresh() {
    do {
      try MedicationStore(context: context).refreshDoses()
    } catch {
      loadError = error
    }
    syncReminders()
  }

  private func syncReminders() {
    syncTask?.cancel()
    syncTask = Task {
      guard let doses = try? MedicationStore(context: context).doses() else { return }
      await ReminderService().sync(doses: doses, leadMinutes: preferences.leadMinutes)
    }
  }
}
