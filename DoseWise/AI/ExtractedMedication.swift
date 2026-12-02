import DoseWiseCore
import FoundationModels

@Generable
enum ExtractedFrequency {
  case onceDaily
  case twiceDaily
  case threeTimesDaily
  case fourTimesDaily
  case everyFewHours
  case weekly
  case asNeeded
  case notStated

  var frequency: DoseFrequency {
    switch self {
    case .onceDaily: .onceDaily
    case .twiceDaily: .twiceDaily
    case .threeTimesDaily: .threeTimesDaily
    case .fourTimesDaily: .fourTimesDaily
    case .everyFewHours: .everyFewHours
    case .weekly: .weekly
    case .asNeeded: .asNeeded
    case .notStated: .notStated
    }
  }
}

@Generable
enum ExtractedMealTiming {
  case withFood
  case beforeFood
  case afterFood
  case onEmptyStomach
  case noInstruction

  var mealTiming: MealTiming {
    switch self {
    case .withFood: .withFood
    case .beforeFood: .beforeFood
    case .afterFood: .afterFood
    case .onEmptyStomach: .onEmptyStomach
    case .noInstruction: .noInstruction
    }
  }
}

@Generable(description: "Medication details copied from a pharmacy label")
struct ExtractedMedication {
  @Guide(description: "The drug name exactly as printed on the label")
  var drugName: String

  @Guide(description: "Active ingredients printed on the label, if any", .maximumCount(4))
  var activeIngredients: [String]

  @Guide(description: "Strength with its unit exactly as printed, for example 500 mg")
  var strength: String?

  @Guide(description: "Amount to take each time exactly as printed, for example 1 tablet")
  var doseAmount: String?

  @Guide(description: "How often to take it. Use notStated if the label does not say.")
  var frequency: ExtractedFrequency

  @Guide(description: "Hours between doses, only when the label says every so many hours")
  var intervalHours: Int?

  @Guide(description: "Food instruction. Use noInstruction if the label does not say.")
  var mealTiming: ExtractedMealTiming

  @Guide(description: "Number of days to take it, only if the label prints a number of days")
  var durationDays: Int?

  @Guide(description: "Warnings printed on the label, copied word for word", .maximumCount(6))
  var warnings: [String]

  var draft: MedicationDraft {
    MedicationDraft(
      drugName: drugName,
      activeIngredients: activeIngredients,
      strength: strength,
      doseAmount: doseAmount,
      frequency: frequency.frequency,
      intervalHours: intervalHours,
      mealTiming: mealTiming.mealTiming,
      durationDays: durationDays,
      warnings: warnings
    )
  }
}

extension ExtractedMedication.PartiallyGenerated {
  var draft: MedicationDraft {
    MedicationDraft(
      drugName: drugName ?? "",
      activeIngredients: activeIngredients ?? [],
      strength: strength ?? nil,
      doseAmount: doseAmount ?? nil,
      frequency: frequency?.frequency ?? .notStated,
      intervalHours: intervalHours ?? nil,
      mealTiming: mealTiming?.mealTiming ?? .noInstruction,
      durationDays: durationDays ?? nil,
      warnings: warnings ?? []
    )
  }
}
