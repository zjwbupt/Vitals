import AppKit
import SwiftUI

extension Color {
    init(hex: UInt32) {
        self.init(red: Double(hex >> 16 & 0xFF) / 255, green: Double(hex >> 8 & 0xFF) / 255, blue: Double(hex & 0xFF) / 255)
    }
}

extension Font {
    static func classic(_ size: CGFloat, bold: Bool = true) -> Font {
        .custom(bold ? "HelveticaNeue-Bold" : "HelveticaNeue", fixedSize: size)
    }
}

extension View {
    /// Light text pressed into a dark surface: the shadow sits above the glyphs.
    func engraved() -> some View { shadow(color: .black.opacity(0.65), radius: 0, y: -1) }
}

/// Woven dark cloth, generated once and tiled.
struct Linen: View {
    private static let tile = makeTile()

    var body: some View {
        Image(decorative: Self.tile, scale: 2)
            .resizable(resizingMode: .tile)
            .overlay {
                RadialGradient(colors: [.white.opacity(0.10), .black.opacity(0.30)],
                               center: .top, startRadius: 20, endRadius: 620)
            }
    }

    private static func makeTile() -> CGImage {
        let side = 256
        var seed: UInt64 = 0x9E37_79B9_7F4A_7C15
        func random() -> Double {
            seed ^= seed << 13; seed ^= seed >> 7; seed ^= seed << 17
            return Double(seed % 1000) / 1000 - 0.5
        }
        var threads = [Double](repeating: 0, count: side * side)
        // Short streaks in both directions, wrapped at the edges so the tile repeats without seams.
        for _ in 0..<(side * side / 5) {
            let x = Int((random() + 0.5) * Double(side)), y = Int((random() + 0.5) * Double(side))
            let strength = random() * 0.06, length = 8 + Int((random() + 0.5) * 26), isHorizontal = random() > 0
            for step in 0..<length {
                let column = (x + (isHorizontal ? step : 0)) % side, row = (y + (isHorizontal ? 0 : step)) % side
                threads[row * side + column] += strength
            }
        }
        let pixels = threads.map { UInt8(min(max(0.215 + $0, 0.08), 0.42) * 255) }
        let provider = CGDataProvider(data: Data(pixels) as CFData)!
        return CGImage(width: side, height: side, bitsPerComponent: 8, bitsPerPixel: 8, bytesPerRow: side,
                       space: CGColorSpaceCreateDeviceGray(), bitmapInfo: [], provider: provider,
                       decode: nil, shouldInterpolate: false, intent: .defaultIntent)!
    }
}

/// A dark display set into the surface, under a sheet of glass.
struct GlassScreen<Content: View>: View {
    @ViewBuilder let content: Content

    private let shape = RoundedRectangle(cornerRadius: 6)

    var body: some View {
        content
            .padding(6)
            .background {
                shape.fill(LinearGradient(colors: [Color(hex: 0x0B1016), Color(hex: 0x1A242E)], startPoint: .top, endPoint: .bottom)
                    .shadow(.inner(color: .black, radius: 4, y: 2)))
            }
            .overlay {
                shape.fill(LinearGradient(stops: [.init(color: .white.opacity(0.16), location: 0),
                                                  .init(color: .white.opacity(0.05), location: 0.48),
                                                  .init(color: .clear, location: 0.5)],
                                          startPoint: .top, endPoint: .bottom))
                    .allowsHitTesting(false)
            }
            .overlay { shape.strokeBorder(.black.opacity(0.85)) }
            // The lower lip of the recess catches the light.
            .background { shape.fill(.white.opacity(0.22)).offset(y: 1) }
            .environment(\.colorScheme, .dark)
    }
}

/// The white rounded group from a classic settings table.
struct TableGroup<Content: View>: View {
    @ViewBuilder let content: Content

    private let shape = RoundedRectangle(cornerRadius: 9)

    var body: some View {
        content
            .background(LinearGradient(colors: [.white, Color(hex: 0xF1F2F4)], startPoint: .top, endPoint: .bottom))
            .clipShape(shape)
            .overlay { shape.strokeBorder(.black.opacity(0.45)) }
            .shadow(color: .black.opacity(0.55), radius: 2, y: 1)
    }
}

/// Glossy blue-grey fill shared by the bar buttons and the segmented control.
struct GlossyFill: View {
    let isPressed: Bool

    var body: some View {
        LinearGradient(stops: isPressed
                       ? [.init(color: Color(hex: 0x2C4163), location: 0), .init(color: Color(hex: 0x3F5F8E), location: 1)]
                       : [.init(color: Color(hex: 0x9DB1CB), location: 0), .init(color: Color(hex: 0x6584AD), location: 0.5),
                          .init(color: Color(hex: 0x4F719F), location: 0.5), .init(color: Color(hex: 0x5C7DAA), location: 1)],
                       startPoint: .top, endPoint: .bottom)
    }
}

struct BarButtonStyle: ButtonStyle {
    private let shape = RoundedRectangle(cornerRadius: 5)

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .labelStyle(.iconOnly)
            .font(.system(size: 13, weight: .bold))
            .foregroundStyle(.white)
            .engraved()
            .frame(width: 32, height: 28)
            .background { GlossyFill(isPressed: configuration.isPressed) }
            .clipShape(shape)
            .overlay { shape.strokeBorder(Color(hex: 0x24344E).opacity(0.85)) }
            .background { shape.fill(.white.opacity(0.35)).offset(y: 1) }
            .contentShape(shape)
    }
}

struct ClassicSegments: View {
    @Binding var selection: ProcessSort

    private let shape = RoundedRectangle(cornerRadius: 5)

    var body: some View {
        HStack(spacing: 0) {
            segment("CPU", .cpu)
            Rectangle().fill(Color(hex: 0x24344E)).frame(width: 1)
            segment("Memory", .memory)
        }
        .frame(height: 24)
        .clipShape(shape)
        .overlay { shape.strokeBorder(Color(hex: 0x15202F)) }
        .background { shape.fill(.white.opacity(0.22)).offset(y: 1) }
        .fixedSize()
        .accessibilityRepresentation {
            Picker("Sort By", selection: $selection) {
                Text("CPU").tag(ProcessSort.cpu)
                Text("Memory").tag(ProcessSort.memory)
            }
        }
    }

    private func segment(_ title: LocalizedStringKey, _ value: ProcessSort) -> some View {
        Button { selection = value } label: {
            Text(title)
                .font(.classic(12))
                .foregroundStyle(.white)
                .engraved()
                .padding(.horizontal, 12)
                .frame(maxHeight: .infinity)
                .background { GlossyFill(isPressed: selection == value) }
                .contentShape(.rect)
        }
        .buttonStyle(.plain)
    }
}

/// A small jewel indicator lamp.
struct Lamp: View {
    let color: Color

    var body: some View {
        Circle()
            .fill(color.shadow(.inner(color: .black.opacity(0.5), radius: 2, y: -1)))
            .overlay(alignment: .top) {
                Ellipse()
                    .fill(LinearGradient(colors: [.white.opacity(0.9), .white.opacity(0)], startPoint: .top, endPoint: .bottom))
                    .frame(width: 6, height: 4)
                    .padding(.top, 1)
            }
            .overlay { Circle().stroke(.black.opacity(0.7), lineWidth: 1) }
            .frame(width: 10, height: 10)
            .shadow(color: color.opacity(0.9), radius: 4)
    }
}
