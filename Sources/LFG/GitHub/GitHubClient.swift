import Foundation

/// Talks to GitHub's GraphQL API. One request per poll fetches everything the UI shows.
struct GitHubClient: Sendable {
  func reviewRequests(token: String, includesTeamRequests: Bool) async throws -> ReviewRequests {
    // Submitting a review (approve or request changes) clears the review
    // request, so reviewed PRs drop out of this search on their own.
    let everything = try await search(qualifier: "review-requested:@me", token: token)

    // The broad search always runs so bookkeeping sees every request. Hiding team
    // requests is then a filter on top, using the IDs of the requests made by name.
    var directIDs: Set<String>?
    var isComplete = everything.isComplete
    if !includesTeamRequests {
      let direct = try await search(qualifier: "user-review-requested:@me", token: token)
      directIDs = Set(direct.pullRequests.map(\.id))
      isComplete = isComplete && direct.isComplete
    }

    return ReviewRequests(
      viewer: everything.viewer,
      pullRequests: everything.pullRequests,
      directIDs: directIDs,
      isComplete: isComplete
    )
  }

  // MARK: - Private

  private struct SearchResult {
    let viewer: String
    let pullRequests: [PullRequest]
    let isComplete: Bool
  }

  private static let pageSize = 100
  private static let maxPages = 5

  private static let query = """
    query($q: String!, $after: String) {
      viewer { login }
      search(query: $q, type: ISSUE, first: \(pageSize), after: $after) {
        issueCount
        pageInfo { hasNextPage endCursor }
        nodes {
          ... on PullRequest {
            id number title url isDraft createdAt additions deletions
            repository { nameWithOwner }
            author { login avatarUrl(size: 64) }
          }
        }
      }
    }
    """

  /// Runs one search to the end, following pages up to `maxPages`.
  private func search(qualifier: String, token: String) async throws -> SearchResult {
    var pullRequests: [PullRequest] = []
    var viewer = ""
    var cursor: String?

    for _ in 0..<Self.maxPages {
      let payload = try await page(
        search: "is:open is:pr archived:false \(qualifier)",
        after: cursor,
        token: token
      )
      viewer = payload.viewer.login
      pullRequests += payload.search.nodes.compactMap { $0?.pullRequest }

      guard payload.search.pageInfo.hasNextPage, let next = payload.search.pageInfo.endCursor else {
        return SearchResult(viewer: viewer, pullRequests: pullRequests, isComplete: true)
      }
      cursor = next
    }

    return SearchResult(viewer: viewer, pullRequests: pullRequests, isComplete: false)
  }

  private func page(search: String, after cursor: String?, token: String) async throws -> ResponseBody.Payload {
    guard let endpoint = URL(string: "https://api.github.com/graphql") else {
      throw GitHubError.malformedResponse
    }

    var request = URLRequest(url: endpoint)
    request.httpMethod = "POST"
    request.httpBody = try JSONEncoder().encode(
      RequestBody(query: Self.query, variables: ["q": search, "after": cursor])
    )
    request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
    request.setValue("application/json", forHTTPHeaderField: "Content-Type")
    request.setValue("lfg-menubar", forHTTPHeaderField: "User-Agent")
    request.timeoutInterval = 20
    request.cachePolicy = .reloadIgnoringLocalCacheData

    let (data, response) = try await URLSession.shared.data(for: request)
    guard let response = response as? HTTPURLResponse else {
      throw GitHubError.malformedResponse
    }

    switch response.statusCode {
    case 200:
      break
    case 401:
      throw GitHubError.unauthorized
    case 403, 429:
      throw GitHubError.rateLimited
    default:
      throw GitHubError.http(status: response.statusCode)
    }

    let decoder = JSONDecoder()
    decoder.dateDecodingStrategy = .iso8601
    guard let body = try? decoder.decode(ResponseBody.self, from: data) else {
      throw GitHubError.malformedResponse
    }
    guard let payload = body.data else {
      throw GitHubError.graphQL(message: body.errors?.first?.message ?? "GitHub returned no data")
    }
    return payload
  }
}

// MARK: - Wire format

private struct RequestBody: Encodable {
  let query: String
  let variables: [String: String?]
}

private struct ResponseBody: Decodable {
  let data: Payload?
  let errors: [GraphQLError]?

  struct GraphQLError: Decodable {
    let message: String
  }

  struct Payload: Decodable {
    let viewer: Viewer
    let search: Search
  }

  struct Viewer: Decodable {
    let login: String
  }

  struct Search: Decodable {
    let issueCount: Int
    let pageInfo: PageInfo
    let nodes: [Node?]
  }

  struct PageInfo: Decodable {
    let hasNextPage: Bool
    let endCursor: String?
  }

  /// Search nodes that aren't pull requests decode as empty objects, so every field is optional.
  struct Node: Decodable {
    let id: String?
    let number: Int?
    let title: String?
    let url: URL?
    let isDraft: Bool?
    let createdAt: Date?
    let additions: Int?
    let deletions: Int?
    let repository: Repository?
    let author: Author?

    struct Repository: Decodable {
      let nameWithOwner: String
    }

    struct Author: Decodable {
      let login: String
      let avatarUrl: URL?
    }

    var pullRequest: PullRequest? {
      guard let id, let number, let title, let url, let createdAt, let repository else {
        return nil
      }
      return PullRequest(
        id: id,
        number: number,
        title: title,
        url: url,
        repository: repository.nameWithOwner,
        // Deleted accounts come back with a null author.
        author: author?.login ?? "ghost",
        avatarURL: author?.avatarUrl,
        isDraft: isDraft ?? false,
        createdAt: createdAt,
        additions: additions ?? 0,
        deletions: deletions ?? 0
      )
    }
  }
}
