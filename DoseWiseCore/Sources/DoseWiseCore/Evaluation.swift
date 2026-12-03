import Foundation

public struct LabelScore: Sendable, Equatable {
  public let label: String
  public let wrongFields: Set<Field>
  public let flaggedFields: Set<Field>
  public let inventedNumbers: Int
  public let inventedNumbersFlagged: Int
}

public struct EvaluationSummary: Sendable, Equatable {
  public let labels: Int
  public let fieldAccuracy: [Field: Double]
  public let overallAccuracy: Double?
  public let flagPrecision: Double?
  public let flagRecall: Double?
  public let inventedNumbers: Int
  public let inventedNumbersFlagged: Int
}

public enum Evaluation {
  public static func score(
    label: String,
    expected: MedicationDraft,
    extracted: MedicationDraft,
    concerns: FieldConcerns,
    lines: [OCRLine]
  ) -> LabelScore {
    let labelNumbers = Set(LabelNormalizer.numbers(in: lines.map(\.text).joined(separator: " ")))
    let invented = Dictionary(
      uniqueKeysWithValues: Field.allCases.map { field in
        (field, numbers(of: field, in: extracted).filter { !labelNumbers.contains($0) }.count)
      }
    )
    let flaggedNotFound = Set(concerns.filter { $0.value.contains(.notFoundOnLabel) }.keys)
    return LabelScore(
      label: label,
      wrongFields: Set(Field.allCases.filter { !matches($0, expected, extracted) }),
      flaggedFields: Set(concerns.filter { !$0.value.isEmpty }.keys),
      inventedNumbers: invented.values.reduce(0, +),
      inventedNumbersFlagged: invented.filter { flaggedNotFound.contains($0.key) }.values
        .reduce(0, +)
    )
  }

  public static func summarize(_ scores: [LabelScore]) -> EvaluationSummary {
    let fieldAccuracy = Dictionary(
      uniqueKeysWithValues: Field.allCases.map { field in
        (field, ratio(scores.filter { !$0.wrongFields.contains(field) }.count, scores.count) ?? 0)
      }
    )
    let wrong = scores.map(\.wrongFields.count).reduce(0, +)
    let flagged = scores.map(\.flaggedFields.count).reduce(0, +)
    let caught = scores.map { $0.wrongFields.intersection($0.flaggedFields).count }.reduce(0, +)
    let total = scores.count * Field.allCases.count
    return EvaluationSummary(
      labels: scores.count,
      fieldAccuracy: fieldAccuracy,
      overallAccuracy: ratio(total - wrong, total),
      flagPrecision: ratio(caught, flagged),
      flagRecall: ratio(caught, wrong),
      inventedNumbers: scores.map(\.inventedNumbers).reduce(0, +),
      inventedNumbersFlagged: scores.map(\.inventedNumbersFlagged).reduce(0, +)
    )
  }

  public static func markdownTable(_ summary: EvaluationSummary) -> String {
    let rows =
      [
        ("Labels", "\(summary.labels)"),
        ("Field accuracy (overall)", percent(summary.overallAccuracy)),
        ("Flag recall", percent(summary.flagRecall)),
        ("Flag precision", percent(summary.flagPrecision)),
        (
          "Invented numbers flagged",
          "\(summary.inventedNumbersFlagged) / \(summary.inventedNumbers)"
        ),
      ]
      + Field.allCases.map { ("Accuracy: \($0.rawValue)", percent(summary.fieldAccuracy[$0])) }
    return (["| Measure | Result |", "|---|---|"] + rows.map { "| \($0.0) | \($0.1) |" })
      .joined(separator: "\n")
  }

  public static func timingRow(_ name: String, seconds: [Double]) -> String {
    guard !seconds.isEmpty else { return "| \(name) | n/a |" }
    let sorted = seconds.sorted()
    let median =
      sorted.count.isMultiple(of: 2)
      ? (sorted[sorted.count / 2 - 1] + sorted[sorted.count / 2]) / 2
      : sorted[sorted.count / 2]
    return "| \(name) | median \(oneDecimal(median)) s, max \(oneDecimal(sorted.last ?? 0)) s |"
  }

  private static func oneDecimal(_ value: Double) -> String {
    let tenths = Int((value * 10).rounded())
    return "\(tenths / 10).\(tenths % 10)"
  }

  static func matches(_ field: Field, _ expected: MedicationDraft, _ actual: MedicationDraft)
    -> Bool
  {
    switch field {
    case .drugName: same(expected.drugName, actual.drugName)
    case .activeIngredients: same(expected.activeIngredients, actual.activeIngredients)
    case .strength: same(expected.strength, actual.strength)
    case .doseAmount: same(expected.doseAmount, actual.doseAmount)
    case .frequency: expected.frequency == actual.frequency
    case .intervalHours: expected.intervalHours == actual.intervalHours
    case .mealTiming: expected.mealTiming == actual.mealTiming
    case .durationDays: expected.durationDays == actual.durationDays
    case .warnings: same(expected.warnings, actual.warnings)
    }
  }

  static func numbers(of field: Field, in draft: MedicationDraft) -> [Decimal] {
    let text: [String] =
      switch field {
      case .drugName: [draft.drugName]
      case .activeIngredients: draft.activeIngredients
      case .strength: [draft.strength ?? ""]
      case .doseAmount: [draft.doseAmount ?? ""]
      case .intervalHours: [draft.intervalHours.map(String.init) ?? ""]
      case .durationDays: [draft.durationDays.map(String.init) ?? ""]
      case .warnings: draft.warnings
      case .frequency, .mealTiming: []
      }
    return text.flatMap(LabelNormalizer.numbers(in:))
  }

  private static func same(_ lhs: String?, _ rhs: String?) -> Bool {
    LabelNormalizer.normalize(lhs ?? "") == LabelNormalizer.normalize(rhs ?? "")
  }

  private static func same(_ lhs: [String], _ rhs: [String]) -> Bool {
    let normalized = { (values: [String]) in
      Set(values.map(LabelNormalizer.normalize).filter { !$0.isEmpty })
    }
    return normalized(lhs) == normalized(rhs)
  }

  private static func ratio(_ part: Int, _ whole: Int) -> Double? {
    whole == 0 ? nil : Double(part) / Double(whole)
  }

  private static func percent(_ value: Double?) -> String {
    value.map { "\(Int(($0 * 100).rounded())) %" } ?? "n/a"
  }
}
