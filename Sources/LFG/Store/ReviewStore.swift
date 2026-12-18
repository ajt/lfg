import AppKit
import Observation
import os

/// The app's single source of truth: polls GitHub, tracks what's waiting, and fires alerts.
@MainActor
@Observable
final class ReviewStore {
  enum Failure: Equatable {
    case missingToken
    case rejectedToken
    case message(String)
  }

  private(set) var pullRequests: [PullRequest] = []
  private(set) var ignored: [PullRequest]
  private(set) var lastUpdated: Date?
  private(set) var isRefreshing = false
  private(set) var failure: Failure?
  private(set) var viewer: String?
  private(set) var tokenSource: TokenSource?
  /// False when macOS is blocking LFG's notifications, so the UI can say so.
  private(set) var canNotify = true

  var includesTeamRequests: Bool {
    didSet {
      guard includesTeamRequests != oldValue else { return }
      preferences.includesTeamRequests = includesTeamRequests
      Task { await refresh() }
    }
  }

  var playsSound: Bool {
    didSet { preferences.playsSound = playsSound }
  }

  var alertSound: AlertSound {
    didSet { preferences.alertSoundName = alertSound.storedName }
  }

  /// The sound to play for a new request, or nil when sound is switched off.
  private var activeSound: AlertSound? {
    playsSound ? alertSound : nil
  }

  /// Called after every poll or local change so the menu bar badge can redraw.
  @ObservationIgnored var didChange: (() -> Void)?

  @ObservationIgnored private let preferences: Preferences
  @ObservationIgnored private let client = GitHubClient()
  @ObservationIgnored private let tokenProvider = TokenProvider()
  @ObservationIgnored private let notifier = Notifier()
  @ObservationIgnored private var pollingTask: Task<Void, Never>?
  @ObservationIgnored private var wakeObserver: (any NSObjectProtocol)?
  @ObservationIgnored private var isRefreshQueued = false

  private static let pollInterval = Duration.seconds(60)
  private static let logger = Logger(subsystem: "dev.lfg.notifier", category: "ReviewStore")

  init(preferences: Preferences = Preferences(defaults: .standard)) {
    self.preferences = preferences
    ignored = preferences.ignored
    includesTeamRequests = preferences.includesTeamRequests
    playsSound = preferences.playsSound
    alertSound = AlertSound(storedName: preferences.alertSoundName)
  }

  // MARK: - Polling

  func start() {
    guard pollingTask == nil else { return }
    notifier.start()

    pollingTask = Task { [weak self] in
      while !Task.isCancelled {
        await self?.refresh()
        try? await Task.sleep(for: Self.pollInterval)
      }
    }

    // A sleeping Mac misses polls, so catch up the moment it wakes.
    wakeObserver = NSWorkspace.shared.notificationCenter.addObserver(
      forName: NSWorkspace.didWakeNotification,
      object: nil,
      queue: .main
    ) { [weak self] _ in
      Task { @MainActor in
        try? await Task.sleep(for: .seconds(3))
        await self?.refresh()
      }
    }
  }

  func refresh() async {
    guard !isRefreshing else {
      isRefreshQueued = true
      return
    }
    isRefreshing = true

    do {
      let token = try await tokenProvider.token()
      tokenSource = token.source
      let requests = try await client.reviewRequests(
        token: token.value,
        includesTeamRequests: includesTeamRequests
      )
      await apply(requests)
      failure = nil
    } catch TokenError.missing {
      tokenSource = nil
      failure = .missingToken
    } catch GitHubError.unauthorized {
      await tokenProvider.invalidate()
      failure = .rejectedToken
    } catch let error as URLError where error.code == .cancelled {
      // Superseded; nothing to report.
    } catch {
      Self.logger.error("Refresh failed: \(error.localizedDescription, privacy: .public)")
      failure = .message(error.localizedDescription)
    }

    let canNotify = await notifier.isAuthorized
    if canNotify != self.canNotify {
      Self.logger.notice("Notifications allowed: \(canNotify, privacy: .public)")
      self.canNotify = canNotify
    }

    isRefreshing = false
    didChange?()

    if isRefreshQueued {
      isRefreshQueued = false
      await refresh()
    }
  }

  private func apply(_ requests: ReviewRequests) async {
    let update = ReviewQueue.reconcile(
      fetched: requests.pullRequests,
      isComplete: requests.isComplete,
      knownIDs: preferences.knownIDs,
      ignored: ignored,
      directIDs: requests.directIDs
    )

    viewer = requests.viewer
    pullRequests = update.visible
    ignored = update.ignored
    lastUpdated = .now
    preferences.ignored = update.ignored
    preferences.knownIDs = update.knownIDs

    if preferences.hasSynced {
      await notifier.announce(update.arrivals, sound: activeSound)
    } else {
      preferences.hasSynced = true
      await notifier.announceBacklog(count: update.visible.count, sound: activeSound)
    }
  }

  // MARK: - Ignoring

  func ignore(_ pullRequest: PullRequest) {
    guard !ignored.contains(where: { $0.id == pullRequest.id }) else { return }
    pullRequests = pullRequests.filter { $0.id != pullRequest.id }
    ignored = [pullRequest] + ignored
    preferences.ignored = ignored
    notifier.withdraw(pullRequest)
    didChange?()
  }

  func restore(_ pullRequest: PullRequest) {
    ignored = ignored.filter { $0.id != pullRequest.id }
    preferences.ignored = ignored
    pullRequests = (pullRequests.filter { $0.id != pullRequest.id } + [pullRequest])
      .sorted { ($0.createdAt, $0.id) > ($1.createdAt, $1.id) }
    didChange?()
  }

  // MARK: - Token

  func saveToken(_ token: String) async {
    let trimmed = token.trimmingCharacters(in: .whitespacesAndNewlines)
    guard !trimmed.isEmpty else { return }
    do {
      try await tokenProvider.save(trimmed)
      await refresh()
    } catch {
      failure = .message(error.localizedDescription)
    }
  }

  func removeSavedToken() async {
    await tokenProvider.removeSaved()
    await refresh()
  }
}
