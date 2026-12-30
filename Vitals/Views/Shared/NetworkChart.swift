import Charts
import SwiftUI

extension NetworkRate {
    /// "0 KB/s", "842 KB/s", "12.4 MB/s": at most four digits, so it fits the menu bar.
    static func text(_ bytesPerSecond: Double) -> String {
        let kilobytes = max(0, bytesPerSecond) / 1000
        if kilobytes.rounded() < 1000 { return "\(Int(kilobytes.rounded())) KB/s" }
        let megabytes = kilobytes / 1000
        if megabytes < 99.95 { return "\(megabytes.formatted(.number.precision(.fractionLength(1)))) MB/s" }
        if megabytes.rounded() < 1000 { return "\(Int(megabytes.rounded())) MB/s" }
        return "\((megabytes / 1000).formatted(.number.precision(.fractionLength(1)))) GB/s"
    }

    var downText: String { Self.text(down) }
    var upText: String { Self.text(up) }
}

extension [NetworkPoint] {
    /// Fastest rate in either direction. The floor keeps idle chatter from filling the whole chart.
    var peak: Double { reduce(100_000) { Swift.max($0, $1.rate.down, $1.rate.up) } }
}

/// Downloads grow up from the middle line and uploads grow down from it, on one shared scale.
struct NetworkChart: View {
    let points: [NetworkPoint]
    var height: CGFloat = 48
    let down: Color
    let up: Color

    @State private var hoveredID: Int?

    private var hovered: NetworkPoint? { points.first { $0.id == hoveredID } }

    var body: some View {
        let peak = points.peak
        Chart(points) { point in
            bar(point, from: 0.02, to: max(point.rate.down / peak, 0.04))
                .foregroundStyle(down)
                .accessibilityLabel(Text(point.date, format: .dateTime.hour().minute().second()))
                .accessibilityValue(Text("Download \(point.rate.downText), upload \(point.rate.upText)"))
            bar(point, from: -0.02, to: -max(point.rate.up / peak, 0.04))
                .foregroundStyle(up)
                .accessibilityHidden(true)
        }
        .chartXScale(domain: HistoryDomain.range(endingAt: points.last?.id))
        .chartYScale(domain: -1...1)
        .chartXAxis(.hidden)
        .chartYAxis {
            AxisMarks(values: [-1, 0, 1]) { _ in
                AxisGridLine().foregroundStyle(.quaternary)
            }
        }
        .sampleHover($hoveredID)
        .overlay(alignment: .topLeading) {
            if let hovered {
                HoverBubble(text: "\(hovered.date.formatted(date: .omitted, time: .standard)) · ↓ \(hovered.rate.downText) · ↑ \(hovered.rate.upText)")
            }
        }
        .frame(height: height)
        .accessibilityLabel("Network")
    }

    private func bar(_ point: NetworkPoint, from start: Double, to end: Double) -> some ChartContent {
        RectangleMark(xStart: .value("Time", Double(point.id) - 0.34),
                      xEnd: .value("Time", Double(point.id) + 0.34),
                      yStart: .value("Usage", start),
                      yEnd: .value("Usage", end))
            .opacity(hovered == nil || hovered?.id == point.id ? 1 : 0.35)
            .cornerRadius(1)
    }
}
