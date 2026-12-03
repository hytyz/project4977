import DoseWiseCore
import Testing

private let label = [
  OCRLine(text: "MAPLE PHARMACY  Rx# 40213", confidence: 0.98),
  OCRLine(text: "AMOXICILLIN 500mg CAPSULES", confidence: 0.95),
  OCRLine(text: "Take 1 capsule three times daily", confidence: 0.93),
  OCRLine(text: "every 8 hours with food for 10 days", confidence: 0.91),
  OCRLine(text: "Finish all medication.", confidence: 0.42),
]

private let faithful = MedicationDraft(
  drugName: "Amoxicillin",
  activeIngredients: ["amoxicillin"],
  strength: "500 mg",
  doseAmount: "1 capsule",
  frequency: .threeTimesDaily,
  mealTiming: .withFood,
  durationDays: 10,
  warnings: []
)

private func with(_ change: (inout MedicationDraft) -> Void) -> MedicationDraft {
  var draft = faithful
  change(&draft)
  return draft
}

@Test func faithfulDraftHasNoConcerns() {
  #expect(Grounding.validate(faithful, against: label).isEmpty)
}

@Test(arguments: [
  ("750 mg", [Concern.notFoundOnLabel]),
  ("AMOXICILLIN 750mg", [Concern.notFoundOnLabel]),
  ("500mg", []),
  ("500,0 mg", []),
])
func inventedNumbersAreAlwaysFlagged(strength: String, expected: [Concern]) {
  let concerns = Grounding.validate(with { $0.strength = strength }, against: label)
  #expect(concerns[.strength, default: []] == expected)
}

@Test(arguments: [
  ("Amoxicillin capsules", [Concern]()),
  ("amoxicillin oral capsules", [Concern.approximate]),
  ("amoxicillin oral liquid suspension", [Concern.notFoundOnLabel]),
  ("Ibuprofen", [Concern.notFoundOnLabel]),
])
func textMatching(drugName: String, expected: [Concern]) {
  let concerns = Grounding.validate(with { $0.drugName = drugName }, against: label)
  #expect(concerns[.drugName, default: []] == expected)
}

@Test func sixtyPercentTokenShareIsApproximateAndLessIsNot() {
  let lines = [OCRLine(text: "alpha beta gamma", confidence: 0.9)]
  let atThreshold = with { $0.drugName = "alpha beta gamma delta epsilon" }
  #expect(Grounding.validate(atThreshold, against: lines)[.drugName] == [.approximate])
  let below = with { $0.drugName = "alpha beta delta epsilon zeta" }
  #expect(
    Grounding.validate(below, against: lines)[.drugName, default: []].contains(.notFoundOnLabel)
  )
}

@Test func valuesReadFromLowConfidenceLinesAreFlagged() {
  let concerns = Grounding.validate(
    with { $0.warnings = ["Finish all medication"] },
    against: label
  )
  #expect(concerns[.warnings] == [.lowConfidence])
}

@Test(arguments: [
  (Field.drugName, with { $0.drugName = "  " }),
  (Field.strength, with { $0.strength = nil }),
  (Field.doseAmount, with { $0.doseAmount = "" }),
  (Field.frequency, with { $0.frequency = .notStated }),
  (Field.intervalHours, with { $0.frequency = .everyFewHours }),
])
func requiredFieldsAreMissing(field: Field, draft: MedicationDraft) {
  #expect(Grounding.validate(draft, against: label)[field, default: []].contains(.missing))
}

@Test(arguments: DoseFrequency.allCases)
func frequencyMustBeStatedOnTheLabel(frequency: DoseFrequency) {
  let concerns = Grounding.validate(
    with {
      $0.frequency = frequency
      $0.intervalHours = frequency == .everyFewHours ? 8 : nil
    },
    against: label
  )
  let expected: [Concern]? =
    switch frequency {
    case .notStated: [.missing]
    case .threeTimesDaily, .everyFewHours: nil
    default: [.notFoundOnLabel]
    }
  #expect(concerns[.frequency] == expected)
  #expect(concerns[.intervalHours] == nil)
}

