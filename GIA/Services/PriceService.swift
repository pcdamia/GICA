import Foundation
import Combine

/// Fetches and caches price data. Use Alpha Vantage or Finnhub in production.
/// Throttle requests and cache snapshots so the app works offline.
final class PriceService: ObservableObject {
    static let shared = PriceService()
    @Published var lastFetchDate: Date?

    private let store = DataStore.shared
    private var throttleInterval: TimeInterval = 300 // 5 min

    private init() {}

    /// Call when app becomes active or user pulls to refresh. Only fetches if throttle allows.
    func refreshIfNeeded(for stockIds: [UUID]) {
        guard lastFetchDate == nil || Date().timeIntervalSince(lastFetchDate!) > throttleInterval else { return }
        // TODO: Add API key to Settings; call Alpha Vantage or Finnhub
        // For v1, we rely on cached PriceSnapshots only
        lastFetchDate = Date()
    }

    /// Manual refresh: append a new snapshot (e.g. from API). Store persists it.
    func updateSnapshot(stockId: UUID, currentPrice: Decimal, prevClose: Decimal, dayChange: Decimal, dayChangePct: Decimal, week52High: Decimal, week52Low: Decimal) {
        let snapshot = PriceSnapshot(
            stockId: stockId,
            timestamp: Date(),
            currentPrice: currentPrice,
            prevClose: prevClose,
            dayChange: dayChange,
            dayChangePct: dayChangePct,
            week52High: week52High,
            week52Low: week52Low
        )
        store.addPriceSnapshot(snapshot)
    }
}
