import Charts
import SwiftUI

/// The time window shared by every history chart, in sample numbers.
enum HistoryDomain {
    static func range(endingAt last: Int?) -> ClosedRange<Double> {
        let last = Double(last ?? 0)
        return (last - Double(SystemMonitor.historyLength) + 0.5)...(last + 0.5)
    }
}

extension View {
    /// Tracks which sample of a chart the pointer is over.
    func sampleHover(_ id: Binding<Int?>) -> some View {
        chartOverlay { chart in
            GeometryReader { geometry in
                Rectangle()
                    .fill(.clear)
                    .contentShape(.rect)
                    .onContinuousHover { phase in
                        guard case .active(let location) = phase,
                              let frame = chart.plotFrame,
                              let x: Double = chart.value(atX: location.x - geometry[frame].minX) else {
                            id.wrappedValue = nil
                            return
                        }
                        id.wrappedValue = Int(x.rounded())
                    }
            }
        }
    }
}

struct HoverBubble: View {
    let text: String

    var body: some View {
        Text(verbatim: text)
            .font(.caption2.weight(.medium))
            .monospacedDigit()
            .padding(.horizontal, 6)
            .padding(.vertical, 2)
            .background(.background, in: .capsule)
            .padding(2)
            .allowsHitTesting(false)
    }
}
