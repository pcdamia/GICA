import SwiftUI

struct StockCardView: View {
    let stock: Stock
    let holding: Holding?
    let snapshot: PriceSnapshot?
    let nextTriggerLine: String
    let onTap: () -> Void

    private var dayChangePct: Double {
        guard let s = snapshot else { return 0 }
        return NSDecimalNumber(decimal: s.dayChangePct).doubleValue
    }

    private var currentPrice: String {
        guard let s = snapshot else { return "—" }
        return formatCurrency(s.currentPrice)
    }

    private var plDollars: Decimal {
        guard let h = holding, let s = snapshot else { return 0 }
        return (s.currentPrice - h.avgCost) * h.shares
    }

    var body: some View {
        Button(action: onTap) {
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text(stock.ticker)
                        .font(.headline)
                    Spacer()
                    Image(systemName: dayChangePct >= 0 ? "chart.line.uptrend.xyaxis" : "chart.line.downtrend.xyaxis")
                        .font(.caption)
                        .foregroundStyle(dayChangePct >= 0 ? GICATheme.greenGrowth : .red)
                }
                miniSparkline
                Text(currentPrice)
                    .font(.subheadline.weight(.medium))
                Text(String(format: "%+.2f%%", dayChangePct))
                    .font(.caption)
                    .foregroundStyle(dayChangePct >= 0 ? GICATheme.greenGrowth : .red)
                if let h = holding {
                    Text("\(formatDecimal(h.shares)) shares · \(formatCurrency(plDollars)) P/L")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
                Text(nextTriggerLine)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
            .padding(12)
            .frame(width: 140, alignment: .leading)
            .background(RoundedRectangle(cornerRadius: 12).fill(Color(.tertiarySystemBackground)))
        }
        .buttonStyle(.plain)
    }

    private var miniSparkline: some View {
        let goingUp = dayChangePct >= 0
        let points: [CGFloat] = (0..<8).map { i in
            let t = CGFloat(i) / 7
            return goingUp ? 0.2 + 0.6 * t : 0.8 - 0.6 * t
        }
        return GeometryReader { g in
            Path { p in
                let w = g.size.width
                let h = g.size.height
                for (i, y) in points.enumerated() {
                    let x = w * CGFloat(i) / CGFloat(max(1, points.count - 1))
                    let ny = h - y * h
                    if i == 0 { p.move(to: CGPoint(x: x, y: ny)) }
                    else { p.addLine(to: CGPoint(x: x, y: ny)) }
                }
            }
            .stroke(goingUp ? GICATheme.greenGrowth.opacity(0.8) : Color.red.opacity(0.8), lineWidth: 1.5)
        }
        .frame(height: 28)
    }

    private func formatCurrency(_ d: Decimal) -> String {
        let n = NSDecimalNumber(decimal: d)
        let formatter = NumberFormatter()
        formatter.numberStyle = .currency
        formatter.maximumFractionDigits = 2
        formatter.minimumFractionDigits = 2
        return formatter.string(from: n) ?? "—"
    }

    private func formatDecimal(_ d: Decimal) -> String {
        let n = NSDecimalNumber(decimal: d)
        return n.stringValue
    }
}
