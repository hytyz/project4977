import DoseWiseCore
import Testing

private let complete = MedicationDraft(
  drugName: "Amoxicillin",
  strength: "500 mg",
  doseAmount: "1 capsule",
  frequency: .threeTimesDaily
)

private func everyHours(_ hours: Int) -> MedicationDraft {
  MedicationDraft(drugName: "A", frequency: .everyFewHours, intervalHours: hours)
}

@Test func cleanDraftCanBeConfirmed() {
  #expect(ReviewGate.canConfirm(draft: complete, concerns: [:], acknowledged: []))
}

@Test func everyFlaggedFieldMustBeAcknowledged() {
  let concerns: FieldConcerns = [.strength: [.notFoundOnLabel], .warnings: [.lowConfidence]]
  #expect(
    ReviewGate.blockers(draft: complete, concerns: concerns, acknowledged: [.strength])
      == [.unacknowledged(.warnings)]
  )
  #expect(
    ReviewGate.canConfirm(
      draft: complete, concerns: concerns, acknowledged: [.strength, .warnings])
  )
}

@Test(arguments: [
  (MedicationDraft(drugName: " ", frequency: .onceDaily), [ReviewBlocker.drugNameEmpty]),
  (MedicationDraft(drugName: "A", frequency: .notStated), [.frequencyNotStated]),
  (MedicationDraft(drugName: "A", frequency: .everyFewHours), [.intervalMissing]),
  (MedicationDraft(drugName: "A", frequency: .everyFewHours, intervalHours: 6), []),
  (everyHours(24), []),
  (everyHours(25), [.intervalTooLong]),
  (everyHours(48), [.intervalTooLong]),
  (MedicationDraft(drugName: "A", frequency: .onceDaily, intervalHours: 48), []),
  (MedicationDraft(drugName: "A", frequency: .asNeeded), []),
])
func requiredValuesBlockEvenWhenAcknowledged(draft: MedicationDraft, expected: [ReviewBlocker]) {
  #expect(
    ReviewGate.blockers(draft: draft, concerns: [:], acknowledged: Set(Field.allCases))
      == expected
  )
}

private func editing(_ change: (inout MedicationDraft) -> Void) -> MedicationDraft {
  var draft = complete
  change(&draft)
  return draft
}

@Test(arguments: [
  (Field.drugName, editing { $0.drugName = "Amoxil" }),
  (.activeIngredients, editing { $0.activeIngredients = ["amoxicillin"] }),
  (.strength, editing { $0.strength = "750 mg" }),
  (.doseAmount, editing { $0.doseAmount = nil }),
  (.frequency, editing { $0.frequency = .twiceDaily }),
  (.intervalHours, editing { $0.intervalHours = 8 }),
  (.mealTiming, editing { $0.mealTiming = .withFood }),
  (.durationDays, editing { $0.durationDays = 10 }),
  (.warnings, editing { $0.warnings = ["Finish all medication"] }),
])
func editingAFieldClearsOnlyItsAcknowledgement(field: Field, edited: MedicationDraft) {
  #expect(edited.changedFields(from: complete) == [field])
  let all = Set(Field.allCases)
  #expect(
    ReviewGate.acknowledgements(all, keptFrom: complete, to: edited) == all.subtracting([field]))
}

@Test func unchangedDraftKeepsEveryAcknowledgement() {
  #expect(ReviewGate.acknowledgements([.strength], keptFrom: complete, to: complete) == [.strength])
}

@Test func groundedResultKeepsSourceText() {
  let lines = [OCRLine(text: "Amoxicillin 500 mg", confidence: 0.9)]
  let result = ExtractionResult.grounded(complete, against: lines)
  #expect(result.sourceText == "Amoxicillin 500 mg")
  #expect(result.concerns[.doseAmount] == [.notFoundOnLabel])
}

@Test(arguments: [
  ([OCRLine](), LabelPrecheck.Failure?.some(.tooShort)),
  ([OCRLine(text: "Take 1 daily", confidence: 1)], .tooShort),
  ([OCRLine(text: "Amoxicillin 500mg", confidence: 1)], nil),
  ([OCRLine(text: String(repeating: "a", count: 3_000), confidence: 1)], nil),
  ([OCRLine(text: String(repeating: "a", count: 3_001), confidence: 1)], .tooLong),
])
func precheck(lines: [OCRLine], expected: LabelPrecheck.Failure?) {
  #expect(failure(of: lines) == expected)
}

private func failure(of lines: [OCRLine]) -> LabelPrecheck.Failure? {
  do {
    try LabelPrecheck.check(lines)
    return nil
  } catch {
    return error
  }
}
