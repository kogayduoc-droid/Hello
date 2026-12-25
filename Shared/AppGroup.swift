import Foundation

/// Shared App Group configuration used by both the main app and the WidgetKit extension.
/// Update `identifier` in both `.entitlements` files and here when configuring your Apple Developer Team.
public enum AppGroup {
    public static let identifier = "group.com.gifwidget.app"

    public static var containerURL: URL {
        if let url = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: identifier) {
            return url
        }
        // Fallback for Xcode Previews or simulator runs without App Group provisioning
        let fallback = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
            .appendingPathComponent("GifWidgetShared", isDirectory: true)
        try? FileManager.default.createDirectory(at: fallback, withIntermediateDirectories: true)
        return fallback
    }

    public static var gifsDirectoryURL: URL {
        let dir = containerURL.appendingPathComponent("Gifs", isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir
    }

    public static var indexFileURL: URL {
        containerURL.appendingPathComponent("gifs_index.json")
    }

    public static var userDefaults: UserDefaults {
        UserDefaults(suiteName: identifier) ?? .standard
    }
}
