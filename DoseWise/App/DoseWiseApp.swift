import SwiftData
import SwiftUI

@main
struct DoseWiseApp: App {
  @UIApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
  @State private var preferences = Preferences()

  var body: some Scene {
    WindowGroup {
      if let container = DataStore.container {
        RootView()
          .environment(preferences)
          .modelContainer(container)
      } else {
        ContentUnavailableView(
          "DoseWise couldn't open its data",
          systemImage: "exclamationmark.triangle",
          description: Text("Restart your iPhone and try again.")
        )
      }
    }
  }
}
