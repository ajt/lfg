import SwiftUI

struct PopoverView: View {
  let store: ReviewStore
  @Bindable var navigation: PopoverNavigation
  let close: () -> Void

  var body: some View {
    VStack(spacing: 0) {
      HeaderView(store: store, panel: $navigation.panel)
      Divider()

      switch navigation.panel {
      case .queue:
        QueueView(store: store, panel: $navigation.panel, close: close)
      case .ignored:
        IgnoredListView(store: store)
      case .settings:
        SettingsView(store: store)
      }

      Divider()
      FooterView(store: store, panel: $navigation.panel)
    }
    .frame(width: Theme.popoverWidth)
  }
}
