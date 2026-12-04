import DoseWiseCore
import Foundation
import SwiftUI

extension DoseFrequency {
  var label: String {
    switch self {
    case .onceDaily: String(localized: "Once a day")
    case .twiceDaily: String(localized: "Twice a day")
    case .threeTimesDaily: String(localized: "Three times a day")
    case .fourTimesDaily: String(localized: "Four times a day")
    case .everyFewHours: String(localized: "Every few hours")
    case .weekly: String(localized: "Once a week")
    case .asNeeded: String(localized: "As needed")
    case .notStated: String(localized: "Not stated")
    }
  }
}

extension MealTiming {
  var label: String {
    switch self {
    case .withFood: String(localized: "With food")
    case .beforeFood: String(localized: "Before food")
    case .afterFood: String(localized: "After food")
    case .onEmptyStomach: String(localized: "On an empty stomach")
    case .noInstruction: String(localized: "No instruction")
    }
  }
}

extension DoseStatus {
  var label: String {
    switch self {
    case .pending: String(localized: "Due")
    case .taken: String(localized: "Taken")
    case .skipped: String(localized: "Skipped")
    case .missed: String(localized: "Missed")
    }
  }

  var systemImage: String {
    switch self {
    case .pending: "clock"
    case .taken: "checkmark.circle.fill"
    case .skipped: "arrow.uturn.right.circle"
    case .missed: "exclamationmark.circle"
    }
  }
}

struct DecorativeIconLabelStyle: LabelStyle {
  func makeBody(configuration: Configuration) -> some View {
    Label {
      configuration.title
    } icon: {
      configuration.icon.accessibilityHidden(true)
    }
    .labelStyle(.titleAndIcon)
  }
}

extension LabelStyle where Self == DecorativeIconLabelStyle {
  static var decorativeIcon: Self { DecorativeIconLabelStyle() }
}

extension TimeOfDay {
  init(date: Date, calendar: Calendar = .current) {
    let parts = calendar.dateComponents([.hour, .minute], from: date)
    self.init(hour: parts.hour ?? 0, minute: parts.minute ?? 0)
  }

  func date(on day: Date = .now, calendar: Calendar = .current) -> Date {
    calendar.date(bySettingHour: hour, minute: minute, second: 0, of: day) ?? day
  }

  var formatted: String {
    date().formatted(date: .omitted, time: .shortened)
  }
}
