import Foundation

enum TokenSource: Sendable {
  case keychain
  case githubCLI
}

struct Token: Sendable {
  let value: String
  let source: TokenSource
}

enum TokenError: Error {
  case missing
}

/// Resolves the GitHub token: a PAT saved in the keychain wins, otherwise the `gh` CLI's token.
actor TokenProvider {
  private var cached: Token?
  /// Bumped whenever the saved token changes, so a lookup that was already in flight
  /// can tell its answer is out of date.
  private var revision = 0

  func token() async throws -> Token {
    if let cached {
      return cached
    }
    let startingRevision = revision

    let resolved: Token
    if let saved = KeychainStore.read() {
      resolved = Token(value: saved, source: .keychain)
    } else if let borrowed = await Task.detached(operation: { GitHubCLI.token() }).value {
      resolved = Token(value: borrowed, source: .githubCLI)
    } else {
      throw TokenError.missing
    }

    // The saved token changed while `gh` was running: look again rather than cache a stale answer.
    guard revision == startingRevision else {
      return try await token()
    }

    cached = resolved
    return resolved
  }

  func save(_ token: String) throws {
    try KeychainStore.save(token)
    revision += 1
    cached = nil
  }

  func removeSaved() {
    KeychainStore.delete()
    revision += 1
    cached = nil
  }

  /// Forget the in-memory token so the next call re-reads it, e.g. after GitHub rejects it.
  func invalidate() {
    cached = nil
  }
}
