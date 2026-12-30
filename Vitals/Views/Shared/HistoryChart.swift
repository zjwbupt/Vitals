import Charts
import SwiftUI

/// One thin bar per sample, newest on the right. Hovering reads out a single sample.
struct HistoryChart: View {
    let title: LocalizedStringKey
    let points: [HistoryPoint]
    var height: CGFloat = 48
    let color: (HistoryPoint) -> Color

    @State private var hoveredID: Int?

    private var hovered: HistoryPoint? {
        points.first { $0.id == hoveredID }
    }

    var body: some View {
        Chart(points) { point in
            RectangleMark(xStart: .value("Time", Double(point.id) - 0.34),
                          xEnd: .value("Time", Double(point.id) + 0.34),
                          yStart: .value("Usage", 0),
                          yEnd: .value("Usage", max(point.value, 0.015)))
                .foregroundStyle(color(point))
                .opacity(hovered == nil || hovered?.id == point.id ? 1 : 0.35)
                .cornerRadius(1)
                .accessibilityLabel(Text(point.date, format: .dateTime.hour().minute().second()))
                .accessibilityValue(Text(point.value, format: .wholePercent))
        }
        .chartXScale(domain: HistoryDomain.range(endingAt: points.last?.id))
        .chartYScale(domain: 0...1)
        .chartXAxis(.hidden)
        .chartYAxis {
            AxisMarks(values: [0, 0.5, 1]) { _ in
                AxisGridLine().foregroundStyle(.quaternary)
            }
        }
        .sampleHover($hoveredID)
        .overlay(alignment: .topLeading) {
            if let hovered {
                HoverBubble(text: "\(hovered.date.formatted(date: .omitted, time: .standard)) · \(hovered.value.formatted(.wholePercent))")
            }
        }
        .frame(height: height)
        .accessibilityLabel(title)
    }
}
