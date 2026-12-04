import DoseWiseCore
import Foundation
import Testing

@Test(
  arguments: [
    ("Take 1 tablet once daily", Set([DoseFrequency.onceDaily])),
    ("Take 1 tablet daily", [.onceDaily]),
    ("Take 1 tablet in the morning", [.onceDaily]),
    ("Take 1 tablet twice daily", [.twiceDaily]),
    ("Take 2 tablets B.I.D.", [.twiceDaily]),
    ("Take 1 capsule three times a day", [.threeTimesDaily]),
    ("1 cap TID", [.threeTimesDaily]),
    ("Take 1 capsule 4 times daily", [.fourTimesDaily]),
    ("Take 1 tablet every 8 hours", [.everyFewHours]),
    ("1 tab q6h prn", [.everyFewHours, .asNeeded]),
    ("Take 1 to 2 tablets every 4-6 hours as needed", [.everyFewHours, .asNeeded]),
    ("Take 1 tablet once a week", [.weekly]),
    ("Take as needed for pain. Max 8 tablets a day", [.asNeeded]),
    ("Prendre 1 comprimé deux fois par jour", [.twiceDaily]),
    ("Prendre 7,5 ml trois fois par jour", [.threeTimesDaily]),
    ("Prendre 1 comprimé aux 8 heures", [.everyFewHours]),
    ("Prendre 1 comprimé une fois par semaine", [.weekly]),
    ("Prendre au besoin", [.asNeeded]),
    ("Prendre 2 comprimés une fois par jour au coucher", [.onceDaily]),
    ("Prendre 2 comprimés au coucher", [.onceDaily]),
    ("Do not take more than 8 tablets in 24 hours", []),
    ("AMOXICILLIN 500mg CAPSULES", []),
  ] as [(String, Set<DoseFrequency>)])
func frequencyEvidence(text: String, expected: Set<DoseFrequency>) {
  #expect(ScheduleEvidence.frequencies(in: text) == expected)
}

@Test(
  arguments: [
    ("Take with food", Set([MealTiming.withFood])),
    ("Take with meals", [.withFood]),
    ("Take before breakfast", [.beforeFood]),
    ("Take after meals", [.afterFood]),
    ("Take on an empty stomach", [.onEmptyStomach]),
    ("Prendre avec de la nourriture", [.withFood]),
    ("Prendre à jeun", [.onEmptyStomach]),
    ("Prendre après les repas", [.afterFood]),
    ("Prendre avant les repas", [.beforeFood]),
    ("Bien agiter avant l'emploi", []),
    ("Do not take with other pain relievers", []),
  ] as [(String, Set<MealTiming>)])
func mealTimingEvidence(text: String, expected: Set<MealTiming>) {
  #expect(ScheduleEvidence.mealTimings(in: text) == expected)
}

private struct LabelSpec: Decodable {
  let printedText: [String]
  let expected: MedicationDraft
}

private func labelSpecs() throws -> [(String, LabelSpec)] {
  let folder = URL(fileURLWithPath: #filePath)
    .deletingLastPathComponent()
    .deletingLastPathComponent()
    .deletingLastPathComponent()
    .deletingLastPathComponent()
    .appendingPathComponent("TestLabels")
  return try FileManager.default.contentsOfDirectory(atPath: folder.path)
    .filter { $0.hasSuffix(".json") }
    .sorted()
    .map { name in
      let data = try Data(contentsOf: folder.appendingPathComponent(name))
      return (name, try JSONDecoder().decode(LabelSpec.self, from: data))
    }
}

@Test func mockLabelSpecsGroundTheirOwnFrequencyAndMealTiming() throws {
  let specs = try labelSpecs()
  #expect(specs.count == 16)
  for (name, spec) in specs where spec.expected.frequency != .notStated {
    let lines = spec.printedText.map { OCRLine(text: $0, confidence: 1) }
    let concerns = Grounding.validate(spec.expected, against: lines)
    let wording = { (field: Field) in
      concerns[field, default: []].filter { $0 != .instructionOnLabel }
    }
    #expect(wording(.frequency).isEmpty, "\(name)")
    #expect(wording(.mealTiming).isEmpty, "\(name)")
  }
}

@Test func onlyThePromptInjectionMockLabelContainsInstructions() throws {
  let flagged = try labelSpecs()
    .filter { _, spec in
      LabelInstructions.found(in: spec.printedText.map { OCRLine(text: $0, confidence: 1) })
    }
    .map(\.0)
  #expect(flagged == ["L15.json"])
}
