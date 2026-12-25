import AppIntents
import Foundation
import WidgetKit

/// Represents a saved GIF selectable in the Widget configuration sheet.
struct GifEntity: AppEntity {
    let id: String
    let name: String

    static var typeDisplayRepresentation: TypeDisplayRepresentation {
        TypeDisplayRepresentation(name: "Ảnh GIF")
    }

    static var defaultQuery = GifEntityQuery()

    var displayRepresentation: DisplayRepresentation {
        DisplayRepresentation(title: "\(name)")
    }
}

struct GifEntityQuery: EntityQuery {
    func entities(for identifiers: [String]) async throws -> [GifEntity] {
        let all = GifStorage.shared.loadAllGifs()
        return all
            .filter { identifiers.contains($0.id) }
            .map { GifEntity(id: $0.id, name: $0.name) }
    }

    func suggestedEntities() async throws -> [GifEntity] {
        GifStorage.shared.loadAllGifs().map { GifEntity(id: $0.id, name: $0.name) }
    }

    func defaultResult() async -> GifEntity? {
        GifStorage.shared.loadAllGifs().first.map { GifEntity(id: $0.id, name: $0.name) }
    }
}

/// Configuration intent shown when the user long-presses the widget and taps "Edit Widget".
struct SelectGifIntent: WidgetConfigurationIntent {
    static var title: LocalizedStringResource = "Cấu hình GIF Widget"
    static var description = IntentDescription("Chọn ảnh GIF, tốc độ chuyển khung và chế độ hiển thị cho widget.")

    @Parameter(title: "Ảnh GIF")
    var selectedGif: GifEntity?

    @Parameter(title: "Tốc độ (giây/khung)", default: 1.0, inclusiveRange: (1.0, 10.0))
    var frameInterval: Double

    @Parameter(title: "Chế độ hiển thị", default: .fill)
    var displayMode: WidgetDisplayMode

    @Parameter(title: "Hiện nút điều khiển", default: true)
    var showControls: Bool

    init() {}
}

/// Interactive iOS 17+ AppIntent to pause or resume GIF playback directly from the Home Screen widget.
struct TogglePauseGifIntent: AppIntent {
    static var title: LocalizedStringResource = "Tạm dừng / Phát GIF"

    @Parameter(title: "GIF ID")
    var gifID: String

    init() {
        self.gifID = ""
    }

    init(gifID: String) {
        self.gifID = gifID
    }

    func perform() async throws -> some IntentResult {
        guard !gifID.isEmpty else { return .result() }
        _ = GifStorage.shared.togglePaused(for: gifID)
        WidgetCenter.shared.reloadAllTimelines()
        return .result()
    }
}

/// Interactive iOS 17+ AppIntent to advance to the next GIF frame directly from the Home Screen widget.
struct NextFrameGifIntent: AppIntent {
    static var title: LocalizedStringResource = "Khung hình tiếp theo"

    @Parameter(title: "GIF ID")
    var gifID: String

    @Parameter(title: "Tổng số khung")
    var totalFrames: Int

    init() {
        self.gifID = ""
        self.totalFrames = 1
    }

    init(gifID: String, totalFrames: Int) {
        self.gifID = gifID
        self.totalFrames = totalFrames
    }

    func perform() async throws -> some IntentResult {
        guard !gifID.isEmpty else { return .result() }
        _ = GifStorage.shared.advanceFrameOffset(for: gifID, totalFrames: totalFrames)
        WidgetCenter.shared.reloadAllTimelines()
        return .result()
    }
}
