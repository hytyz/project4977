public enum LabelPrecheck {
  public enum Failure: Error, Sendable, Equatable {
    case tooShort
    case tooLong
  }

  public static let minimumCharacters = 15
  public static let maximumCharacters = 3_000

  public static func check(_ lines: [OCRLine]) throws(Failure) {
    let count = lines.map(\.text).joined(separator: "\n")
      .filter { !$0.isWhitespace }
      .count
    guard count >= minimumCharacters else { throw .tooShort }
    guard count <= maximumCharacters else { throw .tooLong }
  }
}
