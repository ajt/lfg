import Foundation
import Testing

@testable import LFG

struct ReviewQueueTests {
  @Test
  func `shows newest pull requests first`() {
    let update = ReviewQueue.reconcile(
      fetched: [pullRequest("old", age: 300), pullRequest("new", age: 10), pullRequest("mid", age: 100)],
      isComplete: true,
      knownIDs: [],
      ignored: []
    )

    #expect(update.visible.map(\.id) == ["new", "mid", "old"])
  }

  @Test
  func `alerts only for pull requests missing from the previous poll`() {
    let update = ReviewQueue.reconcile(
      fetched: [pullRequest("seen", age: 100), pullRequest("fresh", age: 10)],
      isComplete: true,
      knownIDs: ["seen"],
      ignored: []
    )

    #expect(update.arrivals.map(\.id) == ["fresh"])
    #expect(update.knownIDs == ["seen", "fresh"])
  }

  @Test
  func `a pull request that leaves and comes back alerts again`() {
    let reviewed = ReviewQueue.reconcile(fetched: [], isComplete: true, knownIDs: ["a"], ignored: [])
    let rerequested = ReviewQueue.reconcile(
      fetched: [pullRequest("a", age: 100)],
      isComplete: true,
      knownIDs: reviewed.knownIDs,
      ignored: []
    )

    #expect(reviewed.visible.isEmpty)
    #expect(rerequested.arrivals.map(\.id) == ["a"])
  }

  @Test
  func `ignored pull requests are hidden and never alert`() {
    let ignored = pullRequest("ignored", age: 100)
    let update = ReviewQueue.reconcile(
      fetched: [ignored, pullRequest("wanted", age: 10)],
      isComplete: true,
      knownIDs: [],
      ignored: [ignored]
    )

    #expect(update.visible.map(\.id) == ["wanted"])
    #expect(update.arrivals.map(\.id) == ["wanted"])
    #expect(update.ignored.map(\.id) == ["ignored"])
    #expect(update.knownIDs.contains("ignored"))
  }

  @Test
  func `ignored pull requests are forgotten once they stop awaiting review`() {
    let update = ReviewQueue.reconcile(
      fetched: [pullRequest("open", age: 10)],
      isComplete: true,
      knownIDs: [],
      ignored: [pullRequest("merged", age: 500)]
    )

    #expect(update.ignored.isEmpty)
  }

  @Test
  func `a truncated result never drops ignored pull requests`() {
    let update = ReviewQueue.reconcile(
      fetched: [pullRequest("open", age: 10)],
      isComplete: false,
      knownIDs: [],
      ignored: [pullRequest("beyond-first-page", age: 500)]
    )

    #expect(update.ignored.map(\.id) == ["beyond-first-page"])
  }

  @Test
  func `a truncated result never forgets known pull requests`() {
    let update = ReviewQueue.reconcile(
      fetched: [pullRequest("open", age: 10)],
      isComplete: false,
      knownIDs: ["beyond-first-page"],
      ignored: []
    )

    #expect(update.knownIDs == ["open", "beyond-first-page"])
  }

  @Test
  func `hiding team requests shows only requests made by name`() {
    let update = ReviewQueue.reconcile(
      fetched: [pullRequest("direct", age: 10), pullRequest("team", age: 20)],
      isComplete: true,
      knownIDs: [],
      ignored: [],
      directIDs: ["direct"]
    )

    #expect(update.visible.map(\.id) == ["direct"])
    #expect(update.arrivals.map(\.id) == ["direct"])
  }

  @Test
  func `hiding team requests keeps ignored and known team pull requests`() {
    let team = pullRequest("team", age: 20)
    let hidden = ReviewQueue.reconcile(
      fetched: [team],
      isComplete: true,
      knownIDs: ["team"],
      ignored: [team],
      directIDs: []
    )
    let shownAgain = ReviewQueue.reconcile(
      fetched: [team],
      isComplete: true,
      knownIDs: hidden.knownIDs,
      ignored: hidden.ignored
    )

    #expect(hidden.ignored.map(\.id) == ["team"])
    #expect(shownAgain.visible.isEmpty)
    #expect(shownAgain.arrivals.isEmpty)
  }

  private func pullRequest(_ id: String, age: TimeInterval) -> PullRequest {
    PullRequest(
      id: id,
      number: 1,
      title: id,
      url: URL(filePath: "/\(id)"),
      repository: "owner/repo",
      author: "octocat",
      avatarURL: nil,
      isDraft: false,
      createdAt: Date(timeIntervalSinceReferenceDate: 1_000_000 - age),
      additions: 0,
      deletions: 0
    )
  }
}
