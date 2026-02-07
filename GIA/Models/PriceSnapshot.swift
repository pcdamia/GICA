import Foundation

struct PriceSnapshot: Identifiable, Codable {
    var id: UUID
    var stockId: UUID
    var timestamp: Date
    var currentPrice: Decimal
    var prevClose: Decimal
    var dayChange: Decimal
    var dayChangePct: Decimal
    var week52High: Decimal
    var week52Low: Decimal

    init(
        id: UUID = UUID(),
        stockId: UUID,
        timestamp: Date = Date(),
        currentPrice: Decimal,
        prevClose: Decimal,
        dayChange: Decimal,
        dayChangePct: Decimal,
        week52High: Decimal,
        week52Low: Decimal
    ) {
        self.id = id
        self.stockId = stockId
        self.timestamp = timestamp
        self.currentPrice = currentPrice
        self.prevClose = prevClose
        self.dayChange = dayChange
        self.dayChangePct = dayChangePct
        self.week52High = week52High
        self.week52Low = week52Low
    }
}
