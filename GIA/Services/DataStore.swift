import Foundation
import Combine

/// Persisted app state. Loads from disk on init; saves on changes.
/// Ensures dashboard and stock detail work offline when cached data exists.
final class DataStore: ObservableObject {
    static let shared = DataStore()

    @Published var stocks: [Stock] = []
    @Published var holdings: [Holding] = []
    @Published var priceSnapshots: [PriceSnapshot] = []
    @Published var theses: [Thesis] = []
    @Published var buyTriggers: [BuyTrigger] = []
    @Published var plans: [Plan] = []
    @Published var planPhases: [PlanPhase] = []
    @Published var planPhaseItems: [PlanPhaseItem] = []
    @Published var actions: [Action] = []
    @Published var events: [Event] = []
    @Published var transactions: [Transaction] = []
    @Published var dashboardState: DashboardState = .default

    private let fileManager = FileManager.default
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()
    private var saveWorkItem: DispatchWorkItem?

    private var documentsURL: URL {
        fileManager.urls(for: .documentDirectory, in: .userDomainMask)[0]
    }

    private init() {
        encoder.dateEncodingStrategy = .iso8601
        decoder.dateDecodingStrategy = .iso8601
        loadAll()
        if stocks.isEmpty {
            seedDefaultPortfolio()
        } else {
            evaluateTriggers()
        }
    }

    // MARK: - Accessors

    func holding(for stockId: UUID) -> Holding? {
        holdings.first { $0.stockId == stockId }
    }

    func latestSnapshot(for stockId: UUID) -> PriceSnapshot? {
        priceSnapshots
            .filter { $0.stockId == stockId }
            .sorted { $0.timestamp > $1.timestamp }
            .first
    }

    /// Most recent snapshot timestamp across all stocks (for stale indicator).
    func lastSnapshotTimestamp() -> Date? {
        priceSnapshots.map(\.timestamp).max()
    }

    func thesis(for stockId: UUID) -> Thesis? {
        theses.first { $0.stockId == stockId }
    }

    func triggers(for stockId: UUID) -> [BuyTrigger] {
        buyTriggers
            .filter { $0.stockId == stockId && $0.isActive }
            .sorted { $0.priority < $1.priority }
    }

    func events(for stockId: UUID) -> [Event] {
        self.events.filter { $0.stockId == stockId }
            .sorted { $0.date > $1.date }
    }

    func currentPlan() -> Plan? { plans.first }
    func phases(for planId: UUID) -> [PlanPhase] {
        planPhases.filter { $0.planId == planId }.sorted { $0.phaseNumber < $1.phaseNumber }
    }
    func phaseItems(for planPhaseId: UUID) -> [PlanPhaseItem] {
        planPhaseItems.filter { $0.planPhaseId == planPhaseId }
    }

    /// Next Buy Ladder: actions that are buy-related and not done
    func nextBuyLadderItems() -> [Action] {
        actions
            .filter { $0.type == .buy && !$0.isDone }
            .sorted { $0.date < $1.date }
    }

    /// First hit trigger reason for a stock (for card badge), if any.
    func triggerHitReason(for stockId: UUID) -> String? {
        buyTriggers.first { $0.stockId == stockId && $0.isActive && $0.effectiveStatus == .hit }?.hitReason
    }

    /// Triggers that are currently hit (condition met, cooldown passed). For dashboard "Triggers Active".
    func triggersHitToday() -> [(BuyTrigger, Stock)] {
        buyTriggers
            .filter { $0.isActive && $0.effectiveStatus == .hit }
            .compactMap { t in
                stocks.first(where: { $0.id == t.stockId }).map { (t, $0) }
            }
            .sorted { $0.0.priority < $1.0.priority }
    }

    /// Single "next best move": prefer hit triggers, then pending buy actions, then armed trigger recommendation
    func nextBestMove() -> (title: String, subtitle: String, action: Action?)? {
        let hitTriggers = triggersHitToday()
        if let (trigger, stock) = hitTriggers.first {
            let action = actions.first { $0.triggerId == trigger.id && !$0.isDone }
            let title = action?.title ?? "Buy \(formatCurrencyForMove(trigger.amount)) \(stock.ticker)"
            let subtitle = trigger.hitReason ?? "Trigger hit · log your buy"
            return (title, subtitle, action)
        }
        let buyItems = nextBuyLadderItems()
        if let first = buyItems.first, stocks.first(where: { $0.id == first.stockId }) != nil {
            return (first.title, "From your plan · tap to mark done", first)
        }
        guard let stock = stocks.first else {
            return ("Hold cash today", "Add stocks to get started", nil)
        }
        let triggers = self.triggers(for: stock.id)
        guard let t = triggers.first else {
            return ("Otherwise: hold cash", "No triggers set for \(stock.ticker)", nil)
        }
        let line: String
        switch t.ruleType {
        case .redDayPercent: line = "Buy \(formatCurrencyForMove(t.amount)) \(stock.ticker) if \(t.value)% red day"
        case .percentFromHigh: line = "Buy \(formatCurrencyForMove(t.amount)) \(stock.ticker) if -\(t.value)% from high"
        case .priceLevel: line = "Buy \(formatCurrencyForMove(t.amount)) \(stock.ticker) at \(formatCurrencyForMove(t.value))"
        case .scheduledDCA: line = "Buy \(formatCurrencyForMove(t.amount)) \(stock.ticker) (scheduled)"
        }
        return (line, "Otherwise: hold cash", nil)
    }

