import Foundation

public enum LabelNormalizer {
  public static func normalize(_ text: String) -> String {
    let characters = Array(
      foldDiacritics(text).lowercased()
        .replacing(/(\d),(\d)/) { match in "\(match.1).\(match.2)" }
    )
    let cleaned = characters.indices.map { index -> String in
      let character = characters[index]
      if character == "." {
        return isDecimalPoint(at: index, in: characters) ? "." : " "
      }
      if isDigit(character) || character.isLetter {
        let previous = index > characters.startIndex ? characters[index - 1] : nil
        return startsNewRun(character, after: previous) ? " \(character)" : String(character)
      }
      return " "
    }
    return cleaned.joined()
      .split(whereSeparator: \.isWhitespace)
      .joined(separator: " ")
  }

  public static func tokens(in text: String) -> [String] {
    normalize(text).split(separator: " ").map(String.init)
  }

  public static func numbers(in text: String) -> [Decimal] {
    tokens(in: text).compactMap(number(from:))
  }

  public static func significantTokens(in text: String) -> [String] {
    tokens(in: text).filter { token in
      number(from: token) != nil || (token.count > 1 && !stopwords.contains(token))
    }
  }

  static func number(from token: String) -> Decimal? {
    guard let first = token.first, isDigit(first) else { return nil }
    return Decimal(string: token, locale: Locale(identifier: "en_US_POSIX"))
  }

  static let stopwords: Set<String> = [
    "a", "an", "the", "of", "and", "or", "to", "by", "for", "with", "per", "in", "on", "at",
    "as", "is", "be", "de", "du", "des", "la", "le", "les", "et", "ou", "par", "pour", "avec",
    "en", "un", "une", "au", "aux", "ce", "se", "sur",
  ]

  private static func foldDiacritics(_ text: String) -> String {
    String(
      String.UnicodeScalarView(
        text.decomposedStringWithCanonicalMapping.unicodeScalars.filter {
          $0.properties.generalCategory != .nonspacingMark
        }
      )
    )
  }

  private static func isDigit(_ character: Character) -> Bool {
    character.isASCII && character.isNumber
  }

  private static func isDecimalPoint(at index: Int, in characters: [Character]) -> Bool {
    index > characters.startIndex
      && index < characters.index(before: characters.endIndex)
      && isDigit(characters[index - 1])
      && isDigit(characters[index + 1])
  }

  private static func startsNewRun(_ character: Character, after previous: Character?) -> Bool {
    guard let previous else { return false }
    return (isDigit(character) && previous.isLetter) || (character.isLetter && isDigit(previous))
  }
}
