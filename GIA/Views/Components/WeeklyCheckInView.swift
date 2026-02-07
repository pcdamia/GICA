import SwiftUI

struct WeeklyCheckInView: View {
    private let items: [CheckInItemVM]?
    private let mondayDone: Bool
    private let wednesdayDone: Bool
    private let fridayDone: Bool
    private let onToggle: ((DataStore.CheckInDay) -> Void)?
    private let onToggleItem: ((CheckInDayRef) -> Void)?
    let streakText: String?

    /// Spec-driven: render from CheckInItemVM array; callback receives CheckInDayRef.
    init(items: [CheckInItemVM], onToggleItem: @escaping (CheckInDayRef) -> Void, streakText: String?) {
        self.items = items
        self.mondayDone = false
        self.wednesdayDone = false
        self.fridayDone = false
        self.onToggle = nil
        self.onToggleItem = onToggleItem
        self.streakText = streakText
    }

    /// Legacy: individual booleans + DataStore.CheckInDay callback.
    init(mondayDone: Bool, wednesdayDone: Bool, fridayDone: Bool, onToggle: @escaping (DataStore.CheckInDay) -> Void, streakText: String?) {
        self.items = nil
        self.mondayDone = mondayDone
        self.wednesdayDone = wednesdayDone
        self.fridayDone = fridayDone
        self.onToggle = onToggle
        self.onToggleItem = nil
        self.streakText = streakText
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Image(systemName: "calendar.badge.checkmark")
                    .font(.title3)
                    .foregroundStyle(.secondary)
                Text("Weekly Check-In")
                    .font(.headline)
            }

            if let items = items {
                ForEach(items) { item in
                    checkInRow(day: item.label, caption: item.subtext ?? "", done: item.isDone) {
                        onToggleItem?(item.checkInDay)
                    }
                }
            } else {
                checkInRow(day: "Monday", caption: "Review plan", done: mondayDone) { onToggle?(.monday) }
                checkInRow(day: "Wednesday", caption: "Midweek check", done: wednesdayDone) { onToggle?(.wednesday) }
                checkInRow(day: "Friday", caption: "Add / Review", done: fridayDone) { onToggle?(.friday) }
            }

            if let streak = streakText, !streak.isEmpty {
                Text(streak)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 20)
                .fill(Color(.secondarySystemBackground))
                .shadow(color: .black.opacity(0.04), radius: 8, x: 0, y: 2)
        )
    }

    private func checkInRow(day: String, caption: String, done: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 12) {
                Image(systemName: done ? "checkmark.circle.fill" : "circle")
                    .font(.body)
                    .foregroundStyle(done ? GICATheme.greenGrowth : .secondary)
                VStack(alignment: .leading, spacing: 2) {
                    Text(day)
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(.primary)
                    Text(caption)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
            }
        }
        .buttonStyle(.plain)
    }
}
