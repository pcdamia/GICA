import SwiftUI

struct SettingsView: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject var store: DataStore

    private var brokerPreference: Binding<BrokerLinkPreference> {
        Binding(
            get: { store.dashboardState.brokerLinkPreference ?? .fidelity },
            set: { store.updateBrokerPreference($0) }
        )
    }
    private var webProvider: Binding<WebQuoteProvider> {
        Binding(
            get: { store.dashboardState.webQuoteProvider ?? .fidelityWeb },
            set: { store.updateWebQuoteProvider($0) }
        )
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Label("Grandpa Investor Companion", systemImage: "person.crop.circle.fill")
                }
                Section("Broker Link") {
                    Picker("Broker Link Preference", selection: brokerPreference) {
                        ForEach(BrokerLinkPreference.allCases, id: \.self) { Text($0.rawValue).tag($0) }
                    }
                    Picker("Web Quote Provider", selection: webProvider) {
                        ForEach(WebQuoteProvider.allCases, id: \.self) { Text($0.rawValue).tag($0) }
                    }
                }
                Section("About") {
                    Text("v1 — No trading execution. Use your broker (e.g. Fidelity) for trades. This app helps you follow a disciplined plan and check in 3x per week.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Section("Data") {
                    Text("Prices and data are cached locally. App works offline when cache exists.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }
}

#Preview {
    SettingsView()
        .environmentObject(DataStore.shared)
}
