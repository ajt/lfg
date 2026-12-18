import SwiftUI

struct PullRequestRow: View {
  let pullRequest: PullRequest
  let didSelect: () -> Void

  @State private var isHovered = false

  var body: some View {
    Button(action: didSelect) {
      HStack(spacing: 10) {
        Capsule()
          .fill(Freshness(createdAt: pullRequest.createdAt).color)
          .frame(width: 3, height: 30)

        AvatarView(url: pullRequest.avatarURL)

        VStack(alignment: .leading, spacing: 3) {
          HStack(spacing: 6) {
            Text(pullRequest.title)
              .font(.callout.weight(.medium))
              .lineLimit(1)
              .truncationMode(.tail)

            if pullRequest.isDraft {
              Text("Draft")
                .font(.caption2.weight(.semibold))
                .foregroundStyle(.secondary)
                .padding(.horizontal, 5)
                .padding(.vertical, 1)
                .background(.quaternary, in: .capsule)
                .fixedSize()
            }
          }

          Text(verbatim: "\(pullRequest.repository) #\(pullRequest.number) · \(pullRequest.author)")
            .font(.caption)
            .foregroundStyle(.secondary)
            .lineLimit(1)
            .truncationMode(.middle)
        }

        Spacer(minLength: 8)

        VStack(alignment: .trailing, spacing: 3) {
          Text(pullRequest.createdAt, format: .relative(presentation: .numeric, unitsStyle: .narrow))
            .font(.caption)
            .foregroundStyle(.secondary)

          HStack(spacing: 4) {
            Text(verbatim: "+\(pullRequest.additions.formatted(.number.notation(.compactName)))")
              .foregroundStyle(.green.mix(with: .primary, by: 0.3))
            Text(verbatim: "−\(pullRequest.deletions.formatted(.number.notation(.compactName)))")
              .foregroundStyle(.red.mix(with: .primary, by: 0.15))
          }
          .font(.caption2.monospacedDigit().weight(.medium))
        }
        .fixedSize()
      }
      .padding(.horizontal, 8)
      .frame(height: Theme.rowHeight)
      .background(.primary.opacity(isHovered ? 0.08 : 0), in: .rect(cornerRadius: 8))
      .contentShape(.rect)
    }
    .buttonStyle(.plain)
    .onHover { isHovered = $0 }
    .accessibilityElement(children: .combine)
    .accessibilityHint("Opens the pull request in your browser")
  }
}
