/// One poll's worth of review requests.
struct ReviewRequests: Sendable {
  let viewer: String
  /// Every open pull request requesting the user's review, by name or through a team.
  let pullRequests: [PullRequest]
  /// The IDs requested from the user by name, or nil when team requests are shown too.
  let directIDs: Set<String>?
  /// False when GitHub has more matches than were fetched. An incomplete result
  /// must not be used to conclude that a pull request has gone away.
  let isComplete: Bool
}
