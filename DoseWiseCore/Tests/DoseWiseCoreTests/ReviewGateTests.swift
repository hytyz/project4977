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
