import AppKit
import SwiftUI

struct MenuBarLabel: View {
    let monitor: SystemMonitor

    @AppStorage(PreferenceKey.style) private var style = MenuBarStyle.values
    @AppStorage(PreferenceKey.showsCPU) private var showsCPU = true
    @AppStorage(PreferenceKey.showsMemory) private var showsMemory = true
    @AppStorage(PreferenceKey.showsNetwork) private var showsNetwork = true

    var body: some View {
        Image(nsImage: MenuBarRenderer(style: style, items: items, network: network).image())
            .accessibilityLabel(Text(description))
    }

    private var items: [MenuBarRenderer.Item] {
        var result: [MenuBarRenderer.Item] = []
        if showsCPU || !(showsMemory || showsNetwork) {
            result.append(.init(label: "CPU", value: monitor.current.cpu.load.total,
                                history: style == .graph ? monitor.current.cpuHistory.map(\.value) : []))
        }
        if showsMemory {
            result.append(.init(label: "MEM", value: monitor.current.memory.pressure,
                                history: style == .graph ? monitor.current.memoryHistory.map(\.value) : [],
                                isAlerting: monitor.current.memory.level == .critical))
        }
        return result
    }

    private var network: MenuBarRenderer.Network? {
        guard showsNetwork else { return nil }
        let history = style == .graph ? monitor.current.networkHistory : []
        let peak = history.peak
        return .init(rate: monitor.current.network,
                     history: history.map { max($0.rate.down, $0.rate.up) / peak })
    }

    private var description: String {
        let cpu = monitor.current.cpu.load.total.formatted(.wholePercent)
        let memory = monitor.current.memory.pressure.formatted(.wholePercent)
        let network = monitor.current.network
        return String(localized: "CPU \(cpu), memory pressure \(memory), download \(network.downText), upload \(network.upText)")
    }
}

/// Draws the status item as a template image, so the system tints it for any menu bar background.
struct MenuBarRenderer {
    struct Item {
        let label: String
        let value: Double
        var history: [Double] = []
        /// Drawn as a filled badge with the text knocked out: visible without relying on colour.
        var isAlerting = false
    }

    struct Network {
        let rate: NetworkRate
        /// Busier direction of each sample, relative to the recent peak.
        var history: [Double] = []
    }

    let style: MenuBarStyle
    let items: [Item]
    var network: Network?

    private static let height: CGFloat = 22
    private static let spacing: CGFloat = 7
    private static let inset: CGFloat = 3
    private static let graphSize = CGSize(width: 28, height: 15)
    private static let gaugeSize = CGSize(width: 7, height: 16)

    private static let labelAttributes: [NSAttributedString.Key: Any] = [
        .font: NSFont.systemFont(ofSize: 7.5, weight: .semibold), .kern: 0.3,
    ]
    private static let valueAttributes: [NSAttributedString.Key: Any] = [
        .font: NSFont.monospacedDigitSystemFont(ofSize: 11, weight: .medium),
    ]
    /// Reserved for the widest value, so the item never shifts its neighbours.
    private static let textWidth = ceil(("100%" as NSString).size(withAttributes: valueAttributes).width)

    private static let arrowWidth: CGFloat = 9
    private static let rateAttributes: [NSAttributedString.Key: Any] = [
        .font: NSFont.monospacedDigitSystemFont(ofSize: 9, weight: .medium),
    ]
    private static let rateWidth = arrowWidth + ceil(["999 KB/s", "99.9 MB/s"].map {
        ($0 as NSString).size(withAttributes: rateAttributes).width
    }.max() ?? 0)

    private var networkWidth: CGFloat {
        style == .graph ? Self.rateWidth + 4 + Self.graphSize.width : Self.rateWidth
    }

    private var itemWidth: CGFloat {
        switch style {
        case .values: Self.textWidth
        case .gauges: 20 + Self.gaugeSize.width
        case .graph: Self.textWidth + 3 + Self.graphSize.width
        }
    }

