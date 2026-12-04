import DoseWiseCore
import SwiftUI

struct FlaggedField<Content: View>: View {
  let field: Field
  let concerns: FieldConcerns
  @Binding var acknowledged: Set<Field>
  @ViewBuilder let content: Content

  private var fieldConcerns: [Concern] { concerns[field] ?? [] }

  var body: some View {
    VStack(alignment: .leading, spacing: 8) {
      content
        .accessibilityHint(
          fieldConcerns.isEmpty
            ? ""
            : String(
              localized: "Needs checking. \(fieldConcerns.map(\.message).joined(separator: ". "))")
        )
      if !fieldConcerns.isEmpty {
        VStack(alignment: .leading, spacing: 6) {
          ForEach(fieldConcerns, id: \.self) { concern in
            Label(concern.message, systemImage: "exclamationmark.triangle.fill")
              .font(.subheadline)
              .foregroundStyle(.orange)
          }
          Toggle("I checked this against the label", isOn: acknowledgedBinding)
            .font(.subheadline)
            .frame(minHeight: 44)
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Needs checking")
      }
    }
    .padding(.vertical, fieldConcerns.isEmpty ? 0 : 4)
  }

  private var acknowledgedBinding: Binding<Bool> {
    Binding(
      get: { acknowledged.contains(field) },
      set: { isOn in
        if isOn {
          acknowledged.insert(field)
        } else {
          acknowledged.remove(field)
        }
      }
    )
  }
}

extension Concern {
  var message: String {
    switch self {
    case .missing: String(localized: "Not found. Please fill this in")
    case .notFoundOnLabel: String(localized: "Not found on the label. Please check")
    case .inconsistent: String(localized: "This value looks unusual. Please check")
    case .lowConfidence: String(localized: "The label was hard to read here. Please check")
    case .approximate: String(localized: "Only partly matches the label. Please check")
    case .instructionOnLabel:
      String(localized: "The label contains instructions to the app. Please check")
    }
  }
}
