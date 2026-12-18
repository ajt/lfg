import AppKit
import UserNotifications
import os

/// Posts a system notification, with sound, for each pull request that newly needs a review.
@MainActor
final class Notifier: NSObject, UNUserNotificationCenterDelegate {
  /// Notifications need a real app bundle; `swift run` has none, and asking for the
  /// notification center there crashes.
  private var center: UNUserNotificationCenter? {
    Bundle.main.bundleIdentifier == nil ? nil : .current()
  }

  func start() {
    guard let center else { return }
    center.delegate = self
    Task {
      do {
        let isGranted = try await center.requestAuthorization(options: [.alert, .sound])
        Self.logger.notice("Notification permission granted: \(isGranted, privacy: .public)")
      } catch {
        Self.logger.error("Notification permission request failed: \(error.localizedDescription, privacy: .public)")
      }
    }
  }

  func announce(_ pullRequests: [PullRequest], sound: AlertSound?) async {
    guard !pullRequests.isEmpty else { return }
    guard await isAuthorized else {
      Self.logger.notice("Notifications are off; falling back to sound only")
      playFallback(sound)
      return
    }

    for pullRequest in pullRequests {
      let content = UNMutableNotificationContent()
      content.title = "Review requested"
      content.subtitle = "\(pullRequest.repository) #\(pullRequest.number)"
      content.body = "\(pullRequest.title) — \(pullRequest.author)"
      content.threadIdentifier = pullRequest.repository
      content.userInfo = [Self.linkKey: pullRequest.url.absoluteString]
      content.sound = notificationSound(for: sound)
      await post(content, identifier: pullRequest.id)
    }
  }

  /// The first sync reports the existing pile as one alert rather than one per pull request.
  func announceBacklog(count: Int, sound: AlertSound?) async {
    guard count > 0 else { return }
    guard await isAuthorized else {
      playFallback(sound)
      return
    }

    let content = UNMutableNotificationContent()
    content.title = "LFG"
    content.body =
      count == 1
      ? "1 pull request is waiting on your review."
      : "\(count) pull requests are waiting on your review."
    content.sound = notificationSound(for: sound)
    await post(content, identifier: "backlog")
  }

  func withdraw(_ pullRequest: PullRequest) {
    center?.removeDeliveredNotifications(withIdentifiers: [pullRequest.id])
  }

  // MARK: - UNUserNotificationCenterDelegate

  nonisolated func userNotificationCenter(
    _ center: UNUserNotificationCenter,
    willPresent notification: UNNotification
  ) async -> UNNotificationPresentationOptions {
    [.banner, .list, .sound]
  }

  nonisolated func userNotificationCenter(
    _ center: UNUserNotificationCenter,
    didReceive response: UNNotificationResponse
  ) async {
    let link = response.notification.request.content.userInfo[Self.linkKey] as? String
    guard let link, let url = URL(string: link) else { return }
    await MainActor.run {
      _ = NSWorkspace.shared.open(url)
    }
  }

  // MARK: - Private

  private nonisolated static let linkKey = "url"

  /// Whether macOS will actually show LFG's alerts.
  var isAuthorized: Bool {
    get async {
      guard let center else { return false }
      let status = await center.notificationSettings().authorizationStatus
      return status == .authorized || status == .provisional
    }
  }

  private func post(_ content: UNNotificationContent, identifier: String) async {
    let request = UNNotificationRequest(identifier: identifier, content: content, trigger: nil)
    do {
      try await center?.add(request)
      Self.logger.notice("Posted notification \(identifier, privacy: .public)")
    } catch {
      Self.logger.error("Couldn't post notification: \(error.localizedDescription, privacy: .public)")
    }
  }

  private nonisolated static let logger = Logger(subsystem: "dev.lfg.notifier", category: "Notifier")

  private func notificationSound(for sound: AlertSound?) -> UNNotificationSound? {
    switch sound {
    case nil:
      nil
    case .systemDefault:
      .default
    case .named(let fileName):
      // macOS only finds named sounds in the user's Sounds folder or the app bundle, so
      // the chosen file is copied there first. If its file has gone, use the default.
      if let stagedName = SoundLibrary.stage(fileName) {
        UNNotificationSound(named: UNNotificationSoundName(stagedName))
      } else {
        .default
      }
    }
  }

  /// With notifications switched off, a sound is still better than silence.
  private func playFallback(_ sound: AlertSound?) {
    guard let sound else { return }
    SoundLibrary.play(sound)
  }
}
