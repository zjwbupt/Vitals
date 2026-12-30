import Foundation
import Observation

struct HistoryPoint: Identifiable, Equatable {
    let id: Int
    let date: Date
    let value: Double
    var level = PressureLevel.normal
}

struct NetworkPoint: Identifiable, Equatable {
    let id: Int
    let date: Date
    let rate: NetworkRate
}

struct Readings: Equatable {
    var cpu = CPUSnapshot()
    var memory = MemorySnapshot()
    var network = NetworkRate()
    var cpuHistory: [HistoryPoint] = []
    var memoryHistory: [HistoryPoint] = []
    var networkHistory: [NetworkPoint] = []
}

/// Owns the sampling loops and the state every view reads.
@Observable
final class SystemMonitor {
    static let historyLength = 60

    /// Always up to date; read by the menu bar item.
    private(set) var current = Readings()
    /// Read by the panel, and frozen while it is closed. SwiftUI keeps the closed panel's views
    /// alive, so feeding them would redraw charts nobody can see.
    private(set) var panel = Readings()
    private(set) var apps: [AppUsage] = []
    private(set) var hasAppCPU = false

    @ObservationIgnored private var cpuSampler = CPUSampler()
    @ObservationIgnored private var networkSampler = NetworkSampler()
    @ObservationIgnored private let memorySampler = MemorySampler()
    @ObservationIgnored private let processSampler = ProcessSampler()
    @ObservationIgnored private var tick = 0
    @ObservationIgnored private var isPanelOpen = false

    init() {
        _ = cpuSampler.sample()
        _ = networkSampler.sample()
        refresh()
        Task { [weak self] in
            // A short first window, so the menu bar shows a real number almost at once.
            var delay = Duration.milliseconds(500)
            while true {
                try? await Task.sleep(for: delay, tolerance: delay / 10)
                guard let self else { return }
                refresh()
                delay = .seconds(UserDefaults.standard.refreshInterval)
            }
        }
    }

    private func refresh() {
        tick += 1
        var next = current
        if let sample = cpuSampler.sample() {
            next.cpu = sample
            append(HistoryPoint(id: tick, date: .now, value: sample.load.total), to: &next.cpuHistory)
        }
        if let sample = memorySampler.sample() {
            next.memory = sample
            append(HistoryPoint(id: tick, date: .now, value: sample.pressure, level: sample.level),
                   to: &next.memoryHistory)
        }
        // The first window is a few microseconds long, far too short for a meaningful rate.
        if tick > 1, let sample = networkSampler.sample() {
            next.network = sample
            append(NetworkPoint(id: tick, date: .now, rate: sample), to: &next.networkHistory)
        }
        current = next
        if isPanelOpen { panel = next }
    }

    private func append<Point>(_ point: Point, to history: inout [Point]) {
        history.append(point)
        if history.count > Self.historyLength { history.removeFirst() }
    }

    /// Runs only while the panel is open; the caller cancels it when the panel closes.
    func runPanel() async {
        isPanelOpen = true
        panel = current
        defer { isPanelOpen = false }
        await processSampler.reset()
        hasAppCPU = false
        var delay = Duration.seconds(1)
        while !Task.isCancelled {
            if let result = try? await processSampler.sample(), !Task.isCancelled {
                apps = result.apps
                hasAppCPU = result.hasCPU
            }
            try? await Task.sleep(for: delay)
            delay = .seconds(max(2, UserDefaults.standard.refreshInterval))
        }
    }
}
