import SwiftUI

struct HeaderView: View {
  let store: ReviewStore
  @Binding var panel: Panel

  var body: some View {
    HStack(spacing: 10) {
      switch panel {
      case .queue:
        Text(verbatim: "LFG")
          .font(.system(.title2, design: .rounded, weight: .black))
          .italic()
          .foregroundStyle(Theme.gradient)
          .accessibilityAddTraits(.isHeader)

        Text(summary)
          .font(.callout)
          .foregroundStyle(.secondary)
          .contentTransition(.numericText())
          .animation(.default, value: store.pullRequests.count)
      case .ignored:
        backButton
        Text("Ignored")
          .font(.headline)
      case .settings:
        backButton
        Text("Settings")
          .font(.headline)
      }

      Spacer()

      Button("Refresh", systemImage: "arrow.clockwise") {
        Task { await store.refresh() }
      }
      .symbolEffect(.rotate, isActive: store.isRefreshing)
      .disabled(store.isRefreshing)
      .keyboardShortcut("r")
      .help("Refresh (⌘R)")

      Menu("More", systemImage: "ellipsis") {
        Button("Settings…", systemImage: "gearshape") { panel = .settings }
          .keyboardShortcut(",")
        Button("Ignored Pull Requests", systemImage: "eye.slash") { panel = .ignored }
        Divider()
        Button("Quit LFG", systemImage: "power") { NSApp.terminate(nil) }
          .keyboardShortcut("q")
      }
      .menuIndicator(.hidden)
      .fixedSize()
    }
    .labelStyle(.iconOnly)
    .buttonStyle(.borderless)
    .menuStyle(.borderlessButton)
    .padding(.horizontal, 14)
    .frame(height: 46)
  }

  private var backButton: some View {
    Button("Back", systemImage: "chevron.left") { panel = .queue }
      .keyboardShortcut(.cancelAction)
  }

  private var summary: String {
    switch store.pullRequests.count {
    case 0: store.lastUpdated == nil ? "" : "all clear"
    case 1: "1 review waiting"
    case let count: "\(count) reviews waiting"
    }
  }
}
