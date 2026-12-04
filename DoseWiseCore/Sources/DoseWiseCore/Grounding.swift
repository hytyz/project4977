import Foundation

public enum Concern: Int, Sendable, Codable, CaseIterable, Comparable {
  case missing
  case notFoundOnLabel
  case inconsistent
  case lowConfidence
  case approximate
  case instructionOnLabel

  public static func < (lhs: Concern, rhs: Concern) -> Bool {
    lhs.rawValue < rhs.rawValue
  }
}

public typealias FieldConcerns = [Field: [Concern]]

public enum Grounding {
  public static func validate(
    _ draft: MedicationDraft,
    against lines: [OCRLine],
    thresholds: GroundingThresholds = .standard
  ) -> FieldConcerns {
    let label = NormalizedLabel(lines: lines)
    let check = { (values: [String]) in
      values.reduce(into: Set<Concern>()) { result, value in
        result.formUnion(textConcerns(value, label: label, thresholds: thresholds))
      }
    }
    let candidates: [(Field, Set<Concern>)] = [
      (.drugName, check([draft.drugName]).union(missingIf(isBlank(draft.drugName)))),
      (.activeIngredients, check(draft.activeIngredients)),
      (.strength, check(optionalValues(draft.strength)).union(missingIf(isBlank(draft.strength)))),
      (
        .doseAmount,
        check(optionalValues(draft.doseAmount)).union(missingIf(isBlank(draft.doseAmount)))
      ),
      (.frequency, frequencyConcerns(draft.frequency, label: label)),
      (.mealTiming, mealTimingConcerns(draft.mealTiming, label: label)),
      (.intervalHours, intervalConcerns(draft, label: label, thresholds: thresholds)),
      (.durationDays, durationConcerns(draft, label: label, thresholds: thresholds)),
      (.warnings, check(draft.warnings)),
    ]
    let instructed = LabelInstructions.found(in: lines)
    return Dictionary(
      uniqueKeysWithValues:
        candidates
        .map { field, concerns in
          (
            field,
            instructed && draft.isRelevant(field)
              ? concerns.union([.instructionOnLabel]) : concerns
          )
        }
        .filter { !$0.1.isEmpty }
        .map { ($0.0, $0.1.sorted()) }
    )
  }

  static func textConcerns(
    _ value: String,
    label: NormalizedLabel,
    thresholds: GroundingThresholds
  ) -> Set<Concern> {
    let normalized = NormalizedLabel.canonicalTokens(in: value).joined(separator: " ")
    guard !normalized.isEmpty else { return [] }
    let significant = Set(
      LabelNormalizer.significantTokens(in: value).map(NormalizedLabel.canonical)
    )
    let inventsNumber = !Set(LabelNormalizer.numbers(in: value)).isSubset(of: label.numbers)
    let isExact = " \(label.text) ".contains(" \(normalized) ")
    let share =
      significant.isEmpty
      ? 0
      : Double(significant.intersection(label.tokens).count) / Double(significant.count)
    let match: Concern? =
      isExact || share == 1
      ? nil
      : share >= thresholds.approximateTokenShare && !inventsNumber
        ? .approximate : .notFoundOnLabel
    let readPoorly = label.lines.contains { line in
      line.confidence < thresholds.lowConfidence && !line.tokens.isDisjoint(with: significant)
    }
    return Set(
      [
        inventsNumber ? Concern.notFoundOnLabel : nil,
        match,
        readPoorly ? Concern.lowConfidence : nil,
      ].compactMap { $0 }
    )
  }

  static func frequencyConcerns(_ frequency: DoseFrequency, label: NormalizedLabel) -> Set<Concern>
  {
    switch frequency {
    case .notStated: [.missing]
    default: label.frequencies.contains(frequency) ? [] : [.notFoundOnLabel]
    }
  }

  static func mealTimingConcerns(_ timing: MealTiming, label: NormalizedLabel) -> Set<Concern> {
    switch timing {
    case .noInstruction: label.mealTimings.isEmpty ? [] : [.missing]
    default: label.mealTimings.contains(timing) ? [] : [.notFoundOnLabel]
    }
  }

  static func intervalConcerns(
    _ draft: MedicationDraft,
    label: NormalizedLabel,
    thresholds: GroundingThresholds
  ) -> Set<Concern> {
    guard let hours = draft.intervalHours else {
      return missingIf(draft.frequency == .everyFewHours)
    }
    return Set(
      [
        label.numbers.contains(Decimal(hours)) ? nil : Concern.notFoundOnLabel,
        thresholds.plausibleIntervalHours.contains(hours) ? nil : Concern.inconsistent,
        draft.frequency == .everyFewHours ? nil : Concern.inconsistent,
      ].compactMap { $0 }
    )
  }

  static func durationConcerns(
    _ draft: MedicationDraft,
    label: NormalizedLabel,
    thresholds: GroundingThresholds
  ) -> Set<Concern> {
    guard let days = draft.durationDays else { return [] }
    return Set(
      [
        label.numbers.contains(Decimal(days)) ? nil : Concern.notFoundOnLabel,
        thresholds.plausibleDurationDays.contains(days) ? nil : Concern.inconsistent,
      ].compactMap { $0 }
    )
  }

  private static func missingIf(_ condition: Bool) -> Set<Concern> {
    condition ? [.missing] : []
  }

  private static func isBlank(_ value: String?) -> Bool {
    LabelNormalizer.normalize(value ?? "").isEmpty
  }

  private static func optionalValues(_ value: String?) -> [String] {
    value.map { [$0] } ?? []
  }
}

struct NormalizedLabel {
  struct Line {
    let tokens: Set<String>
    let confidence: Double
  }

  let text: String
  let tokens: Set<String>
  let numbers: Set<Decimal>
  let lines: [Line]
  let frequencies: Set<DoseFrequency>
  let mealTimings: Set<MealTiming>

  init(lines: [OCRLine]) {
    let joined = lines.map(\.text).joined(separator: " ")
    let canonical = Self.canonicalTokens(in: joined)
    self.text = canonical.joined(separator: " ")
    self.tokens = Set(canonical)
    self.numbers = Set(LabelNormalizer.numbers(in: joined))
    self.frequencies = ScheduleEvidence.frequencies(in: joined)
    self.mealTimings = ScheduleEvidence.mealTimings(in: joined)
    self.lines = lines.map {
      Line(tokens: Set(Self.canonicalTokens(in: $0.text)), confidence: $0.confidence)
    }
  }

  static func canonicalTokens(in text: String) -> [String] {
    LabelNormalizer.tokens(in: text).map(canonical)
  }

  static func canonical(_ token: String) -> String {
    LabelNormalizer.number(from: token).map { "\($0)" } ?? token
  }
}
