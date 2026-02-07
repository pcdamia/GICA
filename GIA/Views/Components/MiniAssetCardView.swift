import SwiftUI

/// Callbacks for long-press context menu on dashboard stock cards. All optional; when non-nil, menu is shown.
struct StockCardContextMenuActions {
    var onOpenInFidelity: () -> Void
    var onLogTransaction: () -> Void
    var onViewDetails: () -> Void
    var onCopyTicker: () -> Void
    var onEditThesis: () -> Void
    var onEditTriggers: () -> Void
    var onAddEvent: () -> Void
    var onMoveToWatchlist: () -> Void
}

struct MiniAssetCardView: View {
    private let cardVM: MiniAssetCardVM?
    private let stock: Stock?
    private let holding: Holding?
    private let snapshot: PriceSnapshot?
    private let nextTriggerLine: String
    private let triggerHitReason: String?
    var contextMenuActions: StockCardContextMenuActions? = nil
    let onTap: () -> Void

    /// Renders from ViewModel (HoldingsCarousel spec).
    init(card: MiniAssetCardVM, contextMenuActions: StockCardContextMenuActions? = nil, onTap: @escaping () -> Void) {
        self.cardVM = card
        self.stock = nil
        self.holding = nil
        self.snapshot = nil
        self.nextTriggerLine = card.nextTriggerText ?? "Next: —"
        self.triggerHitReason = card.isTriggerHit ? "hit" : nil
        self.contextMenuActions = contextMenuActions
        self.onTap = onTap
    }

    /// Legacy: render from domain models (still used where VM not built).
    init(stock: Stock, holding: Holding?, snapshot: PriceSnapshot?, nextTriggerLine: String, triggerHitReason: String? = nil, contextMenuActions: StockCardContextMenuActions? = nil, onTap: @escaping () -> Void) {
        self.cardVM = nil
        self.stock = stock
        self.holding = holding
        self.snapshot = snapshot
        self.nextTriggerLine = nextTriggerLine
        self.triggerHitReason = triggerHitReason
        self.contextMenuActions = contextMenuActions
        self.onTap = onTap
    }

    private var dayChangePct: Double {
        if let card = cardVM, let pct = card.dayChangePct { return NSDecimalNumber(decimal: pct).doubleValue }
        guard let s = snapshot else { return 0 }
        return NSDecimalNumber(decimal: s.dayChangePct).doubleValue
    }

    private var currentPrice: String {
        if let card = cardVM, let p = card.currentPrice { return formatCurrency(p) }
        guard let s = snapshot else { return "—" }
        return formatCurrency(s.currentPrice)
    }

    private var currentValue: Decimal {
        if let card = cardVM, let p = card.currentPrice { return card.shares * p }
        guard let h = holding, let s = snapshot else { return 0 }
        return h.shares * s.currentPrice
    }

    private var plDollars: Decimal {
        if let card = cardVM { return card.profitLossValue ?? 0 }
        guard let h = holding, let s = snapshot else { return 0 }
        return (s.currentPrice - h.avgCost) * h.shares
    }

    private var progressFraction: CGFloat? {
        let target: Decimal?
        if let card = cardVM { target = card.targetAmount }
        else { target = holding?.targetAmount }
        guard let t = target, t > 0 else { return nil }
        let val = NSDecimalNumber(decimal: currentValue).doubleValue
        let tt = NSDecimalNumber(decimal: t).doubleValue
        return min(1, max(0, val / tt))
    }

    private var categoryIcon: String {
        let cat: StockCategory? = cardVM?.category ?? stock?.category
        switch cat {
        case .index: return "chart.bar.doc.horizontal"
        case .tech: return "cpu"
        case .infra: return "building.2"
        default: return "star"
        }
    }

    private var tickerText: String { cardVM?.ticker ?? stock?.ticker ?? "—" }
    private var signalValue: Signal { cardVM?.signal ?? stock?.signal ?? .hold }
    private var showTriggerHit: Bool { cardVM?.isTriggerHit ?? (triggerHitReason != nil) }
    private var targetAmountValue: Decimal? { cardVM?.targetAmount ?? holding?.targetAmount }

    private var cardGradient: [Color] {
        switch tickerText {
        case "VOO": return [Color.orange.opacity(0.15), Color.orange.opacity(0.05)]
        case "QQQ": return [Color.yellow.opacity(0.15), Color.yellow.opacity(0.05)]
        case "IONQ": return [Color.blue.opacity(0.15), Color.blue.opacity(0.05)]
        case "EQIX": return [Color.green.opacity(0.15), Color.green.opacity(0.05)]
        default: return [Color(.tertiarySystemBackground), Color(.quaternarySystemFill)]
        }
    }

