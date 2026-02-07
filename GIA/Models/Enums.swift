// MARK: - Enums for Grandpa Investor Companion App

import Foundation

enum AssetType: String, Codable, CaseIterable {
    case stock = "Stock"
    case etf = "ETF"
    case reit = "REIT"
}

enum StockCategory: String, Codable, CaseIterable {
    case index = "Index"
    case tech = "Tech"
    case infra = "Infrastructure"
    case other = "Other"
}

enum Signal: String, Codable, CaseIterable {
    case buyZone = "Buy Zone"
    case hold = "Hold"
    case wait = "Wait"
    case trim = "Trim"
    case avoid = "Avoid"
}

enum Trend: String, Codable, CaseIterable {
    case up = "Up"
    case down = "Down"
    case range = "Range"
}

enum RiskLabel: String, Codable, CaseIterable {
    case core = "Core"
    case growth = "Growth"
    case speculative = "Speculative"
}

enum PositionType: String, Codable, CaseIterable {
    case coreHold = "Core Hold"
    case futureBet = "Future Bet"
    case watchlist = "Watchlist"
}

enum BuyTriggerRuleType: String, Codable, CaseIterable {
    case percentFromHigh = "percentFromHigh"
    case redDayPercent = "redDayPercent"
    case priceLevel = "priceLevel"
    case scheduledDCA = "scheduledDCA"
}

enum TransactionType: String, Codable, CaseIterable {
    case buy = "Buy"
    case sell = "Sell"
}

enum TriggerStatus: String, Codable, CaseIterable {
    case inactive = "inactive"
    case armed = "armed"
    case hit = "hit"
}

enum PlanPhaseActionType: String, Codable, CaseIterable {
    case buy = "Buy"
    case hold = "Hold"
    case research = "Research"
    case avoid = "Avoid"
}

enum ActionType: String, Codable, CaseIterable {
    case buy = "Buy"
    case research = "Research"
    case reviewEarnings = "Review Earnings"
    case journal = "Journal"
    case addToWatchlist = "Add to Watchlist"
}

enum EventType: String, Codable, CaseIterable {
    case earnings = "Earnings"
    case dividend = "Dividend"
    case guidance = "Guidance"
    case upgrade = "Upgrade"
    case downgrade = "Downgrade"
    case contract = "Contract"
    case productLaunch = "Product Launch"
    case macro = "Macro"
}

enum EventImpact: String, Codable, CaseIterable {
    case bullish = "Bullish"
    case bearish = "Bearish"
    case neutral = "Neutral"
}
