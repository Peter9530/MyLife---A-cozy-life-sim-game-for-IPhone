import SpriteKit
import UIKit

/// Central texture lookup for every sprite in the game.
///
/// Each sprite has an asset name (for example `house_room_livingRoom_rundown`).
/// If an image with that name exists in `Assets.xcassets`, it is used.
/// Otherwise the code-drawn placeholder is rendered once and cached.
/// Final art can therefore be dropped in without touching code. See `docs/ART_AND_AUDIO.md`.
@MainActor
final class ArtProvider {
    static let shared = ArtProvider()

    private var cache: [String: SKTexture] = [:]

    private init() {}

    func texture(
        _ assetName: String,
        size: CGSize,
        scale: CGFloat = 2,
        draw: (CGContext, CGSize) -> Void
    ) -> SKTexture {
        let cacheKey = "\(assetName)|\(Int(size.width))x\(Int(size.height))"
        if let cached = cache[cacheKey] { return cached }

        let texture: SKTexture
        if let image = UIImage(named: assetName) {
            texture = SKTexture(image: image)
        } else {
            let format = UIGraphicsImageRendererFormat()
            format.scale = scale
            format.opaque = false
            let renderer = UIGraphicsImageRenderer(size: size, format: format)
            let image = renderer.image { context in
                draw(context.cgContext, size)
            }
            texture = SKTexture(image: image)
        }
        cache[cacheKey] = texture
        return texture
    }

    func purge() {
        cache.removeAll()
    }
}

/// Small deterministic random generator so code-drawn art looks the same every launch.
struct SeededRandom: RandomNumberGenerator {
    private var state: UInt64

    init(seed: UInt64) {
        state = seed &+ 0x9E37_79B9_7F4A_7C15
    }

    mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        return z ^ (z >> 31)
    }

    mutating func value(_ range: ClosedRange<CGFloat>) -> CGFloat {
        CGFloat.random(in: range, using: &self)
    }
}

/// Drawing helpers for code-drawn placeholder art.
@MainActor
enum Draw {
    static func linearGradient(
        _ ctx: CGContext,
        in rect: CGRect,
        colors: [UIColor],
        vertical: Bool = true,
        clip path: UIBezierPath? = nil
    ) {
        ctx.saveGState()
        if let path {
            path.addClip()
        } else {
            ctx.clip(to: rect)
        }
        let cgColors = colors.map(\.cgColor) as CFArray
        if let gradient = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: cgColors, locations: nil) {
            let start = vertical ? CGPoint(x: rect.midX, y: rect.minY) : CGPoint(x: rect.minX, y: rect.midY)
            let end = vertical ? CGPoint(x: rect.midX, y: rect.maxY) : CGPoint(x: rect.maxX, y: rect.midY)
            ctx.drawLinearGradient(gradient, start: start, end: end, options: [.drawsBeforeStartLocation, .drawsAfterEndLocation])
        }
        ctx.restoreGState()
    }

    static func radialGlow(_ ctx: CGContext, center: CGPoint, radius: CGFloat, color: UIColor) {
        let colors = [color.cgColor, color.withAlphaComponent(0).cgColor] as CFArray
        guard let gradient = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: colors, locations: [0, 1]) else { return }
        ctx.drawRadialGradient(gradient, startCenter: center, startRadius: 0, endCenter: center, endRadius: radius, options: [])
    }

    static func fill(_ path: UIBezierPath, _ color: UIColor) {
        color.setFill()
        path.fill()
    }

    static func stroke(_ path: UIBezierPath, _ color: UIColor, width: CGFloat) {
        color.setStroke()
        path.lineWidth = width
        path.lineCapStyle = .round
        path.lineJoinStyle = .round
        path.stroke()
    }

    /// A jagged crack starting at `start`.
    static func crack(from start: CGPoint, length: CGFloat, angle: CGFloat, rng: inout SeededRandom) -> UIBezierPath {
        let path = UIBezierPath()
        path.move(to: start)
        var point = start
        var direction = angle
        let segments = 5
        for index in 0..<segments {
            direction += rng.value(-0.6...0.6)
            let step = length / CGFloat(segments)
            point = CGPoint(x: point.x + cos(direction) * step, y: point.y + sin(direction) * step)
            path.addLine(to: point)
            if index == 2 {
                let branch = CGPoint(x: point.x + cos(direction + 0.9) * step * 0.8, y: point.y + sin(direction + 0.9) * step * 0.8)
                path.move(to: branch)
                path.addLine(to: point)
            }
        }
        return path
    }

    /// Text centered in `rect`.
    static func text(_ string: String, font: UIFont, color: UIColor, in rect: CGRect) {
        let attributes: [NSAttributedString.Key: Any] = [.font: font, .foregroundColor: color]
        let size = (string as NSString).size(withAttributes: attributes)
        let origin = CGPoint(x: rect.midX - size.width / 2, y: rect.midY - size.height / 2)
        (string as NSString).draw(at: origin, withAttributes: attributes)
    }

    static func textSize(_ string: String, font: UIFont) -> CGSize {
        (string as NSString).size(withAttributes: [.font: font])
    }
}
