import SwiftUI

/// The main list: everything waiting on the user's review, newest first.
struct QueueView: View {
  let store: ReviewStore
  @Binding var panel: Panel
  let close: () -> Void

  @Environment(\.openURL) private var openURL

  var body: some View {
    if !store.pullRequests.isEmpty {
      PullRequestList(pullRequests: store.pullRequests, didSelect: open) { pullRequest in
        Button("Open in Browser", systemImage: "safari") { open(pullRequest) }
        Button("Copy Link", systemImage: "link") { copyLink(to: pullRequest) }
        Divider()
        Button("Ignore", systemImage: "eye.slash") { store.ignore(pullRequest) }
      }
    } else if store.failure == .missingToken || store.failure == .rejectedToken {
      MessageView(
        symbol: "key.horizontal.fill",
        title: store.failure == .missingToken ? "Connect GitHub" : "Token rejected",
        detail: "Add a personal access token with the repo scope, or sign in with the gh CLI."
      ) {
        Button("Open Settings") { panel = .settings }
          .buttonStyle(.borderedProminent)
          .tint(.orange)
      }
    } else if store.lastUpdated == nil {
      MessageView(symbol: "bolt.horizontal.fill", title: "Checking GitHub…", detail: nil)
    } else {
      MessageView(
        symbol: "checkmark.seal.fill",
        title: "All clear. LFG.",
        detail: "Nothing is waiting on your review."
      )
    }
  }

  private func open(_ pullRequest: PullRequest) {
    openURL(pullRequest.url)
    close()
  }

  private func copyLink(to pullRequest: PullRequest) {
    NSPasteboard.general.clearContents()
    NSPasteboard.general.setString(pullRequest.url.absoluteString, forType: .string)
  }
}