    /// Evaluate all active triggers against latest snapshots; set status to .hit and create Action when condition met (with cooldown).
    func evaluateTriggers() {
        let now = Date()
        let cal = Calendar.current
        for i in buyTriggers.indices where buyTriggers[i].isActive {
            let t = buyTriggers[i]
            guard let stock = stocks.first(where: { $0.id == t.stockId }) else { continue }
            let snapshot = latestSnapshot(for: t.stockId)
            buyTriggers[i].lastEvaluatedAt = now
            let (hit, reason) = evaluateTrigger(t, stock: stock, snapshot: snapshot, calendar: cal)
            if hit {
                let cooldown = t.effectiveCooldownDays
                if let lastHit = t.lastHitAt, cal.dateComponents([.day], from: lastHit, to: now).day ?? 0 < cooldown {
                    continue
                }
                buyTriggers[i].status = .hit
                buyTriggers[i].lastHitAt = nil
                buyTriggers[i].hitReason = reason
                let existing = actions.contains { $0.triggerId == t.id && !$0.isDone }
                if !existing {
                    let action = Action(
                        date: now,
                        stockId: t.stockId,
                        triggerId: t.id,
                        type: .buy,
                        title: "Trigger hit: Buy \(formatCurrencyForMove(t.amount)) of \(stock.ticker)",
                        details: reason
                    )
                    addOrUpdateAction(action)
                }
            } else {
                if buyTriggers[i].effectiveStatus == .hit {
                    buyTriggers[i].status = .armed
                    buyTriggers[i].hitReason = nil
                }
            }
        }
        scheduleSave()
    }

    private func evaluateTrigger(_ t: BuyTrigger, stock: Stock, snapshot: PriceSnapshot?, calendar: Calendar) -> (Bool, String) {
        guard let snap = snapshot else { return (false, "") }
        let price = NSDecimalNumber(decimal: snap.currentPrice).doubleValue
        let dayPct = NSDecimalNumber(decimal: snap.dayChangePct).doubleValue
        let value = NSDecimalNumber(decimal: t.value).doubleValue
        let week52High = NSDecimalNumber(decimal: snap.week52High).doubleValue
        switch t.ruleType {
        case .redDayPercent:
            if dayPct <= value {
                return (true, "\(stock.ticker) down \(String(format: "%.1f", dayPct))% today (red day rule)")
            }
        case .percentFromHigh:
            if week52High > 0 {
                let drawdownPct = (week52High - price) / week52High * 100
                if drawdownPct >= value {
                    return (true, "\(stock.ticker) down \(String(format: "%.1f", drawdownPct))% from 52w high")
                }
            }
        case .priceLevel:
            if price <= value {
                return (true, "\(stock.ticker) at or below \(formatCurrencyForMove(Decimal(value)))")
            }
        case .scheduledDCA:
            let weekday = calendar.component(.weekday, from: Date())
            if weekday == 2 {
                return (true, "Monday DCA day")
            }
        }
        return (false, "")
    }

    private func formatCurrencyForMove(_ d: Decimal) -> String {
        let n = NSDecimalNumber(decimal: d)
        let f = NumberFormatter()
        f.numberStyle = .currency
        f.maximumFractionDigits = 0
        return f.string(from: n) ?? "$0"
    }

    /// Portfolio totals for command card
    func portfolioTotals() -> (invested: Decimal, value: Decimal, pl: Decimal, plPct: Double, weeklyChange: Decimal?) {
        var invested: Decimal = 0, value: Decimal = 0
        for holding in holdings {
            guard let snap = latestSnapshot(for: holding.stockId) else { continue }
            invested += holding.investedTotal
            value += holding.shares * snap.currentPrice
        }
        let pl = value - invested
        let plPct = invested > 0 ? NSDecimalNumber(decimal: (pl / invested) * 100).doubleValue : 0
        return (invested, value, pl, plPct, nil)
    }

