import SwiftUI

struct AvatarView: View {
  let url: URL?

  var body: some View {
    AsyncImage(url: url) { image in
      image.resizable()
    } placeholder: {
      Circle().fill(.quaternary)
    }
    .frame(width: 28, height: 28)
    .clipShape(.circle)
    .overlay(Circle().strokeBorder(.primary.opacity(0.1), lineWidth: 0.5))
    .accessibilityHidden(true)
  }
}
