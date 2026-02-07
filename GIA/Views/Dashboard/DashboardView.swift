import SwiftUI

private struct IdentifiableUUID: Identifiable {
    let value: UUID
    var id: UUID { value }
}

struct DashboardView: View {
    @EnvironmentObject var store: DataStore
    @Binding var showSettings: Bool
    @Binding var selectedTab: Int
    @State private var selectedStock: Stock?
    @State private var showAddTransaction = false
    @State private var addTransactionPreselectedStockId: UUID?
    @State private var toastMessage: String?
    @State private var showThesisEditorForStockId: UUID?
    @State private var showTriggersForStockId: UUID?
    @State private var showAddEventForStockId: UUID?
    @State private var buyLadderExpanded = false
    @State private var showGrandpaNoteEditor = false
    @State private var showExplainLikeGrandpa = false
    @State private var explainTicker: String = "VOO"
    @State private var editedGrandpaNote: String = ""

    private var greeting: String {
        let hour = Calendar.current.component(.hour, from: Date())
        if hour < 12 { return "Good morning" }
        if hour < 17 { return "Good afternoon" }
        return "Good evening"
    }

    /// ViewModel assembles all dashboard state from store (spec: Parent ViewModel Responsibilities).
    private var vm: DashboardViewModel { DashboardViewModel(store: store) }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    // 1) Portfolio Command Card (hero) — inputs from VM
                    let cmd = vm.portfolioCommand
                    PortfolioCommandCard(
                        invested: cmd.totalInvested,
                        value: cmd.totalValue,
                        pl: cmd.totalPLValue,
                        plPct: cmd.totalPLPct,
                        weeklyChange: nil,
                        signalOfTheWeek: cmd.signalOfWeek,
                        checkInSummary: cmd.checkInSummary,
                        lastSnapshotDate: cmd.lastSnapshotDate,
                        isStale: cmd.isStale
                    )

                    // 2) Weekly Note — from VM
                    GrandpaWeeklyNoteCard(
                        note: vm.weeklyNote.noteText,
                        weekLabel: vm.weeklyNote.weekLabel,
                        onTapEdit: {
                            editedGrandpaNote = store.dashboardState.grandpaWeeklyNote
                            showGrandpaNoteEditor = true
                        }
                    )

