import AppKit
import SwiftUI

enum ProcessSort: String, CaseIterable, Identifiable {
    case cpu, memory
    var id: Self { self }
}

extension [AppUsage] {
    func top(_ count: Int, by sort: ProcessSort) -> [AppUsage] {
        let sorted = switch sort {
        case .cpu: self.sorted { ($0.cpu, $0.memory) > ($1.cpu, $1.memory) }
        case .memory: self.sorted { $0.memory > $1.memory }
        }
        return Array(sorted.prefix(count))
    }
}

struct CoreCluster: Identifiable {
    let name: String
    let cores: [CoreLoad]
    var id: String { name }

    var title: LocalizedStringKey {
        switch name {
        case "E": "Efficiency cores"
        case "P": "Performance cores"
        default: "Cores"
        }
    }
}

extension CPUSnapshot {
    var clusters: [CoreCluster] {
        Dictionary(grouping: cores, by: \.cluster)
            .map { CoreCluster(name: $0.key, cores: $0.value) }
            .sorted { $0.name < $1.name }
    }
}

struct MemoryPart: Identifiable {
    let id: String
    let title: LocalizedStringKey
    let bytes: UInt64
    let color: Color
}

extension MemorySnapshot {
    var parts: [MemoryPart] {
        [MemoryPart(id: "app", title: "App", bytes: app, color: .seriesBlue),
         MemoryPart(id: "wired", title: "Wired", bytes: wired, color: .seriesOrange),
         MemoryPart(id: "compressed", title: "Compressed", bytes: compressed, color: .seriesAqua),
         MemoryPart(id: "cached", title: "Cached", bytes: cached, color: .gray.opacity(0.55))]
    }
}

enum PanelActions {
    static func openActivityMonitor() {
        NSWorkspace.shared.open(URL(filePath: "/System/Applications/Utilities/Activity Monitor.app"))
    }

    static func open(_ settings: OpenSettingsAction) {
        // A menu bar app is never frontmost on its own, so the window would open behind others.
        NSApp.activate()
        settings()
    }
}
