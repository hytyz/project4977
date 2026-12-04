import DoseWiseCore
import SwiftUI

struct DoseRow: View {
  let dose: DoseEvent
  let now: Date
  let grace: TimeInterval
  let onRecord: (DoseEvent, DoseStatus) -> Void
  @Environment(\.dynamicTypeSize) private var dynamicTypeSize

  private var status: DoseStatus {
    Adherence.status(of: dose.record, now: now, grace: grace)
  }

  private var isStacked: Bool { dynamicTypeSize.isAccessibilitySize }

  private var layout: AnyLayout {
    isStacked
      ? AnyLayout(VStackLayout(alignment: .leading, spacing: 8))
      : AnyLayout(HStackLayout(alignment: .firstTextBaseline))
  }

  var body: some View {
    VStack(alignment: .leading, spacing: 10) {
      details
      if dose.status == .pending {
        layout {
          takenButton
          skipButton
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
        Button(String(localized: "dose.action.taken", defaultValue: "Taken")) {
          onRecord(dose, .taken)
        }
        Button("Skip") { onRecord(dose, .skipped) }
      } else {
        Button("Undo") { onRecord(dose, .pending) }
      }
    }
  }

  private var details: some View {
    VStack(alignment: .leading, spacing: 4) {
      layout {
        time
          .font(.title3.bold())
        if !isStacked {
          Spacer()
        }
        statusLabel
          .labelStyle(.decorativeIcon)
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

  private var time: Text {
    Calendar.current.isDate(dose.scheduledAt, inSameDayAs: now)
      ? Text(dose.scheduledAt, style: .time)
      : Text(dose.scheduledAt.formatted(.dateTime.weekday(.wide).hour().minute()))
  }

  private var statusLabel: some View {
    Adherence.isUpcoming(dose.record, now: now)
      ? Label(String(localized: "Upcoming"), systemImage: "calendar")
      : Label(status.label, systemImage: status.systemImage)
  }

  private var takenButton: some View {
    Button {
      onRecord(dose, .taken)
    } label: {
      buttonLabel(
        String(localized: "dose.action.taken", defaultValue: "Taken"), systemImage: "checkmark")
    }
    .buttonStyle(.borderedProminent)
    .controlSize(.large)
  }

  private var skipButton: some View {
    Button {
      onRecord(dose, .skipped)
    } label: {
      buttonLabel(String(localized: "Skip"), systemImage: "forward")
    }
    .buttonStyle(.bordered)
    .controlSize(.large)
  }

  private func buttonLabel(_ title: String, systemImage: String) -> some View {
    Label(title, systemImage: systemImage)
      .labelStyle(.decorativeIcon)
      .frame(maxWidth: isStacked ? .infinity : nil, minHeight: 44)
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
