import SwiftUI

/// A scrolling list of pull request rows that sizes the popover to fit its content.
struct PullRequestList<MenuItems: View>: View {
  let pullRequests: [PullRequest]
  let didSelect: (PullRequest) -> Void
  @ViewBuilder let menuItems: (PullRequest) -> MenuItems

  @Environment(\.accessibilityReduceMotion) private var reduceMotion

  var body: some View {
    ScrollView {
      LazyVStack(spacing: 0) {
        ForEach(pullRequests) { pullRequest in
          PullRequestRow(pullRequest: pullRequest) { didSelect(pullRequest) }
            .contextMenu { menuItems(pullRequest) }
            .transition(.opacity)
        }
      }
      .padding(.vertical, Self.inset)
      .padding(.horizontal, 6)
    }
    .frame(height: min(CGFloat(pullRequests.count) * Theme.rowHeight + Self.inset * 2, Theme.maxListHeight))
    .animation(reduceMotion ? nil : .snappy(duration: 0.25), value: pullRequests)
  }

  private static var inset: CGFloat { 6 }
}
