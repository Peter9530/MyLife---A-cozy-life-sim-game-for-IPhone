import SpriteKit
import UIKit

/// Code-drawn guests, front view. Asset names: `guest_<id>` and `ui_wish_bubble`
/// (see `docs/ART_AND_AUDIO.md`). Coordinates are y-down within `guestSize`.
extension HouseArt {

    static let guestSize = CGSize(width: 76, height: 132)

    static func guest(_ guest: GuestID) -> SKTexture {
        art.texture("guest_\(guest.rawValue)", size: guestSize) { _, _ in
            HouseArt.drawGuest(GuestLook.of(guest))
        }
    }

    /// The guest as an image, for SwiftUI popups.
    static func guestImage(_ guest: GuestID) -> UIImage {
        UIImage(cgImage: self.guest(guest).cgImage())
    }

    /// A simulated friend (same figure as the guests). Asset name: `friend_<id>`.
    static func friend(_ friend: FriendID) -> SKTexture {
        art.texture("friend_\(friend.rawValue)", size: guestSize) { _, _ in
            HouseArt.drawGuest(GuestLook.friend(friend))
        }
    }

    static func friendImage(_ friend: FriendID) -> UIImage {
        UIImage(cgImage: self.friend(friend).cgImage())
    }

    /// Speech bubble above a waiting guest; the wished-for dish is drawn on top in code.
    static func wishBubble() -> SKTexture {
        art.texture("ui_wish_bubble", size: CGSize(width: 80, height: 84)) { _, _ in
            let rect = CGRect(x: 4, y: 3, width: 72, height: 64)
            let bubble = UIBezierPath(roundedRect: rect, cornerRadius: 24)
            let tail = UIBezierPath()
            tail.move(to: CGPoint(x: 30, y: 64))
            tail.addLine(to: CGPoint(x: 40, y: 81))
            tail.addLine(to: CGPoint(x: 50, y: 64))
            tail.close()
            Draw.fill(tail, .white)
            Draw.stroke(tail, PaletteUI.peach, width: 3)
            Draw.fill(bubble, .white)
            Draw.stroke(UIBezierPath(roundedRect: rect.insetBy(dx: 1.5, dy: 1.5), cornerRadius: 23), PaletteUI.peach, width: 3)
            Draw.fill(UIBezierPath(rect: CGRect(x: 32, y: 60, width: 16, height: 6)), .white)
        }
    }

    // MARK: - Drawing

    /// Skin and hair colours, so SwiftUI views (the makeup job) can match the guest.
    static func guestColors(_ guest: GuestID) -> (skin: UIColor, hair: UIColor) {
        let look = GuestLook.of(guest)
        return (look.skin, look.hair)
    }

    struct GuestLook {
        enum Hair { case short, long, bun, cap }

        var skin: UIColor
        var hair: UIColor
        var style: Hair
        var shirt: UIColor
        var pants: UIColor
        var glasses = false
        var capColor: UIColor = PaletteUI.skyDeep

        static func of(_ guest: GuestID) -> GuestLook {
            switch guest {
            case .anna:
                GuestLook(skin: UIColor(hex: 0xF8D5BE), hair: UIColor(hex: 0x8B5A3C), style: .long,
                          shirt: PaletteUI.coral, pants: PaletteUI.skyDeep)
            case .mads:
                GuestLook(skin: UIColor(hex: 0xE9B48F), hair: UIColor(hex: 0xE8C15A), style: .short,
                          shirt: PaletteUI.mint, pants: PaletteUI.cocoa)
            case .freja:
                GuestLook(skin: UIColor(hex: 0xC98B63), hair: UIColor(hex: 0x3B2A24), style: .bun,
                          shirt: PaletteUI.lavender, pants: PaletteUI.skyDeep)
            case .oskar:
                GuestLook(skin: UIColor(hex: 0xF8D5BE), hair: UIColor(hex: 0xC8643C), style: .cap,
                          shirt: PaletteUI.butter, pants: UIColor(hex: 0x6E7FA0), capColor: PaletteUI.grassDeep)
            case .ida:
                GuestLook(skin: UIColor(hex: 0x8D5B3E), hair: UIColor(hex: 0x2E211C), style: .long,
                          shirt: PaletteUI.rose, pants: PaletteUI.mintDeep)
            case .karl:
                GuestLook(skin: UIColor(hex: 0xF2C9A8), hair: UIColor(hex: 0xC4C4C4), style: .short,
                          shirt: UIColor(hex: 0x9FB7D9), pants: PaletteUI.cocoa, glasses: true)
            }
        }

        static func friend(_ friend: FriendID) -> GuestLook {
            switch friend {
            case .sofie:
                GuestLook(skin: UIColor(hex: 0xF6CFB4), hair: UIColor(hex: 0xD9A05B), style: .bun,
                          shirt: PaletteUI.peach, pants: PaletteUI.lavenderDeep)
            case .viktor:
                GuestLook(skin: UIColor(hex: 0xD9A27A), hair: UIColor(hex: 0x4A3226), style: .short,
                          shirt: PaletteUI.cream, pants: UIColor(hex: 0x6E7FA0), glasses: true)
            case .maja:
                GuestLook(skin: UIColor(hex: 0xA86E4C), hair: UIColor(hex: 0x2E211C), style: .long,
                          shirt: PaletteUI.mint, pants: PaletteUI.coralDeep)
            case .elias:
                GuestLook(skin: UIColor(hex: 0xF2C9A8), hair: UIColor(hex: 0x1F1A17), style: .cap,
                          shirt: PaletteUI.sky, pants: PaletteUI.cocoa, capColor: PaletteUI.coral)
            case .nora:
                GuestLook(skin: UIColor(hex: 0xF8D5BE), hair: UIColor(hex: 0xB8463A), style: .long,
                          shirt: PaletteUI.rose, pants: PaletteUI.skyDeep)
            }
        }
    }

