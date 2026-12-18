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

  func token() async throws -> Token {
    if let cached {
      return cached
    }

    let resolved: Token
    if let saved = KeychainStore.read() {
      resolved = Token(value: saved, source: .keychain)
    } else if let borrowed = await Task.detached(operation: { GitHubCLI.token() }).value {
      resolved = Token(value: borrowed, source: .githubCLI)
    } else {
      throw TokenError.missing
    }

    cached = resolved
    return resolved
  }

  func save(_ token: String) throws {
    try KeychainStore.save(token)
    cached = nil
  }

  func removeSaved() {
    KeychainStore.delete()
    cached = nil
  }

  /// Forget the in-memory token so the next call re-reads it, e.g. after GitHub rejects it.
  func invalidate() {
    cached = nil
  }
}
