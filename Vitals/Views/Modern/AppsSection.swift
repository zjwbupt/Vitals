import AppKit
import SwiftUI

struct AppsSection: View {
    let apps: [AppUsage]
    let hasCPU: Bool

    @AppStorage(PreferenceKey.processSort) private var sort = ProcessSort.cpu

    private static let rowCount = 5

    private var rows: [AppUsage] { apps.top(Self.rowCount, by: sort) }

    private var isReady: Bool { !apps.isEmpty && (sort == .memory || hasCPU) }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Top Apps")
                    .font(.headline)
                Spacer()
                Picker("Sort By", selection: $sort) {
                    Text("CPU").tag(ProcessSort.cpu)
                    Text("Memory").tag(ProcessSort.memory)
                }
                .pickerStyle(.segmented)
                .labelsHidden()
                .controlSize(.small)
                .fixedSize()
            }
            VStack(spacing: 6) {
                if isReady {
                    ForEach(rows) { AppRow(app: $0, sort: sort) }
                } else {
                    // Same shape as the real rows, so the panel does not jump when data arrives.
                    ForEach(0..<Self.rowCount, id: \.self) { _ in
                        AppRow(app: AppUsage(id: "Loading App", cpu: 0, memory: 0), sort: sort)
                    }
                    .redacted(reason: .placeholder)
                    .accessibilityHidden(true)
                }
            }
        }
    }
}

private struct AppRow: View {
    let app: AppUsage
    let sort: ProcessSort

    var body: some View {
        HStack(spacing: 8) {
            icon
                .frame(width: 18, height: 18)
            Text(verbatim: AppNames.name(for: app))
                .lineLimit(1)
                .truncationMode(.middle)
            Spacer(minLength: 8)
            Group {
                switch sort {
                case .cpu: Text(app.cpu, format: .percent.precision(.fractionLength(1)))
                case .memory: Text(app.memory.memoryText)
                }
            }
            .monospacedDigit()
            .foregroundStyle(.secondary)
        }
        .font(.callout)
        .help(app.id)
        .accessibilityElement(children: .combine)
    }

    @ViewBuilder private var icon: some View {
        if app.isApp {
            Image(nsImage: AppNames.icon(for: app))
                .resizable()
        } else {
            Image(systemName: "gearshape")
                .foregroundStyle(.secondary)
        }
    }
}
