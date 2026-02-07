import SwiftUI

struct ActivityListView: View {
    @EnvironmentObject var store: DataStore
    @State private var showAddTransaction = false
    @State private var filter: ActivityFilter = .all

    enum ActivityFilter: String, CaseIterable {
        case all = "All"
        case buys = "Buys"
        case sells = "Sells"
    }

    private var filteredTransactions: [Transaction] {
        let list = store.allTransactions()
        switch filter {
        case .all: return list
        case .buys: return list.filter { $0.type == .buy }
        case .sells: return list.filter { $0.type == .sell }
        }
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                Picker("Filter", selection: $filter) {
                    ForEach(ActivityFilter.allCases, id: \.self) { Text($0.rawValue).tag($0) }
                }
                .pickerStyle(.segmented)
                .padding()

                if filteredTransactions.isEmpty {
                    ContentUnavailableView(
                        "No transactions",
                        systemImage: "tray",
                        description: Text("Tap + to log a buy or sell.")
                    )
                } else {
                    List {
                        ForEach(filteredTransactions) { t in
                            TransactionRowView(transaction: t)
                        }
                        .onDelete(perform: deleteTransactions)
                    }
                }
            }
            .navigationTitle("Activity")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showAddTransaction = true
                    } label: {
                        Image(systemName: "plus.circle.fill")
                    }
                }
            }
            .sheet(isPresented: $showAddTransaction) {
                AddTransactionView()
            }
        }
    }

    private func deleteTransactions(at offsets: IndexSet) {
        let list = filteredTransactions
        for i in offsets {
            if i < list.count { store.deleteTransaction(list[i]) }
        }
    }
}

struct TransactionRowView: View {
    let transaction: Transaction
    @EnvironmentObject var store: DataStore

    private var stock: Stock? {
        store.stocks.first { $0.id == transaction.stockId }
    }

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 6) {
                    Text(stock?.ticker ?? "—")
                        .font(.headline)
                    Text(transaction.type.rawValue)
                        .font(.caption)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(Capsule().fill(transaction.type == .buy ? GICATheme.greenGrowth.opacity(0.2) : Color.red.opacity(0.2)))
                }
                Text(transaction.date, style: .date)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                if !transaction.notes.isEmpty {
                    Text(transaction.notes)
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
            }
            Spacer()
            VStack(alignment: .trailing, spacing: 2) {
                Text(formatCurrency(transaction.shares * transaction.pricePerShare))
                    .font(.subheadline.weight(.medium))
                Text("\(formatDecimal(transaction.shares)) shares")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.vertical, 4)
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
