/// One poll's worth of review requests.
struct ReviewRequests: Sendable {
  let viewer: String
  let pullRequests: [PullRequest]
  /// False when GitHub has more matches than a single page returned. An
  /// incomplete result must not be used to conclude that a PR has gone away.
  let isComplete: Bool
}
