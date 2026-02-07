import SwiftUI

// MARK: - Watchlist Stock Card (compact card for Watchlist tab)

struct WatchlistStockCard: View {
    let stock: Stock
    let holding: Holding?
    let snapshot: PriceSnapshot?
    let whyWatching: String
    let nextTriggerLine: String
    var contextMenuActions: WatchlistCardContextMenuActions?
    let onTap: () -> Void

    private var dayChangePct: Double {
        guard let s = snapshot else { return 0 }
        return NSDecimalNumber(decimal: s.dayChangePct).doubleValue
    }

    private var currentPrice: String {
        guard let s = snapshot else { return "—" }
        let n = NSDecimalNumber(decimal: s.currentPrice)
        let f = NumberFormatter()
        f.numberStyle = .currency
        f.maximumFractionDigits = 2
        return f.string(from: n) ?? "—"
    }

    private var isOwned: Bool {
        (holding?.shares ?? 0) > 0
    }

    var body: some View {
        Button(action: onTap) {
            VStack(alignment: .leading, spacing: 12) {
                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(stock.ticker)
                            .font(.headline)
                        Text(stock.name)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                    }
                    Spacer()
                    SignalPillView(signal: stock.signal, compact: true)
                    Text(isOwned ? "Owned" : "Not Owned")
                        .font(.caption2.weight(.medium))
                        .foregroundStyle(isOwned ? GICATheme.greenGrowth : .secondary)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 3)
                        .background(Capsule().fill(Color(.tertiarySystemFill)))
                }

                HStack(alignment: .firstTextBaseline) {
                    Text(currentPrice)
                        .font(.subheadline.weight(.semibold))
                    Text(String(format: "%+.2f%%", dayChangePct))
                        .font(.caption)
                        .foregroundStyle(dayChangePct >= 0 ? GICATheme.greenGrowth : .red)
                }

                if !whyWatching.isEmpty {
                    Text(whyWatching)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }

                if !nextTriggerLine.isEmpty {
                    Text(nextTriggerLine)
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
            }
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: 18)
                    .fill(Color(.secondarySystemBackground))
                    .shadow(color: .black.opacity(0.04), radius: 6, x: 0, y: 2)
            )
        }
        .buttonStyle(.plain)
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
                    Button { actions.onMoveToHoldings() } label: {
                        Label("Move to Holdings", systemImage: "star.circle")
                    }
                }
            }
        }
    }
}

/// Context menu actions for a watchlist card (same as dashboard + Move to Holdings).
struct WatchlistCardContextMenuActions {
    var onOpenInFidelity: () -> Void
    var onLogTransaction: () -> Void
    var onViewDetails: () -> Void
    var onCopyTicker: () -> Void
    var onEditThesis: () -> Void
    var onEditTriggers: () -> Void
    var onAddEvent: () -> Void
    var onMoveToHoldings: () -> Void
}

// MARK: - Watchlist View

struct WatchlistView: View {
    @EnvironmentObject var store: DataStore
    @State private var selectedStock: Stock?
    @State private var showAddTicker = false
    @State private var toastMessage: String?
    @State private var showThesisEditorForStockId: UUID?
    @State private var showTriggersForStockId: UUID?
    @State private var showAddEventForStockId: UUID?
    @State private var showAddTransaction = false
    @State private var addTransactionPreselectedStockId: UUID?

