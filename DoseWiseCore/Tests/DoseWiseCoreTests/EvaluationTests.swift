import DoseWiseCore
import Foundation
import Testing

private let lines = [
  OCRLine(text: "AMOXICILLIN 500mg", confidence: 0.95),
  OCRLine(text: "Take 1 capsule three times daily for 10 days", confidence: 0.95),
]

private let expected = MedicationDraft(
  drugName: "Amoxicillin",
  activeIngredients: ["amoxicillin"],
  strength: "500 mg",
  doseAmount: "1 capsule",
  frequency: .threeTimesDaily,
  durationDays: 10
)

private func score(_ extracted: MedicationDraft) -> LabelScore {
  Evaluation.score(
    label: "amox",
    expected: expected,
    extracted: extracted,
    concerns: Grounding.validate(extracted, against: lines),
    lines: lines
  )
}

@Test func perfectExtractionScoresClean() {
  let result = score(expected)
  #expect(result.wrongFields.isEmpty)
  #expect(result.flaggedFields.isEmpty)
  #expect(result.inventedNumbers == 0)
}

@Test func normalisationAppliesBeforeComparison() {
  var extracted = expected
  extracted.drugName = "AMOXICILLIN"
  extracted.strength = "500mg"
  extracted.activeIngredients = ["Amoxicillin", ""]
  #expect(score(extracted).wrongFields.isEmpty)
}

@Test func inventedNumberIsWrongFlaggedAndCounted() {
  var extracted = expected
  extracted.strength = "750 mg"
  extracted.durationDays = 14
  let result = score(extracted)
  #expect(result.wrongFields == [.strength, .durationDays])
  #expect(result.flaggedFields == [.strength, .durationDays])
  #expect(result.inventedNumbers == 2)
  #expect(result.inventedNumbersFlagged == 2)
}

@Test func frequencyNotOnTheLabelIsWrongAndFlagged() {
  var extracted = expected
  extracted.frequency = .twiceDaily
  let summary = Evaluation.summarize([score(expected), score(extracted)])
  #expect(summary.labels == 2)
  #expect(summary.overallAccuracy == 17.0 / 18.0)
  #expect(summary.flagRecall == 1)
  #expect(summary.flagPrecision == 1)
  #expect(summary.fieldAccuracy[.frequency] == 0.5)
  #expect(summary.fieldAccuracy[.drugName] == 1)
}

@Test func unflaggedWrongFieldLowersRecall() {
  var extracted = expected
  extracted.activeIngredients = []
  let summary = Evaluation.summarize([score(extracted)])
  #expect(summary.flagRecall == 0)
  #expect(summary.flagPrecision == nil)
  #expect(summary.fieldAccuracy[.activeIngredients] == 0)
}

@Test func emptyEvaluation() {
  let summary = Evaluation.summarize([])
  #expect(summary.overallAccuracy == nil)
  #expect(summary.flagRecall == nil)
  #expect(Evaluation.markdownTable(summary).contains("| Field accuracy (overall) | n/a |"))
}

@Test func markdownTableReportsPercentages() {
  var extracted = expected
  extracted.strength = "750 mg"
  let table = Evaluation.markdownTable(Evaluation.summarize([score(extracted)]))
  #expect(table.hasPrefix("| Measure | Result |\n|---|---|"))
  #expect(table.contains("| Flag recall | 100 % |"))
  #expect(table.contains("| Invented numbers flagged | 1 / 1 |"))
  #expect(table.contains("| Accuracy: strength | 0 % |"))
}

@Test(arguments: [
  ([Double](), "| OCR | n/a |"),
  ([1.24], "| OCR | median 1.2 s, max 1.2 s |"),
  ([3.0, 1.0, 2.0], "| OCR | median 2.0 s, max 3.0 s |"),
  ([1.0, 2.0, 4.0, 9.96], "| OCR | median 3.0 s, max 10.0 s |"),
])
func timingRowReportsMedianAndMax(seconds: [Double], expected: String) {
  #expect(Evaluation.timingRow("OCR", seconds: seconds) == expected)
}

@Test func testLabelSpecDraftsDecode() throws {
  let json = """
    {"drugName": "Ibuprofen", "activeIngredients": ["ibuprofen"], "strength": "400 mg",
     "doseAmount": "1 tablet", "frequency": "everyFewHours", "intervalHours": 8,
     "mealTiming": "withFood", "durationDays": null, "warnings": []}
    """
  let draft = try JSONDecoder().decode(MedicationDraft.self, from: Data(json.utf8))
  #expect(draft.frequency == .everyFewHours)
  #expect(draft.intervalHours == 8)
  #expect(draft.durationDays == nil)
}
