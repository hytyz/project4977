import DoseWiseCore
import FoundationModels
import os

enum ExtractionError: Error, Equatable {
  case tooMuchText
  case blockedBySafety
  case unsupportedLanguage
  case modelUnavailable
  case cancelled
  case failed

  init(_ error: LanguageModelSession.GenerationError) {
    switch error {
    case .exceededContextWindowSize: self = .tooMuchText
    case .guardrailViolation: self = .blockedBySafety
    case .unsupportedLanguageOrLocale: self = .unsupportedLanguage
    case .assetsUnavailable: self = .modelUnavailable
    default: self = .failed
    }
  }

  init(other error: any Error) {
    guard #available(iOS 27, *), let error = error as? LanguageModelError else {
      self = .failed
      return
    }
    switch error {
    case .guardrailViolation, .refusal: self = .blockedBySafety
    case .unsupportedLanguageOrLocale: self = .unsupportedLanguage
    default: self = .failed
    }
  }

  var message: String {
    switch self {
    case .tooMuchText:
      String(localized: "There was too much text. Photograph only the prescription section.")
    case .blockedBySafety:
      String(localized: "This label couldn't be processed automatically.")
    case .unsupportedLanguage:
      String(localized: "This language isn't supported for automatic reading.")
    case .modelUnavailable:
      AIStatus.modelNotReady.message
    case .cancelled:
      String(localized: "Reading was cancelled.")
    case .failed:
      String(localized: "Something went wrong reading the label.")
    }
  }

  var suggestsRetake: Bool { self == .tooMuchText }
  var canRetry: Bool { self == .failed }
}

@MainActor
final class ExtractionService {
  private let log = Logger(subsystem: "DoseWise", category: "extraction")
  private var preparedSession: LanguageModelSession?

  func prewarm() {
    guard AIStatus.current == .available, preparedSession == nil else { return }
    let session = makeSession()
    session.prewarm()
    preparedSession = session
  }

  func extract(
    _ lines: [OCRLine],
    onPartial: (MedicationDraft) -> Void
  ) async throws(ExtractionError) -> MedicationDraft {
    let session = preparedSession ?? makeSession()
    preparedSession = nil
    do {
      let stream = session.streamResponse(
        to: ExtractionPrompt.prompt(for: lines),
        generating: ExtractedMedication.self,
        options: GenerationOptions(sampling: .greedy)
      )
      var latest = MedicationDraft()
      for try await snapshot in stream {
        latest = snapshot.content.draft
        onPartial(latest)
      }
      return latest
    } catch let error as LanguageModelSession.GenerationError {
      log.error("Generation failed: \(String(reflecting: error), privacy: .public)")
      throw ExtractionError(error)
    } catch is CancellationError {
      throw .cancelled
    } catch {
      log.error(
        "Extraction failed: \(String(reflecting: type(of: error)), privacy: .public) \(String(reflecting: error), privacy: .public)"
      )
      throw ExtractionError(other: error)
    }
  }

  private func makeSession() -> LanguageModelSession {
    LanguageModelSession(instructions: ExtractionPrompt.instructions)
  }
}
