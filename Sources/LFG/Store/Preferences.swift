import Foundation

/// Everything LFG persists between launches, backed by `UserDefaults`.
struct Preferences {
  let defaults: UserDefaults

  var includesTeamRequests: Bool {
    get { defaults.object(forKey: Key.includesTeamRequests) as? Bool ?? true }
    nonmutating set { defaults.set(newValue, forKey: Key.includesTeamRequests) }
  }

  var playsSound: Bool {
    get { defaults.object(forKey: Key.playsSound) as? Bool ?? true }
    nonmutating set { defaults.set(newValue, forKey: Key.playsSound) }
  }

  /// The chosen notification sound's file name, or nil for the system default.
  var alertSoundName: String? {
    get { defaults.string(forKey: Key.alertSoundName) }
    nonmutating set { defaults.set(newValue, forKey: Key.alertSoundName) }
  }

  /// False until the first successful poll, which is announced as one summary
  /// instead of an alert per pre-existing pull request.
  var hasSynced: Bool {
    get { defaults.bool(forKey: Key.hasSynced) }
    nonmutating set { defaults.set(newValue, forKey: Key.hasSynced) }
  }

  var knownIDs: Set<String> {
    get { Set(defaults.stringArray(forKey: Key.knownIDs) ?? []) }
    nonmutating set { defaults.set(newValue.sorted(), forKey: Key.knownIDs) }
  }

  var ignored: [PullRequest] {
    get {
      guard let data = defaults.data(forKey: Key.ignored) else { return [] }
      return (try? JSONDecoder().decode([PullRequest].self, from: data)) ?? []
    }
    nonmutating set {
      defaults.set(try? JSONEncoder().encode(newValue), forKey: Key.ignored)
    }
  }

  private enum Key {
    static let includesTeamRequests = "includesTeamRequests"
    static let playsSound = "playsSound"
    static let alertSoundName = "alertSoundName"
    static let hasSynced = "hasSynced"
    static let knownIDs = "knownIDs"
    static let ignored = "ignored"
  }
}
