// MARK: - Dashboard ViewModel
// Assembles component VMs from DataStore. Views render from these; no business logic in views.

import Foundation
import Combine

/// Screen-scoped ViewModel: builds all dashboard card VMs from the store.
struct DashboardViewModel {
    let store: DataStore

    // MARK: - Portfolio Command Card

    var portfolioCommand: PortfolioCommandVM {
        let totals = store.portfolioTotals()
        let checkInSummary = checkInSummaryText
        let lastDate = store.lastSnapshotTimestamp()
        let staleThreshold: TimeInterval = 24 * 3600
        let isStale = lastDate.map { Date().timeIntervalSince($0) > staleThreshold } ?? true
        return PortfolioCommandVM(
            totalValue: totals.value,
            totalInvested: totals.invested,
            totalPLValue: totals.pl,
            totalPLPct: totals.plPct,
            weekChangeValue: totals.weeklyChange,
            weekChangePct: nil,
            signalOfWeek: store.signalOfTheWeek(),
            checkInSummary: checkInSummary,
            lastSnapshotDate: lastDate,
            isStale: isStale
        )
    }

    private var checkInSummaryText: String? {
        let n = store.dashboardState.checkInsThisWeek
        if n > 0 { return "\(n)/3 check-ins completed" }
        return nil
    }

    // MARK: - Weekly Note

    var weeklyNote: WeeklyNoteVM {
        let f = DateFormatter()
        f.dateFormat = "MMM d"
        let weekLabel = "Week of \(f.string(from: Date()))"
        return WeeklyNoteVM(
            weekLabel: weekLabel,
            noteText: store.dashboardState.grandpaWeeklyNote,
            doChip: nil,
            dontChip: nil
        )
    }

    // MARK: - Holdings Carousel (MiniAssetCardVM[])

    var holdingsCards: [MiniAssetCardVM] {
        store.stocksForDashboard().map { stock in
            let holding = store.holding(for: stock.id)
            let snapshot = store.latestSnapshot(for: stock.id)
            let nextTriggerText = nextTriggerLine(for: stock)
            let pl: Decimal?
            if let h = holding, let s = snapshot, h.shares > 0 {
                pl = (s.currentPrice - h.avgCost) * h.shares
            } else { pl = nil }
            return MiniAssetCardVM(
                stockId: stock.id,
                ticker: stock.ticker,
                nameShort: stock.name,
                signal: stock.signal,
                category: stock.category,
                currentPrice: snapshot?.currentPrice,
                dayChangePct: snapshot.map { $0.dayChangePct },
                shares: holding?.shares ?? 0,
                profitLossValue: pl,
                nextTriggerText: nextTriggerText.isEmpty ? nil : nextTriggerText,
                isTriggerHit: store.triggerHitReason(for: stock.id) != nil,
                targetAmount: holding?.targetAmount
            )
        }
    }

    private func nextTriggerLine(for stock: Stock) -> String {
        let triggers = store.triggers(for: stock.id)
        guard let first = triggers.first else { return "" }
        let amountStr = formatCurrency(first.amount)
        switch first.ruleType {
        case .scheduledDCA: return "Next: \(amountStr) (scheduled)"
        case .redDayPercent: return "Next: \(amountStr) at \(first.value)% day"
        case .priceLevel: return "Next: Buy at \(formatCurrency(first.value))"
        case .percentFromHigh: return "Next: \(amountStr) at -\(first.value)% from high"
        }
    }

    // MARK: - Trigger Hit Stack

    var triggerHits: [TriggerHitVM] {
        store.triggersHitToday()
            .prefix(3)
            .enumerated()
            .map { index, pair in
                let (trigger, stock) = pair
                let priorityLabel = index == 0 ? "Top Trigger" : nil
                return TriggerHitVM(
                    triggerId: trigger.id,
                    stockId: stock.id,
                    ticker: stock.ticker,
                    reason: trigger.hitReason ?? "Trigger hit",
                    amount: trigger.amount,
                    priorityLabel: priorityLabel,
                    signal: stock.signal
                )
            }
    }

