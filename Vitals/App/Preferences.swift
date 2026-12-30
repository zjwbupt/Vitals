import SwiftUI

enum MenuBarStyle: String, CaseIterable, Identifiable {
    case values, gauges, graph

    var id: Self { self }

    var title: LocalizedStringKey {
        switch self {
        case .values: "Numbers"
        case .gauges: "Gauges"
        case .graph: "Graph"
        }
    }
}

enum PanelSkin: String, CaseIterable, Identifiable {
    case classic, modern

    var id: Self { self }

    var title: LocalizedStringKey {
        switch self {
        case .classic: "Classic"
        case .modern: "Modern"
        }
    }
}

enum PreferenceKey {
    static let skin = "panelSkin"
    static let style = "menuBarStyle"
    static let showsCPU = "showsCPU"
    static let showsMemory = "showsMemory"
    static let showsNetwork = "showsNetwork"
    static let interval = "refreshInterval"
    static let processSort = "processSort"
}

extension UserDefaults {
    static let intervalChoices = [1, 2, 5]

    var refreshInterval: Int {
        let stored = integer(forKey: PreferenceKey.interval)
        return Self.intervalChoices.contains(stored) ? stored : 2
    }
}
