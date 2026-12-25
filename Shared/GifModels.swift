import Foundation
import AppIntents

/// How the GIF image scales inside the widget frame.
public enum WidgetDisplayMode: String, Codable, CaseIterable, Sendable, AppEnum {
    case fill
    case fit

    public static var typeDisplayRepresentation: TypeDisplayRepresentation {
        TypeDisplayRepresentation(name: "Chế độ hiển thị")
    }

    public static var caseDisplayRepresentations: [WidgetDisplayMode: DisplayRepresentation] {
        [
            .fill: DisplayRepresentation(title: "Lấp đầy (Fill)"),
            .fit: DisplayRepresentation(title: "Vừa khung (Fit)")
        ]
    }
}

/// Metadata for a saved GIF whose frames have been extracted and optimized for WidgetKit.
public struct GifItem: Identifiable, Codable, Hashable, Sendable {
    public let id: String
    public var name: String
    public let frameCount: Int
    public let frameFilenames: [String]
    /// Original per-frame delays in seconds (used for smooth in-app preview).
    public let frameDelays: [Double]
    public let createdAt: Date
    public var caption: String

    public init(
        id: String = UUID().uuidString,
        name: String,
        frameCount: Int,
        frameFilenames: [String],
        frameDelays: [Double],
        createdAt: Date = Date(),
        caption: String = ""
    ) {
        self.id = id
        self.name = name
        self.frameCount = frameCount
        self.frameFilenames = frameFilenames
        self.frameDelays = frameDelays
        self.createdAt = createdAt
        self.caption = caption
    }

    public var averageFrameDelay: Double {
        guard !frameDelays.isEmpty else { return 0.1 }
        return frameDelays.reduce(0, +) / Double(frameDelays.count)
    }

    public var totalDuration: Double {
        frameDelays.reduce(0, +)
    }

    public func frameURL(at index: Int) -> URL? {
        guard !frameFilenames.isEmpty else { return nil }
        let safeIndex = ((index % frameFilenames.count) + frameFilenames.count) % frameFilenames.count
        return AppGroup.gifsDirectoryURL
            .appendingPathComponent(id, isDirectory: true)
            .appendingPathComponent(frameFilenames[safeIndex])
    }
}
