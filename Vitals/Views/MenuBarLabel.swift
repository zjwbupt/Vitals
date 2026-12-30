import AppKit
import SwiftUI

struct MenuBarLabel: View {
    let monitor: SystemMonitor

    @AppStorage(PreferenceKey.style) private var style = MenuBarStyle.values
    @AppStorage(PreferenceKey.showsCPU) private var showsCPU = true
    @AppStorage(PreferenceKey.showsMemory) private var showsMemory = true

    var body: some View {
        Image(nsImage: MenuBarRenderer(style: style, items: items).image())
            .accessibilityLabel(Text(description))
    }

    private var items: [MenuBarRenderer.Item] {
        var result: [MenuBarRenderer.Item] = []
        if showsCPU || !showsMemory {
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

    private var description: String {
        let cpu = monitor.current.cpu.load.total.formatted(.wholePercent)
        let memory = monitor.current.memory.pressure.formatted(.wholePercent)
        return String(localized: "CPU \(cpu), memory pressure \(memory)")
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

    let style: MenuBarStyle
    let items: [Item]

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

    private var itemWidth: CGFloat {
        switch style {
        case .values: Self.textWidth
        case .gauges: 20 + Self.gaugeSize.width
        case .graph: Self.textWidth + 3 + Self.graphSize.width
        }
    }

    func image() -> NSImage {
        let count = CGFloat(items.count)
        let size = CGSize(width: count * itemWidth + (count - 1) * Self.spacing + 2 * Self.inset, height: Self.height)
        let image = NSImage(size: size, flipped: false) { _ in
            for (index, item) in items.enumerated() {
                draw(item, x: Self.inset + CGFloat(index) * (itemWidth + Self.spacing))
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
