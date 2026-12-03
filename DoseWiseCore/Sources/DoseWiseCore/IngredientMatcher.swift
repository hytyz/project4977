public struct ActiveMedication: Sendable, Equatable {
  public let id: String
  public let name: String
  public let ingredients: [String]

  public init(id: String, name: String, ingredients: [String]) {
    self.id = id
    self.name = name
    self.ingredients = ingredients
  }
}

public struct DuplicateWarning: Sendable, Equatable {
  public let ingredient: String
  public let otherMedicationID: String
  public let otherMedicationName: String

  public init(ingredient: String, otherMedicationID: String, otherMedicationName: String) {
    self.ingredient = ingredient
    self.otherMedicationID = otherMedicationID
    self.otherMedicationName = otherMedicationName
  }
}

public enum IngredientMatcher {
  public static func resolve(_ names: [String], brands: [String: [String]]) -> Set<String> {
    let normalizedBrands = Dictionary(
      brands.map { (LabelNormalizer.normalize($0.key), $0.value.map(LabelNormalizer.normalize)) },
      uniquingKeysWith: { first, _ in first }
    )
    return Set(
      names
        .map(LabelNormalizer.normalize)
        .filter { !$0.isEmpty }
        .flatMap { name in
          normalizedBrands[name]
            ?? [name]
            + normalizedBrands
            .filter { " \(name) ".contains(" \($0.key) ") }
            .flatMap(\.value)
        }
    )
  }

  public static func duplicates(
    of medication: ActiveMedication,
    against active: [ActiveMedication],
    brands: [String: [String]] = [:]
  ) -> [DuplicateWarning] {
    let new = resolve(medication.ingredients + [medication.name], brands: brands)
    return
      active
      .filter { $0.id != medication.id }
      .flatMap { other in
        resolve(other.ingredients + [other.name], brands: brands)
          .intersection(new)
          .sorted()
          .map {
            DuplicateWarning(
              ingredient: $0, otherMedicationID: other.id, otherMedicationName: other.name)
          }
      }
  }
}
