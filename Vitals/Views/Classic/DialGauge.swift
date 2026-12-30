import SwiftUI

/// A chrome-rimmed analogue gauge. Only the needle and the readout depend on the value,
/// so the expensive static artwork is drawn once.
struct DialGauge: View {
    let title: LocalizedStringKey
    let value: Double

    static let diameter: CGFloat = 130
    /// The scale runs clockwise over 270°, leaving the gap at the bottom.
    nonisolated static func angle(for value: Double) -> Angle { .degrees(-135 + 270 * min(max(value, 0), 1)) }

    var body: some View {
        ZStack {
            DialFace()
            Text(title)
                .font(.classic(9.5))
                .multilineTextAlignment(.center)
                .lineLimit(2)
                .frame(width: 54)
                .foregroundStyle(Color(hex: 0x3C3A34))
                .shadow(color: .white, radius: 0, y: 1)
                .offset(y: -19)
            readout.offset(y: 43)
            Needle()
                .rotationEffect(Self.angle(for: value))
                .animation(.spring(duration: 0.7, bounce: 0.3), value: value)
                .shadow(color: .black.opacity(0.4), radius: 1.5, x: 1, y: 2)
            DialGlass()
        }
        .frame(width: Self.diameter, height: Self.diameter)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(title)
        .accessibilityValue(Text(value, format: .wholePercent))
    }

    private var readout: some View {
        Text(value, format: .wholePercent)
            .font(.classic(13))
            .monospacedDigit()
            .foregroundStyle(Color(hex: 0x23281C))
            .frame(width: 38, height: 17)
            .background {
                RoundedRectangle(cornerRadius: 3)
                    .fill(LinearGradient(colors: [Color(hex: 0xB9C4A2), Color(hex: 0xD5DEC0)], startPoint: .top, endPoint: .bottom)
                        .shadow(.inner(color: .black.opacity(0.6), radius: 2, y: 1)))
            }
            .overlay { RoundedRectangle(cornerRadius: 3).strokeBorder(.black.opacity(0.45), lineWidth: 0.5) }
    }
}

private struct DialFace: View {
    private static let chrome = [0xF7F8F9, 0x8D9298, 0xE9EBED, 0x70757B, 0xD8DADD, 0xFBFBFC, 0x868B91, 0xE4E6E8, 0x7A7F85, 0xF7F8F9]
        .map { Color(hex: UInt32($0)) }

    var body: some View {
        ZStack {
            Circle()
                .fill(AngularGradient(colors: Self.chrome, center: .center))
                .overlay { Circle().strokeBorder(.black.opacity(0.6), lineWidth: 1) }
                .shadow(color: .black.opacity(0.7), radius: 4, y: 3)
            Circle()
                .fill(LinearGradient(colors: [Color(hex: 0x55595E), Color(hex: 0xEDEFF1)], startPoint: .top, endPoint: .bottom))
                .padding(6)
            Circle()
                .fill(RadialGradient(colors: [Color(hex: 0xFFFDF6), Color(hex: 0xE3DCC6)], center: .center, startRadius: 8, endRadius: 58)
                    .shadow(.inner(color: .black.opacity(0.65), radius: 4, y: 3)))
                .padding(8)
            Canvas { context, size in
                let center = CGPoint(x: size.width / 2, y: size.height / 2)
                func point(_ value: Double, _ radius: CGFloat) -> CGPoint {
                    let radians = DialGauge.angle(for: value).radians - .pi / 2
                    return CGPoint(x: center.x + cos(radians) * radius, y: center.y + sin(radians) * radius)
                }
                for step in 0...50 {
                    let value = Double(step) / 50
                    let isMajor = step % 10 == 0, isMedium = step % 5 == 0
                    var path = Path()
                    path.move(to: point(value, 53))
                    path.addLine(to: point(value, isMajor ? 44 : isMedium ? 47 : 49.5))
                    context.stroke(path, with: .color(value >= 0.8 ? Color(hex: 0xB3251B) : Color(hex: 0x33312C)),
                                   lineWidth: isMajor ? 2 : isMedium ? 1.2 : 0.7)
                    if isMajor {
                        context.draw(Text(verbatim: "\(step * 2)").font(.classic(9)).foregroundStyle(Color(hex: 0x33312C)),
                                     at: point(value, 36))
                    }
                }
            }
        }
    }
}

private struct Needle: View {
    var body: some View {
        ZStack {
            Path { path in
                path.move(to: CGPoint(x: 65, y: 17))
                path.addLine(to: CGPoint(x: 67.6, y: 65))
                path.addLine(to: CGPoint(x: 66.8, y: 80))
                path.addLine(to: CGPoint(x: 63.2, y: 80))
                path.addLine(to: CGPoint(x: 62.4, y: 65))
                path.closeSubpath()
            }
            .fill(LinearGradient(colors: [Color(hex: 0xF0483A), Color(hex: 0xA3170E)], startPoint: .leading, endPoint: .trailing))
            Circle()
                .fill(RadialGradient(colors: [Color(hex: 0x8A8F96), Color(hex: 0x1E2023)],
                                     center: UnitPoint(x: 0.4, y: 0.3), startRadius: 0, endRadius: 9))
                .overlay { Circle().strokeBorder(.black.opacity(0.7), lineWidth: 0.5) }
                .frame(width: 15, height: 15)
        }
        .frame(width: DialGauge.diameter, height: DialGauge.diameter)
    }
}

private struct DialGlass: View {
    var body: some View {
        Circle()
            .fill(LinearGradient(colors: [.white.opacity(0.34), .white.opacity(0.03)], startPoint: .top, endPoint: .bottom))
            .mask {
                Ellipse()
                    .frame(width: 128, height: 80)
                    .offset(y: -36)
            }
            .padding(10)
            .allowsHitTesting(false)
    }
}
