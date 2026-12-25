import Foundation
import ImageIO
import UIKit
import UniformTypeIdentifiers

public enum GifDecoderError: LocalizedError {
    case invalidImageData
    case emptyFrames
    case encodingFailed

    public var errorDescription: String? {
        switch self {
        case .invalidImageData:
            return "Không thể đọc dữ liệu ảnh GIF."
        case .emptyFrames:
            return "Ảnh không có khung hình nào."
        case .encodingFailed:
            return "Không thể nén khung hình cho widget."
        }
    }
}

/// Decodes animated GIF data into downsampled, WidgetKit-safe frame images.
public enum GifDecoder {
    /// Maximum pixel dimension for widget frames to stay well below WidgetKit's 30 MB memory cap.
    public static let maxWidgetPixelSize: CGFloat = 420
    /// Maximum number of frames kept per GIF to keep storage and timeline snapshots lightweight.
    public static let maxStoredFrames: Int = 24

    public struct DecodedFrame {
        public let image: UIImage
        public let delay: Double
    }

    /// Extracts uniformly sampled, downsampled frames from GIF (or static image) data.
    public static func decodeFrames(
        from data: Data,
        maxPixelSize: CGFloat = maxWidgetPixelSize,
        maxFrames: Int = maxStoredFrames
    ) throws -> [DecodedFrame] {
        guard let source = CGImageSourceCreateWithData(data as CFData, nil) else {
            throw GifDecoderError.invalidImageData
        }

        let totalCount = CGImageSourceGetCount(source)
        guard totalCount > 0 else {
            throw GifDecoderError.emptyFrames
        }

        // Uniformly sample frame indices if the GIF has more frames than `maxFrames`.
        let indices: [Int]
        if totalCount <= maxFrames {
            indices = Array(0..<totalCount)
        } else {
            let step = Double(totalCount) / Double(maxFrames)
            indices = (0..<maxFrames).map { min(totalCount - 1, Int(Double($0) * step)) }
        }

        let thumbnailOptions: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceThumbnailMaxPixelSize: maxPixelSize,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceShouldCacheImmediately: true
        ]

        var frames: [DecodedFrame] = []
        frames.reserveCapacity(indices.count)

        for index in indices {
            let cgImage = CGImageSourceCreateThumbnailAtIndex(source, index, thumbnailOptions as CFDictionary)
                ?? CGImageSourceCreateImageAtIndex(source, index, nil)
            guard let cgImage else { continue }

            let delay = frameDelay(at: index, in: source)
            frames.append(DecodedFrame(image: UIImage(cgImage: cgImage), delay: delay))
        }

        guard !frames.isEmpty else {
            throw GifDecoderError.emptyFrames
        }

        return frames
    }

    /// Reads the per-frame delay from GIF properties, falling back to 0.1s.
    private static func frameDelay(at index: Int, in source: CGImageSource) -> Double {
        let defaultDelay = 0.1
        guard let properties = CGImageSourceCopyPropertiesAtIndex(source, index, nil) as? [CFString: Any],
              let gifProperties = properties[kCGImagePropertyGIFDictionary] as? [CFString: Any] else {
            return defaultDelay
        }

        let unclamped = gifProperties[kCGImagePropertyGIFUnclampedDelayTime] as? Double
        let clamped = gifProperties[kCGImagePropertyGIFDelayTime] as? Double
        let delay = unclamped ?? clamped ?? defaultDelay
        return delay < 0.02 ? defaultDelay : delay
    }
}