    private var watchlistStocks: [Stock] { store.stocksForWatchlist() }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    // Subtitle
                    Text("Ideas you're tracking, not chasing.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .padding(.horizontal, 4)

                    if watchlistStocks.isEmpty {
                        emptyState
                    } else {
                        LazyVStack(spacing: 12) {
                            ForEach(watchlistStocks) { stock in
                                WatchlistStockCard(
                                    stock: stock,
                                    holding: store.holding(for: stock.id),
                                    snapshot: store.latestSnapshot(for: stock.id),
                                    whyWatching: store.thesis(for: stock.id)?.thesisShort ?? "",
                                    nextTriggerLine: nextTriggerLine(for: stock),
                                    contextMenuActions: WatchlistCardContextMenuActions(
                                        onOpenInFidelity: {
                                            let result = BrokerLinkService.openInFidelity(
                                                ticker: stock.ticker,
                                                preference: store.dashboardState.brokerLinkPreference ?? .fidelity,
                                                webProvider: store.dashboardState.webQuoteProvider ?? .fidelityWeb
                                            )
                                            toastMessage = BrokerLinkService.toastMessage(ticker: stock.ticker, result: result)
                                        },
                                        onLogTransaction: {
                                            addTransactionPreselectedStockId = stock.id
                                            showAddTransaction = true
                                        },
                                        onViewDetails: { selectedStock = stock },
                                        onCopyTicker: {
                                            BrokerLinkService.copyTickerOnly(stock.ticker)
                                            toastMessage = BrokerLinkService.toastMessage(ticker: stock.ticker, result: .copyOnly)
                                        },
                                        onEditThesis: { showThesisEditorForStockId = stock.id },
                                        onEditTriggers: { showTriggersForStockId = stock.id },
                                        onAddEvent: { showAddEventForStockId = stock.id },
                                        onMoveToHoldings: {
                                            store.updateStockPositionType(stock.id, .coreHold)
                                            toastMessage = "Moved to Holdings"
                                        }
                                    )
                                ) {
                                    selectedStock = stock
                                }
                            }
                        }
                    }
                }
                .padding(20)
            }
            .navigationTitle("Watchlist")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showAddTicker = true
                    } label: {
                        Image(systemName: "plus.circle.fill")
                    }
                }
            }
            .navigationDestination(item: $selectedStock) { stock in
                StockDetailView(stock: stock)
            }
            .sheet(isPresented: $showAddTicker) {
                AddTickerSheet(onAdd: { stock, notes in
                    store.addOrUpdateStock(stock)
                    if !notes.isEmpty {
                        store.addOrUpdateThesis(Thesis(
                            stockId: stock.id,
                            thesisShort: notes,
                            thesisLong: nil,
                            keyRisks: ""
                        ))
                    }
                    showAddTicker = false
                }, onCancel: { showAddTicker = false })
            }
            .sheet(isPresented: $showAddTransaction) {
                AddTransactionView(preselectedStockId: addTransactionPreselectedStockId)
                    .environmentObject(store)
                    .onDisappear { addTransactionPreselectedStockId = nil }
            }
            .toast(message: $toastMessage)
            .sheet(item: Binding(
                get: { showThesisEditorForStockId.map { IdentifiableUUID(value: $0) } },
                set: { showThesisEditorForStockId = $0?.value }
            )) { id in
                ThesisEditorSheet(stockId: id.value)
                    .environmentObject(store)
            }
            .sheet(item: Binding(
                get: { showTriggersForStockId.map { IdentifiableUUID(value: $0) } },
                set: { showTriggersForStockId = $0?.value }
            )) { id in
                TriggersListView(stockId: id.value)
                    .environmentObject(store)
            }
            .sheet(item: Binding(
                get: { showAddEventForStockId.map { IdentifiableUUID(value: $0) } },
                set: { showAddEventForStockId = $0?.value }
            )) { id in
                AddEventView(stockId: id.value)
                    .environmentObject(store)
            }
        }
    }

    private var emptyState: some View {
        VStack(spacing: 16) {
            Image(systemName: "bookmark")
                .font(.system(size: 48))
                .foregroundStyle(.tertiary)
            Text("No watchlist ideas yet")
                .font(.headline)
            Text("Add tickers you're researching. They won't clutter your dashboard.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal)
            Button("Add Ticker") { showAddTicker = true }
                .buttonStyle(.borderedProminent)
                .padding(.top, 8)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 48)
    }

    private func nextTriggerLine(for stock: Stock) -> String {
        let triggers = store.triggers(for: stock.id)
        guard let first = triggers.first else { return "" }
        let fmt = NumberFormatter()
        fmt.numberStyle = .currency
        fmt.maximumFractionDigits = 0
        let amountStr = fmt.string(from: NSDecimalNumber(decimal: first.amount)) ?? "$0"
        switch first.ruleType {
        case .scheduledDCA: return "Next: Buy \(amountStr) (scheduled)"
        case .redDayPercent: return "Next: Buy \(amountStr) at \(first.value)% day"
        case .priceLevel: return "Next: Buy at \(amountStr)"
        case .percentFromHigh: return "Next: Buy \(amountStr) at -\(first.value)% from high"
        }
    }
}

private struct IdentifiableUUID: Identifiable {
    let value: UUID
    var id: UUID { value }
}

#Preview {
    WatchlistView()
        .environmentObject(DataStore.shared)
}
