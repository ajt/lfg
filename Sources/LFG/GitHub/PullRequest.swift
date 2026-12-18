import Foundation

/// A pull request that is waiting on the signed-in user's review.
struct PullRequest: Codable, Identifiable, Hashable, Sendable {
  /// GitHub's global node ID, stable across renames and transfers.
  let id: String
  let number: Int
  let title: String
  let url: URL
  /// `owner/name`
  let repository: String
  let author: String
  let avatarURL: URL?
  let isDraft: Bool
  let createdAt: Date
  let additions: Int
  let deletions: Int
}
