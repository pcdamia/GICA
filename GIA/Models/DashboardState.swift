import Foundation

/// Persisted dashboard UI state: Grandpa's note, weekly check-in, streaks, broker preferences.
struct DashboardState: Codable {
    var grandpaWeeklyNote: String
    var grandpaNoteWeekStart: Date?
    var checkInMondayDone: Bool
    var checkInWednesdayDone: Bool
    var checkInFridayDone: Bool
    var checkInWeekStart: Date?
    var streakWeeksFollowingPlan: Int
    var checkInsThisWeek: Int
    var lastCheckInDate: Date?
    var lastImpulseBuyDate: Date?
    var brokerLinkPreference: BrokerLinkPreference?
    var webQuoteProvider: WebQuoteProvider?

    static let `default` = DashboardState(
        grandpaWeeklyNote: "VOO is expensive, but strength is not a sin. Layer in. Don't chase IONQ.",
        grandpaNoteWeekStart: nil,
        checkInMondayDone: false,
        checkInWednesdayDone: false,
        checkInFridayDone: false,
        checkInWeekStart: nil,
        streakWeeksFollowingPlan: 0,
        checkInsThisWeek: 0,
        lastCheckInDate: nil,
        lastImpulseBuyDate: nil,
        brokerLinkPreference: .fidelity,
        webQuoteProvider: .fidelityWeb
    )
}
