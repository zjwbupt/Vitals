import SwiftUI

struct NetworkSection: View {
    let rate: NetworkRate
    let history: [NetworkPoint]

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .firstTextBaseline, spacing: 12) {
                Label("Network", systemImage: "network")
                    .font(.headline)
                Spacer()
                value(rate.downText, symbol: "arrow.down", color: .seriesBlue, label: "Download")
                value(rate.upText, symbol: "arrow.up", color: .seriesOrange, label: "Upload")
            }
            NetworkChart(points: history, down: .seriesBlue, up: .seriesOrange)
        }
    }

    private func value(_ text: String, symbol: String, color: Color, label: LocalizedStringKey) -> some View {
        HStack(spacing: 3) {
            Image(systemName: symbol)
                .font(.caption.weight(.bold))
                .foregroundStyle(color)
                .accessibilityLabel(label)
            Text(verbatim: text)
                .font(.callout.weight(.semibold))
                .monospacedDigit()
        }
        .help(label)
        .accessibilityElement(children: .combine)
    }
}
