import SwiftData
import SwiftUI

@main
struct DoseWiseApp: App {
  @State private var preferences = Preferences()

  var body: some Scene {
    WindowGroup {
      RootView()
        .environment(preferences)
    }
    .modelContainer(for: [Medication.self, DoseEvent.self])
  }
}