@Test(arguments: [
  (MealTiming.withFood, [Concern]?.none),
  (.beforeFood, [.notFoundOnLabel]),
  (.onEmptyStomach, [.notFoundOnLabel]),
  (.noInstruction, [.missing]),
])
func mealTimingMustMatchTheLabel(timing: MealTiming, expected: [Concern]?) {
  let concerns = Grounding.validate(with { $0.mealTiming = timing }, against: label)
  #expect(concerns[.mealTiming] == expected)
}

@Test func noMealInstructionIsFineWhenTheLabelGivesNone() {
  let lines = [OCRLine(text: "AMOXICILLIN 500mg Take 1 capsule three times daily", confidence: 0.9)]
  let draft = with {
    $0.mealTiming = .noInstruction
    $0.durationDays = nil
  }
  #expect(Grounding.validate(draft, against: lines)[.mealTiming] == nil)
}

@Test(arguments: [
  (DoseFrequency.everyFewHours, 8, [Concern]()),
  (.everyFewHours, 6, [.notFoundOnLabel]),
  (.threeTimesDaily, 8, [.inconsistent]),
])
func intervalChecks(frequency: DoseFrequency, hours: Int, expected: [Concern]) {
  let draft = with {
    $0.frequency = frequency
    $0.intervalHours = hours
  }
  #expect(Grounding.validate(draft, against: label)[.intervalHours, default: []] == expected)
}

@Test(arguments: [
  (0, [Concern.inconsistent]),
  (1, []),
  (48, []),
  (49, [.inconsistent]),
])
func intervalPlausibility(hours: Int, expected: [Concern]) {
  let lines = [OCRLine(text: "every \(hours) hours", confidence: 0.9)]
  let draft = MedicationDraft(
    drugName: "every",
    strength: "every",
    doseAmount: "every",
    frequency: .everyFewHours,
    intervalHours: hours
  )
  #expect(Grounding.validate(draft, against: lines)[.intervalHours, default: []] == expected)
}

@Test(arguments: [
  (10, [Concern]()),
  (14, [.notFoundOnLabel]),
  (0, [.notFoundOnLabel, .inconsistent]),
])
func durationChecks(days: Int, expected: [Concern]) {
  let concerns = Grounding.validate(with { $0.durationDays = days }, against: label)
  #expect(concerns[.durationDays, default: []] == expected)
}

@Test(arguments: [1, 365, 366])
func durationPlausibility(days: Int) {
  let lines = [OCRLine(text: "for \(days) days", confidence: 0.9)]
  let draft = MedicationDraft(
    drugName: "days",
    strength: "days",
    doseAmount: "days",
    frequency: .onceDaily,
    durationDays: days
  )
  let concerns = Grounding.validate(draft, against: lines)[.durationDays, default: []]
  #expect(concerns == (days <= 365 ? [] : [.inconsistent]))
}

@Test func emptyLabelFlagsEveryFilledValue() {
  let concerns = Grounding.validate(faithful, against: [])
  #expect(concerns[.drugName] == [.notFoundOnLabel])
  #expect(concerns[.strength] == [.notFoundOnLabel])
  #expect(concerns[.durationDays] == [.notFoundOnLabel])
}

@Test func numbersOnlyLabel() {
  let lines = [OCRLine(text: "500 10 8", confidence: 0.9)]
  let concerns = Grounding.validate(faithful, against: lines)
  #expect(concerns[.strength] == [.notFoundOnLabel])
  #expect(concerns[.durationDays] == nil)
  #expect(concerns[.drugName] == [.notFoundOnLabel])
}

@Test func accentedFrenchLabelMatchesUnaccentedValues() {
  let lines = [
    OCRLine(text: "ACÉTAMINOPHÈNE 325 mg", confidence: 0.9),
    OCRLine(text: "Prendre 2 comprimés au coucher", confidence: 0.9),
  ]
  let draft = MedicationDraft(
    drugName: "Acetaminophene",
    strength: "325 mg",
    doseAmount: "2 comprimés",
    frequency: .onceDaily
  )
  #expect(Grounding.validate(draft, against: lines).isEmpty)
}