    /// "Signal of the week" badge: BUY THE DIP if any Buy Zone, else HOLD & BUILD
    func signalOfTheWeek() -> String {
        if stocks.contains(where: { $0.signal == .buyZone }) { return "BUY THE DIP WEEK" }
        return "HOLD & BUILD"
    }

    func updateGrandpaNote(_ note: String) {
        dashboardState.grandpaWeeklyNote = note
        dashboardState.grandpaNoteWeekStart = Calendar.current.startOfDay(for: Date())
        scheduleSave()
    }

    func updateBrokerPreference(_ preference: BrokerLinkPreference) {
        dashboardState.brokerLinkPreference = preference
        scheduleSave()
    }

    func updateWebQuoteProvider(_ provider: WebQuoteProvider) {
        dashboardState.webQuoteProvider = provider
        scheduleSave()
    }

    func toggleCheckIn(day: CheckInDay) {
        let cal = Calendar.current
        let now = Date()
        let weekStart = cal.date(from: cal.dateComponents([.yearForWeekOfYear, .weekOfYear], from: now))!
        if dashboardState.checkInWeekStart != weekStart {
            dashboardState.checkInMondayDone = false
            dashboardState.checkInWednesdayDone = false
            dashboardState.checkInFridayDone = false
            dashboardState.checkInWeekStart = weekStart
            dashboardState.checkInsThisWeek = 0
        }
        var didMarkDone = false
        switch day {
        case .monday:
            dashboardState.checkInMondayDone.toggle()
            didMarkDone = dashboardState.checkInMondayDone
        case .wednesday:
            dashboardState.checkInWednesdayDone.toggle()
            didMarkDone = dashboardState.checkInWednesdayDone
        case .friday:
            dashboardState.checkInFridayDone.toggle()
            didMarkDone = dashboardState.checkInFridayDone
        }
        if didMarkDone { dashboardState.checkInsThisWeek = min(3, dashboardState.checkInsThisWeek + 1) }
        dashboardState.lastCheckInDate = now
        scheduleSave()
    }

    func isCheckInDone(_ day: CheckInDay) -> Bool {
        switch day {
        case .monday: return dashboardState.checkInMondayDone
        case .wednesday: return dashboardState.checkInWednesdayDone
        case .friday: return dashboardState.checkInFridayDone
        }
    }

    enum CheckInDay { case monday, wednesday, friday }

    /// Portfolio performance for mini-chart: sum of (current value - cost) / cost across holdings
    func portfolioPerformanceSeries() -> [(Date, Double)] {
        var points: [(Date, Double)] = []
        let calendar = Calendar.current
        for snapshot in priceSnapshots.sorted(by: { $0.timestamp < $1.timestamp }) {
            let holding = holdings.first { $0.stockId == snapshot.stockId }
            let cost = (holding?.avgCost).map { NSDecimalNumber(decimal: $0).doubleValue } ?? 0
            let price = NSDecimalNumber(decimal: snapshot.currentPrice).doubleValue
            let pct = cost > 0 ? ((price - cost) / cost) * 100 : 0
            points.append((snapshot.timestamp, pct))
        }
        // Dedupe by day and average for a simple series
        var byDay: [Date: [Double]] = [:]
        for (date, pct) in points {
            let start = calendar.startOfDay(for: date)
            byDay[start, default: []].append(pct)
        }
        return byDay.sorted { $0.key < $1.key }.map { ($0.key, $0.value.reduce(0, +) / Double(max(1, $0.value.count))) }
    }

    // MARK: - Mutations

    func addOrUpdateStock(_ stock: Stock) {
        if let i = stocks.firstIndex(where: { $0.id == stock.id }) {
            stocks[i] = stock
        } else {
            stocks.append(stock)
        }
        scheduleSave()
    }

    /// Stocks to show in dashboard carousel (exclude watchlist).
    func stocksForDashboard() -> [Stock] {
        stocks.filter { $0.positionType != .watchlist }
    }

    /// Stocks to show on Watchlist tab (positionType == .watchlist). Sorted: trigger hit today, armed soon, then alphabetical.
    func stocksForWatchlist() -> [Stock] {
        let list = stocks.filter { $0.positionType == .watchlist }
        return list.sorted { a, b in
            let aHit = buyTriggers.contains { $0.stockId == a.id && $0.isActive && $0.effectiveStatus == .hit }
            let bHit = buyTriggers.contains { $0.stockId == b.id && $0.isActive && $0.effectiveStatus == .hit }
            if aHit != bHit { return aHit }
            let aArmed = buyTriggers.contains { $0.stockId == a.id && $0.isActive && $0.effectiveStatus == .armed }
            let bArmed = buyTriggers.contains { $0.stockId == b.id && $0.isActive && $0.effectiveStatus == .armed }
            if aArmed != bArmed { return aArmed }
            return a.ticker.localizedCaseInsensitiveCompare(b.ticker) == .orderedAscending
        }
    }

