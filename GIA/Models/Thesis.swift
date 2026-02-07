import Foundation

struct Thesis: Identifiable, Codable {
    var id: UUID
    var stockId: UUID
    var thesisShort: String
    var thesisLong: String?
    var keyRisks: String
    var updatedAt: Date

    init(
        id: UUID = UUID(),
        stockId: UUID,
        thesisShort: String = "",
        thesisLong: String? = nil,
        keyRisks: String = "",
        updatedAt: Date = Date()
    ) {
        self.id = id
        self.stockId = stockId
        self.thesisShort = thesisShort
        self.thesisLong = thesisLong
        self.keyRisks = keyRisks
        self.updatedAt = updatedAt
    }
}
