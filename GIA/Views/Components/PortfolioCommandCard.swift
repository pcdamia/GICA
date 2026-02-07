import SwiftUI

struct PortfolioCommandCard: View {
    let invested: Decimal
    let value: Decimal
    let pl: Decimal
    let plPct: Double
    let weeklyChange: String?
    let signalOfTheWeek: String
    /// e.g. "2/3 check-ins completed" (spec: checkInSummary)
    var checkInSummary: String? = nil
    /// DoD: show when data is old (no refresh or API failed).
    var lastSnapshotDate: Date? = nil
    var isStale: Bool = false

    private var plColor: Color { pl >= 0 ? GICATheme.greenGrowth : .red }
    private var weeklyColor: Color { (weeklyChange?.hasPrefix("+") ?? true) ? GICATheme.greenGrowth : .red }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Portfolio Status")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.secondary)

            if let weekly = weeklyChange, !weekly.isEmpty {
                Text(weekly)
                    .font(.title2.weight(.bold))
                    .foregroundStyle(weeklyColor)
            } else {
                Text("Total P/L: \(formatCurrency(pl))")
                    .font(.title2.weight(.bold))
                    .foregroundStyle(plColor)
            }
            if weeklyChange == nil {
                Text("Since last check-in: —")
                    .font(.caption)
                    .foregroundStyle(.tertiary)
            }

            HStack(alignment: .firstTextBaseline, spacing: 16) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Total P/L")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Text(formatCurrency(pl))
                        .font(.title3.weight(.semibold))
                        .foregroundStyle(plColor)
                }
                Spacer()
                VStack(alignment: .trailing, spacing: 2) {
                    Text("Invested")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Text(formatCurrency(invested))
                        .font(.subheadline.weight(.medium))
                }
                VStack(alignment: .trailing, spacing: 2) {
                    Text("Value")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Text(formatCurrency(value))
                        .font(.subheadline.weight(.medium))
                }
            }

            HStack(spacing: 8) {
                Text("Signal:")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Text(signalOfTheWeek)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(Capsule().fill(signalOfTheWeek.contains("BUY") ? GICATheme.greenGrowth : GICATheme.gold))
            }

            if let checkIn = checkInSummary, !checkIn.isEmpty {
                Text(checkIn)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            if let date = lastSnapshotDate {
                Text(isStale ? "Prices may be stale" : "Prices as of \(date, formatter: shortDateFormatter)")
                    .font(.caption2)
                    .foregroundStyle(isStale ? Color.orange : Color(.tertiaryLabel))
            }
        }
        .padding(20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 20)
                .fill(
                    LinearGradient(
                        colors: [
                            Color(.secondarySystemBackground),
                            Color(.tertiarySystemBackground)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .shadow(color: .black.opacity(0.06), radius: 8, x: 0, y: 4)
        )
    }

    private func formatCurrency(_ d: Decimal) -> String {
        let n = NSDecimalNumber(decimal: d)
        let f = NumberFormatter()
        f.numberStyle = .currency
        f.maximumFractionDigits = 2
        f.minimumFractionDigits = 2
        return f.string(from: n) ?? "—"
    }
}

private let shortDateFormatter: DateFormatter = {
    let f = DateFormatter()
    f.dateStyle = .short
    f.timeStyle = .short
    return f
}()
