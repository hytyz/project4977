import DoseWiseCore
import Foundation
import Observation

@MainActor
@Observable
final class Preferences {
  private enum Key {
    static let anchors = "anchors"
    static let graceMinutes = "graceMinutes"
    static let leadMinutes = "reminderLeadMinutes"
    static let onboardingSeen = "onboardingSeen"
    static let keepSourceText = "keepSourceText"
  }

  private let defaults: UserDefaults

  var anchors: DailyAnchors {
    didSet { defaults.set(try? JSONEncoder().encode(anchors), forKey: Key.anchors) }
  }
  var graceMinutes: Int {
    didSet { defaults.set(graceMinutes, forKey: Key.graceMinutes) }
  }
  var leadMinutes: Int {
    didSet { defaults.set(leadMinutes, forKey: Key.leadMinutes) }
  }
  var onboardingSeen: Bool {
    didSet { defaults.set(onboardingSeen, forKey: Key.onboardingSeen) }
  }
  var keepSourceText: Bool {
    didSet { defaults.set(keepSourceText, forKey: Key.keepSourceText) }
  }

  var grace: TimeInterval { TimeInterval(graceMinutes * 60) }

  static let leadChoices = [0, 5, 10, 15, 30]

  init(defaults: UserDefaults = .standard) {
    self.defaults = defaults
    self.anchors =
      defaults.data(forKey: Key.anchors)
      .flatMap { try? JSONDecoder().decode(DailyAnchors.self, from: $0) } ?? .standard
    self.graceMinutes = defaults.object(forKey: Key.graceMinutes) as? Int ?? 60
    self.leadMinutes = defaults.object(forKey: Key.leadMinutes) as? Int ?? 0
    self.onboardingSeen = defaults.bool(forKey: Key.onboardingSeen)
    self.keepSourceText = defaults.object(forKey: Key.keepSourceText) as? Bool ?? true
  }
}
