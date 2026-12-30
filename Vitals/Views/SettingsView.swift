import ServiceManagement
import SwiftUI

struct SettingsView: View {
    @AppStorage(PreferenceKey.style) private var style = MenuBarStyle.values
    @AppStorage(PreferenceKey.showsCPU) private var showsCPU = true
    @AppStorage(PreferenceKey.showsMemory) private var showsMemory = true
    @AppStorage(PreferenceKey.showsNetwork) private var showsNetwork = true
    @AppStorage(PreferenceKey.skin) private var skin = PanelSkin.classic
    @AppStorage(PreferenceKey.interval) private var interval = 2

    var body: some View {
        Form {
            Section("Menu Bar") {
                Picker("Style", selection: $style) {
                    ForEach(MenuBarStyle.allCases) { Text($0.title).tag($0) }
                }
                .pickerStyle(.segmented)
                // At least one stays on, or there would be nothing left to click.
                Toggle("Show CPU", isOn: $showsCPU)
                    .disabled(!showsMemory && !showsNetwork)
                Toggle("Show memory pressure", isOn: $showsMemory)
                    .disabled(!showsCPU && !showsNetwork)
                Toggle("Show network speed", isOn: $showsNetwork)
                    .disabled(!showsCPU && !showsMemory)
            }
            Section("Panel") {
                Picker("Appearance", selection: $skin) {
                    ForEach(PanelSkin.allCases) { Text($0.title).tag($0) }
                }
                .pickerStyle(.segmented)
            }
            Section("General") {
                Picker("Refresh every", selection: $interval) {
                    ForEach(UserDefaults.intervalChoices, id: \.self) { seconds in
                        Text(Duration.seconds(seconds), format: .units(allowed: [.seconds], width: .wide))
                            .tag(seconds)
                    }
                }
                LoginItemToggle()
            }
        }
        .formStyle(.grouped)
        .frame(width: 400)
        .fixedSize(horizontal: false, vertical: true)
    }
}

/// The system owns this state, and it can change in System Settings at any time.
private struct LoginItemToggle: View {
    @Environment(\.appearsActive) private var appearsActive
    @State private var status = SMAppService.mainApp.status
    @State private var errorMessage: String?

    var body: some View {
        Toggle(isOn: Binding(get: { status == .enabled || status == .requiresApproval }, set: update)) {
            Text("Open at login")
            if let errorMessage {
                Text(verbatim: errorMessage)
            } else if status == .requiresApproval {
                Text("Needs your approval in System Settings.")
            }
        }
        .onChange(of: appearsActive) { status = SMAppService.mainApp.status }

        if status == .requiresApproval {
            Button("Open Login Items Settings…") { SMAppService.openSystemSettingsLoginItems() }
        }
    }

    private func update(_ enabled: Bool) {
        do {
            try enabled ? SMAppService.mainApp.register() : SMAppService.mainApp.unregister()
            errorMessage = nil
        } catch {
            errorMessage = error.localizedDescription
        }
        status = SMAppService.mainApp.status
    }
}
