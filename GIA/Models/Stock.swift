import Foundation

struct Stock: Identifiable, Codable, Hashable {
    var id: UUID
    var ticker: String
    var name: String
    var assetType: AssetType
    var category: StockCategory
    var signal: Signal
    var trend: Trend?
    var riskLabel: RiskLabel
    var positionType: PositionType
    var colorTag: String?

    init(
        id: UUID = UUID(),
        ticker: String,
        name: String,
        assetType: AssetType = .etf,
        category: StockCategory = .index,
        signal: Signal = .hold,
        trend: Trend? = nil,
        riskLabel: RiskLabel = .core,
        positionType: PositionType = .coreHold,
        colorTag: String? = nil
    ) {
        self.id = id
        self.ticker = ticker
        self.name = name
        self.assetType = assetType
        self.category = category
        self.signal = signal
        self.trend = trend
        self.riskLabel = riskLabel
        self.positionType = positionType
        self.colorTag = colorTag
    }
}