    fileprivate static func drawGuest(_ look: GuestLook) {
        let head = CGRect(x: 10, y: 8, width: 56, height: 54)

        // Long hair hangs behind the head and shoulders.
        if look.style == .long {
            box(CGRect(x: 7, y: 18, width: 62, height: 70), radius: 24, color: look.hair)
        }

        // Legs and shoes.
        for x in [CGFloat(24), 41] {
            box(CGRect(x: x, y: 106, width: 12, height: 22), radius: 5, color: look.pants)
            Draw.fill(UIBezierPath(ovalIn: CGRect(x: x - 3, y: 122, width: 18, height: 9)), PaletteUI.cocoa)
        }

        // Arms, then the body over them.
        for x in [CGFloat(6), 56] {
            box(CGRect(x: x, y: 66, width: 14, height: 36), radius: 7, color: look.shirt)
            Draw.fill(UIBezierPath(ovalIn: CGRect(x: x + 1, y: 96, width: 12, height: 12)), look.skin)
        }
        box(CGRect(x: 16, y: 60, width: 44, height: 52), radius: 15, color: look.shirt)
        Draw.fill(UIBezierPath(ovalIn: CGRect(x: 30, y: 60, width: 16, height: 8)), look.skin)

        // Head.
        if look.style == .bun {
            let bun = CGRect(x: 25, y: 0, width: 26, height: 22)
            Draw.fill(UIBezierPath(ovalIn: bun), look.hair)
            Draw.stroke(UIBezierPath(ovalIn: bun.insetBy(dx: 1.2, dy: 1.2)), look.hair.darker(0.3), width: 2.5)
        }
        Draw.fill(UIBezierPath(ovalIn: head), look.skin)
        Draw.stroke(UIBezierPath(ovalIn: head.insetBy(dx: 1.2, dy: 1.2)), look.skin.darker(0.28), width: 2.5)

        // Hair on top (or a cap).
        let center = CGPoint(x: head.midX, y: head.minY + 28)
        let cap = UIBezierPath()
        cap.addArc(withCenter: center, radius: 29, startAngle: .pi, endAngle: 0, clockwise: true)
        if look.style == .cap {
            cap.close()
            Draw.fill(cap, look.capColor)
            Draw.stroke(cap, look.capColor.darker(0.3), width: 2.5)
            box(CGRect(x: 30, y: center.y - 5, width: 40, height: 9), radius: 4, color: look.capColor.darker(0.12))
            // A bit of hair under the cap.
            Draw.fill(UIBezierPath(ovalIn: CGRect(x: 10, y: center.y - 2, width: 14, height: 12)), look.hair)
        } else {
            // Fringe with a wavy edge.
            cap.addQuadCurve(to: CGPoint(x: center.x + 10, y: center.y - 6), controlPoint: CGPoint(x: center.x + 22, y: center.y - 2))
            cap.addQuadCurve(to: CGPoint(x: center.x - 8, y: center.y - 8), controlPoint: CGPoint(x: center.x + 2, y: center.y + 2))
            cap.addQuadCurve(to: CGPoint(x: center.x - 29, y: center.y), controlPoint: CGPoint(x: center.x - 22, y: center.y + 2))
            cap.close()
            Draw.fill(cap, look.hair)
            Draw.stroke(cap, look.hair.darker(0.3), width: 2.5)
        }

        // Face.
        let eyeY = head.minY + 34
        for x in [head.midX - 10, head.midX + 10] {
            Draw.fill(UIBezierPath(ovalIn: CGRect(x: x - 3.5, y: eyeY - 4, width: 7, height: 8)), PaletteUI.cocoa)
            Draw.fill(UIBezierPath(ovalIn: CGRect(x: x - 1, y: eyeY - 3, width: 2.5, height: 2.5)), .white)
            Draw.fill(UIBezierPath(ovalIn: CGRect(x: x - (x < head.midX ? 9 : -2), y: eyeY + 6, width: 9, height: 5)),
                      PaletteUI.rose.withAlphaComponent(0.8))
        }
        if look.glasses {
            for x in [head.midX - 10, head.midX + 10] {
                Draw.stroke(UIBezierPath(ovalIn: CGRect(x: x - 7, y: eyeY - 7, width: 14, height: 14)), PaletteUI.cocoa, width: 2)
            }
            let bridge = UIBezierPath()
            bridge.move(to: CGPoint(x: head.midX - 3, y: eyeY - 1))
            bridge.addLine(to: CGPoint(x: head.midX + 3, y: eyeY - 1))
            Draw.stroke(bridge, PaletteUI.cocoa, width: 2)
        }
        let smile = UIBezierPath()
        smile.addArc(withCenter: CGPoint(x: head.midX, y: eyeY + 7), radius: 6, startAngle: 0.15 * .pi, endAngle: 0.85 * .pi, clockwise: true)
        Draw.stroke(smile, PaletteUI.cocoa, width: 2.5)
    }
}
