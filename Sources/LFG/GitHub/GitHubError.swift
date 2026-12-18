import Foundation

enum GitHubError: LocalizedError, Equatable {
  case unauthorized
  case rateLimited
  case http(status: Int)
  case graphQL(message: String)
  case malformedResponse

  var errorDescription: String? {
    switch self {
    case .unauthorized:
      "GitHub rejected the token"
    case .rateLimited:
      "GitHub rate limit hit, backing off"
    case .http(let status):
      "GitHub returned HTTP \(status)"
    case .graphQL(let message):
      message
    case .malformedResponse:
      "GitHub sent a response LFG couldn't read"
    }
  }
}
