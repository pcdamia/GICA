import SwiftUI

/// Add Ticker modal for Watchlist: ticker (required), name (optional), category, risk, notes.
struct AddTickerSheet: View {
    /// Called with the new stock and "why I'm watching" notes (second parameter; store as thesis short).
    let onAdd: (Stock, String) -> Void
    let onCancel: () -> Void

    @State private var ticker: String = ""
    @State private var name: String = ""
    @State private var category: StockCategory = .index
    @State private var riskLabel: RiskLabel = .core
    @State private var notes: String = ""

    private var canAdd: Bool {
        let t = ticker.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
        return !t.isEmpty
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Ticker") {
                    TextField("e.g. IRM", text: $ticker)
                        .textInputAutocapitalization(.characters)
                        .autocorrectionDisabled()
                }
                Section("Name (optional)") {
                    TextField("Company or fund name", text: $name)
                }
                Section("Category") {
                    Picker("Category", selection: $category) {
                        ForEach(StockCategory.allCases, id: \.self) { c in
                            Text(c.rawValue).tag(c)
                        }
                    }
                    .pickerStyle(.menu)
                }
                Section("Risk") {
                    Picker("Risk", selection: $riskLabel) {
                        ForEach(RiskLabel.allCases, id: \.self) { r in
                            Text(r.rawValue).tag(r)
                        }
                    }
                    .pickerStyle(.menu)
                }
                Section("Why I'm watching") {
                    TextField("Notes", text: $notes, axis: .vertical)
                        .lineLimit(3...6)
                }
            }
            .navigationTitle("Add to Watchlist")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { onCancel() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Add") { addTapped() }
                        .disabled(!canAdd)
                }
            }
        }
    }

    private func addTapped() {
        let t = ticker.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
        let n = name.trimmingCharacters(in: .whitespacesAndNewlines)
        let stock = Stock(
            ticker: t,
            name: n.isEmpty ? t : n,
            assetType: .etf,
            category: category,
            signal: .wait,
            riskLabel: riskLabel,
            positionType: .watchlist
        )
        onAdd(stock, notes.trimmingCharacters(in: .whitespacesAndNewlines))
    }
}

#Preview {
    AddTickerSheet(onAdd: { _, _ in }, onCancel: { })
}
