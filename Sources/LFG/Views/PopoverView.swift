import SwiftUI

struct PopoverView: View {
  let store: ReviewStore
  let close: () -> Void

  @State private var panel = Panel.queue

  var body: some View {
    VStack(spacing: 0) {
      HeaderView(store: store, panel: $panel)
      Divider()

      switch panel {
      case .queue:
        QueueView(store: store, panel: $panel, close: close)
      case .ignored:
        IgnoredListView(store: store)
      case .settings:
        SettingsView(store: store)
      }

      Divider()
      FooterView(store: store, panel: $panel)
    }
    .frame(width: Theme.popoverWidth)
  }
}
