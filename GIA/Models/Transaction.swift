import Foundation

struct Transaction: Identifiable, Codable {
    var id: UUID
    var stockId: UUID
    var type: TransactionType
    var date: Date
    var shares: Decimal
    var pricePerShare: Decimal
    var fees: Decimal
    var notes: String

    /// totalValue = shares * pricePerShare + fees (for buy, fees add to cost; for sell, fees reduce proceeds)
    var totalValue: Decimal {
        shares * pricePerShare + (type == .buy ? fees : -fees)
    }

    init(
        id: UUID = UUID(),
        stockId: UUID,
        type: TransactionType,
        date: Date = Date(),
        shares: Decimal,
        pricePerShare: Decimal,
        fees: Decimal = 0,
        notes: String = ""
    ) {
        self.id = id
        self.stockId = stockId
        self.type = type
        self.date = date
        self.shares = shares
        self.pricePerShare = pricePerShare
        self.fees = fees
        self.notes = notes
    }
}
