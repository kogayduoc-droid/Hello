import Foundation
import ImageIO
import UIKit
import UniformTypeIdentifiers

/// Procedurally generates colorful animated GIFs so the user can test the app & widget immediately on first launch.
public enum SampleGifGenerator {
    public static func seedDefaultGifsIfNeeded() {
        guard GifStorage.shared.loadAllGifs().isEmpty else { return }

        if let neonWave = generateNeonWaveGif() {
            _ = try? GifStorage.shared.saveGif(from: neonWave, name: "Sóng Neon", caption: "Sample GIF")
        }
        if let pulseOrb = generatePulseOrbGif() {
            _ = try? GifStorage.shared.saveGif(from: pulseOrb, name: "Hành Tinh Nhịp Đập", caption: "WidgetKit Ready")
        }
    }

    private static func generateNeonWaveGif(frameCount: Int = 16, size: CGSize = CGSize(width: 320, height: 320)) -> Data? {
        var images: [UIImage] = []
        let renderer = UIGraphicsImageRenderer(size: size)

        for i in 0..<frameCount {
            let progress = Double(i) / Double(frameCount)
            let phase = progress * 2.0 * .pi

            let image = renderer.image { ctx in
                let rect = CGRect(origin: .zero, size: size)
                let cg = ctx.cgContext

                // Animated gradient background
                let hue1 = CGFloat((0.55 + progress).truncatingRemainder(dividingBy: 1.0))
                let hue2 = CGFloat((0.78 + progress).truncatingRemainder(dividingBy: 1.0))
                let colors = [
                    UIColor(hue: hue1, saturation: 0.85, brightness: 0.25, alpha: 1).cgColor,
                    UIColor(hue: hue2, saturation: 0.90, brightness: 0.45, alpha: 1).cgColor
                ] as CFArray

                if let gradient = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: colors, locations: [0, 1]) {
                    cg.drawLinearGradient(
                        gradient,
                        start: CGPoint(x: 0, y: 0),
                        end: CGPoint(x: size.width, y: size.height),
                        options: []
                    )
                }

                // Glowing animated waves
                for layer in 0..<3 {
                    let path = UIBezierPath()
                    let amplitude = 22.0 + Double(layer) * 10.0
                    let yBase = size.height * (0.42 + Double(layer) * 0.14)

                    for x in stride(from: 0.0, through: Double(size.width), by: 6.0) {
                        let angle = (x / Double(size.width)) * 2.0 * .pi + phase + Double(layer) * 1.1
                        let y = yBase + sin(angle) * amplitude
                        if x == 0 {
                            path.move(to: CGPoint(x: x, y: y))
                        } else {
                            path.addLine(to: CGPoint(x: x, y: y))
                        }
                    }

                    let strokeHue = CGFloat((0.48 + progress + Double(layer) * 0.12).truncatingRemainder(dividingBy: 1.0))
                    UIColor(hue: strokeHue, saturation: 0.9, brightness: 1.0, alpha: 0.85).setStroke()
                    path.lineWidth = 8 - CGFloat(layer) * 1.5
                    path.lineCapStyle = .round
                    path.stroke()
                }

                // Floating orb
                let orbX = size.width * 0.5 + CGFloat(cos(phase)) * 70
                let orbY = size.height * 0.28 + CGFloat(sin(phase * 2)) * 20
                let orbRect = CGRect(x: orbX - 24, y: orbY - 24, width: 48, height: 48)
                UIColor.white.withAlphaComponent(0.9).setFill()
                UIBezierPath(ovalIn: orbRect).fill()

                // Subtle frame ring
                UIColor.white.withAlphaComponent(0.15).setStroke()
                let border = UIBezierPath(roundedRect: rect.insetBy(dx: 12, dy: 12), cornerRadius: 28)
                border.lineWidth = 2
                border.stroke()
            }
            images.append(image)
        }

        return encodeGif(images: images, frameDelay: 0.12)
    }

    private static func generatePulseOrbGif(frameCount: Int = 14, size: CGSize = CGSize(width: 320, height: 320)) -> Data? {
        var images: [UIImage] = []
        let renderer = UIGraphicsImageRenderer(size: size)

        for i in 0..<frameCount {
            let progress = Double(i) / Double(frameCount)
            let pulse = 0.5 + 0.5 * sin(progress * 2.0 * .pi)

            let image = renderer.image { ctx in
                let rect = CGRect(origin: .zero, size: size)
                UIColor(red: 0.08, green: 0.07, blue: 0.14, alpha: 1).setFill()
                ctx.fill(rect)

                let center = CGPoint(x: size.width / 2, y: size.height / 2)

                // Concentric pulsing rings
                for ring in (1...4).reversed() {
                    let radius = CGFloat(ring) * 26 + CGFloat(pulse) * 18
                    let ringRect = CGRect(x: center.x - radius, y: center.y - radius, width: radius * 2, height: radius * 2)
                    let alpha = CGFloat(0.22 + (1.0 - Double(ring) / 5.0) * 0.55)
                    let color = UIColor(
                        hue: CGFloat((0.92 + progress * 0.25).truncatingRemainder(dividingBy: 1.0)),
                        saturation: 0.85,
                        brightness: 0.98,
                        alpha: alpha
                    )
                    color.setFill()
                    UIBezierPath(ovalIn: ringRect).fill()
                }

                // Inner bright core
                let coreRadius: CGFloat = 24 + CGFloat(pulse) * 10
                let coreRect = CGRect(
                    x: center.x - coreRadius,
                    y: center.y - coreRadius,
                    width: coreRadius * 2,
                    height: coreRadius * 2
                )
                UIColor.white.setFill()
                UIBezierPath(ovalIn: coreRect).fill()
            }
            images.append(image)
        }

        return encodeGif(images: images, frameDelay: 0.1)
    }

    private static func encodeGif(images: [UIImage], frameDelay: Double) -> Data? {
        let data = NSMutableData()
        guard let destination = CGImageDestinationCreateWithData(
            data as CFMutableData,
            UTType.gif.identifier as CFString,
            images.count,
            nil
        ) else {
            return nil
        }

        let gifProperties: [CFString: Any] = [
            kCGImagePropertyGIFDictionary: [
                kCGImagePropertyGIFLoopCount: 0
            ]
        ]
        CGImageDestinationSetProperties(destination, gifProperties as CFDictionary)

        let frameProperties: [CFString: Any] = [
            kCGImagePropertyGIFDictionary: [
                kCGImagePropertyGIFDelayTime: frameDelay
            ]
        ]

        for image in images {
            if let cgImage = image.cgImage {
                CGImageDestinationAddImage(destination, cgImage, frameProperties as CFDictionary)
            }
        }

        guard CGImageDestinationFinalize(destination) else { return nil }
        return data as Data
    }
}
