import SwiftUI

/// Picks the skin and ties the sampling of apps to the panel being on screen.
struct PanelView: View {
    @Environment(SystemMonitor.self) private var monitor
    @AppStorage(PreferenceKey.skin) private var skin = PanelSkin.classic
    @State private var isVisible = false

    var body: some View {
        Group {
            switch skin {
            case .classic: ClassicPanel(readings: monitor.panel, apps: monitor.apps, hasAppCPU: monitor.hasAppCPU)
            case .modern: ModernPanel(readings: monitor.panel, apps: monitor.apps, hasAppCPU: monitor.hasAppCPU)
            }
        }
        .frame(width: 312)
        .onWindowVisibilityChange { isVisible = $0 }
        .task(id: isVisible) {
            if isVisible { await monitor.runPanel() }
        }
    }
}
