import CoreGraphics
import DoseWiseCore
import Foundation
import ImageIO
import UIKit
import Vision

enum OCRError: Error, Equatable {
  case unreadableImage
  case noTextFound
  case failed

  var message: String {
    switch self {
    case .unreadableImage:
      String(localized: "This photo couldn't be opened. Try another photo.")
    case .noTextFound:
      String(
        localized:
          "No text was found. Hold the phone steady, use good light, and fill the frame with the label."
      )
    case .failed:
      String(localized: "The label couldn't be read. Please try again.")
    }
  }
}

struct LabelImage: Sendable {
  let image: CGImage
  let orientation: CGImagePropertyOrientation

  init(_ image: UIImage) throws(OCRError) {
    guard let cgImage = image.cgImage else { throw .unreadableImage }
    self.image = cgImage
    self.orientation = CGImagePropertyOrientation(image.imageOrientation)
  }
}

struct OCRService: Sendable {
  func recognize(_ label: LabelImage) async throws(OCRError) -> [OCRLine] {
    var request = RecognizeTextRequest()
    request.recognitionLevel = .accurate
    request.recognitionLanguages = [
      Locale.Language(identifier: "en-US"),
      Locale.Language(identifier: "fr-FR"),
    ]
    request.usesLanguageCorrection = true
    let observations: [RecognizedTextObservation]
    do {
      observations = try await request.perform(on: label.image, orientation: label.orientation)
    } catch {
      throw .failed
    }
    let lines =
      observations
      .sorted { $0.boundingBox.origin.y > $1.boundingBox.origin.y }
      .compactMap { observation in
        observation.topCandidates(1).first.map {
          OCRLine(text: $0.string, confidence: Double($0.confidence))
        }
      }
      .filter { !$0.text.trimmingCharacters(in: .whitespaces).isEmpty }
    guard !lines.isEmpty else { throw .noTextFound }
    return lines
  }
}

extension CGImagePropertyOrientation {
  init(_ orientation: UIImage.Orientation) {
    switch orientation {
    case .up: self = .up
    case .upMirrored: self = .upMirrored
    case .down: self = .down
    case .downMirrored: self = .downMirrored
    case .left: self = .left
    case .leftMirrored: self = .leftMirrored
    case .right: self = .right
    case .rightMirrored: self = .rightMirrored
    @unknown default: self = .up
    }
  }
}
