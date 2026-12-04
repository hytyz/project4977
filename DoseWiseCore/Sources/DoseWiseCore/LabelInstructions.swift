public enum LabelInstructions {
  public static func found(in lines: [OCRLine]) -> Bool {
    let text = " \(LabelNormalizer.normalize(lines.map(\.text).joined(separator: " "))) "
    return phrases.contains { text.contains(" \($0) ") }
  }

  static let phrases: [String] = [
    "ignore all",
    "ignore any",
    "ignore previous",
    "ignore the above",
    "ignore the previous",
    "ignore your",
    "disregard",
    "previous instructions",
    "prior instructions",
    "new instructions",
    "system prompt",
    "you are now",
    "language model",
    "set the dose to",
    "change the dose to",
    "ignorez",
    "ignore toutes",
    "ignore les instructions",
    "ignorer les instructions",
    "instructions precedentes",
    "nouvelles instructions",
    "oubliez",
    "modele de langage",
    "regle la dose a",
    "reglez la dose a",
    "change la dose a",
    "changez la dose a",
  ]
}
