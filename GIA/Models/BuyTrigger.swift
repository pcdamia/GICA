import Foundation

struct BuyTrigger: Identifiable, Codable {
    var id: UUID
    var stockId: UUID
    var ruleType: BuyTriggerRuleType
    var value: Decimal
    var amount: Decimal
    var isActive: Bool
    var priority: Int
    var notes: String
    var usedAt: Date?
    /// Trigger hit detection (v1). Optional for backward compatibility with existing JSON.
    var status: TriggerStatus?
    var lastEvaluatedAt: Date?
    var lastHitAt: Date?
    var hitReason: String?
    var cooldownDays: Int?

    var effectiveStatus: TriggerStatus { status ?? .armed }
    var effectiveCooldownDays: Int { cooldownDays ?? 7 }

    init(
        id: UUID = UUID(),
        stockId: UUID,
        ruleType: BuyTriggerRuleType,
        value: Decimal,
        amount: Decimal,
        isActive: Bool = true,
        priority: Int = 0,
        notes: String = "",
        usedAt: Date? = nil,
        status: TriggerStatus? = nil,
        lastEvaluatedAt: Date? = nil,
        lastHitAt: Date? = nil,
        hitReason: String? = nil,
        cooldownDays: Int? = 7
    ) {
        self.id = id
        self.stockId = stockId
        self.ruleType = ruleType
        self.value = value
        self.amount = amount
        self.isActive = isActive
        self.priority = priority
        self.notes = notes
        self.usedAt = usedAt
        self.status = status
        self.lastEvaluatedAt = lastEvaluatedAt
        self.lastHitAt = lastHitAt
        self.hitReason = hitReason
        self.cooldownDays = cooldownDays
    }
}
