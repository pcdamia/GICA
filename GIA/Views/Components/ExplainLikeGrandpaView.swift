import SwiftUI

/// Static "Explain This Like Grandpa" copy per ticker. Hook for warmth and identity.
struct ExplainLikeGrandpaView: View {
    let ticker: String
    let onDismiss: () -> Void

    private var content: (what: String, why: String, risks: String, plan: String) {
        switch ticker {
        case "VOO":
            return (
                "A single fund that owns a slice of the 500 biggest American companies. You’re not picking stocks—you’re owning the market.",
                "Over time the US economy has grown. This lets you ride that with one buy, cheap fees, and no drama.",
                "When the whole market drops, VOO drops. The risk is you panic and sell. The fix is to keep buying on the way down.",
                "Layer in with a plan: so much per week or on red days. Don’t try to time the bottom."
            )
        case "QQQ":
            return (
                "A fund that tracks the Nasdaq 100—the biggest non-financial names, lots of tech and growth.",
                "You get exposure to the companies driving a lot of growth and innovation without betting on one stock.",
                "Tech can get hit harder in rate hikes and corrections. Drawdowns can be sharper than the broad market.",
                "Treat it like a growth engine: buy on dips and red days, keep size in line with your risk."
            )
        case "IONQ":
            return (
                "A company building quantum computers. Real tech, but the business is still early and speculative.",
                "Quantum could matter a lot later for drugs, materials, and crypto. IONQ is one of the public ways to have a small bet on that.",
                "The industry isn’t mature. There’s dilution risk, hype cycles, and earnings will be bumpy. Easy to overpay.",
                "Small position only. Add only on planned pullbacks. If the thesis changes, cut size or exit."
            )
        case "EQIX":
            return (
                "Runs data centers where companies plug in their servers and networks. Think digital infrastructure—a kind of utility for the internet.",
                "Cloud and AI need more data centers. EQIX gets paid for space and connectivity. More stable than pure tech, still growthy.",
                "Sensitive to interest rates and capex cycles. If the economy slows, enterprise demand can soften.",
                "Core or growth hold. Add on down days or when it pulls back from highs. Less frantic than speculative names."
            )
        default:
            return (
                "This is one of your holdings.",
                "You picked it for a reason—your thesis.",
                "Every investment has risks. Write yours down.",
                "Stick to your triggers. No impulse buys."
            )
        }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    block(title: "What it is", text: content.what)
                    block(title: "Why it matters", text: content.why)
                    block(title: "Risks", text: content.risks)
                    block(title: "The plan", text: content.plan)
                }
                .padding()
            }
            .navigationTitle("Explain Like Grandpa")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done", action: onDismiss)
                }
            }
        }
    }

    private func block(title: String, text: String) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.secondary)
            Text(text)
                .font(.body)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
