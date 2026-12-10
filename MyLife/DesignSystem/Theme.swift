import SwiftUI
import UIKit

// MARK: - Palette

/// Raw hex values. Both SwiftUI (`Palette`) and SpriteKit/UIKit (`PaletteUI`) read from here,
/// so the menus and the game world always share one set of colors.
enum PaletteHex {
    static let cream: UInt32 = 0xFFF6EC
    static let creamDeep: UInt32 = 0xF6E3CF
    static let sand: UInt32 = 0xEBD3BA
    static let peach: UInt32 = 0xFFB38A
    static let coral: UInt32 = 0xFF8A7A
    static let coralDeep: UInt32 = 0xE2675A
    static let rose: UInt32 = 0xFFC2CF
    static let mint: UInt32 = 0x9ED9C3
    static let mintDeep: UInt32 = 0x4FAE8E
    static let sky: UInt32 = 0xA9D6F5
    static let skyDeep: UInt32 = 0x5BA8DE
    static let lavender: UInt32 = 0xC9B6F2
    static let lavenderDeep: UInt32 = 0x9579D6
    static let butter: UInt32 = 0xFFE08A
    static let gold: UInt32 = 0xFFC94A
    static let goldDeep: UInt32 = 0xE39B17
    static let cocoa: UInt32 = 0x5B4636
    static let cocoaSoft: UInt32 = 0x9C8577
    static let grass: UInt32 = 0xA8D89A
    static let grassDeep: UInt32 = 0x6FB572
}

enum Palette {
    static var cream: Color { Color(hex: PaletteHex.cream) }
    static var creamDeep: Color { Color(hex: PaletteHex.creamDeep) }
    static var sand: Color { Color(hex: PaletteHex.sand) }
    static var peach: Color { Color(hex: PaletteHex.peach) }
    static var coral: Color { Color(hex: PaletteHex.coral) }
    static var coralDeep: Color { Color(hex: PaletteHex.coralDeep) }
    static var rose: Color { Color(hex: PaletteHex.rose) }
    static var mint: Color { Color(hex: PaletteHex.mint) }
    static var mintDeep: Color { Color(hex: PaletteHex.mintDeep) }
    static var sky: Color { Color(hex: PaletteHex.sky) }
    static var skyDeep: Color { Color(hex: PaletteHex.skyDeep) }
    static var lavender: Color { Color(hex: PaletteHex.lavender) }
    static var lavenderDeep: Color { Color(hex: PaletteHex.lavenderDeep) }
    static var butter: Color { Color(hex: PaletteHex.butter) }
    static var gold: Color { Color(hex: PaletteHex.gold) }
    static var goldDeep: Color { Color(hex: PaletteHex.goldDeep) }
    static var cocoa: Color { Color(hex: PaletteHex.cocoa) }
    static var cocoaSoft: Color { Color(hex: PaletteHex.cocoaSoft) }
    static var shadow: Color { Color(hex: 0x7A5A44, opacity: 0.22) }
}

enum PaletteUI {
    static var cream: UIColor { UIColor(hex: PaletteHex.cream) }
    static var creamDeep: UIColor { UIColor(hex: PaletteHex.creamDeep) }
    static var sand: UIColor { UIColor(hex: PaletteHex.sand) }
    static var peach: UIColor { UIColor(hex: PaletteHex.peach) }
    static var coral: UIColor { UIColor(hex: PaletteHex.coral) }
    static var coralDeep: UIColor { UIColor(hex: PaletteHex.coralDeep) }
    static var rose: UIColor { UIColor(hex: PaletteHex.rose) }
    static var mint: UIColor { UIColor(hex: PaletteHex.mint) }
    static var mintDeep: UIColor { UIColor(hex: PaletteHex.mintDeep) }
    static var sky: UIColor { UIColor(hex: PaletteHex.sky) }
    static var skyDeep: UIColor { UIColor(hex: PaletteHex.skyDeep) }
    static var lavender: UIColor { UIColor(hex: PaletteHex.lavender) }
    static var lavenderDeep: UIColor { UIColor(hex: PaletteHex.lavenderDeep) }
    static var butter: UIColor { UIColor(hex: PaletteHex.butter) }
    static var gold: UIColor { UIColor(hex: PaletteHex.gold) }
    static var goldDeep: UIColor { UIColor(hex: PaletteHex.goldDeep) }
    static var cocoa: UIColor { UIColor(hex: PaletteHex.cocoa) }
    static var grass: UIColor { UIColor(hex: PaletteHex.grass) }
    static var grassDeep: UIColor { UIColor(hex: PaletteHex.grassDeep) }
}

