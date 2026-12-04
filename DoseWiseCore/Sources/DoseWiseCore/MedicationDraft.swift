public enum DoseFrequency: String, Sendable, Codable, CaseIterable {
  case onceDaily
  case twiceDaily
  case threeTimesDaily
  case fourTimesDaily
  case everyFewHours
  case weekly
  case asNeeded
  case notStated

  public var hasScheduledDoses: Bool {
    self != .asNeeded && self != .notStated
  }
}

public enum MealTiming: String, Sendable, Codable, CaseIterable {
  case withFood
  case beforeFood
  case afterFood
  case onEmptyStomach
  case noInstruction
}

public enum Field: String, Sendable, Codable, CaseIterable, Hashable {
  case drugName
  case activeIngredients
  case strength
  case doseAmount
  case frequency
  case intervalHours
  case mealTiming
  case durationDays
  case warnings
}

public struct MedicationDraft: Sendable, Equatable, Codable {
  public var drugName: String
  public var activeIngredients: [String]
  public var strength: String?
  public var doseAmount: String?
  public var frequency: DoseFrequency
  public var intervalHours: Int?
  public var mealTiming: MealTiming
  public var durationDays: Int?
  public var warnings: [String]

  public init(
    drugName: String = "",
    activeIngredients: [String] = [],
    strength: String? = nil,
    doseAmount: String? = nil,
    frequency: DoseFrequency = .notStated,
    intervalHours: Int? = nil,
    mealTiming: MealTiming = .noInstruction,
    durationDays: Int? = nil,
    warnings: [String] = []
  ) {
    self.drugName = drugName
    self.activeIngredients = activeIngredients
    self.strength = strength
    self.doseAmount = doseAmount
    self.frequency = frequency
    self.intervalHours = intervalHours
    self.mealTiming = mealTiming
    self.durationDays = durationDays
    self.warnings = warnings
  }

  public func changedFields(from other: MedicationDraft) -> Set<Field> {
    Set(
      Field.allCases.filter { field in
        switch field {
        case .drugName: drugName != other.drugName
        case .activeIngredients: activeIngredients != other.activeIngredients
        case .strength: strength != other.strength
        case .doseAmount: doseAmount != other.doseAmount
        case .frequency: frequency != other.frequency
        case .intervalHours: intervalHours != other.intervalHours
        case .mealTiming: mealTiming != other.mealTiming
        case .durationDays: durationDays != other.durationDays
        case .warnings: warnings != other.warnings
        }
      }
    )
  }

  public func isRelevant(_ field: Field) -> Bool {
    switch field {
    case .intervalHours: frequency == .everyFewHours || intervalHours != nil
    default: true
    }
  }
}

public struct OCRLine: Sendable, Equatable, Codable {
  public let text: String
  public let confidence: Double

  public init(text: String, confidence: Double) {
    self.text = text
    self.confidence = confidence
  }
}