    func image() -> NSImage {
        let widths = items.map { _ in itemWidth } + (network == nil ? [] : [networkWidth])
        let width = widths.reduce(0, +) + CGFloat(max(widths.count - 1, 0)) * Self.spacing
        let size = CGSize(width: width + 2 * Self.inset, height: Self.height)
        let image = NSImage(size: size, flipped: false) { _ in
            for (index, item) in items.enumerated() {
                draw(item, x: Self.inset + CGFloat(index) * (itemWidth + Self.spacing))
            }
            if let network {
                draw(network, x: Self.inset + CGFloat(items.count) * (itemWidth + Self.spacing))
            }
            return true
        }
        image.isTemplate = true
        return image
    }

    private func draw(_ item: Item, x: CGFloat) {
        guard let context = NSGraphicsContext.current else { return }
        context.saveGraphicsState()
        defer { context.restoreGraphicsState() }
        NSColor.black.set()

        if item.isAlerting {
            NSBezierPath(roundedRect: CGRect(x: x - 3, y: 0.5, width: itemWidth + 6, height: Self.height - 1),
                         xRadius: 5, yRadius: 5).fill()
            context.compositingOperation = .destinationOut
        }

        switch style {
        case .values:
            drawText(item, x: x)
        case .gauges:
            drawCentered(item.label, attributes: Self.labelAttributes, x: x, width: 18, y: 6.5)
            drawGauge(item.value, x: x + 20)
        case .graph:
            drawText(item, x: x)
            drawGraph(item.history, x: x + Self.textWidth + 3)
        }
    }

    private func draw(_ network: Network, x: CGFloat) {
        NSColor.black.set()
        for (arrow, text, y) in [("↑", network.rate.upText, 11.0), ("↓", network.rate.downText, 0.5)] {
            (arrow as NSString).draw(at: CGPoint(x: x, y: y), withAttributes: Self.rateAttributes)
            let width = (text as NSString).size(withAttributes: Self.rateAttributes).width
            (text as NSString).draw(at: CGPoint(x: x + Self.rateWidth - width, y: y), withAttributes: Self.rateAttributes)
        }
        if style == .graph { drawGraph(network.history, x: x + Self.rateWidth + 4) }
    }

    private func drawText(_ item: Item, x: CGFloat) {
        drawCentered(item.label, attributes: Self.labelAttributes, x: x, width: Self.textWidth, y: 12)
        drawCentered(item.value.formatted(.wholePercent), attributes: Self.valueAttributes,
                     x: x, width: Self.textWidth, y: 0.5)
    }

    private func drawCentered(_ text: String, attributes: [NSAttributedString.Key: Any],
                              x: CGFloat, width: CGFloat, y: CGFloat) {
        let string = text as NSString
        string.draw(at: CGPoint(x: x + (width - string.size(withAttributes: attributes).width) / 2, y: y),
                    withAttributes: attributes)
    }

    private func drawGauge(_ value: Double, x: CGFloat) {
        let frame = CGRect(origin: CGPoint(x: x, y: (Self.height - Self.gaugeSize.height) / 2), size: Self.gaugeSize)
        let outline = NSBezierPath(roundedRect: frame.insetBy(dx: 0.5, dy: 0.5), xRadius: 2.5, yRadius: 2.5)
        outline.lineWidth = 1
        outline.stroke()
        let track = frame.insetBy(dx: 2, dy: 2)
        let fill = CGRect(x: track.minX, y: track.minY, width: track.width,
                          height: max(1, track.height * min(max(value, 0), 1)))
        NSBezierPath(roundedRect: fill, xRadius: 1, yRadius: 1).fill()
    }

    private func drawGraph(_ history: [Double], x: CGFloat) {
        let barWidth: CGFloat = 1.5, step: CGFloat = 2
        let capacity = Int(Self.graphSize.width / step)
        let y = (Self.height - Self.graphSize.height) / 2
        let visible = history.suffix(capacity)
        for (index, value) in visible.enumerated() {
            let slot = CGFloat(capacity - visible.count + index)
            CGRect(x: x + slot * step, y: y, width: barWidth,
                   height: max(1, Self.graphSize.height * min(max(value, 0), 1))).fill()
        }
    }
}
