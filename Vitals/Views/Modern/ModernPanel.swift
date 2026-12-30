import SwiftUI

struct ModernPanel: View {
    let readings: Readings
    let apps: [AppUsage]
    let hasAppCPU: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            CPUSection(cpu: readings.cpu, history: readings.cpuHistory)
            Divider()
            MemorySection(memory: readings.memory, history: readings.memoryHistory)
            Divider()
            NetworkSection(rate: readings.network, history: readings.networkHistory)
            Divider()
            AppsSection(apps: apps, hasCPU: hasAppCPU)
            Divider()
            PanelFooter()
        }
        .padding(16)
    }
}

struct SectionHeader<Detail: View>: View {
    let title: LocalizedStringKey
    let symbol: String
    let value: Double
    @ViewBuilder let detail: Detail

    var body: some View {
        HStack(alignment: .center) {
            VStack(alignment: .leading, spacing: 3) {
                Label(title, systemImage: symbol)
                    .font(.headline)
                detail
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            Text(value, format: .wholePercent)
                .font(.system(size: 28, weight: .semibold, design: .rounded))
                .monospacedDigit()
        }
        .accessibilityElement(children: .combine)
    }
}

private struct CPUSection: View {
    let cpu: CPUSnapshot
    let history: [HistoryPoint]

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            SectionHeader(title: "CPU", symbol: "cpu", value: cpu.load.total) {
                Text("User \(cpu.load.user.formatted(.wholePercent)) · System \(cpu.load.system.formatted(.wholePercent))")
                    .monospacedDigit()
            }
            HistoryChart(title: "CPU", points: history) { _ in .seriesBlue }
            CoreGrid(clusters: cpu.clusters)
        }
        .help("Load average \(cpu.loadAverage.formatted(.number.precision(.fractionLength(2))))")
    }
}

private struct CoreGrid: View {
    let clusters: [CoreCluster]

    var body: some View {
        HStack(spacing: 14) {
            ForEach(clusters) { cluster in
                HStack(spacing: 4) {
                    if !cluster.name.isEmpty {
                        Text(verbatim: cluster.name)
                            .font(.caption2.weight(.semibold))
                            .foregroundStyle(.secondary)
                            .help(cluster.title)
                    }
                    ForEach(cluster.cores) { core in
                        MeterBar(value: core.load)
                            .help("Core \(core.id + 1): \(core.load.formatted(.wholePercent))")
                            .accessibilityLabel("Core \(core.id + 1): \(core.load.formatted(.wholePercent))")
                    }
                }
            }
        }
    }
}

private struct MeterBar: View {
    let value: Double

    var body: some View {
        Capsule()
            .fill(.quaternary)
            .overlay(alignment: .leading) {
                GeometryReader { proxy in
                    Capsule()
                        .fill(Color.seriesBlue)
                        .frame(width: proxy.size.width * min(max(value, 0), 1))
                }
            }
            .clipShape(.capsule)
            .frame(height: 5)
    }
}

private struct MemorySection: View {
    let memory: MemorySnapshot
    let history: [HistoryPoint]

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            SectionHeader(title: "Memory Pressure", symbol: "memorychip", value: memory.pressure) {
                HStack(spacing: 4) {
                    Image(systemName: memory.level.symbol)
                        .foregroundStyle(memory.level.color)
                    Text(memory.level.title)
                }
            }
            HistoryChart(title: "Memory Pressure", points: history) { $0.level.color }
            MemoryBreakdown(memory: memory)
        }
    }
}

private struct MemoryBreakdown: View {
    let memory: MemorySnapshot

    private var parts: [MemoryPart] { memory.parts }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            GeometryReader { proxy in
                HStack(spacing: 2) {
                    ForEach(parts) { part in
                        Rectangle()
                            .fill(part.color)
                            .frame(width: width(of: part, in: proxy.size.width))
                    }
                    Spacer(minLength: 0)
                }
            }
            .frame(height: 8)
            .background(.quaternary)
            .clipShape(.capsule)
            .accessibilityHidden(true)

            Grid(alignment: .leading, horizontalSpacing: 16, verticalSpacing: 4) {
                GridRow { legend(parts[0]); legend(parts[1]) }
                GridRow { legend(parts[2]); legend(parts[3]) }
            }

            HStack {
                Text("Used \(memory.used.memoryText) of \(memory.total.memoryText)")
                Spacer()
                Text("Swap \(memory.swapUsed.memoryText)")
            }
            .font(.caption)
            .monospacedDigit()
            .foregroundStyle(.secondary)
        }
    }

    private func width(of part: MemoryPart, in available: CGFloat) -> CGFloat {
        guard memory.total > 0 else { return 0 }
        return max(0, available * Double(part.bytes) / Double(memory.total) - 2)
    }

    private func legend(_ part: MemoryPart) -> some View {
        HStack(spacing: 6) {
            Circle()
                .fill(part.color)
                .frame(width: 7, height: 7)
            Text(part.title)
                .foregroundStyle(.secondary)
            Spacer(minLength: 4)
            Text(part.bytes.memoryText)
                .monospacedDigit()
        }
        .font(.caption)
        .accessibilityElement(children: .combine)
    }
}
