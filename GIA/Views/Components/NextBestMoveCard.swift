import SwiftUI

struct NextBestMoveCard: View {
    let title: String
    let subtitle: String
    let action: Action?
    let onToggleDone: (() -> Void)?
    let onTap: (() -> Void)?

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Image(systemName: "target")
                    .font(.title3)
                    .foregroundStyle(.secondary)
                Text("Next Best Move")
                    .font(.headline)
            }

            Text(title)
                .font(.subheadline.weight(.semibold))
                .fixedSize(horizontal: false, vertical: true)

            Text(subtitle)
                .font(.caption)
                .foregroundStyle(.secondary)

            if let action = action, onToggleDone != nil {
                Button {
                    onToggleDone?()
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: action.isDone ? "checkmark.circle.fill" : "circle")
                            .foregroundStyle(action.isDone ? GICATheme.greenGrowth : .secondary)
                        Text(action.isDone ? "Done" : "Mark done")
                            .font(.caption.weight(.medium))
                    }
                }
                .buttonStyle(.bordered)
            }
        }
        .padding(20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 20)
                .fill(Color(.secondarySystemBackground))
                .shadow(color: .black.opacity(0.05), radius: 8, x: 0, y: 2)
        )
    }
}
