import DoseWiseCore
import Foundation
import Testing

@Test(arguments: [
  ("", ""),
  ("   ", ""),
  ("AMOXICILLIN", "amoxicillin"),
  ("500mg", "500 mg"),
  ("Take 1 tablet(s), twice daily.", "take 1 tablet s twice daily"),
  ("2,5 ml", "2.5 ml"),
  ("2.5mL", "2.5 ml"),
  ("Acétaminophène 325 mg", "acetaminophene 325 mg"),
  ("Prendre 1 comprimé à jeun", "prendre 1 comprime a jeun"),
  ("Q8H", "q 8 h"),
  ("end.", "end"),
  ("1/2 tablet", "1 2 tablet"),
  ("Rx#12345-678", "rx 12345 678"),
  ("1,000", "1.000"),
  ("hello,world", "hello world"),
])
func normalize(input: String, expected: String) {
  #expect(LabelNormalizer.normalize(input) == expected)
}

@Test(arguments: [
  ("", [Decimal]()),
  ("no numbers here", []),
  ("500mg", [500]),
  ("2,5 ml every 8 hours", [Decimal(string: "2.5")!, 8]),
  ("2.50 ml", [Decimal(string: "2.5")!]),
  ("12345 678", [12345, 678]),
])
func numbers(input: String, expected: [Decimal]) {
  #expect(LabelNormalizer.numbers(in: input) == expected)
}

@Test(arguments: [
  ("Take with food", ["take", "food"]),
  ("1 tablet of the drug", ["1", "tablet", "drug"]),
  ("Prendre avec de la nourriture", ["prendre", "nourriture"]),
  ("a b c", []),
])
func significantTokens(input: String, expected: [String]) {
  #expect(LabelNormalizer.significantTokens(in: input) == expected)
}
