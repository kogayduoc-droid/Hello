import SwiftUI
import UIKit

/// Plays extracted GIF frames smoothly inside the main iOS app.
struct AnimatedGifView: View {
    let item: GifItem
    var displayMode: WidgetDisplayMode = .fill
    var playbackInterval: Double? = nil

    @State private var frames: [UIImage] = []
    @State private var currentIndex: Int = 0

    private var effectiveInterval: Double {
        let base = playbackInterval ?? item.averageFrameDelay
        return max(0.05, base)
    }

    var body: some View {
        ZStack {
            Color.black.opacity(0.08)

            if !frames.isEmpty {
                let image = frames[currentIndex % frames.count]
                Image(uiImage: image)
                    .resizable()
                    .aspectRatio(contentMode: displayMode == .fill ? .fill : .fit)
                    .clipped()
            } else {
                ProgressView()
            }
        }
        .task(id: item.id) {
            let loaded = await Task.detached(priority: .userInitiated) {
                GifStorage.shared.loadFrames(for: item)
            }.value
            frames = loaded
            currentIndex = 0
        }
        .task(id: "\(item.id)-\(effectiveInterval)-\(frames.count)") {
            guard frames.count > 1 else { return }
            let nanos = UInt64(effectiveInterval * 1_000_000_000)
            while !Task.isCancelled {
                try? await Task.sleep(nanoseconds: nanos)
                guard !Task.isCancelled else { break }
                currentIndex = (currentIndex + 1) % frames.count
            }
        }
    }
}
