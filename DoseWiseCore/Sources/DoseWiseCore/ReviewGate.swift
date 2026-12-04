public struct ExtractionResult: Sendable, Equatable {
  public let draft: MedicationDraft
  public let concerns: FieldConcerns
  public let sourceText: String

  public init(draft: MedicationDraft, concerns: FieldConcerns, sourceText: String) {
    self.draft = draft
    self.concerns = concerns
    self.sourceText = sourceText
  }

  public static func grounded(_ draft: MedicationDraft, against lines: [OCRLine]) -> Self {
    ExtractionResult(
      draft: draft,
      concerns: Grounding.validate(draft, against: lines),
      sourceText: lines.map(\.text).joined(separator: "\n")
    )
  }
}

public enum ReviewBlocker: Sendable, Hashable {
  case unacknowledged(Field)
  case drugNameEmpty
  case frequencyNotStated
  case intervalMissing
  case intervalTooLong
}

public enum ReviewGate {
  public static func blockers(
    draft: MedicationDraft,
    concerns: FieldConcerns,
    acknowledged: Set<Field>
  ) -> [ReviewBlocker] {
    let unacknowledged = Field.allCases
      .filter { concerns[$0]?.isEmpty == false && !acknowledged.contains($0) }
      .map(ReviewBlocker.unacknowledged)
    let required: [ReviewBlocker?] = [
      LabelNormalizer.normalize(draft.drugName).isEmpty ? .drugNameEmpty : nil,
      draft.frequency == .notStated ? .frequencyNotStated : nil,
      draft.frequency == .everyFewHours && draft.intervalHours == nil ? .intervalMissing : nil,
      draft.frequency == .everyFewHours
        && (draft.intervalHours ?? 0) > ScheduleBuilder.longestDailyIntervalHours
        ? .intervalTooLong : nil,
    ]
    return required.compactMap { $0 } + unacknowledged
  }

  public static func acknowledgements(
    _ acknowledged: Set<Field>,
    keptFrom old: MedicationDraft,
    to new: MedicationDraft
  ) -> Set<Field> {
    acknowledged.subtracting(new.changedFields(from: old))
  }

  public static func canConfirm(
    draft: MedicationDraft,
    concerns: FieldConcerns,
    acknowledged: Set<Field>
  ) -> Bool {
    blockers(draft: draft, concerns: concerns, acknowledged: acknowledged).isEmpty
  }
}
