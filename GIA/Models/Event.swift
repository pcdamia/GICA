import Foundation

struct Event: Identifiable, Codable {
    var id: UUID
    var stockId: UUID
    var eventType: EventType
    var date: Date
    var headline: String
    var impact: EventImpact
    var notes: String

    init(
        id: UUID = UUID(),
        stockId: UUID,
        eventType: EventType,
        date: Date,
        headline: String,
        impact: EventImpact = .neutral,
        notes: String = ""
    ) {
        self.id = id
        self.stockId = stockId
        self.eventType = eventType
        self.date = date
        self.headline = headline
        self.impact = impact
        self.notes = notes
    }
}
