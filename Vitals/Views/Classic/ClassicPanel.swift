import SwiftUI

/// Chrome dials, linen and glossy bars, after the iOS 6 era. The materials are fixed,
/// so this skin looks the same in light and dark mode.
struct ClassicPanel: View {
    let readings: Readings
    let apps: [AppUsage]
    let hasAppCPU: Bool

    var body: some View {
        VStack(spacing: 0) {
            ClassicBar()
            VStack(spacing: 11) {
                HStack(alignment: .top, spacing: 12) {
                    cpuColumn
                    memoryColumn
                }
                CoreLights(clusters: readings.cpu.clusters)
                ClassicMemory(memory: readings.memory)
                ClassicNetwork(rate: readings.network, history: readings.networkHistory)
                ClassicApps(apps: apps, hasCPU: hasAppCPU)
            }
            .padding(12)
        }
        .background { Linen() }
        .clipShape(.rect(cornerRadius: 12))
        .environment(\.colorScheme, .light)
    }

    private var cpuColumn: some View {
        VStack(spacing: 7) {
            DialGauge(title: "CPU", value: readings.cpu.load.total)
            Text("User \(readings.cpu.load.user.formatted(.wholePercent)) · System \(readings.cpu.load.system.formatted(.wholePercent))")
                .monospacedDigit()
                .modifier(Caption())
            GlassScreen {
                HistoryChart(title: "CPU", points: readings.cpuHistory, height: 38) { _ in Color(hex: 0x5CC8FF) }
            }
        }
        .help("Load average \(readings.cpu.loadAverage.formatted(.number.precision(.fractionLength(2))))")
    }

    private var memoryColumn: some View {
        VStack(spacing: 7) {
            DialGauge(title: "Memory Pressure", value: readings.memory.pressure)
            HStack(spacing: 6) {
                Lamp(color: readings.memory.level.color)
                Text(readings.memory.level.title)
            }
            .modifier(Caption())
            GlassScreen {
                HistoryChart(title: "Memory Pressure", points: readings.memoryHistory, height: 38) { $0.level.color }
            }
        }
    }
}

private struct Caption: ViewModifier {
    func body(content: Content) -> some View {
        content
            .font(.classic(11))
            .foregroundStyle(Color(hex: 0xE4E7EB))
            .engraved()
            .lineLimit(1)
            .minimumScaleFactor(0.8)
            .frame(height: 14)
    }
}

private struct ClassicBar: View {
    @Environment(\.openSettings) private var openSettings
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        ZStack {
            Text(verbatim: "Vitals")
                .font(.classic(19))
                .foregroundStyle(.white)
                .engraved()
            HStack(spacing: 6) {
                Button("Activity Monitor", systemImage: "waveform.path.ecg") {
                    PanelActions.openActivityMonitor()
                    dismiss()
                }
                .help("Activity Monitor")
                Spacer()
                Button("Settings…", systemImage: "gearshape.fill") {
                    PanelActions.open(openSettings)
                    dismiss()
                }
                .keyboardShortcut(",")
                .help("Settings…")
                Button("Quit Vitals", systemImage: "power") { NSApp.terminate(nil) }
                    .keyboardShortcut("q")
                    .help("Quit Vitals")
            }
            .buttonStyle(BarButtonStyle())
        }
        .padding(.horizontal, 10)
        .frame(height: 42)
        .background {
            LinearGradient(stops: [.init(color: Color(hex: 0xCBD5E2), location: 0), .init(color: Color(hex: 0x93A7C1), location: 0.5),
                                   .init(color: Color(hex: 0x7F96B4), location: 0.5), .init(color: Color(hex: 0x6B84A6), location: 1)],
                           startPoint: .top, endPoint: .bottom)
        }
        .overlay(alignment: .top) { Rectangle().fill(.white.opacity(0.6)).frame(height: 1) }
        .overlay(alignment: .bottom) { Rectangle().fill(Color(hex: 0x1F2A3A)).frame(height: 1) }
        .shadow(color: .black.opacity(0.6), radius: 3, y: 2)
        .zIndex(1)
    }
}

/// One LED column per core, like the level meters on a mixing desk.
private struct CoreLights: View {
    let clusters: [CoreCluster]

    var body: some View {
        GlassScreen {
            HStack(spacing: 14) {
                ForEach(clusters) { cluster in
                    HStack(spacing: 4) {
                        if !cluster.name.isEmpty {
                            Text(verbatim: cluster.name)
                                .font(.classic(11))
                                .foregroundStyle(Color(hex: 0x9FB0C0))
                                .help(cluster.title)
                        }
                        ForEach(cluster.cores) { core in
                            LEDColumn(value: core.load)
                                .help("Core \(core.id + 1): \(core.load.formatted(.wholePercent))")
                                .accessibilityLabel("Core \(core.id + 1): \(core.load.formatted(.wholePercent))")
                        }
                    }
                }
            }
            .frame(height: 34)
        }
    }
}

private struct LEDColumn: View {
    let value: Double

    private static let count = 8

    var body: some View {
        Canvas { context, size in
            let step = size.height / CGFloat(Self.count)
            let lit = Int((min(max(value, 0), 1) * Double(Self.count)).rounded())
            for index in 0..<Self.count {
                let color: Color = index >= 7 ? Color(hex: 0xFF4B3A) : index >= 5 ? Color(hex: 0xFFC929) : Color(hex: 0x58E04C)
                let rect = CGRect(x: 0, y: size.height - CGFloat(index + 1) * step + 0.75, width: size.width, height: step - 1.5)
                context.fill(Path(roundedRect: rect, cornerRadius: 1), with: .color(color.opacity(index < lit ? 1 : 0.14)))
            }
        }
    }
}

