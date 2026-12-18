import SwiftUI

enum Theme {
  /// The LFG heat: orange into hot pink.
  static let gradient = LinearGradient(
    colors: [
      Color(red: 1.0, green: 0.62, blue: 0.04),
      Color(red: 1.0, green: 0.27, blue: 0.23),
      Color(red: 1.0, green: 0.18, blue: 0.57),
    ],
    startPoint: .topLeading,
    endPoint: .bottomTrailing
  )

  static let popoverWidth: CGFloat = 392
  static let rowHeight: CGFloat = 58
  static let maxListHeight: CGFloat = 464
}
