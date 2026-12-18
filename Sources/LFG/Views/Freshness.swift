import SwiftUI

/// How long a pull request has been open, as a colour: the staler it gets, the hotter it looks.
enum Freshness {
  case fresh
  case aging
  case stale

  init(createdAt: Date, now: Date = .now) {
    let age = now.timeIntervalSince(createdAt)
    self =
      switch age {
      case ..<86_400: .fresh
      case ..<259_200: .aging
      default: .stale
      }
  }

  var color: Color {
    switch self {
    case .fresh: .green
    case .aging: .yellow
    case .stale: .orange
    }
  }
}
