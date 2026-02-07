import Foundation

struct Holding: Identifiable, Codable {
    var id: UUID
    var stockId: UUID
    var shares: Decimal
    var avgCost: Decimal
    var targetAmount: Decimal?  // For progress bar: "Target: $1,000"
    var createdAt: Date
    var updatedAt: Date

    var investedTotal: Decimal { shares * avgCost }

    init(
        id: UUID = UUID(),
        stockId: UUID,
        shares: Decimal,
        avgCost: Decimal,
        targetAmount: Decimal? = nil,
        createdAt: Date = Date(),
        updatedAt: Date = Date()
    ) {
        self.id = id
        self.stockId = stockId
        self.shares = shares
        self.avgCost = avgCost
        self.targetAmount = targetAmount
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }
}
