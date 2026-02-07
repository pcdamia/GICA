import SwiftUI

struct GrandpaWeeklyNoteCard: View {
    let note: String
    let weekLabel: String
    var onTapEdit: (() -> Void)?

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Image(systemName: "text.quote")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                Text("Grandpa's Note")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.secondary)
                Text(weekLabel)
                    .font(.caption)
                    .foregroundStyle(.tertiary)
                Spacer()
                if onTapEdit != nil {
                    Button { onTapEdit?() } label: {
                        Image(systemName: "pencil.circle.fill")
                            .font(.body)
                            .foregroundStyle(.secondary)
                    }
                }
            }
            Text(note)
                .font(.body)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 20)
                .fill(Color(.secondarySystemBackground))
                .shadow(color: .black.opacity(0.04), radius: 8, x: 0, y: 2)
        )
    }
}
