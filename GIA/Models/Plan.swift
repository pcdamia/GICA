import Foundation

struct Plan: Identifiable, Codable {
    var id: UUID
    var name: String
    var startDate: Date
    var notes: String

    init(
        id: UUID = UUID(),
        name: String,
        startDate: Date = Date(),
        notes: String = ""
    ) {
        self.id = id
        self.name = name
        self.startDate = startDate
        self.notes = notes
    }
}

struct PlanPhase: Identifiable, Codable {
    var id: UUID
    var planId: UUID
    var phaseNumber: Int
    var title: String
    var description: String
    var successCriteria: String
    var isComplete: Bool
    var completedAt: Date?

    init(
        id: UUID = UUID(),
        planId: UUID,
        phaseNumber: Int,
        title: String,
        description: String = "",
        successCriteria: String = "",
        isComplete: Bool = false,
        completedAt: Date? = nil
    ) {
        self.id = id
        self.planId = planId
        self.phaseNumber = phaseNumber
        self.title = title
        self.description = description
        self.successCriteria = successCriteria
        self.isComplete = isComplete
        self.completedAt = completedAt
    }
}

struct PlanPhaseItem: Identifiable, Codable {
    var id: UUID
    var planPhaseId: UUID
    var stockId: UUID
    var actionType: PlanPhaseActionType
    var notes: String

    init(
        id: UUID = UUID(),
        planPhaseId: UUID,
        stockId: UUID,
        actionType: PlanPhaseActionType,
        notes: String = ""
    ) {
        self.id = id
        self.planPhaseId = planPhaseId
        self.stockId = stockId
        self.actionType = actionType
        self.notes = notes
    }
}
