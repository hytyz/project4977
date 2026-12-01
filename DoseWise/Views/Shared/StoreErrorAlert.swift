import SwiftUI

extension View {
  func storeErrorAlert(_ error: Binding<StoreError?>) -> some View {
    alert(
      "Something went wrong",
      isPresented: Binding(
        get: { error.wrappedValue != nil },
        set: { if !$0 { error.wrappedValue = nil } }
      ),
      presenting: error.wrappedValue
    ) { _ in
      Button("OK", role: .cancel) {}
    } message: { error in
      Text(error.message)
    }
  }
}
