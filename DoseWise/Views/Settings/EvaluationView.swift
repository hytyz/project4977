#if DEBUG
  import DoseWiseCore
  import SwiftUI
  import UIKit

  struct TestLabelCase: Codable, Sendable {
    let image: String
    let variation: String
    let printedText: [String]
    let expected: MedicationDraft
  }

  struct EvaluationRow: Identifiable {
    let id: String
    let variation: String
    let outcome: String
    let ocrSeconds: Double?
    let firstFieldSeconds: Double?
    let totalSeconds: Double?
    let score: LabelScore?
  }

  @MainActor
  @Observable
  final class EvaluationModel {
    private(set) var rows: [EvaluationRow] = []
    private(set) var isRunning = false
    private(set) var progress = ""

    var report: String {
      let scores = rows.compactMap(\.score)
      let timings = [
        Evaluation.timingRow("OCR", seconds: rows.compactMap(\.ocrSeconds)),
        Evaluation.timingRow(
          "Capture to first field", seconds: rows.compactMap(\.firstFieldSeconds)),
        Evaluation.timingRow("Capture to complete", seconds: rows.compactMap(\.totalSeconds)),
      ]
      let outcomes = rows.map { "| \($0.id) | \($0.variation) | \($0.outcome) |" }
      let sections: [[String]] = [
        [Evaluation.markdownTable(Evaluation.summarize(scores)), ""],
        ["| Timing | Result |", "|---|---|"] + timings,
        ["", "| Label | Variation | Outcome |", "|---|---|---|"] + outcomes,
      ]
      return sections.flatMap { $0 }.joined(separator: "\n")
    }

    func run() async {
      isRunning = true
      rows = []
      let cases = Self.loadCases()
      for (index, item) in cases.enumerated() {
        progress = "\(index + 1) / \(cases.count)"
        rows.append(await evaluate(item))
      }
      progress = ""
      isRunning = false
    }

    private func evaluate(_ item: (id: String, testCase: TestLabelCase, url: URL)) async
      -> EvaluationRow
    {
      let clock = ContinuousClock()
      let start = clock.now
      let seconds = { (instant: ContinuousClock.Instant) in
        let duration = instant - start
        return Double(duration.components.seconds)
          + Double(duration.components.attoseconds) / 1e18
      }
      let row = {
        (outcome: String, ocr: Double?, first: Double?, total: Double?, score: LabelScore?) in
        EvaluationRow(
          id: item.id, variation: item.testCase.variation, outcome: outcome,
          ocrSeconds: ocr, firstFieldSeconds: first, totalSeconds: total, score: score)
      }
      guard let image = UIImage(contentsOfFile: item.url.path) else {
        return row("image missing", nil, nil, nil, nil)
      }
      let lines: [OCRLine]
      do {
        lines = try await OCRService().recognize(LabelImage(image))
      } catch {
        return row(error.message, nil, nil, nil, nil)
      }
      let ocr = seconds(clock.now)
      do {
        try LabelPrecheck.check(lines)
      } catch {
        return row(error.message, ocr, nil, nil, nil)
      }
      var firstField: Double?
      let draft: MedicationDraft
      do {
        draft = try await ExtractionService().extract(lines) { partial in
          if firstField == nil && !partial.drugName.isEmpty {
            firstField = seconds(clock.now)
          }
        }
      } catch {
        return row(error.message, ocr, firstField, nil, nil)
      }
      let total = seconds(clock.now)
      let score = Evaluation.score(
        label: item.id,
        expected: item.testCase.expected,
        extracted: draft,
        concerns: Grounding.validate(draft, against: lines),
        lines: lines
      )
      return row("ok", ocr, firstField, total, score)
    }

    private static func loadCases() -> [(id: String, testCase: TestLabelCase, url: URL)] {
      ["TestLabels", nil]
        .flatMap { Bundle.main.urls(forResourcesWithExtension: "json", subdirectory: $0) ?? [] }
        .sorted { $0.lastPathComponent < $1.lastPathComponent }
        .compactMap { url in
          guard let data = try? Data(contentsOf: url),
            let testCase = try? JSONDecoder().decode(TestLabelCase.self, from: data)
          else { return nil }
          return (
            id: url.deletingPathExtension().lastPathComponent,
            testCase: testCase,
            url: url.deletingLastPathComponent().appendingPathComponent(testCase.image)
          )
        }
    }
  }

  struct EvaluationView: View {
    @State private var model = EvaluationModel()

    var body: some View {
      List {
        Section {
          Button(model.isRunning ? "Running \(model.progress)" : "Run all test labels") {
            Task { await model.run() }
          }
          .disabled(model.isRunning)
          .frame(minHeight: 44)
          if !model.rows.isEmpty && !model.isRunning {
            Button("Copy report") { UIPasteboard.general.string = model.report }
              .frame(minHeight: 44)
          }
        }
        ForEach(model.rows) { row in
          VStack(alignment: .leading) {
            Text("\(row.id) · \(row.variation)").font(.headline)
            Text(row.outcome)
            if let score = row.score {
              Text("Wrong: \(score.wrongFields.map(\.rawValue).sorted().joined(separator: ", "))")
              Text(
                "Flagged: \(score.flaggedFields.map(\.rawValue).sorted().joined(separator: ", "))")
            }
          }
          .font(.caption)
        }
      }
      .navigationTitle("Evaluation")
    }
  }

  extension View {
    func evaluationOnLaunch() -> some View {
      task {
        guard ProcessInfo.processInfo.arguments.contains("-runEvaluation") else { return }
        let model = EvaluationModel()
        await model.run()
        try? model.report.write(
          to: URL.documentsDirectory.appendingPathComponent("evaluation.md"),
          atomically: true, encoding: .utf8)
      }
    }
  }
#endif
