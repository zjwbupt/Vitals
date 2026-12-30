import AppKit

/// Caches names and icons, which would otherwise hit the disk on every refresh.
enum AppNames {
    private static var names: [String: String] = [:]
    private static var icons: [String: NSImage] = [:]

    static func name(for app: AppUsage) -> String {
        if let cached = names[app.id] { return cached }
        var name = app.id
        if app.isApp {
            name = FileManager.default.displayName(atPath: app.id)
            if name.hasSuffix(".app") { name.removeLast(4) }
        } else {
            name = (app.id as NSString).lastPathComponent
            // com.apple.WebKit.WebContent reads better as "WebKit WebContent".
            if name.hasPrefix("com.apple.") {
                name = String(name.dropFirst("com.apple.".count)).replacing(".", with: " ")
            }
        }
        names[app.id] = name
        return name
    }

    static func icon(for app: AppUsage) -> NSImage {
        if let cached = icons[app.id] { return cached }
        let icon = NSWorkspace.shared.icon(forFile: app.id)
        icons[app.id] = icon
        return icon
    }
}
