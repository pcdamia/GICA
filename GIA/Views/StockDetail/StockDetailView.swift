import SwiftUI

struct StockDetailView: View {
    let stock: Stock
    @EnvironmentObject var store: DataStore
    @Environment(\.dismiss) private var dismiss
    @State private var editingThesis = false
    @State private var thesisShortText: String = ""
    @State private var keyRisksText: String = ""
    @State private var showExplainLikeGrandpa = false
    @State private var showAddTransaction = false
    @State private var toastMessage: String?
    @State private var showAddEvent = false
    @State private var showTriggersList = false

    private var holding: Holding? { store.holding(for: stock.id) }
    private var snapshot: PriceSnapshot? { store.latestSnapshot(for: stock.id) }
    private var thesis: Thesis? { store.thesis(for: stock.id) }
    private var triggers: [BuyTrigger] { store.triggers(for: stock.id) }
    private var stockEvents: [Event] { store.events(for: stock.id) }

    private var dayChangePct: Double {
        guard let s = snapshot else { return 0 }
        return NSDecimalNumber(decimal: s.dayChangePct).doubleValue
    }

    private var profitLoss: Decimal {
        guard let h = holding, let s = snapshot else { return 0 }
        return (s.currentPrice - h.avgCost) * h.shares
    }

    private var grandpaGuidance: String {
        let signal = stock.signal
        let trend = stock.trend ?? .range
        let nextTrigger = triggers.first
        var lines: [String] = []
        lines.append("Kid \(stock.ticker) is trending \(trend.rawValue.lowercased()).")
        if signal == .buyZone || signal == .hold {
            if let t = nextTrigger {
                lines.append("You should buy more next week (\(formatCurrency(t.amount)) planned).")
            } else {
                lines.append("You should definitely buy more next week.")
            }
        } else {
            lines.append("You should definitely hold off on buying more next week.")
        }
        return lines.joined(separator: " ")
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                heroSection
                userPositionRow
                addTransactionButton
                grandpaGuidanceSection
                explainLikeGrandpaButton
                recentActivityStockSection
                buyTriggerLadderSection
                eventsSection
                thesisSection
            }
            .padding()
        }
        .navigationTitle(stock.ticker)
        .navigationBarTitleDisplayMode(.inline)
        .toast(message: $toastMessage)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Menu {
                    Section {
                        Button {
                            openInFidelityAndToast()
                        } label: {
                            Label("Open in Fidelity", systemImage: "arrow.up.right.square")
                        }
                        Button {
                            showAddTransaction = true
                        } label: {
                            Label("Log Transaction", systemImage: "plus.circle")
                        }
                        Button {
                            BrokerLinkService.copyTickerOnly(stock.ticker)
                            toastMessage = BrokerLinkService.toastMessage(ticker: stock.ticker, result: .copyOnly)
                        } label: {
                            Label("Copy Ticker", systemImage: "doc.on.doc")
                        }
                    }
                    Section {
                        Button { editingThesis = true } label: {
                            Label("Edit Thesis", systemImage: "square.and.pencil")
                        }
                        Button { showTriggersList = true } label: {
                            Label("Edit Triggers", systemImage: "slider.horizontal.3")
                        }
                        Button { showAddEvent = true } label: {
                            Label("Add Event", systemImage: "calendar.badge.plus")
                        }
                    }
                    Section {
                        Button {
                            store.updateStockPositionType(stock.id, .watchlist)
                            toastMessage = "Moved to Watchlist"
                        } label: {
                            Label("Move to Watchlist", systemImage: "bookmark")
                        }
                    }
                } label: {
                    Image(systemName: "ellipsis.circle")
                }
            }
        }
        .onAppear {
            thesisShortText = thesis?.thesisShort ?? ""
            keyRisksText = thesis?.keyRisks ?? ""
        }
        .sheet(isPresented: $editingThesis) {
            thesisEditorSheet
        }
        .sheet(isPresented: $showExplainLikeGrandpa) {
            ExplainLikeGrandpaView(ticker: stock.ticker) {
                showExplainLikeGrandpa = false
            }
        }
        .sheet(isPresented: $showAddTransaction) {
            AddTransactionView(preselectedStockId: stock.id)
        }
        .sheet(isPresented: $showAddEvent) {
            AddEventView(stockId: stock.id)
        }
        .sheet(isPresented: $showTriggersList) {
            TriggersListView(stockId: stock.id)
        }
    }

    private func openInFidelityAndToast() {
        let prefs = store.dashboardState
        let result = BrokerLinkService.openInFidelity(
            ticker: stock.ticker,
            preference: prefs.brokerLinkPreference ?? .fidelity,
            webProvider: prefs.webQuoteProvider ?? .fidelityWeb
        )
        toastMessage = BrokerLinkService.toastMessage(ticker: stock.ticker, result: result)
    }

    private var addTransactionButton: some View {
        Button {
            showAddTransaction = true
        } label: {
            Label("Add Transaction", systemImage: "plus.circle.fill")
                .font(.headline)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 12)
        }
        .buttonStyle(.borderedProminent)
    }

    private var recentActivityStockSection: some View {
        Group {
            let list = store.transactions(for: stock.id).prefix(5)
            if !list.isEmpty {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Recent Activity")
                        .font(.headline)
                    ForEach(Array(list)) { t in
                        HStack {
                            Text(t.type.rawValue)
                                .font(.caption)
                                .foregroundStyle(t.type == .buy ? GICATheme.greenGrowth : .red)
                            Text(t.date, style: .date)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                            Spacer()
                            Text("\(formatDecimal(t.shares)) shares @ \(formatCurrency(t.pricePerShare))")
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                        }
                        .padding(8)
                        .background(RoundedRectangle(cornerRadius: 8).fill(Color(.tertiarySystemBackground)))
                    }
                }
            }
        }
    }

    private var explainLikeGrandpaButton: some View {
        Button {
            showExplainLikeGrandpa = true
        } label: {
            HStack(spacing: 8) {
                Image(systemName: "text.quote")
                Text("Explain Like Grandpa")
                    .font(.subheadline.weight(.medium))
            }
            .foregroundStyle(.secondary)
            .padding(.vertical, 10)
            .frame(maxWidth: .infinity)
        }
        .buttonStyle(.bordered)
    }

    private var heroSection: some View {
        HStack {
            VStack(alignment: .leading, spacing: 6) {
                Text(stock.ticker)
                    .font(.title2.bold())
                Text(stock.name)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                SignalPillView(signal: stock.signal)
            }
            Spacer()
            Image(systemName: dayChangePct >= 0 ? "chart.line.uptrend.xyaxis" : "chart.line.downtrend.xyaxis")
                .font(.title2)
                .foregroundStyle(dayChangePct >= 0 ? GICATheme.greenGrowth : .red)
        }
        .padding()
        .background(RoundedRectangle(cornerRadius: 12).fill(Color(.secondarySystemBackground)))
    }

    private var userPositionRow: some View {
        HStack(spacing: 12) {
            positionCard(title: "Shares", value: holding.map { formatDecimal($0.shares) } ?? "—")
            positionCard(title: "Profit", value: formatCurrency(profitLoss))
            positionCard(title: "Price", value: snapshot.map { formatCurrency($0.currentPrice) } ?? "—")
            positionCard(title: "Plan", value: stock.signal.rawValue)
        }
    }

    private func positionCard(title: String, value: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("\(title):")
                .font(.caption)
                .foregroundStyle(.secondary)
            Text(value)
                .font(.subheadline.weight(.medium))
                .lineLimit(1)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(10)
        .background(RoundedRectangle(cornerRadius: 10).fill(Color(.tertiarySystemBackground)))
    }

    private var grandpaGuidanceSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Grandpa's advice:")
                .font(.headline)
            Text(grandpaGuidance)
                .font(.subheadline)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding()
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 12).fill(Color(.secondarySystemBackground)))
    }

    private var buyTriggerLadderSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Buy Trigger Ladder")
                .font(.headline)
            if triggers.isEmpty {
                Text("No triggers. Add triggers to define when to buy.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            } else {
                ForEach(triggers) { t in
                    HStack {
                        Text(triggerDescription(t))
                            .font(.subheadline)
                        Spacer()
                        if t.usedAt != nil {
                            Image(systemName: "checkmark.circle.fill")
                                .foregroundStyle(GICATheme.greenGrowth)
                        }
                    }
                    .padding(8)
                    .background(RoundedRectangle(cornerRadius: 8).fill(Color(.tertiarySystemBackground)))
                }
            }
        }
    }

    private var eventsSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Events")
                .font(.headline)
            if stockEvents.isEmpty {
                Text("No events yet.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            } else {
                ForEach(stockEvents) { event in
                    HStack(alignment: .top) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(event.headline)
                                .font(.subheadline)
                            Text(event.date, style: .date)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                        Text(event.impact.rawValue)
                            .font(.caption)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(Capsule().fill(impactColor(event.impact)))
                    }
                    .padding(8)
                    .background(RoundedRectangle(cornerRadius: 8).fill(Color(.tertiarySystemBackground)))
                }
            }
        }
    }

    private var thesisSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Thesis")
                    .font(.headline)
                Spacer()
                Button("Edit") { editingThesis = true }
            }
            if let t = thesis, !t.thesisShort.isEmpty {
                Text("Why I own this: \(t.thesisShort)")
                    .font(.subheadline)
                if !t.keyRisks.isEmpty {
                    Text("Key risks: \(t.keyRisks)")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            } else {
                Text("Tap Edit to add your thesis and key risks.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
        }
        .padding()
        .background(RoundedRectangle(cornerRadius: 12).fill(Color(.secondarySystemBackground)))
    }

    private var thesisEditorSheet: some View {
        NavigationStack {
            Form {
                Section("Short thesis") {
                    TextField("Why I own this", text: $thesisShortText, axis: .vertical)
                        .lineLimit(3...6)
                }
                Section("Key risks") {
                    TextField("Key risks (bullets ok)", text: $keyRisksText, axis: .vertical)
                        .lineLimit(2...4)
                }
            }
            .navigationTitle("Edit Thesis")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { editingThesis = false }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        saveThesis()
                        editingThesis = false
                    }
                }
            }
        }
        .presentationDetents([.medium, .large])
    }

    private func saveThesis() {
        var t = thesis ?? Thesis(stockId: stock.id)
        t.thesisShort = thesisShortText
        t.keyRisks = keyRisksText
        t.updatedAt = Date()
        store.addOrUpdateThesis(t)
    }

    private func triggerDescription(_ t: BuyTrigger) -> String {
        switch t.ruleType {
        case .scheduledDCA: return "Buy \(formatCurrency(t.amount)) (scheduled) · \(t.notes)"
        case .redDayPercent: return "Buy \(formatCurrency(t.amount)) on \(t.value)% red day"
        case .priceLevel: return "Buy at \(formatCurrency(t.value))"
        case .percentFromHigh: return "Buy \(formatCurrency(t.amount)) at -\(t.value)% from high · \(t.notes)"
        }
    }

    private func impactColor(_ impact: EventImpact) -> Color {
        switch impact {
        case .bullish: return GICATheme.greenGrowth.opacity(0.3)
        case .bearish: return Color.red.opacity(0.3)
        case .neutral: return Color.gray.opacity(0.3)
        }
    }

    private func snapshotForRefresh() -> PriceSnapshot {
        let s = snapshot ?? PriceSnapshot(stockId: stock.id, currentPrice: 0, prevClose: 0, dayChange: 0, dayChangePct: 0, week52High: 0, week52Low: 0)
        return PriceSnapshot(stockId: stock.id, timestamp: Date(), currentPrice: s.currentPrice, prevClose: s.prevClose, dayChange: s.dayChange, dayChangePct: s.dayChangePct, week52High: s.week52High, week52Low: s.week52Low)
    }

    private func formatCurrency(_ d: Decimal) -> String {
        let n = NSDecimalNumber(decimal: d)
        let f = NumberFormatter()
        f.numberStyle = .currency
        f.maximumFractionDigits = 2
        return f.string(from: n) ?? "—"
    }

    private func formatDecimal(_ d: Decimal) -> String {
        NSDecimalNumber(decimal: d).stringValue
    }
}

#Preview {
    NavigationStack {
        StockDetailView(stock: DataStore.shared.stocks[0])
            .environmentObject(DataStore.shared)
    }
}