    func updateStockPositionType(_ stockId: UUID, _ positionType: PositionType) {
        guard let i = stocks.firstIndex(where: { $0.id == stockId }) else { return }
        stocks[i].positionType = positionType
        scheduleSave()
    }

    func addOrUpdateHolding(_ holding: Holding) {
        if let i = holdings.firstIndex(where: { $0.id == holding.id }) {
            holdings[i] = holding
        } else {
            holdings.append(holding)
        }
        scheduleSave()
    }

    func addPriceSnapshot(_ snapshot: PriceSnapshot) {
        priceSnapshots.append(snapshot)
        evaluateTriggers()
        scheduleSave()
    }

    func addOrUpdateThesis(_ thesis: Thesis) {
        if let i = theses.firstIndex(where: { $0.stockId == thesis.stockId }) {
            theses[i] = thesis
        } else {
            theses.append(thesis)
        }
        scheduleSave()
    }

    func addOrUpdateBuyTrigger(_ trigger: BuyTrigger) {
        if let i = buyTriggers.firstIndex(where: { $0.id == trigger.id }) {
            buyTriggers[i] = trigger
        } else {
            buyTriggers.append(trigger)
        }
        scheduleSave()
    }

    func addOrUpdateAction(_ action: Action) {
        if let i = actions.firstIndex(where: { $0.id == action.id }) {
            actions[i] = action
        } else {
            actions.append(action)
        }
        scheduleSave()
    }

    func toggleActionDone(_ actionId: UUID) {
        guard let i = actions.firstIndex(where: { $0.id == actionId }) else { return }
        actions[i].isDone.toggle()
        actions[i].doneAt = actions[i].isDone ? Date() : nil
        if let triggerId = actions[i].triggerId, actions[i].isDone {
            markTriggerHitDone(triggerId: triggerId)
        }
        scheduleSave()
    }

    // MARK: - Transactions (Activity)

    func recentTransactions(limit: Int = 3) -> [Transaction] {
        transactions.sorted { $0.date > $1.date }.prefix(limit).map { $0 }
    }

    func allTransactions() -> [Transaction] {
        transactions.sorted { $0.date > $1.date }
    }

    func transactions(for stockId: UUID) -> [Transaction] {
        transactions.filter { $0.stockId == stockId }.sorted { $0.date > $1.date }
    }

    /// Add transaction and update holding (weighted avg cost on buy, reduce shares on sell).
    /// Rejects sell when shares > current holding (DoD: cannot sell more than you own).
    func addTransaction(_ t: Transaction) {
        if t.type == .sell {
            guard let h = holding(for: t.stockId), t.shares <= h.shares else { return }
        }
        transactions.append(t)
        applyTransactionToHolding(t)
        // If this buy matches a trigger-driven action, mark that action done
        if t.type == .buy {
            markMatchingTriggerActionDone(stockId: t.stockId)
        }
        evaluateTriggers() // re-evaluate after new data
        scheduleSave()
    }

    func deleteTransaction(_ t: Transaction) {
        transactions.removeAll { $0.id == t.id }
        recalcHoldingFromTransactions(stockId: t.stockId)
        scheduleSave()
    }

    private func applyTransactionToHolding(_ t: Transaction) {
        let now = Date()
        if var h = holding(for: t.stockId) {
            if t.type == .buy {
                let oldShares = h.shares
                let oldCost = h.avgCost
                let newShares = oldShares + t.shares
                let newAvgCost: Decimal
                if newShares <= 0 {
                    newAvgCost = 0
                } else {
                    newAvgCost = ((oldShares * oldCost) + (t.shares * t.pricePerShare) + t.fees) / newShares
                }
                h.shares = newShares
                h.avgCost = newAvgCost
                h.updatedAt = now
                addOrUpdateHolding(h)
            } else {
                var newShares = h.shares - t.shares
                if newShares < 0 { newShares = 0 }
                h.shares = newShares
                if newShares == 0 { h.avgCost = 0 }
                h.updatedAt = now
                addOrUpdateHolding(h)
            }
        } else {
            if t.type == .buy {
                let h = Holding(
                    stockId: t.stockId,
                    shares: t.shares,
                    avgCost: t.pricePerShare + (t.fees / t.shares),
                    createdAt: now,
                    updatedAt: now
                )
                addOrUpdateHolding(h)
            }
        }
    }

