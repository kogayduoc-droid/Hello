import AppIntents
import SwiftUI
import UIKit
import WidgetKit

struct GifWidgetEntry: TimelineEntry {
    let date: Date
    let gifID: String?
    let gifName: String
    let caption: String
    let frameURL: URL?
    let frameIndex: Int
    let totalFrames: Int
    let displayMode: WidgetDisplayMode
    let isPaused: Bool
    let showControls: Bool

    static let placeholder = GifWidgetEntry(
        date: Date(),
        gifID: nil,
        gifName: "GIF Widget",
        caption: "Chọn GIF trong app",
        frameURL: nil,
        frameIndex: 0,
        totalFrames: 1,
        displayMode: .fill,
        isPaused: false,
        showControls: true
    )
}

struct GifTimelineProvider: AppIntentTimelineProvider {
    func placeholder(in context: Context) -> GifWidgetEntry {
        .placeholder
    }

    func snapshot(for configuration: SelectGifIntent, in context: Context) async -> GifWidgetEntry {
        guard let item = resolveGif(for: configuration) else {
            return .placeholder
        }
        let offset = GifStorage.shared.frameOffset(for: item.id)
        let isPaused = GifStorage.shared.isPaused(gifID: item.id)
        return makeEntry(
            date: Date(),
            item: item,
            frameIndex: offset % max(1, item.frameCount),
            configuration: configuration,
            isPaused: isPaused
        )
    }

    func timeline(for configuration: SelectGifIntent, in context: Context) async -> Timeline<GifWidgetEntry> {
        guard let item = resolveGif(for: configuration), item.frameCount > 0 else {
            return Timeline(entries: [.placeholder], policy: .after(Date().addingTimeInterval(300)))
        }

        let now = Date()
        let offset = GifStorage.shared.frameOffset(for: item.id)
        let isPaused = GifStorage.shared.isPaused(gifID: item.id)

        if isPaused || item.frameCount == 1 {
            let entry = makeEntry(
                date: now,
                item: item,
                frameIndex: offset % item.frameCount,
                configuration: configuration,
                isPaused: isPaused
            )
            return Timeline(entries: [entry], policy: .never)
        }

        // Schedule a batch of frame entries spaced by `frameInterval` seconds (min 1s per WidgetKit limits).
        let interval = max(1.0, configuration.frameInterval)
        let batchCount = min(60, max(item.frameCount * 2, 24))
        var entries: [GifWidgetEntry] = []
        entries.reserveCapacity(batchCount)

        for step in 0..<batchCount {
            let entryDate = now.addingTimeInterval(Double(step) * interval)
            let frameIndex = (offset + step) % item.frameCount
            entries.append(
                makeEntry(
                    date: entryDate,
                    item: item,
                    frameIndex: frameIndex,
                    configuration: configuration,
                    isPaused: false
                )
            )
        }

        return Timeline(entries: entries, policy: .atEnd)
    }

    private func resolveGif(for configuration: SelectGifIntent) -> GifItem? {
        if let selectedID = configuration.selectedGif?.id,
           let matched = GifStorage.shared.gif(withID: selectedID) {
            return matched
        }
        return GifStorage.shared.loadAllGifs().first
    }

    private func makeEntry(
        date: Date,
        item: GifItem,
        frameIndex: Int,
        configuration: SelectGifIntent,
        isPaused: Bool
    ) -> GifWidgetEntry {
        GifWidgetEntry(
            date: date,
            gifID: item.id,
            gifName: item.name,
            caption: item.caption,
            frameURL: item.frameURL(at: frameIndex),
            frameIndex: frameIndex,
            totalFrames: item.frameCount,
            displayMode: configuration.displayMode,
            isPaused: isPaused,
            showControls: configuration.showControls
        )
    }
}

struct GifWidgetEntryView: View {
    let entry: GifWidgetEntry
    @Environment(\.widgetFamily) private var family

    var body: some View {
        ZStack {
            if let frameURL = entry.frameURL,
               let uiImage = UIImage(contentsOfFile: frameURL.path) {
                Image(uiImage: uiImage)
                    .resizable()
                    .aspectRatio(contentMode: entry.displayMode == .fill ? .fill : .fit)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .clipped()
                    .contentTransition(.opacity)
            } else {
                emptyStateView
            }

            overlayContent
        }
        .containerBackground(for: .widget) {
            Color.black
        }
    }

    @ViewBuilder
    private var overlayContent: some View {
        if let gifID = entry.gifID {
            VStack {
                Spacer()

                HStack(alignment: .bottom, spacing: 6) {
                    if !entry.caption.isEmpty {
                        Text(entry.caption)
                            .font(family == .systemSmall ? .caption2.weight(.semibold) : .caption.weight(.semibold))
                            .foregroundStyle(.white)
                            .lineLimit(1)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                            .background(.black.opacity(0.48), in: Capsule())
                    }

                    Spacer(minLength: 0)

                    if entry.showControls {
                        HStack(spacing: 6) {
                            Button(intent: TogglePauseGifIntent(gifID: gifID)) {
                                Image(systemName: entry.isPaused ? "play.fill" : "pause.fill")
                                    .font(.caption2.weight(.bold))
                                    .foregroundStyle(.white)
                                    .frame(width: 26, height: 26)
                                    .background(.black.opacity(0.55), in: Circle())
                            }
                            .buttonStyle(.plain)

                            Button(intent: NextFrameGifIntent(gifID: gifID, totalFrames: entry.totalFrames)) {
                                Image(systemName: "forward.frame.fill")
                                    .font(.caption2.weight(.bold))
                                    .foregroundStyle(.white)
                                    .frame(width: 26, height: 26)
                                    .background(.black.opacity(0.55), in: Circle())
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
                .padding(10)
            }
        }
    }

    private var emptyStateView: some View {
        ZStack {
            LinearGradient(
                colors: [Color.indigo, Color.purple],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )

            VStack(spacing: 6) {
                Image(systemName: "photo.on.rectangle.angled")
                    .font(.title2)
                Text("Mở app GIF Widget")
                    .font(.caption.weight(.semibold))
                Text("để thêm ảnh GIF")
                    .font(.caption2)
                    .opacity(0.85)
            }
            .foregroundStyle(.white)
            .multilineTextAlignment(.center)
            .padding(12)
        }
    }
}

struct GifWidget: Widget {
    let kind: String = "GifWidget"

    var body: some WidgetConfiguration {
        AppIntentConfiguration(
            kind: kind,
            intent: SelectGifIntent.self,
            provider: GifTimelineProvider()
        ) { entry in
            GifWidgetEntryView(entry: entry)
        }
        .configurationDisplayName("GIF Widget")
        .description("Hiển thị ảnh GIF động ngay trên màn hình chính iPhone.")
        .supportedFamilies([.systemSmall, .systemMedium, .systemLarge])
        .contentMarginsDisabled()
    }
}
