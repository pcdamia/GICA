import Foundation

struct Action: Identifiable, Codable {
    var id: UUID
    var date: Date
    var stockId: UUID?
    var triggerId: UUID?  // When set, logging a matching transaction can mark this action done
    var type: ActionType
    var title: String
    var details: String
    var isDone: Bool
    var doneAt: Date?

    init(
        id: UUID = UUID(),
        date: Date = Date(),
        stockId: UUID? = nil,
        triggerId: UUID? = nil,
        type: ActionType,
        title: String,
        details: String = "",
        isDone: Bool = false,
        doneAt: Date? = nil
    ) {
        self.id = id
        self.date = date
        self.stockId = stockId
        self.triggerId = triggerId
        self.type = type
        self.title = title
        self.details = details
        self.isDone = isDone
        self.doneAt = doneAt
    }
}
