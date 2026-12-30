import Charts
import SwiftUI

/// One thin bar per sample, newest on the right. Hovering reads out a single sample.
struct HistoryChart: View {
    let title: LocalizedStringKey
    let points: [HistoryPoint]
    var height: CGFloat = 48
    let color: (HistoryPoint) -> Color

    @State private var hoveredID: Int?

    private var domain: ClosedRange<Double> {
        let last = Double(points.last?.id ?? 0)
        return (last - Double(SystemMonitor.historyLength) + 0.5)...(last + 0.5)
    }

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
        .chartXScale(domain: domain)
        .chartYScale(domain: 0...1)
        .chartXAxis(.hidden)
        .chartYAxis {
            AxisMarks(values: [0, 0.5, 1]) { _ in
                AxisGridLine().foregroundStyle(.quaternary)
            }
        }
        .chartOverlay { chart in
            GeometryReader { geometry in
                Rectangle()
                    .fill(.clear)
                    .contentShape(.rect)
                    .onContinuousHover { phase in
                        hoveredID = switch phase {
                        case .active(let location): id(at: location, chart: chart, geometry: geometry)
                        case .ended: nil
                        }
                    }
            }
        }
        .overlay(alignment: .topLeading) {
            if let hovered {
                Text("\(hovered.date.formatted(date: .omitted, time: .standard)) · \(hovered.value.formatted(.wholePercent))")
                    .font(.caption2.weight(.medium))
                    .monospacedDigit()
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(.background, in: .capsule)
                    .padding(2)
                    .allowsHitTesting(false)
            }
        }
        .frame(height: height)
        .accessibilityLabel(title)
    }

    private func id(at location: CGPoint, chart: ChartProxy, geometry: GeometryProxy) -> Int? {
        guard let frame = chart.plotFrame,
              let x: Double = chart.value(atX: location.x - geometry[frame].minX) else { return nil }
        return Int(x.rounded())
    }
}
