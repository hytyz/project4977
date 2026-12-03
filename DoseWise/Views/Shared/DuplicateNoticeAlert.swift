import SwiftUI

extension View {
  func duplicateNoticeAlert(
    _ notice: Binding<DuplicateNotice?>,
    onDismiss: @escaping () -> Void
  ) -> some View {
    alert(
      "Same active ingredient",
      isPresented: Binding(
        get: { notice.wrappedValue != nil },
        set: { if !$0 { notice.wrappedValue = nil } }
      ),
      presenting: notice.wrappedValue
    ) { _ in
      Button("OK", role: .cancel, action: onDismiss)
    } message: { notice in
      Text(notice.message)
    }
  }
}
