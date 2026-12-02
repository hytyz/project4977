import DoseWiseCore
import SwiftUI

struct DoseRow: View {
  let dose: DoseEvent
  let now: Date
  let grace: TimeInterval
  let onRecord: (DoseEvent, DoseStatus) -> Void

  private var status: DoseStatus {
    Adherence.status(of: dose.record, now: now, grace: grace)
  }

  var body: some View {
    VStack(alignment: .leading, spacing: 10) {
      details
      if dose.status == .pending {
        ViewThatFits(in: .horizontal) {
          HStack {
            takenButton
            skipButton
          }
          VStack(alignment: .leading) {
            takenButton
            skipButton
          }
        }
      } else {
        Button("Undo", systemImage: "arrow.uturn.backward") { onRecord(dose, .pending) }
          .buttonStyle(.borderless)
          .frame(minHeight: 44)
      }
    }
    .padding(.vertical, 4)
    .accessibilityElement(children: .combine)
    .accessibilityActions {
      if dose.status == .pending {
        Button("Taken") { onRecord(dose, .taken) }
        Button("Skip") { onRecord(dose, .skipped) }
      } else {
        Button("Undo") { onRecord(dose, .pending) }
      }
    }
  }

  private var details: some View {
    VStack(alignment: .leading, spacing: 4) {
      HStack(alignment: .firstTextBaseline) {
        Text(dose.scheduledAt, style: .time)
          .font(.title3.bold())
        Spacer()
        Label(status.label, systemImage: status.systemImage)
          .font(.subheadline)
          .foregroundStyle(status == .missed ? .orange : .secondary)
      }
      Text(dose.medication?.drugName ?? "")
        .font(.headline)
      if let medication = dose.medication {
        Text(summary(of: medication))
          .foregroundStyle(.secondary)
      }
    }
  }

  private var takenButton: some View {
    Button("Taken", systemImage: "checkmark") { onRecord(dose, .taken) }
      .buttonStyle(.borderedProminent)
      .controlSize(.large)
      .frame(minHeight: 44)
  }

  private var skipButton: some View {
    Button("Skip", systemImage: "forward") { onRecord(dose, .skipped) }
      .buttonStyle(.bordered)
      .controlSize(.large)
      .frame(minHeight: 44)
  }

  private func summary(of medication: Medication) -> String {
    [
      medication.doseAmount,
      medication.mealTiming == .noInstruction ? nil : medication.mealTiming.label,
    ]
    .compactMap { $0 }
    .joined(separator: " · ")
  }
}