    var body: some View {
        Button(action: onTap) {
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    Image(systemName: categoryIcon)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                    Text(tickerText)
                        .font(.headline)
                    Spacer()
                    if showTriggerHit {
                        Text("TRIGGER HIT")
                            .font(.caption2.weight(.semibold))
                            .foregroundStyle(.white)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 3)
                            .background(Capsule().fill(GICATheme.greenGrowth))
                    }
                    SignalPillView(signal: signalValue, compact: true)
                }

                miniSparkline
                    .frame(height: 32)

                HStack(alignment: .firstTextBaseline) {
                    Text(currentPrice)
                        .font(.subheadline.weight(.semibold))
                    Text(String(format: "%+.2f%%", dayChangePct))
                        .font(.caption)
                        .foregroundStyle(dayChangePct >= 0 ? GICATheme.greenGrowth : .red)
                }

                if (cardVM?.shares ?? holding?.shares ?? 0) > 0 {
                    Text("\(formatDecimal(cardVM?.shares ?? holding?.shares ?? 0)) shares · \(formatCurrency(plDollars)) P/L")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }

                if let frac = progressFraction, let target = targetAmountValue {
                    VStack(alignment: .leading, spacing: 4) {
                        HStack {
                            Text(formatCurrency(currentValue))
                                .font(.caption2.weight(.medium))
                            Text("/")
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                            Text(formatCurrency(target))
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                        }
                        GeometryReader { g in
                            ZStack(alignment: .leading) {
                                RoundedRectangle(cornerRadius: 3)
                                    .fill(Color(.tertiarySystemFill))
                                    .frame(height: 6)
                                RoundedRectangle(cornerRadius: 3)
                                    .fill(Color.accentColor)
                                    .frame(width: g.size.width * frac, height: 6)
                            }
                        }
                        .frame(height: 6)
                    }
                }

                Text(nextTriggerLine)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
            .padding(14)
            .frame(minWidth: 160, minHeight: 180, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: 14)
                    .fill(
                        LinearGradient(
                            colors: cardGradient,
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .shadow(color: .black.opacity(0.08), radius: 6, x: 0, y: 3)
            )
        }
        .buttonStyle(CardTapStyle())
        .contextMenu {
            if let actions = contextMenuActions {
                Section {
                    Button { actions.onOpenInFidelity() } label: {
                        Label("Open in Fidelity", systemImage: "arrow.up.right.square")
                    }
                    Button { actions.onLogTransaction() } label: {
                        Label("Log Transaction", systemImage: "plus.circle")
                    }
                    Button { actions.onViewDetails() } label: {
                        Label("View Details", systemImage: "chart.line.uptrend.xyaxis")
                    }
                }
                Section {
                    Button { actions.onCopyTicker() } label: {
                        Label("Copy Ticker", systemImage: "doc.on.doc")
                    }
                    Button { actions.onEditThesis() } label: {
                        Label("Edit Thesis", systemImage: "square.and.pencil")
                    }
                    Button { actions.onEditTriggers() } label: {
                        Label("Edit Triggers", systemImage: "slider.horizontal.3")
                    }
                }
                Section {
                    Button { actions.onAddEvent() } label: {
                        Label("Add Event", systemImage: "calendar.badge.plus")
                    }
                    Button { actions.onMoveToWatchlist() } label: {
                        Label("Move to Watchlist", systemImage: "bookmark")
                    }
                }
            }
        }
    }

    private var miniSparkline: some View {
        let goingUp = dayChangePct >= 0
        let points: [CGFloat] = (0..<10).map { i in
            let t = CGFloat(i) / 9
            return goingUp ? 0.15 + 0.7 * t : 0.85 - 0.7 * t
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
            .stroke(goingUp ? GICATheme.greenGrowth.opacity(0.9) : Color.red.opacity(0.9), lineWidth: 2)
        }
    }

    private func formatCurrency(_ d: Decimal) -> String {
        let n = NSDecimalNumber(decimal: d)
        let f = NumberFormatter()
        f.numberStyle = .currency
        f.maximumFractionDigits = 2
        f.minimumFractionDigits = 2
        return f.string(from: n) ?? "—"
    }

    private func formatDecimal(_ d: Decimal) -> String {
        NSDecimalNumber(decimal: d).stringValue
    }
}

/// Subtle card lift on tap (scale down slightly when pressed).
private struct CardTapStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.98 : 1)
            .animation(.easeInOut(duration: 0.15), value: configuration.isPressed)
    }
}
