import AppKit
import SwiftUI

struct PanelFooter: View {
    @Environment(\.openSettings) private var openSettings
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        HStack(spacing: 12) {
            Button("Activity Monitor", systemImage: "waveform.path.ecg.rectangle") {
                PanelActions.openActivityMonitor()
                dismiss()
            }
            Spacer()
            Button("Settings…", systemImage: "gearshape") {
                PanelActions.open(openSettings)
                dismiss()
            }
            .labelStyle(.iconOnly)
            .keyboardShortcut(",")
            .help("Settings…")
            Button("Quit Vitals", systemImage: "power") {
                NSApp.terminate(nil)
            }
            .labelStyle(.iconOnly)
            .keyboardShortcut("q")
            .help("Quit Vitals")
        }
        .buttonStyle(.borderless)
    }
}
