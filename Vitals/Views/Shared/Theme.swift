import AppKit
import SwiftUI

extension FormatStyle where Self == FloatingPointFormatStyle<Double>.Percent {
    static var wholePercent: Self { .percent.precision(.fractionLength(0)) }
}

extension UInt64 {
    var memoryText: String { Int64(clamping: self).formatted(.byteCount(style: .memory)) }
}

extension Color {
    /// Series colours are stepped separately for each appearance and checked for colour-blind separation.
    static let seriesBlue = Color(light: 0x257DE0, dark: 0x338CED)
    static let seriesOrange = Color(light: 0xF47230, dark: 0xE76624)
    static let seriesAqua = Color(light: 0x00B894, dark: 0x00A888)

    private init(light: UInt32, dark: UInt32) {
        self.init(nsColor: NSColor(name: nil) { appearance in
            let hex = appearance.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua ? dark : light
            return NSColor(srgbRed: CGFloat(hex >> 16 & 0xFF) / 255,
                           green: CGFloat(hex >> 8 & 0xFF) / 255,
                           blue: CGFloat(hex & 0xFF) / 255, alpha: 1)
        })
    }
}

extension PressureLevel {
    var title: LocalizedStringKey {
        switch self {
        case .normal: "Normal"
        case .warning: "Elevated"
        case .critical: "Critical"
        }
    }

    var symbol: String {
        switch self {
        case .normal: "checkmark.circle.fill"
        case .warning: "exclamationmark.triangle.fill"
        case .critical: "exclamationmark.octagon.fill"
        }
    }

    var color: Color {
        switch self {
        case .normal: .green
        case .warning: .yellow
        case .critical: .red
        }
    }
}
