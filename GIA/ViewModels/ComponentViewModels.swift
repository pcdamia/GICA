// MARK: - UI Component View Models (Spec v1)
// Views render from these; parent ViewModel assembles from DataStore/AppStore.

import Foundation

// MARK: - Holdings Carousel

struct MiniAssetCardVM: Identifiable {
    var id: UUID { stockId }
    let stockId: UUID
    let ticker: String
    let nameShort: String
    let signal: Signal
    let category: StockCategory
    let currentPrice: Decimal?
    let dayChangePct: Decimal?
    let shares: Decimal
    let profitLossValue: Decimal?
    let nextTriggerText: String?
    let isTriggerHit: Bool
    /// For progress bar when using VM (target optional).
    let targetAmount: Decimal?
}

// MARK: - Trigger Hit Stack

struct TriggerHitVM: Identifiable {
    var id: UUID { triggerId }
    let triggerId: UUID
    let stockId: UUID
    let ticker: String
    let reason: String
    let amount: Decimal
    let priorityLabel: String?
    let signal: Signal
}

// MARK: - Buy Ladder

struct TriggerLineVM: Identifiable {
    var id: UUID { triggerId }
    let triggerId: UUID
    let label: String
    let amount: Decimal
    let status: TriggerStatus
    let reason: String?
}

struct BuyLadderRowVM: Identifiable {
    var id: UUID { stockId }
    let stockId: UUID
    let ticker: String
    let nextTriggers: [TriggerLineVM]
    let overallStatus: TriggerStatus?
}

// MARK: - Weekly Check-In

struct CheckInItemVM: Identifiable {
    var id: UUID { itemId }
    let itemId: UUID
    let label: String
    let subtext: String?
    let isDone: Bool
    /// For onToggleItem: map to DataStore.CheckInDay in the view.
    let checkInDay: CheckInDayRef
}

enum CheckInDayRef {
    case monday, wednesday, friday
    static func stableId(_ day: CheckInDayRef) -> UUID {
        switch day {
        case .monday: return UUID(uuidString: "10000000-0000-0000-0000-000000000001")!
        case .wednesday: return UUID(uuidString: "10000000-0000-0000-0000-000000000002")!
        case .friday: return UUID(uuidString: "10000000-0000-0000-0000-000000000003")!
        }
    }
}

// MARK: - Recent Activity

struct ActivityItemVM: Identifiable {
    var id: UUID { transactionId }
    let transactionId: UUID
    let ticker: String
    let type: TransactionType
    let amount: Decimal
    let date: Date
}

// MARK: - Events (Stock Detail)

struct EventVM: Identifiable {
    var id: UUID { eventId }
    let eventId: UUID
    let date: Date
    let eventType: EventType
    let headline: String
    let impact: EventImpact
}

// MARK: - Portfolio Command Card (input bag)

struct PortfolioCommandVM {
    let totalValue: Decimal
    let totalInvested: Decimal
    let totalPLValue: Decimal
    let totalPLPct: Double
    let weekChangeValue: Decimal?
    let weekChangePct: Double?
    let signalOfWeek: String
    let checkInSummary: String?
    /// For DoD: show when prices are old (e.g. last snapshot > 24h).
    let lastSnapshotDate: Date?
    let isStale: Bool
}

// MARK: - Weekly Note Card

struct WeeklyNoteVM {
    let weekLabel: String
    let noteText: String
    let doChip: String?
    let dontChip: String?
}

// MARK: - Next Best Move Card

struct NextBestMoveVM {
    let title: String
    let recommendation: String
    let why: String
    let primaryActionTitle: String
    let secondaryActionTitle: String?
    let contextStockId: UUID?
    let contextTicker: String?
    let actionId: UUID?  // for "Mark done"
    let isActionDone: Bool
}
