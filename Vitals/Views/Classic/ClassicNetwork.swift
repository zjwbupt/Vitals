import SwiftUI

/// Two glowing readouts beside a mirrored traffic trace, behind one sheet of glass.
struct ClassicNetwork: View {
    let rate: NetworkRate
    let history: [NetworkPoint]

    private static let down = Color(hex: 0x5CC8FF)
    private static let up = Color(hex: 0xFFB23E)

    var body: some View {
        GlassScreen {
            HStack(spacing: 10) {
                VStack(spacing: 5) {
                    readout(rate.downText, symbol: "arrowtriangle.down.fill", color: Self.down, label: "Download")
                    readout(rate.upText, symbol: "arrowtriangle.up.fill", color: Self.up, label: "Upload")
                }
                .frame(width: 88)
                NetworkChart(points: history, height: 40, down: Self.down, up: Self.up)
            }
            .padding(.leading, 3)
        }
    }

    private func readout(_ text: String, symbol: String, color: Color, label: LocalizedStringKey) -> some View {
        HStack(spacing: 4) {
            Image(systemName: symbol)
                .font(.system(size: 8))
                .foregroundStyle(color)
                .shadow(color: color.opacity(0.8), radius: 3)
                .accessibilityLabel(label)
            Spacer(minLength: 0)
            Text(verbatim: text)
                .font(.classic(13))
                .monospacedDigit()
                .foregroundStyle(Color(hex: 0xE8EEF4))
        }
        .lineLimit(1)
        .help(label)
        .accessibilityElement(children: .combine)
    }
}
