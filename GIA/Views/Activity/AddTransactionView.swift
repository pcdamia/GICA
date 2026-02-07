import SwiftUI

struct AddTransactionView: View {
    @EnvironmentObject var store: DataStore
    @Environment(\.dismiss) private var dismiss
    var preselectedStockId: UUID?
    var onSave: (() -> Void)?

    @State private var selectedStockId: UUID?
    @State private var type: TransactionType = .buy
    @State private var date = Date()
    @State private var sharesText = ""
    @State private var priceText = ""
    @State private var feesText = ""
    @State private var notes = ""

    private var selectedStock: Stock? {
        guard let id = selectedStockId ?? preselectedStockId else { return nil }
        return store.stocks.first { $0.id == id }
    }

    private var totalValue: Decimal {
        guard let shares = Decimal(string: sharesText), let price = Decimal(string: priceText), shares > 0, price > 0 else { return 0 }
        let fees = Decimal(string: feesText) ?? 0
        return shares * price + (type == .buy ? fees : -fees)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Stock") {
                    Picker("Ticker", selection: $selectedStockId) {
                        Text("Select…").tag(nil as UUID?)
                        ForEach(store.stocks) { s in
                            Text(s.ticker).tag(s.id as UUID?)
                        }
                    }
                    .onAppear {
                        if selectedStockId == nil { selectedStockId = preselectedStockId ?? store.stocks.first?.id }
                    }
                }
                Section("Type") {
                    Picker("Type", selection: $type) {
                        Text("Buy").tag(TransactionType.buy)
                        Text("Sell").tag(TransactionType.sell)
                    }
                    .pickerStyle(.segmented)
                }
                Section("Details") {
                    DatePicker("Date", selection: $date, displayedComponents: .date)
                    TextField("Shares", text: $sharesText)
                        .keyboardType(.decimalPad)
                    if type == .sell, let stockId = selectedStockId ?? preselectedStockId, let h = store.holding(for: stockId), h.shares > 0 {
                        Text("You own \(formatDecimal(h.shares)) shares")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    if type == .sell, let stockId = selectedStockId ?? preselectedStockId, let h = store.holding(for: stockId),
                       let entered = Decimal(string: sharesText), entered > 0, entered > h.shares {
                        Text("Cannot sell more than \(formatDecimal(h.shares)) shares")
                            .font(.caption)
                            .foregroundStyle(.red)
                    }
                    TextField("Price per share", text: $priceText)
                        .keyboardType(.decimalPad)
                    TextField("Fees (optional)", text: $feesText)
                        .keyboardType(.decimalPad)
                }
                Section("Total") {
                    Text(formatCurrency(totalValue))
                        .font(.headline)
                }
                Section("Notes") {
                    TextField("e.g. Layer 1 buy, Red day trigger", text: $notes, axis: .vertical)
                        .lineLimit(2...4)
                }
            }
            .navigationTitle("Add Transaction")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") { save() }
                        .disabled(!canSave)
                }
            }
        }
    }

    private var canSave: Bool {
        guard let stockId = selectedStockId ?? preselectedStockId,
              let shares = Decimal(string: sharesText), shares > 0,
              let price = Decimal(string: priceText), price > 0 else { return false }
        if type == .sell, let h = store.holding(for: stockId), h.shares < shares { return false }
        return true
    }

    private func save() {
        guard let stockId = selectedStockId ?? preselectedStockId,
              let shares = Decimal(string: sharesText), shares > 0,
              let price = Decimal(string: priceText), price > 0 else { return }
        let fees = Decimal(string: feesText) ?? 0
        let t = Transaction(
            stockId: stockId,
            type: type,
            date: date,
            shares: shares,
            pricePerShare: price,
            fees: fees,
            notes: notes
        )
        store.addTransaction(t)
        onSave?()
        dismiss()
    }

    private func formatCurrency(_ d: Decimal) -> String {
        let n = NSDecimalNumber(decimal: d)
        let f = NumberFormatter()
        f.numberStyle = .currency
        f.maximumFractionDigits = 2
        return f.string(from: n) ?? "—"
    }

    private func formatDecimal(_ d: Decimal) -> String {
        NSDecimalNumber(decimal: d).stringValue
    }
}
