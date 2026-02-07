import SwiftUI

struct ThesisEditorSheet: View {
    @EnvironmentObject var store: DataStore
    @Environment(\.dismiss) private var dismiss
    let stockId: UUID

    @State private var thesisShortText: String = ""
    @State private var keyRisksText: String = ""

    private var thesis: Thesis? { store.thesis(for: stockId) }
    private var stock: Stock? { store.stocks.first { $0.id == stockId } }

    var body: some View {
        NavigationStack {
            Form {
                Section("Short thesis") {
                    TextField("Why I own this", text: $thesisShortText, axis: .vertical)
                        .lineLimit(3...6)
                }
                Section("Key risks") {
                    TextField("Key risks (bullets ok)", text: $keyRisksText, axis: .vertical)
                        .lineLimit(2...4)
                }
            }
            .navigationTitle("Edit Thesis\(stock.map { " · \($0.ticker)" } ?? "")")
            .navigationBarTitleDisplayMode(.inline)
            .onAppear {
                thesisShortText = thesis?.thesisShort ?? ""
                keyRisksText = thesis?.keyRisks ?? ""
            }
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") { save(); dismiss() }
                }
            }
        }
    }

    private func save() {
        var t = thesis ?? Thesis(stockId: stockId)
        t.thesisShort = thesisShortText
        t.keyRisks = keyRisksText
        t.updatedAt = Date()
        store.addOrUpdateThesis(t)
    }
}
