import Foundation
import UIKit

/// Manages persistence of extracted GIF frames and widget playback state inside the shared App Group.
public final class GifStorage: Sendable {
    public static let shared = GifStorage()

    private init() {}

    // MARK: - GIF Library CRUD

    public func loadAllGifs() -> [GifItem] {
        guard let data = try? Data(contentsOf: AppGroup.indexFileURL),
              let items = try? JSONDecoder().decode([GifItem].self, from: data) else {
            return []
        }
        return items
    }

    public func gif(withID id: String) -> GifItem? {
        loadAllGifs().first { $0.id == id }
    }

    @discardableResult
    public func saveGif(from data: Data, name: String, caption: String = "") throws -> GifItem {
        let decodedFrames = try GifDecoder.decodeFrames(from: data)
        let id = UUID().uuidString
        let gifDir = AppGroup.gifsDirectoryURL.appendingPathComponent(id, isDirectory: true)
        try FileManager.default.createDirectory(at: gifDir, withIntermediateDirectories: true)

        var filenames: [String] = []
        var delays: [Double] = []

        for (index, frame) in decodedFrames.enumerated() {
            let filename = String(format: "frame_%03d.jpg", index)
            let fileURL = gifDir.appendingPathComponent(filename)
            guard let jpegData = frame.image.jpegData(compressionQuality: 0.82) else {
                throw GifDecoderError.encodingFailed
            }
            try jpegData.write(to: fileURL, options: .atomic)
            filenames.append(filename)
            delays.append(frame.delay)
        }

        let item = GifItem(
            id: id,
            name: name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? "GIF mới" : name,
            frameCount: filenames.count,
            frameFilenames: filenames,
            frameDelays: delays,
            createdAt: Date(),
            caption: caption
        )

        var all = loadAllGifs()
        all.insert(item, at: 0)
        try persistIndex(all)
        return item
    }

    public func updateGif(_ updated: GifItem) throws {
        var all = loadAllGifs()
        guard let idx = all.firstIndex(where: { $0.id == updated.id }) else { return }
        all[idx] = updated
        try persistIndex(all)
    }

    public func deleteGif(id: String) throws {
        var all = loadAllGifs()
        all.removeAll { $0.id == id }
        try persistIndex(all)

        let gifDir = AppGroup.gifsDirectoryURL.appendingPathComponent(id, isDirectory: true)
        try? FileManager.default.removeItem(at: gifDir)
    }

    public func loadFrames(for item: GifItem) -> [UIImage] {
        item.frameFilenames.compactMap { filename in
            let url = AppGroup.gifsDirectoryURL
                .appendingPathComponent(item.id, isDirectory: true)
                .appendingPathComponent(filename)
            return UIImage(contentsOfFile: url.path)
        }
    }

    private func persistIndex(_ items: [GifItem]) throws {
        let data = try JSONEncoder().encode(items)
        try data.write(to: AppGroup.indexFileURL, options: .atomic)
    }

    // MARK: - Widget Playback State (Interactive Controls)

    private func pauseKey(for gifID: String) -> String { "gif_paused_\(gifID)" }
    private func offsetKey(for gifID: String) -> String { "gif_offset_\(gifID)" }

    public func isPaused(gifID: String) -> Bool {
        AppGroup.userDefaults.bool(forKey: pauseKey(for: gifID))
    }

    public func setPaused(_ paused: Bool, for gifID: String) {
        AppGroup.userDefaults.set(paused, forKey: pauseKey(for: gifID))
    }

    public func togglePaused(for gifID: String) -> Bool {
        let next = !isPaused(gifID: gifID)
        setPaused(next, for: gifID)
        return next
    }

    public func frameOffset(for gifID: String) -> Int {
        AppGroup.userDefaults.integer(forKey: offsetKey(for: gifID))
    }

    public func advanceFrameOffset(for gifID: String, totalFrames: Int) -> Int {
        guard totalFrames > 0 else { return 0 }
        let next = (frameOffset(for: gifID) + 1) % totalFrames
        AppGroup.userDefaults.set(next, forKey: offsetKey(for: gifID))
        return next
    }
}
