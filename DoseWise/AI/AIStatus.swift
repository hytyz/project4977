import FoundationModels

enum AIStatus: Equatable, Sendable {
  case available
  case deviceNotEligible
  case appleIntelligenceOff
  case modelNotReady
  case unknown

  static var current: AIStatus {
    switch SystemLanguageModel.default.availability {
    case .available: .available
    case .unavailable(.deviceNotEligible): .deviceNotEligible
    case .unavailable(.appleIntelligenceNotEnabled): .appleIntelligenceOff
    case .unavailable(.modelNotReady): .modelNotReady
    case .unavailable: .unknown
    }
  }

  var message: String {
    switch self {
    case .available:
      String(localized: "Labels are read automatically on this iPhone.")
    case .deviceNotEligible:
      String(
        localized:
          "This iPhone can't read labels automatically. You can enter the details yourself.")
    case .appleIntelligenceOff:
      String(localized: "Turn on Apple Intelligence in Settings to read labels automatically.")
    case .modelNotReady:
      String(
        localized:
          "The reading model is still downloading. Try again later, or enter the details yourself.")
    case .unknown:
      String(
        localized:
          "Automatic reading isn't available right now. You can enter the details yourself.")
    }
  }
}
