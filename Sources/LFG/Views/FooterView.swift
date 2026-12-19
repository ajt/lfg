import SwiftUI

struct FooterView: View {
  let store: ReviewStore
  let updater: AppUpdater
  @Binding var panel: Panel

  var body: some View {
    HStack(spacing: 6) {
      status
        .lineLimit(1)

      Spacer()

      if let version = updater.availableVersion {
        Button("Update to \(version)", systemImage: "arrow.down.circle.fill") {
          updater.checkForUpdates()
        }
        .buttonStyle(.link)
        .help("A new version of LFG is ready to install")
      }

      if !store.ignored.isEmpty, panel == .queue {
        Button("^[\(store.ignored.count) ignored](inflect: true)") { panel = .ignored }
          .buttonStyle(.link)
          .foregroundStyle(.secondary)
      }
    }
    .font(.caption)
    .foregroundStyle(.secondary)
    .padding(.horizontal, 14)
    .frame(height: 30)
  }

  @ViewBuilder private var status: some View {
    switch store.failure {
    case .missingToken:
      Label("No GitHub token", systemImage: "exclamationmark.triangle.fill")
        .foregroundStyle(.orange)
    case .rejectedToken:
      Label("GitHub rejected the token", systemImage: "exclamationmark.triangle.fill")
        .foregroundStyle(.orange)
    case .message(let message):
      Label(message, systemImage: "exclamationmark.triangle.fill")
        .foregroundStyle(.orange)
        .help(message)
    case nil:
      if !store.canNotify {
        Button("Notifications are off", systemImage: "bell.slash.fill") { panel = .settings }
          .buttonStyle(.plain)
          .foregroundStyle(.orange)
      } else if let lastUpdated = store.lastUpdated {
        TimelineView(.periodic(from: .now, by: 20)) { _ in
          Text("Updated \(lastUpdated, format: .relative(presentation: .named))")
            + Text(verbatim: store.viewer.map { " · @\($0)" } ?? "")
        }
      }
    }
  }
}
