import SwiftUI

struct AddEventView: View {
    @EnvironmentObject var store: DataStore
    @Environment(\.dismiss) private var dismiss
    let stockId: UUID

    @State private var eventType: EventType = .earnings
    @State private var date = Date()
    @State private var headline = ""
    @State private var impact: EventImpact = .neutral
    @State private var notes = ""

    private var stock: Stock? { store.stocks.first { $0.id == stockId } }

    var body: some View {
        NavigationStack {
            Form {
                Section("Event") {
                    Picker("Type", selection: $eventType) {
                        ForEach(EventType.allCases, id: \.self) { Text($0.rawValue).tag($0) }
                    }
                    DatePicker("Date", selection: $date, displayedComponents: .date)
                    TextField("Headline", text: $headline)
                    Picker("Impact", selection: $impact) {
                        ForEach(EventImpact.allCases, id: \.self) { Text($0.rawValue).tag($0) }
                    }
                    TextField("Notes", text: $notes, axis: .vertical)
                        .lineLimit(2...4)
                }
            }
            .navigationTitle("Add Event")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") { save(); dismiss() }
                        .disabled(headline.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
        }
    }

    private func save() {
        let event = Event(
            stockId: stockId,
            eventType: eventType,
            date: date,
            headline: headline.trimmingCharacters(in: .whitespaces),
            impact: impact,
            notes: notes
        )
        store.addOrUpdateEvent(event)
    }
}
