import SwiftUI

/// A centred symbol, title and detail for empty and setup states.
struct MessageView<Actions: View>: View {
  let symbol: String
  let title: LocalizedStringKey
  let detail: LocalizedStringKey?
  @ViewBuilder let actions: Actions

  var body: some View {
    VStack(spacing: 8) {
      Image(systemName: symbol)
        .font(.system(size: 34))
        .foregroundStyle(Theme.gradient)
        .padding(.bottom, 2)
        .accessibilityHidden(true)

      Text(title)
        .font(.system(.title3, design: .rounded, weight: .bold))

      if let detail {
        Text(detail)
          .font(.callout)
          .foregroundStyle(.secondary)
          .multilineTextAlignment(.center)
      }

      actions
        .padding(.top, 6)
    }
    .padding(.horizontal, 36)
    .padding(.vertical, 34)
    .frame(maxWidth: .infinity)
  }
}

extension MessageView where Actions == EmptyView {
  init(symbol: String, title: LocalizedStringKey, detail: LocalizedStringKey?) {
    self.init(symbol: symbol, title: title, detail: detail) { EmptyView() }
  }
}
