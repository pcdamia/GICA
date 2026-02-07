import SwiftUI

struct SignalPillView: View {
    let signal: Signal
    var compact: Bool = false

    private var label: String {
        switch signal {
        case .buyZone: return "BUY ZONE"
        case .hold: return "HOLD"
        case .wait: return "WAIT"
        case .trim: return "TRIM"
        case .avoid: return "AVOID"
        }
    }

    private var color: Color {
        switch signal {
        case .buyZone: return GICATheme.greenGrowth
        case .hold: return GICATheme.gold
        case .wait: return Color.gray
        case .trim: return Color.orange
        case .avoid: return Color.red
        }
    }

    var body: some View {
        Text(label)
            .font(compact ? .caption2 : .caption)
            .fontWeight(.semibold)
            .foregroundStyle(.white)
            .padding(.horizontal, compact ? 6 : 10)
            .padding(.vertical, compact ? 3 : 5)
            .background(Capsule().fill(color))
    }
}

#Preview {
    HStack(spacing: 8) {
        SignalPillView(signal: .buyZone)
        SignalPillView(signal: .hold)
        SignalPillView(signal: .wait)
        SignalPillView(signal: .trim, compact: true)
        SignalPillView(signal: .avoid, compact: true)
    }
    .padding()
}