    var triggerHitEmptyText: String { "No triggers hit today. Stay patient." }

    // MARK: - Next Best Move

    var nextBestMove: NextBestMoveVM? {
        guard let move = store.nextBestMove() else { return nil }
        let action = move.action
        let primaryTitle: String
        if action != nil { primaryTitle = "Mark done" }
        else { primaryTitle = "View Ladder" }
        return NextBestMoveVM(
            title: "Next Best Move",
            recommendation: move.title,
            why: move.subtitle,
            primaryActionTitle: primaryTitle,
            secondaryActionTitle: "Open in Fidelity",
            contextStockId: action?.stockId,
            contextTicker: action.flatMap { a in store.stocks.first(where: { $0.id == a.stockId }).map { $0.ticker } },
            actionId: action?.id,
            isActionDone: action?.isDone ?? false
        )
    }

    // MARK: - Buy Ladder

    func buyLadderRows(limitTriggersPerStock: Int = 3) -> [BuyLadderRowVM] {
        let dashboardStocks = store.stocksForDashboard()
        return dashboardStocks.compactMap { stock in
            let triggers = store.triggers(for: stock.id)
            guard !triggers.isEmpty else { return nil }
            let lines = triggers.prefix(limitTriggersPerStock).map { t in
                TriggerLineVM(
                    triggerId: t.id,
                    label: triggerLabel(t, stock: stock),
                    amount: t.amount,
                    status: t.effectiveStatus,
                    reason: t.hitReason
                )
            }
            let overallStatus = triggers.first?.effectiveStatus
            return BuyLadderRowVM(
                stockId: stock.id,
                ticker: stock.ticker,
                nextTriggers: Array(lines),
                overallStatus: overallStatus
            )
        }
    }

    private func triggerLabel(_ t: BuyTrigger, stock: Stock) -> String {
        switch t.ruleType {
        case .redDayPercent: return "\(t.value)% day"
        case .percentFromHigh: return "-\(t.value)% from high"
        case .priceLevel: return "≤ \(formatCurrency(t.value))"
        case .scheduledDCA: return "Scheduled"
        }
    }

    // MARK: - Weekly Check-In

    var weeklyCheckInItems: [CheckInItemVM] {
        [
            CheckInItemVM(itemId: CheckInDayRef.stableId(.monday), label: "Monday: Plan", subtext: "2 min", isDone: store.isCheckInDone(.monday), checkInDay: .monday),
            CheckInItemVM(itemId: CheckInDayRef.stableId(.wednesday), label: "Wednesday: Midweek", subtext: "2 min", isDone: store.isCheckInDone(.wednesday), checkInDay: .wednesday),
            CheckInItemVM(itemId: CheckInDayRef.stableId(.friday), label: "Friday: Review", subtext: "2 min", isDone: store.isCheckInDone(.friday), checkInDay: .friday)
        ]
    }

    var streakText: String? {
        var parts: [String] = []
        if store.dashboardState.checkInsThisWeek > 0 {
            parts.append("\(store.dashboardState.checkInsThisWeek) check-ins this week")
        }
        if store.dashboardState.streakWeeksFollowingPlan > 0 {
            parts.append("\(store.dashboardState.streakWeeksFollowingPlan) weeks following your plan")
        }
        return parts.isEmpty ? nil : parts.joined(separator: " · ")
    }

    // MARK: - Recent Activity

    var recentActivityItems: [ActivityItemVM] {
        store.recentTransactions(limit: 3).map { t in
            let ticker = store.stocks.first(where: { $0.id == t.stockId })?.ticker ?? "—"
            return ActivityItemVM(
                transactionId: t.id,
                ticker: ticker,
                type: t.type,
                amount: t.totalValue,
                date: t.date
            )
        }
    }

    // MARK: - Helpers

    private func formatCurrency(_ d: Decimal) -> String {
        let n = NSDecimalNumber(decimal: d)
        let f = NumberFormatter()
        f.numberStyle = .currency
        f.maximumFractionDigits = 0
        return f.string(from: n) ?? "$0"
    }
}
