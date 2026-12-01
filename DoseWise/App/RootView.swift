import SwiftData
import SwiftUI

struct RootView: View {
  @Environment(\.modelContext) private var context
  @Environment(\.scenePhase) private var scenePhase
  @State private var loadError: StoreError?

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
    .storeErrorAlert($loadError)
  }

  private func refresh() {
    do {
      try MedicationStore(context: context).refreshDoses()
    } catch {
      loadError = error
    }
  }
}