    /// Recompute holding from all transactions for this stock (used after delete).
    private func recalcHoldingFromTransactions(stockId: UUID) {
        let buys = transactions.filter { $0.stockId == stockId && $0.type == .buy }
        let sells = transactions.filter { $0.stockId == stockId && $0.type == .sell }
        var shares: Decimal = 0
        var costBasis: Decimal = 0
        for t in buys.sorted(by: { $0.date < $1.date }) {
            let addShares = t.shares
            let addCost = (t.shares * t.pricePerShare + t.fees)
            shares += addShares
            costBasis += addCost
        }
        for t in sells.sorted(by: { $0.date < $1.date }) {
            shares -= t.shares
            if shares < 0 { shares = 0 }
        }
        let avgCost = shares > 0 ? costBasis / shares : 0
        let existing = holdings.first { $0.stockId == stockId }
        holdings.removeAll { $0.stockId == stockId }
        let h = Holding(
            stockId: stockId,
            shares: shares,
            avgCost: avgCost,
            targetAmount: existing?.targetAmount,
            createdAt: existing?.createdAt ?? Date(),
            updatedAt: Date()
        )
        holdings.append(h)
    }

    private func markMatchingTriggerActionDone(stockId: UUID) {
        for i in actions.indices where actions[i].stockId == stockId && actions[i].type == .buy && !actions[i].isDone && actions[i].triggerId != nil {
            actions[i].isDone = true
            actions[i].doneAt = Date()
            if let tid = actions[i].triggerId { markTriggerHitDone(triggerId: tid) }
            break
        }
    }

    private func markTriggerHitDone(triggerId: UUID) {
        guard let i = buyTriggers.firstIndex(where: { $0.id == triggerId }) else { return }
        buyTriggers[i].lastHitAt = Date()
        buyTriggers[i].status = .armed
        buyTriggers[i].hitReason = nil
    }

    func addOrUpdateEvent(_ event: Event) {
        if let i = events.firstIndex(where: { $0.id == event.id }) {
            events[i] = event
        } else {
            events.append(event)
        }
        scheduleSave()
    }

    func deleteEvent(_ event: Event) {
        events.removeAll { $0.id == event.id }
        scheduleSave()
    }

    func updatePlanPhaseComplete(_ phaseId: UUID, isComplete: Bool) {
        guard let i = planPhases.firstIndex(where: { $0.id == phaseId }) else { return }
        planPhases[i].isComplete = isComplete
        planPhases[i].completedAt = isComplete ? Date() : nil
        scheduleSave()
    }

    func updatePlanPhase(_ phase: PlanPhase) {
        if let i = planPhases.firstIndex(where: { $0.id == phase.id }) {
            planPhases[i] = phase
        }
        scheduleSave()
    }

    func updatePlan(_ plan: Plan) {
        if let i = plans.firstIndex(where: { $0.id == plan.id }) {
            plans[i] = plan
        }
        scheduleSave()
    }

    // MARK: - Persistence

    private func scheduleSave() {
        saveWorkItem?.cancel()
        saveWorkItem = DispatchWorkItem { [weak self] in
            self?.saveAll()
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5, execute: saveWorkItem!)
    }

    private func loadAll() {
        for key in StorageKey.allCases {
            load(key)
        }
    }

    private enum StorageKey: String, CaseIterable {
        case stocks, holdings, priceSnapshots, theses, buyTriggers
        case plans, planPhases, planPhaseItems, actions, events
        case transactions, dashboardState
    }

    private func load(_ key: StorageKey) {
        let url = documentsURL.appendingPathComponent("\(key.rawValue).json")
        guard fileManager.fileExists(atPath: url.path),
              let data = try? Data(contentsOf: url) else { return }
        do {
            switch key {
            case .stocks: stocks = try decoder.decode([Stock].self, from: data)
            case .holdings: holdings = try decoder.decode([Holding].self, from: data)
            case .priceSnapshots: priceSnapshots = try decoder.decode([PriceSnapshot].self, from: data)
            case .theses: theses = try decoder.decode([Thesis].self, from: data)
            case .buyTriggers: buyTriggers = try decoder.decode([BuyTrigger].self, from: data)
            case .plans: plans = try decoder.decode([Plan].self, from: data)
            case .planPhases: planPhases = try decoder.decode([PlanPhase].self, from: data)
            case .planPhaseItems: planPhaseItems = try decoder.decode([PlanPhaseItem].self, from: data)
            case .actions: actions = try decoder.decode([Action].self, from: data)
            case .events: events = try decoder.decode([Event].self, from: data)
            case .transactions: transactions = (try? decoder.decode([Transaction].self, from: data)) ?? []
            case .dashboardState: dashboardState = (try? decoder.decode(DashboardState.self, from: data)) ?? .default
            }
        } catch { /* leave default */ }
    }

