import DoseWiseCore
import Testing

private let brands = [
  "Tylenol": ["acetaminophen"],
  "Advil": ["ibuprofen"],
  "NyQuil": ["acetaminophen", "dextromethorphan", "doxylamine"],
]

private let advil = ActiveMedication(id: "2", name: "Advil", ingredients: [])

@Test(
  arguments: [
    (["Tylenol"], Set(["acetaminophen"])),
    (["TYLENOL", "Acétaminophène"], ["acetaminophen", "acetaminophene"]),
    (["NyQuil"], ["acetaminophen", "dextromethorphan", "doxylamine"]),
    (["", "  "], []),
  ] as [([String], Set<String>)])
func resolveMapsBrandsToGenerics(names: [String], expected: Set<String>) {
  #expect(IngredientMatcher.resolve(names, brands: brands) == expected)
}

@Test func genericMatchesBrandOfAnotherMedication() {
  let generic = ActiveMedication(id: "9", name: "Pain relief", ingredients: ["Acetaminophen"])
  let brand = ActiveMedication(id: "3", name: "Tylenol", ingredients: [])
  #expect(
    IngredientMatcher.duplicates(of: generic, against: [brand, advil], brands: brands)
      == [
        DuplicateWarning(
          ingredient: "acetaminophen", otherMedicationID: "3", otherMedicationName: "Tylenol")
      ])
}

@Test func combinationProductsReportEachSharedIngredient() {
  let nyquil = ActiveMedication(id: "9", name: "NyQuil", ingredients: [])
  let other = ActiveMedication(
    id: "4", name: "Cough syrup", ingredients: ["dextromethorphan", "acetaminophen"])
  #expect(
    IngredientMatcher.duplicates(of: nyquil, against: [other], brands: brands).map(\.ingredient)
      == ["acetaminophen", "dextromethorphan"])
}

@Test func noWarningsWithoutOverlapOrActiveMedications() {
  #expect(IngredientMatcher.duplicates(of: advil, against: [], brands: brands).isEmpty)
  let unrelated = ActiveMedication(id: "5", name: "Amoxicillin", ingredients: ["amoxicillin"])
  #expect(IngredientMatcher.duplicates(of: advil, against: [unrelated], brands: brands).isEmpty)
}

@Test func aMedicationIsNotADuplicateOfItself() {
  #expect(IngredientMatcher.duplicates(of: advil, against: [advil], brands: brands).isEmpty)
}

@Test func brandInsideALongerPrintedNameIsResolved() {
  let resolved = IngredientMatcher.resolve(["TYLENOL EXTRA STRENGTH"], brands: brands)
  #expect(resolved.contains("acetaminophen"))
  #expect(!IngredientMatcher.resolve(["Tylenolx"], brands: brands).contains("acetaminophen"))
}

@Test func printedBrandNamesWarnAgainstGenerics() {
  let printed = ActiveMedication(id: "9", name: "Tylenol Extra Strength 500 mg", ingredients: [])
  let generic = ActiveMedication(id: "3", name: "Pain relief", ingredients: ["acetaminophen"])
  #expect(
    IngredientMatcher.duplicates(of: printed, against: [generic], brands: brands).map(\.ingredient)
      == ["acetaminophen"])
}
