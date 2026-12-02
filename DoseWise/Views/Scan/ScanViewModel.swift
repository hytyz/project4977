import DoseWiseCore
import Foundation
import Observation
import UIKit

struct ScanProblem: Equatable {
  let message: String
  let canRetake: Bool
  let canRetry: Bool
}

enum ScanPhase: Equatable {
  case choosing
  case recognising
  case extracting(MedicationDraft)
  case review(ExtractionResult, lines: [OCRLine])
  case manual(lines: [OCRLine], reason: String)
  case problem(ScanProblem, lines: [OCRLine])
}

@MainActor
@Observable
final class ScanViewModel {
  private(set) var phase: ScanPhase = .choosing
  private(set) var aiStatus: AIStatus = .available
  private let ocr = OCRService()
  private let extraction = ExtractionService()
  private var task: Task<Void, Never>?

  func prepare() {
    aiStatus = AIStatus.current
    extraction.prewarm()
  }

  func process(_ image: UIImage) {
    task?.cancel()
    task = Task { await run(image) }
  }

  func retryExtraction(_ lines: [OCRLine]) {
    task?.cancel()
    task = Task { await extract(lines) }
  }

  func enterManually(_ lines: [OCRLine], reason: String) {
    phase = .manual(lines: lines, reason: reason)
  }

  func restart() {
    task?.cancel()
    phase = .choosing
    prepare()
  }

  func cancel() {
    task?.cancel()
  }

  private func run(_ image: UIImage) async {
    phase = .recognising
    let lines: [OCRLine]
    do {
      lines = try await ocr.recognize(LabelImage(image))
    } catch {
      phase = .problem(
        ScanProblem(message: error.message, canRetake: true, canRetry: false), lines: [])
      return
    }
    do {
      try LabelPrecheck.check(lines)
    } catch {
      phase = .problem(
        ScanProblem(message: error.message, canRetake: true, canRetry: false), lines: lines)
      return
    }
    await extract(lines)
  }

  private func extract(_ lines: [OCRLine]) async {
    aiStatus = AIStatus.current
    guard aiStatus == .available else {
      phase = .manual(lines: lines, reason: aiStatus.message)
      return
    }
    phase = .extracting(MedicationDraft())
    do {
      let draft = try await extraction.extract(lines) { partial in
        phase = .extracting(partial)
      }
      phase = .review(ExtractionResult.grounded(draft, against: lines), lines: lines)
    } catch .cancelled {
      phase = .choosing
    } catch {
      phase =
        error.suggestsRetake || error.canRetry
        ? .problem(
          ScanProblem(
            message: error.message, canRetake: error.suggestsRetake, canRetry: error.canRetry),
          lines: lines)
        : .manual(lines: lines, reason: error.message)
    }
  }
}

extension LabelPrecheck.Failure {
  var message: String {
    switch self {
    case .tooShort:
      String(localized: "Too little text was found. Fill the frame with the label and try again.")
    case .tooLong:
      String(localized: "There was too much text. Photograph only the prescription section.")
    }
  }
}
