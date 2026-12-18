import SwiftUI

/// Pull requests the user has hidden. Clicking one brings it back.
struct IgnoredListView: View {
  let store: ReviewStore

  var body: some View {
    if store.ignored.isEmpty {
      MessageView(
        symbol: "eye.slash.fill",
        title: "Nothing ignored",
        detail: "Right-click a pull request and choose Ignore to hide it here."
      )
    } else {
      PullRequestList(pullRequests: store.ignored, didSelect: store.restore) { pullRequest in
        Button("Stop Ignoring", systemImage: "eye") { store.restore(pullRequest) }
      }
      .help("Click to stop ignoring")
    }
  }
}
