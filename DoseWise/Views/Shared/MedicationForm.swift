import DoseWiseCore
import SwiftUI

struct MedicationForm: View {
  @Binding var draft: MedicationDraft
  @Binding var schedule: DoseSchedule
  var concerns: FieldConcerns = [:]
  @Binding var acknowledged: Set<Field>

  var body: some View {
    Section("Medication") {
      FlaggedField(field: .drugName, concerns: concerns, acknowledged: $acknowledged) {
        captioned("Drug name") {
          TextField("Drug name", text: $draft.drugName)
            .textInputAutocapitalization(.words)
        }
      }
      FlaggedField(field: .activeIngredients, concerns: concerns, acknowledged: $acknowledged) {
        captioned("Active ingredients") {
          TextField(
            "Active ingredients, separated by commas",
            text: listBinding(\.activeIngredients, separator: ","),
            axis: .vertical
          )
        }
      }
      FlaggedField(field: .strength, concerns: concerns, acknowledged: $acknowledged) {
        captioned("Strength") {
          TextField("Strength, for example 500 mg", text: optionalBinding(\.strength))
        }
      }
      FlaggedField(field: .doseAmount, concerns: concerns, acknowledged: $acknowledged) {
        captioned("Dose") {
          TextField("Dose, for example 1 tablet", text: optionalBinding(\.doseAmount))
        }
      }
    }
    Section("How often") {
      FlaggedField(field: .frequency, concerns: concerns, acknowledged: $acknowledged) {
        Picker("Frequency", selection: $draft.frequency) {
          ForEach(DoseFrequency.allCases, id: \.self) { Text($0.label).tag($0) }
        }
      }
      if draft.isRelevant(.intervalHours) {
        FlaggedField(field: .intervalHours, concerns: concerns, acknowledged: $acknowledged) {
          captioned("Hours between doses") {
            TextField("Hours between doses", text: numberBinding(\.intervalHours))
              .keyboardType(.numberPad)
          }
        }
      }
      FlaggedField(field: .mealTiming, concerns: concerns, acknowledged: $acknowledged) {
        Picker("Food", selection: $draft.mealTiming) {
          ForEach(MealTiming.allCases, id: \.self) { Text($0.label).tag($0) }
        }
      }
      FlaggedField(field: .durationDays, concerns: concerns, acknowledged: $acknowledged) {
        captioned("Duration") {
          TextField("Number of days (leave empty if ongoing)", text: numberBinding(\.durationDays))
            .keyboardType(.numberPad)
        }
      }
    }
    if draft.frequency.hasScheduledDoses {
      DoseTimesSection(schedule: $schedule, frequency: draft.frequency)
    }
    Section("Warnings") {
      FlaggedField(field: .warnings, concerns: concerns, acknowledged: $acknowledged) {
        TextField(
          "One warning per line",
          text: listBinding(\.warnings, separator: "\n"),
          axis: .vertical
        )
        .lineLimit(2...8)
      }
    }
  }

  private func captioned(
    _ title: LocalizedStringKey, @ViewBuilder field: () -> some View
  ) -> some View {
    VStack(alignment: .leading, spacing: 2) {
      Text(title)
        .font(.caption)
        .foregroundStyle(.secondary)
        .accessibilityHidden(true)
      field()
    }
  }

  private func optionalBinding(_ path: WritableKeyPath<MedicationDraft, String?>) -> Binding<String>
  {
    Binding(
      get: { draft[keyPath: path] ?? "" },
      set: { draft[keyPath: path] = $0.isEmpty ? nil : $0 }
    )
  }

  private func numberBinding(_ path: WritableKeyPath<MedicationDraft, Int?>) -> Binding<String> {
    Binding(
      get: { draft[keyPath: path].map(String.init) ?? "" },
      set: { draft[keyPath: path] = Int($0.filter(\.isNumber)) }
    )
  }

  private func listBinding(
    _ path: WritableKeyPath<MedicationDraft, [String]>,
    separator: String
  ) -> Binding<String> {
    Binding(
      get: { draft[keyPath: path].joined(separator: separator == "," ? ", " : separator) },
      set: {
        draft[keyPath: path] = $0.components(separatedBy: separator)
          .map { $0.trimmingCharacters(in: .whitespaces) }
          .filter { !$0.isEmpty }
      }
    )
  }
}

struct DoseTimesSection: View {
  @Binding var schedule: DoseSchedule
  let frequency: DoseFrequency

  var body: some View {
    Section {
      if frequency == .weekly {
        Picker("Day of the week", selection: weekdayBinding) {
          ForEach(1...7, id: \.self) { day in
            Text(Calendar.current.weekdaySymbols[day - 1]).tag(day)
          }
        }
      }
      ForEach(schedule.times.indices, id: \.self) { index in
        DatePicker(
          "Dose \(index + 1)",
          selection: timeBinding(at: index),
          displayedComponents: .hourAndMinute
        )
      }
      .onDelete { schedule.times.remove(atOffsets: $0) }
      Button("Add a dose time", systemImage: "plus") {
        schedule.times.append(schedule.times.last?.adding(minutes: 60) ?? TimeOfDay(hour: 8))
      }
      .frame(minHeight: 44)
    } header: {
      Text("Dose times")
    } footer: {
      Text(
        frequency == .everyFewHours
          ? String(localized: "Times are spaced by the hours between doses. You can change them.")
          : String(localized: "Times are set from your meal times. You can change them."))
    }
  }

  private var weekdayBinding: Binding<Int> {
    Binding(get: { schedule.weekday ?? 2 }, set: { schedule.weekday = $0 })
  }

  private func timeBinding(at index: Int) -> Binding<Date> {
    Binding(
      get: { schedule.times.indices.contains(index) ? schedule.times[index].date() : .now },
      set: { newValue in
        guard schedule.times.indices.contains(index) else { return }
        schedule.times[index] = TimeOfDay(date: newValue)
      }
    )
  }
}