    private func saveAll() {
        save(.stocks, data: try? encoder.encode(stocks))
        save(.holdings, data: try? encoder.encode(holdings))
        save(.priceSnapshots, data: try? encoder.encode(priceSnapshots))
        save(.theses, data: try? encoder.encode(theses))
        save(.buyTriggers, data: try? encoder.encode(buyTriggers))
        save(.plans, data: try? encoder.encode(plans))
        save(.planPhases, data: try? encoder.encode(planPhases))
        save(.planPhaseItems, data: try? encoder.encode(planPhaseItems))
        save(.actions, data: try? encoder.encode(actions))
        save(.events, data: try? encoder.encode(events))
        save(.transactions, data: try? encoder.encode(transactions))
        save(.dashboardState, data: try? encoder.encode(dashboardState))
    }

    private func save(_ key: StorageKey, data: Data?) {
        guard let data = data else { return }
        let url = documentsURL.appendingPathComponent("\(key.rawValue).json")
        try? data.write(to: url)
    }

    // MARK: - Seed (VOO, QQQ, IONQ, EQIX) — 2 Index + 2 Tech Base

    private func seedDefaultPortfolio() {
        let now = Date()

        // 1) Stocks (Assets)
        let voo = Stock(
            ticker: "VOO",
            name: "Vanguard S&P 500 ETF",
            assetType: .etf,
            category: .index,
            signal: .hold,
            trend: .up,
            riskLabel: .core,
            positionType: .coreHold,
            colorTag: "orange"
        )
        let qqq = Stock(
            ticker: "QQQ",
            name: "Invesco QQQ Trust",
            assetType: .etf,
            category: .index,
            signal: .hold,
            trend: .up,
            riskLabel: .core,
            positionType: .coreHold,
            colorTag: "yellow"
        )
        let ionq = Stock(
            ticker: "IONQ",
            name: "IonQ, Inc.",
            assetType: .stock,
            category: .tech,
            signal: .wait,
            trend: nil,
            riskLabel: .speculative,
            positionType: .futureBet,
            colorTag: "blue"
        )
        let eqix = Stock(
            ticker: "EQIX",
            name: "Equinix, Inc.",
            assetType: .reit,
            category: .infra,
            signal: .hold,
            trend: nil,
            riskLabel: .growth,
            positionType: .coreHold,
            colorTag: "green"
        )
        stocks = [voo, qqq, ionq, eqix]

        let vooId = voo.id
        let qqqId = qqq.id
        let ionqId = ionq.id
        let eqixId = eqix.id

        // 2) Holdings — placeholders (user can edit)
        holdings = [
            Holding(stockId: vooId, shares: 0, avgCost: 0, targetAmount: 1000, createdAt: now, updatedAt: now),
            Holding(stockId: qqqId, shares: 0, avgCost: 0, targetAmount: 1000, createdAt: now, updatedAt: now),
            Holding(stockId: ionqId, shares: 0, avgCost: 0, targetAmount: 200, createdAt: now, updatedAt: now),
            Holding(stockId: eqixId, shares: 0, avgCost: 0, targetAmount: 500, createdAt: now, updatedAt: now),
        ]

        // Placeholder price snapshots so UI has something to show (user can refresh from API later)
        priceSnapshots = [
            PriceSnapshot(stockId: vooId, currentPrice: 400, prevClose: 398, dayChange: 2, dayChangePct: 0.5, week52High: 420, week52Low: 350),
            PriceSnapshot(stockId: qqqId, currentPrice: 380, prevClose: 378, dayChange: 2, dayChangePct: 0.53, week52High: 400, week52Low: 320),
            PriceSnapshot(stockId: ionqId, currentPrice: 8, prevClose: 8, dayChange: 0, dayChangePct: 0, week52High: 25, week52Low: 5),
            PriceSnapshot(stockId: eqixId, currentPrice: 210, prevClose: 208, dayChange: 2, dayChangePct: 0.96, week52High: 220, week52Low: 170),
        ]

        // 3) Theses (short + key risks)
        theses = [
            Thesis(
                stockId: vooId,
                thesisShort: "Foundation holding for long-term compounding. Own the US large-cap market with low friction.",
                keyRisks: "Market-wide drawdowns; psychological risk of stopping contributions during volatility.",
                updatedAt: now
            ),
            Thesis(
                stockId: qqqId,
                thesisShort: "Growth engine with high-quality tech exposure. Higher volatility than VOO but stronger long-term growth potential.",
                keyRisks: "Tech concentration risk; sharper drawdowns in rate shocks.",
                updatedAt: now
            ),
            Thesis(
                stockId: ionqId,
                thesisShort: "Speculative bet on quantum computing maturation. Small position sized with discipline; add only on planned pullbacks.",
                keyRisks: "Not yet mature industry; dilution risk; hype cycles; earnings volatility.",
                updatedAt: now
            ),
            Thesis(
                stockId: eqixId,
                thesisShort: "Digital infrastructure 'utility' for cloud/AI/enterprise connectivity. More stable than speculative tech, still growth-aligned.",
                keyRisks: "Rate sensitivity; capex cycles; macro slowdowns reducing enterprise demand.",
                updatedAt: now
            ),
        ]

        // 4) Buy Triggers (ladder + rule-based)
        buyTriggers = [
            // VOO
            BuyTrigger(stockId: vooId, ruleType: .redDayPercent, value: -1.0, amount: 100, priority: 1, notes: "Buy $100 when VOO is down ≥1% on the day."),
            BuyTrigger(stockId: vooId, ruleType: .percentFromHigh, value: 2.0, amount: 100, priority: 2, notes: "Add $100 if VOO falls 2% from recent high."),
            BuyTrigger(stockId: vooId, ruleType: .percentFromHigh, value: 4.0, amount: 100, priority: 3, notes: "Add $100 if VOO falls 4% from recent high."),
            // QQQ
            BuyTrigger(stockId: qqqId, ruleType: .redDayPercent, value: -1.5, amount: 100, priority: 1, notes: "Buy $100 when QQQ is down ≥1.5% on the day."),
            BuyTrigger(stockId: qqqId, ruleType: .percentFromHigh, value: 3.0, amount: 100, priority: 2, notes: "Add $100 if QQQ falls 3% from recent high."),
            BuyTrigger(stockId: qqqId, ruleType: .percentFromHigh, value: 6.0, amount: 100, priority: 3, notes: "Add $100 if QQQ falls 6% from recent high."),
            // IONQ (speculative discipline)
            BuyTrigger(stockId: ionqId, ruleType: .priceLevel, value: 5.0, amount: 50, priority: 1, notes: "Add small ($50) only at preplanned price level."),
            BuyTrigger(stockId: ionqId, ruleType: .percentFromHigh, value: 10.0, amount: 50, priority: 2, notes: "Add $50 if down 10%+ from recent high AND thesis unchanged."),
            BuyTrigger(stockId: ionqId, ruleType: .percentFromHigh, value: 20.0, amount: 75, priority: 3, notes: "Add $75 if down 20%+ from high (fear zone) and thesis intact."),
            // EQIX
            BuyTrigger(stockId: eqixId, ruleType: .redDayPercent, value: -2.0, amount: 75, priority: 1, notes: "Add $75 on a strong down day."),
            BuyTrigger(stockId: eqixId, ruleType: .percentFromHigh, value: 5.0, amount: 100, priority: 2, notes: "Add $100 if EQIX pulls back 5% from recent high."),
        ]

        // 5) Plan: "2 Index + 2 Tech Base" with 4 phases
        let plan = Plan(
            name: "2 Index + 2 Tech Base",
            startDate: now,
            notes: "Slow, layered buys. No chasing. Follow triggers."
        )
        plans = [plan]

        let p1 = PlanPhase(
            planId: plan.id,
            phaseNumber: 1,
            title: "Phase 1: Establish Base",
            description: "Start positions with small buys. Focus on process, not perfection.",
            successCriteria: "Make first layered purchases • Set triggers for each asset • Write thesis for each holding • No impulse buys for 2 weeks",
            isComplete: false
        )
        let p2 = PlanPhase(
            planId: plan.id,
            phaseNumber: 2,
            title: "Phase 2: Weekly Build",
            description: "Add weekly or on red days using ladder rules.",
            successCriteria: "Contribute 2 out of 3 weeks • Follow trigger ladder at least once • Update thesis/risk notes once",
            isComplete: false
        )
        let p3 = PlanPhase(
            planId: plan.id,
            phaseNumber: 3,
            title: "Phase 3: Balance + Expand Carefully",
            description: "Add 1 new watchlist idea only after process is stable.",
            successCriteria: "Portfolio labeled Core/Growth/Speculative • Speculative ≤ 20–30% of contributions • Add one new watchlist ticker with thesis",
            isComplete: false
        )
        let p4 = PlanPhase(
            planId: plan.id,
            phaseNumber: 4,
            title: "Phase 4: Review + Optimize",
            description: "Quarterly-style review of holdings, thesis, and triggers.",
            successCriteria: "Review performance and adherence • Adjust triggers based on behavior • Refine thesis and risk notes",
            isComplete: false
        )
        planPhases = [p1, p2, p3, p4]

        planPhaseItems = [
            // Phase 1
            PlanPhaseItem(planPhaseId: p1.id, stockId: vooId, actionType: .buy, notes: "Start $100–$200, then follow triggers."),
            PlanPhaseItem(planPhaseId: p1.id, stockId: qqqId, actionType: .buy, notes: "Start $100–$150, then follow triggers."),
            PlanPhaseItem(planPhaseId: p1.id, stockId: eqixId, actionType: .buy, notes: "Starter buy + trigger ladder."),
            PlanPhaseItem(planPhaseId: p1.id, stockId: ionqId, actionType: .hold, notes: "Add only on pullbacks via triggers."),
            // Phase 2
            PlanPhaseItem(planPhaseId: p2.id, stockId: vooId, actionType: .buy, notes: "Primary contributions."),
            PlanPhaseItem(planPhaseId: p2.id, stockId: qqqId, actionType: .buy, notes: "Secondary contributions."),
            PlanPhaseItem(planPhaseId: p2.id, stockId: eqixId, actionType: .hold, notes: "Hold/Buy on trigger."),
            PlanPhaseItem(planPhaseId: p2.id, stockId: ionqId, actionType: .hold, notes: "Wait or small add only."),
            // Phase 3
            PlanPhaseItem(planPhaseId: p3.id, stockId: vooId, actionType: .buy, notes: "Continue buy ladder."),
            PlanPhaseItem(planPhaseId: p3.id, stockId: qqqId, actionType: .buy, notes: "Continue buy ladder."),
            PlanPhaseItem(planPhaseId: p3.id, stockId: eqixId, actionType: .buy, notes: "Continue."),
            PlanPhaseItem(planPhaseId: p3.id, stockId: ionqId, actionType: .hold, notes: "Maintain discipline."),
            // Phase 4
            PlanPhaseItem(planPhaseId: p4.id, stockId: vooId, actionType: .hold, notes: "Review; continue buy ladder as appropriate."),
            PlanPhaseItem(planPhaseId: p4.id, stockId: qqqId, actionType: .hold, notes: "Review; continue buy ladder as appropriate."),
            PlanPhaseItem(planPhaseId: p4.id, stockId: eqixId, actionType: .hold, notes: "Review and optimize."),
            PlanPhaseItem(planPhaseId: p4.id, stockId: ionqId, actionType: .hold, notes: "Review thesis and triggers."),
        ]

        // 6) Actions (dashboard "Today's Actions" examples)
        actions = [
            Action(date: now, stockId: nil, type: .research, title: "Review triggers for VOO/QQQ", details: "Check if today is a red day that triggers buys.", isDone: false),
            Action(date: now, stockId: ionqId, type: .research, title: "Update thesis for IONQ", details: "Confirm why you own it; list top 3 risks.", isDone: false),
            Action(date: now, stockId: eqixId, type: .reviewEarnings, title: "Add EQIX event: next earnings date", details: "Record next earnings date and set reminder behavior (manual in v1).", isDone: false),
            Action(date: now, stockId: nil, type: .journal, title: "End-of-week review (Friday)", details: "What did you buy? Did you follow triggers? Any impulse?", isDone: false),
        ]

        // 7) Events (starter templates — Earnings TBD, optional Dividend TBD)
        let tbdDate = now
        events = [
            Event(stockId: vooId, eventType: .earnings, date: tbdDate, headline: "Next earnings: TBD", impact: .neutral, notes: "Fill in date when known; after earnings, note price reaction."),
            Event(stockId: vooId, eventType: .dividend, date: tbdDate, headline: "Dividend schedule: TBD", impact: .neutral, notes: "Optional for v1; add later."),
            Event(stockId: qqqId, eventType: .earnings, date: tbdDate, headline: "Next earnings: TBD", impact: .neutral, notes: "Fill in date when known; after earnings, note price reaction."),
            Event(stockId: qqqId, eventType: .dividend, date: tbdDate, headline: "Dividend schedule: TBD", impact: .neutral, notes: "Optional for v1; add later."),
            Event(stockId: ionqId, eventType: .earnings, date: tbdDate, headline: "Next earnings: TBD", impact: .neutral, notes: "Fill in date when known; after earnings, note price reaction."),
            Event(stockId: eqixId, eventType: .earnings, date: tbdDate, headline: "Next earnings: TBD", impact: .neutral, notes: "Fill in date when known; after earnings, note price reaction."),
            Event(stockId: eqixId, eventType: .dividend, date: tbdDate, headline: "Dividend schedule: TBD", impact: .neutral, notes: "Optional for v1; add later."),
        ]

        saveAll()
    }
}