                    // 3) Holdings Carousel — cards from VM; callbacks use store
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Holdings")
                            .font(.title2.weight(.bold))
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 14) {
                                ForEach(vm.holdingsCards) { card in
                                    MiniAssetCardView(card: card, contextMenuActions: contextMenuActions(for: card.stockId)) {
                                        if let s = store.stocks.first(where: { $0.id == card.stockId }) { selectedStock = s }
                                    }
                                }
                            }
                            .padding(.horizontal, 2)
                        }
                    }

                    // Explain Like Grandpa (dashboard hook)
                    Button {
                        explainTicker = store.stocks.first?.ticker ?? "VOO"
                        showExplainLikeGrandpa = true
                    } label: {
                        HStack(spacing: 8) {
                            Image(systemName: "text.quote")
                            Text("Explain Like Grandpa")
                                .font(.subheadline.weight(.medium))
                        }
                        .foregroundStyle(.secondary)
                        .padding(.vertical, 8)
                    }

                    // Triggers Active — from VM
                    triggersActiveSection

                    // 4) Next Best Move — from VM
                    if let move = vm.nextBestMove {
                        NextBestMoveCard(
                            title: move.recommendation,
                            subtitle: move.why,
                            action: move.actionId.flatMap { id in store.actions.first(where: { $0.id == id }) },
                            onToggleDone: move.actionId.map { id in { store.toggleActionDone(id) } },
                            onTap: nil
                        )
                    }

                    // 5) Buy Ladder (collapsible)
                    VStack(alignment: .leading, spacing: 12) {
                        Button {
                            withAnimation(.easeInOut(duration: 0.25)) { buyLadderExpanded.toggle() }
                        } label: {
                            HStack {
                                Text("Buy Ladder")
                                    .font(.headline)
                                Spacer()
                                Image(systemName: buyLadderExpanded ? "chevron.up" : "chevron.down")
                                    .font(.caption.weight(.semibold))
                                    .foregroundStyle(.secondary)
                            }
                        }
                        .buttonStyle(.plain)

                        if buyLadderExpanded {
                            buyLadderContent
                        }
                    }
                    .padding(20)
                    .background(
                        RoundedRectangle(cornerRadius: 20)
                            .fill(Color(.secondarySystemBackground))
                            .shadow(color: .black.opacity(0.04), radius: 8, x: 0, y: 2)
                    )

                    // 6) Weekly Check-In — from VM
                    WeeklyCheckInView(
                        items: vm.weeklyCheckInItems,
                        onToggleItem: { ref in
                            let day: DataStore.CheckInDay
                            switch ref {
                            case .monday: day = .monday
                            case .wednesday: day = .wednesday
                            case .friday: day = .friday
                            }
                            store.toggleCheckIn(day: day)
                        },
                        streakText: vm.streakText
                    )

                    // 7) Recent Activity — from VM
                    recentActivitySection
                }
                .padding(20)
            }
            .navigationTitle("\(greeting), Kid!")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button { showSettings = true } label: {
                        Image(systemName: "gearshape.fill")
                    }
                }
            }
            .navigationDestination(item: $selectedStock) { stock in
                StockDetailView(stock: stock)
            }
            .sheet(isPresented: $showGrandpaNoteEditor) {
                grandpaNoteEditorSheet
            }
            .sheet(isPresented: $showExplainLikeGrandpa) {
                ExplainLikeGrandpaView(ticker: explainTicker) {
                    showExplainLikeGrandpa = false
                }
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

    private func contextMenuActions(for stockId: UUID) -> StockCardContextMenuActions {
        guard let stock = store.stocks.first(where: { $0.id == stockId }) else {
            return StockCardContextMenuActions(
                onOpenInFidelity: {},
                onLogTransaction: {},
                onViewDetails: {},
                onCopyTicker: {},
                onEditThesis: {},
                onEditTriggers: {},
                onAddEvent: {},
                onMoveToWatchlist: {}
            )
        }
        return StockCardContextMenuActions(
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
            onMoveToWatchlist: {
                store.updateStockPositionType(stock.id, .watchlist)
                toastMessage = "Moved to Watchlist"
            }
        )
    }

    private var triggersActiveSection: some View {
        Group {
            let hitTriggers = vm.triggerHits
            if hitTriggers.isEmpty {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Triggers Active")
                        .font(.headline)
                    Text(vm.triggerHitEmptyText)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                .padding(20)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(RoundedRectangle(cornerRadius: 20).fill(Color(.secondarySystemBackground)))
            } else {
                VStack(alignment: .leading, spacing: 12) {
                    Text("Triggers Active")
                        .font(.headline)
                    ForEach(hitTriggers) { hit in
                        HStack {
                            VStack(alignment: .leading, spacing: 4) {
                                Text("\(hit.ticker) · \(hit.reason)")
                                    .font(.subheadline)
                                Text("Buy \(formatCurrency(hit.amount))")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                            Button("Log Buy") {
                                addTransactionPreselectedStockId = hit.stockId
                                showAddTransaction = true
                            }
                            .buttonStyle(.borderedProminent)
                        }
                        .padding(12)
                        .background(RoundedRectangle(cornerRadius: 12).fill(GICATheme.greenGrowth.opacity(0.1)))
                    }
                }
                .padding(20)
                .background(RoundedRectangle(cornerRadius: 20).fill(Color(.secondarySystemBackground)))
            }
        }
    }

    private var recentActivitySection: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("Recent Activity")
                    .font(.headline)
                Spacer()
                Button("See all") {
                    selectedTab = 2
                }
                .font(.subheadline)
            }
            let items = vm.recentActivityItems
            if items.isEmpty {
                Text("No activity yet. Log your first buy.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .padding(.vertical, 8)
            } else {
                ForEach(items) { item in
                    HStack {
                        Text(item.ticker)
                            .font(.subheadline.weight(.medium))
                        Text(item.type.rawValue)
                            .font(.caption)
                            .foregroundStyle(item.type == .buy ? GICATheme.greenGrowth : .red)
                        Spacer()
                        Text(item.date, style: .date)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    .padding(8)
                    .background(RoundedRectangle(cornerRadius: 8).fill(Color(.tertiarySystemBackground)))
                }
            }
        }
        .padding(20)
        .background(RoundedRectangle(cornerRadius: 20).fill(Color(.secondarySystemBackground)))
    }

    private var buyLadderContent: some View {
        let buyItems = store.nextBuyLadderItems()
        let otherItems = store.actions.filter { $0.type != .buy }.sorted { $0.date < $1.date }
        let items = !buyItems.isEmpty ? buyItems : otherItems

        return Group {
            if items.isEmpty {
                Text("No buy actions or tasks. Add triggers in Stock Detail.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            } else {
                VStack(alignment: .leading, spacing: 8) {
                    ForEach(items) { action in
                        HStack(spacing: 10) {
                            Button {
                                store.toggleActionDone(action.id)
                            } label: {
                                Image(systemName: action.isDone ? "checkmark.circle.fill" : "circle")
                                    .foregroundStyle(action.isDone ? GICATheme.greenGrowth : .secondary)
                            }
                            .buttonStyle(.plain)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(action.title)
                                    .font(.subheadline)
                                    .strikethrough(action.isDone)
                                if !action.details.isEmpty {
                                    Text(action.details)
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                            }
                            Spacer(minLength: 0)
                        }
                    }
                }
            }
        }
    }

    private var grandpaNoteEditorSheet: some View {
        NavigationStack {
            TextField("Grandpa's note for this week...", text: $editedGrandpaNote, axis: .vertical)
                .lineLimit(4...8)
                .padding()
            .navigationTitle("Grandpa's Note")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { showGrandpaNoteEditor = false }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        store.updateGrandpaNote(editedGrandpaNote)
                        showGrandpaNoteEditor = false
                    }
                }
            }
        }
    }

    private func formatCurrency(_ d: Decimal) -> String {
        let n = NSDecimalNumber(decimal: d)
        let f = NumberFormatter()
        f.numberStyle = .currency
        f.maximumFractionDigits = 0
        return f.string(from: n) ?? ""
    }
}

extension Date {
    static func isDateInThisWeek(_ date: Date) -> Bool {
        Calendar.current.isDate(date, equalTo: Date(), toGranularity: .weekOfYear)
    }
}

#Preview {
    DashboardView(showSettings: .constant(false), selectedTab: .constant(0))
        .environmentObject(DataStore.shared)
}
