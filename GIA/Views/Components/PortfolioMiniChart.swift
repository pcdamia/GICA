import SwiftUI

struct PortfolioMiniChart: View {
    let series: [(Date, Double)]
    let summaryText: String

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            if series.isEmpty {
                RoundedRectangle(cornerRadius: 8)
                    .fill(Color.gray.opacity(0.2))
                    .frame(height: 80)
                    .overlay(Text("No data yet").foregroundStyle(.secondary))
            } else {
                GeometryReader { geo in
                    let width = geo.size.width
                    let height = geo.size.height
                    let values = series.map(\.1)
                    let minV = values.min() ?? 0
                    let maxV = values.max() ?? 1
                    let range = max(maxV - minV, 1)
                    Path { path in
                        for (i, (_, y)) in series.enumerated() {
                            let x = width * CGFloat(i) / CGFloat(max(1, series.count - 1))
                            let ny = height - CGFloat((y - minV) / range) * height * 0.8 - height * 0.1
                            if i == 0 { path.move(to: CGPoint(x: x, y: ny)) }
                            else { path.addLine(to: CGPoint(x: x, y: ny)) }
                        }
                    }
                    .stroke(Color.accentColor, lineWidth: 2)
                }
                .frame(height: 80)
            }
            Text(summaryText)
                .font(.headline)
                .foregroundStyle(.primary)
        }
        .padding()
        .background(RoundedRectangle(cornerRadius: 12).fill(Color(.secondarySystemBackground)))
    }
}
