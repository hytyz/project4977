import DoseWiseCore
import SwiftUI

struct SettingsView: View {
  @Environment(Preferences.self) private var preferences

  var body: some View {
    @Bindable var preferences = preferences
    Form {
      Section("Label reading") {
        Label(AIStatus.current.message, systemImage: "text.viewfinder")
        NavigationLink("How this AI works") { HowItWorksView() }
          .frame(minHeight: 44)
        #if DEBUG
          NavigationLink("Evaluation (debug)") { EvaluationView() }
        #endif
      }
      Section {
        anchorPicker("Breakfast", \.breakfast)
        anchorPicker("Lunch", \.lunch)
        anchorPicker("Dinner", \.dinner)
        anchorPicker("Bedtime", \.bedtime)
      } header: {
        Text("Meal times")
      } footer: {
        Text("New medications use these times. Existing ones keep their own times.")
      }
      Section {
        Picker("Remind me", selection: $preferences.leadMinutes) {
          ForEach(Preferences.leadChoices, id: \.self) { minutes in
            Text(
              minutes == 0
                ? String(localized: "At the dose time")
                : String(localized: "\(minutes) minutes before")
            )
            .tag(minutes)
          }
        }
        .frame(minHeight: 44)
      } header: {
        Text("Reminders")
      }
      Section {
        Stepper(
          "Mark as missed after \(preferences.graceMinutes) minutes",
          value: $preferences.graceMinutes,
          in: 15...240,
          step: 15
        )
        .frame(minHeight: 44)
      } header: {
        Text("Missed doses")
      }
      Section("Privacy") {
        Toggle("Keep label text with each medication", isOn: $preferences.keepSourceText)
          .frame(minHeight: 44)
        Text(
          "Everything stays on this iPhone. Label photos are deleted as soon as the text is read."
        )
        .foregroundStyle(.secondary)
      }
      Section { DisclaimerView() }
    }
    .navigationTitle("Settings")
  }

  private func anchorPicker(
    _ title: LocalizedStringKey,
    _ path: WritableKeyPath<DailyAnchors, TimeOfDay>
  ) -> some View {
    DatePicker(
      title,
      selection: Binding(
        get: { preferences.anchors[keyPath: path].date() },
        set: { preferences.anchors[keyPath: path] = TimeOfDay(date: $0) }
      ),
      displayedComponents: .hourAndMinute
    )
  }
}

struct DisclaimerView: View {
  var body: some View {
    Label {
      Text(
        "DoseWise is not medical advice. It never suggests or changes a dose. Always follow your pharmacist's label, and ask your pharmacist if you are unsure."
      )
    } icon: {
      Image(systemName: "cross.case")
    }
    .font(.footnote)
    .foregroundStyle(.secondary)
  }
}