// MARK: - Spacing & radii

enum Spacing {
    static let xxs: CGFloat = 4
    static let xs: CGFloat = 6
    static let s: CGFloat = 8
    static let m: CGFloat = 12
    static let l: CGFloat = 16
    static let xl: CGFloat = 24
    static let xxl: CGFloat = 32
}

enum Radius {
    static let s: CGFloat = 10
    static let m: CGFloat = 16
    static let l: CGFloat = 22
    static let xl: CGFloat = 28
}

// MARK: - Typography (SF Pro Rounded, scales with Dynamic Type)

extension Font {
    static var mlDisplay: Font { .system(.largeTitle, design: .rounded, weight: .heavy) }
    static var mlTitle: Font { .system(.title2, design: .rounded, weight: .bold) }
    static var mlHeadline: Font { .system(.headline, design: .rounded, weight: .bold) }
    static var mlBody: Font { .system(.body, design: .rounded, weight: .medium) }
    static var mlCaption: Font { .system(.caption, design: .rounded, weight: .bold) }
    static var mlNumber: Font { .system(.title3, design: .rounded, weight: .heavy).monospacedDigit() }
}

extension UIFont {
    /// SF Pro Rounded for SpriteKit labels and code-drawn textures.
    static func rounded(size: CGFloat, weight: UIFont.Weight) -> UIFont {
        let base = UIFont.systemFont(ofSize: size, weight: weight)
        guard let descriptor = base.fontDescriptor.withDesign(.rounded) else { return base }
        return UIFont(descriptor: descriptor, size: size)
    }
}

// MARK: - Motion

extension Animation {
    /// Bouncy spring used for buttons, popups and counters.
    static var cozyBounce: Animation { .spring(response: 0.35, dampingFraction: 0.62) }
    /// Soft, settled spring for bars and layout changes.
    static var cozySoft: Animation { .spring(response: 0.5, dampingFraction: 0.85) }
}

/// With Reduce Motion on (`accessibilityReduceMotion`), things fade instead of zooming or sliding.
extension AnyTransition {
    /// A popup's entrance: a little zoom.
    static func pop(reduceMotion: Bool) -> AnyTransition {
        reduceMotion ? .opacity : .scale(scale: 0.6).combined(with: .opacity)
    }

    /// A full-screen view sliding in from an edge.
    static func slide(from edge: Edge, reduceMotion: Bool) -> AnyTransition {
        reduceMotion ? .opacity : .move(edge: edge)
    }
}

// MARK: - Shadows

enum ShadowLevel {
    case small, medium, large

    var radius: CGFloat {
        switch self {
        case .small: 4
        case .medium: 10
        case .large: 22
        }
    }

    var y: CGFloat {
        switch self {
        case .small: 2
        case .medium: 5
        case .large: 10
        }
    }
}

extension View {
    func cozyShadow(_ level: ShadowLevel = .medium) -> some View {
        shadow(color: Palette.shadow, radius: level.radius, x: 0, y: level.y)
    }
}

// MARK: - Hex helpers

extension Color {
    init(hex: UInt32, opacity: Double = 1) {
        self.init(
            .sRGB,
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255,
            opacity: opacity
        )
    }
}

extension UIColor {
    convenience init(hex: UInt32, alpha: CGFloat = 1) {
        self.init(
            red: CGFloat((hex >> 16) & 0xFF) / 255,
            green: CGFloat((hex >> 8) & 0xFF) / 255,
            blue: CGFloat(hex & 0xFF) / 255,
            alpha: alpha
        )
    }

    /// Linear mix towards `other` (0 = self, 1 = other).
    func mixed(with other: UIColor, amount: CGFloat) -> UIColor {
        var r1: CGFloat = 0, g1: CGFloat = 0, b1: CGFloat = 0, a1: CGFloat = 0
        var r2: CGFloat = 0, g2: CGFloat = 0, b2: CGFloat = 0, a2: CGFloat = 0
        getRed(&r1, green: &g1, blue: &b1, alpha: &a1)
        other.getRed(&r2, green: &g2, blue: &b2, alpha: &a2)
        let t = min(1, max(0, amount))
        return UIColor(red: r1 + (r2 - r1) * t, green: g1 + (g2 - g1) * t, blue: b1 + (b2 - b1) * t, alpha: a1 + (a2 - a1) * t)
    }

    func lighter(_ amount: CGFloat = 0.2) -> UIColor { mixed(with: .white, amount: amount) }
    func darker(_ amount: CGFloat = 0.2) -> UIColor { mixed(with: .black, amount: amount) }
}
