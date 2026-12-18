/// The pure bookkeeping behind each poll: what to show, what to alert on, what to forget.
enum ReviewQueue {
  struct Update: Equatable {
    /// Pull requests to show, newest first.
    let visible: [PullRequest]
    /// Visible pull requests that weren't in the previous poll. These get an alert.
    let arrivals: [PullRequest]
    /// The ignore list after dropping entries that are no longer awaiting review.
    let ignored: [PullRequest]
    /// Everything seen this poll, to compare against next time.
    let knownIDs: Set<String>
  }

  static func reconcile(
    fetched: [PullRequest],
    isComplete: Bool,
    knownIDs: Set<String>,
    ignored: [PullRequest],
    directIDs: Set<String>? = nil
  ) -> Update {
    let fetchedByID = Dictionary(fetched.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })

    // An ignored PR that has left the search (merged, closed, reviewed) no longer
    // needs remembering. If it's ever re-requested, it shows up fresh.
    let keptIgnored: [PullRequest]
    if isComplete {
      keptIgnored = ignored.compactMap { fetchedByID[$0.id] }
    } else {
      keptIgnored = ignored.map { fetchedByID[$0.id] ?? $0 }
    }
    let ignoredIDs = Set(keptIgnored.map(\.id))

    let visible = fetchedByID.values
      .filter { !ignoredIDs.contains($0.id) }
      // With team requests hidden, only requests made by name are shown.
      .filter { directIDs?.contains($0.id) ?? true }
      .sorted { ($0.createdAt, $0.id) > ($1.createdAt, $1.id) }

    return Update(
      visible: visible,
      arrivals: visible.filter { !knownIDs.contains($0.id) },
      ignored: keptIgnored,
      // Ignored and hidden PRs count as known, so revealing one later doesn't fire an alert.
      // A truncated result can't show that anything left, so it only ever adds.
      knownIDs: isComplete ? Set(fetchedByID.keys) : knownIDs.union(fetchedByID.keys)
    )
  }
}
