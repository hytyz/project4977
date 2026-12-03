import SwiftData

enum DataStore {
  static let container: ModelContainer? = try? ModelContainer(
    for: Medication.self, DoseEvent.self)
}