private struct ClassicMemory: View {
    let memory: MemorySnapshot

    var body: some View {
        TableGroup {
            VStack(spacing: 8) {
                tube
                let parts = memory.parts
                Grid(alignment: .leading, horizontalSpacing: 12, verticalSpacing: 4) {
                    GridRow { legend(parts[0]); legend(parts[1]) }
                    GridRow { legend(parts[2]); legend(parts[3]) }
                }
                HStack {
                    Text("Used \(memory.used.memoryText) of \(memory.total.memoryText)")
                    Spacer()
                    Text("Swap \(memory.swapUsed.memoryText)")
                }
                .font(.classic(11, bold: false))
                .foregroundStyle(Color(hex: 0x5A6270))
            }
            .monospacedDigit()
            .padding(10)
        }
    }

    private var tube: some View {
        GeometryReader { proxy in
            HStack(spacing: 1) {
                ForEach(memory.parts) { part in
                    Rectangle()
                        .fill(part.color)
                        .frame(width: memory.total > 0
                               ? max(0, proxy.size.width * Double(part.bytes) / Double(memory.total) - 1) : 0)
                }
                Spacer(minLength: 0)
            }
        }
        .frame(height: 15)
        .background(Color(hex: 0xD3D7DC))
        .overlay {
            // Rounded shading and a hard highlight make the bar read as a glass tube.
            LinearGradient(stops: [.init(color: .white.opacity(0.25), location: 0), .init(color: .white.opacity(0.6), location: 0.12),
                                   .init(color: .white.opacity(0.22), location: 0.48), .init(color: .clear, location: 0.5),
                                   .init(color: .black.opacity(0.22), location: 1)],
                           startPoint: .top, endPoint: .bottom)
        }
        .clipShape(.capsule)
        .overlay { Capsule().strokeBorder(.black.opacity(0.5), lineWidth: 1) }
        .accessibilityHidden(true)
    }

    private func legend(_ part: MemoryPart) -> some View {
        HStack(spacing: 6) {
            RoundedRectangle(cornerRadius: 2)
                .fill(part.color)
                .overlay { RoundedRectangle(cornerRadius: 2).strokeBorder(.black.opacity(0.35), lineWidth: 0.5) }
                .frame(width: 9, height: 9)
            Text(part.title)
                .font(.classic(11))
                .foregroundStyle(.black)
            Spacer(minLength: 4)
            Text(part.bytes.memoryText)
                .font(.classic(11, bold: false))
                .foregroundStyle(Color(hex: 0x385487))
                .layoutPriority(1)
        }
        .lineLimit(1)
        .minimumScaleFactor(0.8)
        .accessibilityElement(children: .combine)
    }
}

private struct ClassicApps: View {
    let apps: [AppUsage]
    let hasCPU: Bool

    @AppStorage(PreferenceKey.processSort) private var sort = ProcessSort.cpu

    private static let rowCount = 5

    private var rows: [AppUsage?] {
        guard !apps.isEmpty, sort == .memory || hasCPU else { return Array(repeating: nil, count: Self.rowCount) }
        return apps.top(Self.rowCount, by: sort)
    }

    var body: some View {
        VStack(spacing: 7) {
            HStack {
                Text("Top Apps")
                    .font(.classic(14))
                    .foregroundStyle(Color(hex: 0xE4E7EB))
                    .engraved()
                Spacer()
                ClassicSegments(selection: $sort)
            }
            .padding(.leading, 4)
            TableGroup {
                VStack(spacing: 0) {
                    ForEach(Array(rows.enumerated()), id: \.offset) { index, app in
                        if index > 0 { Rectangle().fill(Color(hex: 0xD0D3D8)).frame(height: 1) }
                        row(app)
                    }
                }
            }
        }
    }

    private func row(_ app: AppUsage?) -> some View {
        HStack(spacing: 8) {
            if let app {
                icon(app).frame(width: 18, height: 18)
                Text(verbatim: AppNames.name(for: app))
                    .font(.classic(12))
                    .foregroundStyle(.black)
                    .lineLimit(1)
                    .truncationMode(.middle)
                Spacer(minLength: 8)
                Group {
                    switch sort {
                    case .cpu: Text(app.cpu, format: .percent.precision(.fractionLength(1)))
                    case .memory: Text(app.memory.memoryText)
                    }
                }
                .font(.classic(12, bold: false))
                .monospacedDigit()
                .foregroundStyle(Color(hex: 0x385487))
            }
        }
        .padding(.horizontal, 10)
        .frame(maxWidth: .infinity, minHeight: 27, maxHeight: 27)
        .help(app?.id ?? "")
        .accessibilityElement(children: .combine)
        .accessibilityHidden(app == nil)
    }

    @ViewBuilder private func icon(_ app: AppUsage) -> some View {
        if app.isApp {
            Image(nsImage: AppNames.icon(for: app)).resizable()
        } else {
            Image(systemName: "gearshape.fill")
                .foregroundStyle(LinearGradient(colors: [Color(hex: 0xA9AEB5), Color(hex: 0x5F656D)], startPoint: .top, endPoint: .bottom))
        }
    }
}
