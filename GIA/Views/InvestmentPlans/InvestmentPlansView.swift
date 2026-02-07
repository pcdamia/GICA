import SwiftUI

struct InvestmentPlansView: View {
    @EnvironmentObject var store: DataStore
    @Binding var showSettings: Bool
    @State private var selectedPhaseNumber: Int = 1
    @State private var selectedStock: Stock?

    private var plan: Plan? { store.currentPlan() }
    private var phases: [PlanPhase] {
        guard let p = plan else { return [] }
        return store.phases(for: p.id)
    }
    private var selectedPhase: PlanPhase? {
        phases.first { $0.phaseNumber == selectedPhaseNumber }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    Text("Investment Plans")
                        .font(.largeTitle.bold())

                    if let phase = selectedPhase {
                        phaseChips
                        grandpaAdviceSection
                        phaseDetailCard(phase)
                    } else {
                        Text("No plan yet.")
                            .foregroundStyle(.secondary)
                    }
                }
                .padding()
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    HStack(spacing: 16) {
                        Button { showSettings = true } label: {
                            Image(systemName: "gearshape.fill")
                        }
                    }
                }
            }
            .navigationDestination(item: $selectedStock) { stock in
                StockDetailView(stock: stock)
            }
        }
    }

    private var phaseChips: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(phases, id: \.id) { phase in
                    Button {
                        selectedPhaseNumber = phase.phaseNumber
                    } label: {
                        Text("Phase \(phase.phaseNumber):")
                            .font(.subheadline.weight(selectedPhaseNumber == phase.phaseNumber ? .semibold : .regular))
                            .padding(.horizontal, 12)
                            .padding(.vertical, 8)
                            .background(
                                RoundedRectangle(cornerRadius: 8)
                                    .fill(selectedPhaseNumber == phase.phaseNumber ? GICATheme.gold : Color(.tertiarySystemBackground))
                            )
                            .foregroundStyle(selectedPhaseNumber == phase.phaseNumber ? .white : .primary)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    private var grandpaAdviceSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Grandpa's advice:")
                .font(.headline)
            Text("You're not chasing hype. You're building a foundation. You're buying the market (VOO), buying growth (QQQ), buying the future (IONQ), and buying the infrastructure (EQIX). Then you've built a solid, well-diversified plan.")
                .font(.subheadline)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding()
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 12).fill(Color(.secondarySystemBackground)))
    }

    private func phaseDetailCard(_ phase: PlanPhase) -> some View {
        let items = store.phaseItems(for: phase.id)
        let stockIds = Set(items.map(\.stockId))
        let stocks = store.stocks.filter { stockIds.contains($0.id) }

        return VStack(alignment: .leading, spacing: 16) {
            Text(phase.title)
                .font(.title2.bold())
            if !phase.description.isEmpty {
                Text(phase.description)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            if !phase.successCriteria.isEmpty {
                Text("Success: \(phase.successCriteria)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            // Per-stock chips (tap to open Stock Detail)
            HStack(spacing: 8) {
                ForEach(stocks) { stock in
                    Button {
                        selectedStock = stock
                    } label: {
                        Text(stock.ticker)
                            .font(.caption.weight(.medium))
                            .padding(.horizontal, 10)
                            .padding(.vertical, 6)
                            .background(
                                RoundedRectangle(cornerRadius: 8)
                                    .fill(colorForTicker(stock.ticker).opacity(0.3))
                            )
                    }
                    .buttonStyle(.plain)
                }
            }

            // Phase items (e.g. Phase 1 VOO actions)
            VStack(alignment: .leading, spacing: 8) {
                ForEach(items) { item in
                    if let stock = store.stocks.first(where: { $0.id == item.stockId }) {
                        VStack(alignment: .leading, spacing: 6) {
                            Text("Phase \(phase.phaseNumber) (\(stock.ticker)):")
                                .font(.subheadline.weight(.semibold))
                            Text(item.notes)
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(12)
                        .background(RoundedRectangle(cornerRadius: 10).fill(Color(.tertiarySystemBackground)))
                    }
                }
            }

            if !phase.isComplete {
                Button {
                    store.updatePlanPhaseComplete(phase.id, isComplete: true)
                } label: {
                    Text("Mark as complete.")
                        .font(.subheadline.weight(.medium))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                }
                .buttonStyle(.borderedProminent)
            } else {
                HStack {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundStyle(GICATheme.greenGrowth)
                    Text("Phase complete")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .padding()
        .background(RoundedRectangle(cornerRadius: 12).fill(Color(.secondarySystemBackground)))
    }

    private func colorForTicker(_ ticker: String) -> Color {
        switch ticker {
        case "VOO": return .orange
        case "QQQ": return .yellow
        case "EQIX": return GICATheme.greenGrowth
        case "IONQ": return GICATheme.gold
        default: return .gray
        }
    }
}

#Preview {
    InvestmentPlansView(showSettings: .constant(false))
        .environmentObject(DataStore.shared)
}
