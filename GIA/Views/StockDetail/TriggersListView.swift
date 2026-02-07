import SwiftUI

struct TriggersListView: View {
    @EnvironmentObject var store: DataStore
    @Environment(\.dismiss) private var dismiss
    let stockId: UUID

    private var stock: Stock? { store.stocks.first { $0.id == stockId } }
    private var triggers: [BuyTrigger] { store.triggers(for: stockId) }

    var body: some View {
        NavigationStack {
            Group {
                if triggers.isEmpty {
                    ContentUnavailableView(
                        "No triggers",
                        systemImage: "slider.horizontal.3",
                        description: Text("Add triggers in your plan or stock detail.")
                    )
                } else {
                    List {
                        ForEach(triggers) { t in
                            VStack(alignment: .leading, spacing: 4) {
                                Text(triggerTitle(t))
                                    .font(.subheadline.weight(.medium))
                                if !t.notes.isEmpty {
                                    Text(t.notes)
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                            }
                            .padding(.vertical, 4)
                        }
                    }
                }
            }
            .navigationTitle("\(stock?.ticker ?? "") Triggers")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }

    private func triggerTitle(_ t: BuyTrigger) -> String {
        switch t.ruleType {
        case .scheduledDCA: return "Buy \(formatCurrency(t.amount)) (scheduled)"
        case .redDayPercent: return "Buy \(formatCurrency(t.amount)) on \(t.value)% red day"
        case .priceLevel: return "Buy at \(formatCurrency(t.value))"
        case .percentFromHigh: return "Buy \(formatCurrency(t.amount)) at -\(t.value)% from high"
        }
    }

    private func formatCurrency(_ d: Decimal) -> String {
        let n = NSDecimalNumber(decimal: d)
        let f = NumberFormatter()
        f.numberStyle = .currency
        f.maximumFractionDigits = 0
        return f.string(from: n) ?? ""
    }
}
