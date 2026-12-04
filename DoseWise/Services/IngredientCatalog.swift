import DoseWiseCore
import Foundation
import NaturalLanguage

struct DuplicateNotice: Identifiable, Equatable {
  let id = UUID()
  let message: String
}

struct IngredientCatalog: Sendable {
  let brands: [String: [String]]

  static let shared = load()

  static func load(bundle: Bundle = .main) -> IngredientCatalog {
    guard let url = bundle.url(forResource: "ingredients", withExtension: "json"),
      let data = try? Data(contentsOf: url),
      let brands = try? JSONDecoder().decode([String: [String]].self, from: data)
    else { return IngredientCatalog(brands: [:]) }
    return IngredientCatalog(
      brands: Dictionary(
        brands.map { (lemmatized($0.key), $0.value.map(lemmatized)) },
        uniquingKeysWith: { first, _ in first }
      )
    )
  }

  static func lemmatized(_ text: String) -> String {
    let tagger = NLTagger(tagSchemes: [.lemma])
    tagger.string = text
    var words: [String] = []
    tagger.enumerateTags(
      in: text.startIndex..<text.endIndex,
      unit: .word,
      scheme: .lemma,
      options: [.omitWhitespace, .omitPunctuation]
    ) { tag, range in
      words.append(tag?.rawValue ?? String(text[range]))
      return true
    }
    return words.joined(separator: " ")
  }

  @MainActor
  func duplicateNotice(for medication: Medication, among all: [Medication]) -> DuplicateNotice? {
    let others = all.filter { $0.isActive && $0.reference != medication.reference }
    let names = Dictionary(
      others.map { ($0.reference.uuidString, $0.drugName) }, uniquingKeysWith: { a, _ in a })
    let warnings = IngredientMatcher.duplicates(
      of: normalized(medication),
      against: others.map(normalized),
      brands: brands
    )
    guard !warnings.isEmpty else { return nil }
    let lines = warnings.map { warning in
      let other = names[warning.otherMedicationID] ?? warning.otherMedicationName
      return other.localizedCaseInsensitiveCompare(medication.drugName) == .orderedSame
        ? String(
          localized:
            "You already take another medication called \(other). Both contain \(warning.ingredient)."
        )
        : String(
          localized: "\(medication.drugName) and \(other) both contain \(warning.ingredient).")
    }
    return DuplicateNotice(
      message: (lines + [String(localized: "Ask your pharmacist before taking them together.")])
        .joined(separator: "\n\n")
    )
  }

  @MainActor
  private func normalized(_ medication: Medication) -> ActiveMedication {
    ActiveMedication(
      id: medication.reference.uuidString,
      name: Self.lemmatized(medication.drugName),
      ingredients: medication.activeIngredients.map(Self.lemmatized)
    )
  }
}
