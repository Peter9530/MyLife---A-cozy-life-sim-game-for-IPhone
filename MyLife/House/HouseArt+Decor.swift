import SpriteKit
import UIKit

/// Code-drawn decorations from the shop. Asset names: `decor_<id>` (see `docs/ART_AND_AUDIO.md`).
/// Coordinates are y-down within the size from `HouseLayout.placement(for:)`.
extension HouseArt {

    static func decor(_ decor: DecorID) -> SKTexture {
        let size = HouseLayout.placement(for: decor).size
        return art.texture("decor_\(decor.rawValue)", size: size) { ctx, size in
            switch decor {
            case .plant: HouseArt.drawPlant(size: size)
            case .clock: HouseArt.drawClock(ctx, size: size)
            case .herbs: HouseArt.drawHerbs()
            case .cakeStand: HouseArt.drawCakeStand()
            case .towels: HouseArt.drawTowels()
            case .teddy: HouseArt.drawTeddy()
            case .birdbath: HouseArt.drawBirdbath()
            case .gnome: HouseArt.drawGnome()
            case .gramophone: HouseArt.drawGramophone()
            case .copperPans: HouseArt.drawCopperPans()
            case .rubberDuck: HouseArt.drawRubberDuck()
            case .fairyLights: HouseArt.drawFairyLights(size: size)
            case .birdhouse: HouseArt.drawBirdhouse()
            }
        }
    }

    /// The decoration as an image, for the shop list.
    static func decorImage(_ decor: DecorID) -> UIImage {
        UIImage(cgImage: self.decor(decor).cgImage())
    }

    private static func leaf(center: CGPoint, length: CGFloat, angle: CGFloat, color: UIColor) {
        let path = UIBezierPath(ovalIn: CGRect(x: -length / 2, y: -length * 0.2, width: length, height: length * 0.4))
        path.apply(CGAffineTransform(rotationAngle: angle))
        path.apply(CGAffineTransform(translationX: center.x, y: center.y))
        Draw.fill(path, color)
        Draw.stroke(path, color.darker(0.3), width: 2)
    }

    /// 70 × 120
    private static func drawPlant(size: CGSize) {
        let green = PaletteUI.grassDeep
        let leaves: [(CGPoint, CGFloat)] = [
            (CGPoint(x: 22, y: 50), -0.9), (CGPoint(x: 48, y: 46), 0.9), (CGPoint(x: 30, y: 30), -1.3),
            (CGPoint(x: 42, y: 24), 1.2), (CGPoint(x: 35, y: 14), 1.55), (CGPoint(x: 18, y: 66), -0.5), (CGPoint(x: 52, y: 64), 0.5),
        ]
        for (center, angle) in leaves {
            leaf(center: center, length: 40, angle: angle, color: green)
        }
        let pot = UIBezierPath()
        pot.move(to: CGPoint(x: 12, y: 78))
        pot.addLine(to: CGPoint(x: 58, y: 78))
        pot.addLine(to: CGPoint(x: 52, y: size.height - 2))
        pot.addLine(to: CGPoint(x: 18, y: size.height - 2))
        pot.close()
        Draw.fill(pot, PaletteUI.coral)
        Draw.stroke(pot, PaletteUI.coralDeep, width: 2.5)
        box(CGRect(x: 8, y: 74, width: 54, height: 12), radius: 5, color: PaletteUI.peach)
    }

    /// 60 × 60
    private static func drawClock(_ ctx: CGContext, size: CGSize) {
        let face = CGRect(x: 4, y: 4, width: size.width - 8, height: size.height - 8)
        Draw.fill(UIBezierPath(ovalIn: face.offsetBy(dx: 0, dy: 3)), UIColor(white: 0, alpha: 0.15))
        Draw.fill(UIBezierPath(ovalIn: face), PaletteUI.mint)
        Draw.stroke(UIBezierPath(ovalIn: face.insetBy(dx: 1.5, dy: 1.5)), PaletteUI.mintDeep, width: 3)
        Draw.fill(UIBezierPath(ovalIn: face.insetBy(dx: 7, dy: 7)), PaletteUI.cream)
        let center = CGPoint(x: face.midX, y: face.midY)
        for hour in 0..<12 {
            let angle = CGFloat(hour) / 12 * 2 * .pi
            let r = face.width / 2 - 11
            Draw.fill(UIBezierPath(ovalIn: CGRect(x: center.x + cos(angle) * r - 1.5, y: center.y + sin(angle) * r - 1.5, width: 3, height: 3)), PaletteUI.cocoa)
        }
        let hands = UIBezierPath()
        hands.move(to: CGPoint(x: center.x, y: center.y - 14))
        hands.addLine(to: center)
        hands.addLine(to: CGPoint(x: center.x + 10, y: center.y + 4))
        Draw.stroke(hands, PaletteUI.cocoa, width: 3)
        Draw.fill(UIBezierPath(ovalIn: CGRect(x: center.x - 3, y: center.y - 3, width: 6, height: 6)), PaletteUI.coral)
    }

    /// 100 × 44: three herb pots on the window sill.
    private static func drawHerbs() {
        let pots: [(CGFloat, UIColor)] = [(18, PaletteUI.peach), (50, PaletteUI.sky), (82, PaletteUI.butter)]
        for (index, (x, color)) in pots.enumerated() {
            let shade = index == 1 ? PaletteUI.grass : PaletteUI.grassDeep
            for dx in [CGFloat(-7), 0, 7] {
                leaf(center: CGPoint(x: x + dx, y: 14 - abs(dx) * 0.3), length: 16, angle: .pi / 2 + dx * 0.08, color: shade)
            }
            box(CGRect(x: x - 13, y: 22, width: 26, height: 20), radius: 5, color: color)
        }
    }

    /// 64 × 44: a cake under a glass dome.
    private static func drawCakeStand() {
        box(CGRect(x: 6, y: 34, width: 52, height: 6), radius: 3, color: UIColor(hex: 0xDDE3E8))
        box(CGRect(x: 28, y: 38, width: 8, height: 6), radius: 2, color: UIColor(hex: 0xDDE3E8))
        box(CGRect(x: 14, y: 18, width: 36, height: 16), radius: 5, color: PaletteUI.rose)
        Draw.fill(UIBezierPath(rect: CGRect(x: 15, y: 24, width: 34, height: 3)), .white)
        Draw.fill(UIBezierPath(ovalIn: CGRect(x: 27, y: 10, width: 10, height: 10)), PaletteUI.coral)
        let dome = UIBezierPath()
        dome.move(to: CGPoint(x: 8, y: 34))
        dome.addCurve(to: CGPoint(x: 56, y: 34), controlPoint1: CGPoint(x: 8, y: -2), controlPoint2: CGPoint(x: 56, y: -2))
        Draw.fill(dome, UIColor(white: 1, alpha: 0.25))
        Draw.stroke(dome, UIColor(white: 1, alpha: 0.9), width: 2.5)
    }

    /// 70 × 84: towel rack with two towels.
    private static func drawTowels() {
        box(CGRect(x: 4, y: 6, width: 62, height: 8), radius: 4, color: UIColor(hex: 0xC9A26B))
        box(CGRect(x: 8, y: 10, width: 26, height: 70), radius: 6, color: PaletteUI.mint)
        box(CGRect(x: 36, y: 10, width: 26, height: 56), radius: 6, color: PaletteUI.rose)
        for (x, height) in [(CGFloat(8), CGFloat(70)), (36, 56)] {
            Draw.fill(UIBezierPath(rect: CGRect(x: x + 2, y: 10 + height - 14, width: 22, height: 4)), .white)
        }
    }

    /// 50 × 56
    private static func drawTeddy() {
        let fur = UIColor(hex: 0xC98B55)
        let light = UIColor(hex: 0xF2D7B0)
        for ear in [CGRect(x: 8, y: 2, width: 14, height: 14), CGRect(x: 28, y: 2, width: 14, height: 14)] {
            Draw.fill(UIBezierPath(ovalIn: ear), fur)
            Draw.stroke(UIBezierPath(ovalIn: ear), fur.darker(0.32), width: 2)
        }
        let body = CGRect(x: 8, y: 26, width: 34, height: 28)
        Draw.fill(UIBezierPath(ovalIn: body), fur)
        Draw.stroke(UIBezierPath(ovalIn: body), fur.darker(0.32), width: 2.5)
        Draw.fill(UIBezierPath(ovalIn: CGRect(x: 17, y: 34, width: 16, height: 14)), light)
        let head = CGRect(x: 10, y: 6, width: 30, height: 26)
        Draw.fill(UIBezierPath(ovalIn: head), fur)
        Draw.stroke(UIBezierPath(ovalIn: head), fur.darker(0.32), width: 2.5)
        Draw.fill(UIBezierPath(ovalIn: CGRect(x: 19, y: 18, width: 12, height: 9)), light)
        Draw.fill(UIBezierPath(ovalIn: CGRect(x: 23, y: 19, width: 4, height: 3)), PaletteUI.cocoa)
        for x in [CGFloat(17), 29] {
            Draw.fill(UIBezierPath(ovalIn: CGRect(x: x, y: 13, width: 4, height: 4)), PaletteUI.cocoa)
        }
        Draw.fill(heart(in: CGRect(x: 19, y: 36, width: 12, height: 10)), PaletteUI.coral)
    }

    /// 70 × 90
    private static func drawBirdbath() {
        let stone = UIColor(hex: 0xC9C2BA)
        box(CGRect(x: 18, y: 80, width: 34, height: 10), radius: 4, color: stone.darker(0.08))
        box(CGRect(x: 28, y: 36, width: 14, height: 46), radius: 5, color: stone)
        let bowl = UIBezierPath()
        bowl.move(to: CGPoint(x: 2, y: 28))
        bowl.addLine(to: CGPoint(x: 68, y: 28))
        bowl.addQuadCurve(to: CGPoint(x: 2, y: 28), controlPoint: CGPoint(x: 35, y: 56))
        Draw.fill(bowl, stone)
        Draw.stroke(bowl, stone.darker(0.32), width: 2.5)
        Draw.fill(UIBezierPath(ovalIn: CGRect(x: 6, y: 24, width: 58, height: 9)), PaletteUI.sky)
        // A little bird on the rim.
        Draw.fill(UIBezierPath(ovalIn: CGRect(x: 44, y: 10, width: 20, height: 16)), PaletteUI.skyDeep)
        Draw.fill(UIBezierPath(ovalIn: CGRect(x: 54, y: 4, width: 12, height: 12)), PaletteUI.skyDeep)
        Draw.fill(UIBezierPath(ovalIn: CGRect(x: 60, y: 7, width: 3, height: 3)), .white)
        let beak = UIBezierPath()
        beak.move(to: CGPoint(x: 65, y: 9))
        beak.addLine(to: CGPoint(x: 70, y: 11))
        beak.addLine(to: CGPoint(x: 65, y: 13))
        beak.close()
        Draw.fill(beak, PaletteUI.gold)
    }

    /// 48 × 72
    private static func drawGnome() {
        let hat = UIBezierPath()
        hat.move(to: CGPoint(x: 8, y: 30))
        hat.addLine(to: CGPoint(x: 24, y: 0))
        hat.addLine(to: CGPoint(x: 40, y: 30))
        hat.close()
        Draw.fill(hat, PaletteUI.coral)
        Draw.stroke(hat, PaletteUI.coralDeep, width: 2.5)
        Draw.fill(UIBezierPath(ovalIn: CGRect(x: 14, y: 24, width: 20, height: 16)), UIColor(hex: 0xF7C6B0))
        Draw.fill(UIBezierPath(ovalIn: CGRect(x: 21, y: 30, width: 6, height: 5)), PaletteUI.rose)
        let beard = UIBezierPath()
        beard.move(to: CGPoint(x: 12, y: 34))
        beard.addQuadCurve(to: CGPoint(x: 36, y: 34), controlPoint: CGPoint(x: 24, y: 62))
        beard.close()
        Draw.fill(beard, .white)
        Draw.stroke(beard, UIColor(white: 0.8, alpha: 1), width: 2)
        box(CGRect(x: 10, y: 44, width: 28, height: 22), radius: 8, color: PaletteUI.skyDeep)
        box(CGRect(x: 10, y: 64, width: 12, height: 8), radius: 3, color: PaletteUI.cocoa)
        box(CGRect(x: 26, y: 64, width: 12, height: 8), radius: 3, color: PaletteUI.cocoa)
        for x in [CGFloat(18), 28] {
            Draw.fill(UIBezierPath(ovalIn: CGRect(x: x - 1.5, y: 27, width: 3, height: 3)), PaletteUI.cocoa)
        }
    }

    // MARK: - Gifts from best friends

    /// 60 × 84: a little table with a gramophone and its horn.
    private static func drawGramophone() {
        let wood = UIColor(hex: 0xB9825A)
        box(CGRect(x: 8, y: 50, width: 44, height: 8), radius: 3, color: wood)
        box(CGRect(x: 12, y: 56, width: 6, height: 28), radius: 2, color: wood.darker(0.1))
        box(CGRect(x: 42, y: 56, width: 6, height: 28), radius: 2, color: wood.darker(0.1))
        box(CGRect(x: 10, y: 36, width: 40, height: 16), radius: 4, color: wood.darker(0.15))
        Draw.fill(UIBezierPath(ovalIn: CGRect(x: 14, y: 32, width: 30, height: 8)), PaletteUI.cocoa)
        let arm = UIBezierPath()
        arm.move(to: CGPoint(x: 40, y: 36))
        arm.addQuadCurve(to: CGPoint(x: 34, y: 16), controlPoint: CGPoint(x: 46, y: 24))
        Draw.stroke(arm, PaletteUI.goldDeep, width: 3)
        let horn = UIBezierPath()
        horn.move(to: CGPoint(x: 32, y: 18))
        horn.addLine(to: CGPoint(x: 6, y: 2))
        horn.addQuadCurve(to: CGPoint(x: 18, y: 30), controlPoint: CGPoint(x: -2, y: 22))
        horn.close()
        Draw.fill(horn, PaletteUI.gold)
        Draw.stroke(horn, PaletteUI.goldDeep, width: 2.5)
    }

    /// 100 × 56: a rail with three hanging copper pans.
    private static func drawCopperPans() {
        let copper = UIColor(hex: 0xD98A4E)
        box(CGRect(x: 2, y: 4, width: 96, height: 6), radius: 3, color: UIColor(hex: 0x8C6B55))
        for (x, diameter) in [(CGFloat(20), CGFloat(28)), (50, 34), (82, 24)] {
            let hook = UIBezierPath()
            hook.move(to: CGPoint(x: x, y: 8))
            hook.addLine(to: CGPoint(x: x, y: 16))
            Draw.stroke(hook, UIColor(hex: 0x8C6B55), width: 2)
            box(CGRect(x: x - 2.5, y: 14, width: 5, height: 10), radius: 2, color: copper.darker(0.2))
            let pan = CGRect(x: x - diameter / 2, y: 22, width: diameter, height: diameter)
            Draw.fill(UIBezierPath(ovalIn: pan), copper)
            Draw.stroke(UIBezierPath(ovalIn: pan.insetBy(dx: 1.2, dy: 1.2)), copper.darker(0.3), width: 2.5)
            Draw.fill(UIBezierPath(ovalIn: pan.insetBy(dx: diameter * 0.22, dy: diameter * 0.22)), copper.lighter(0.25))
        }
    }

    /// 40 × 36
    private static func drawRubberDuck() {
        let yellow = PaletteUI.butter
        let body = CGRect(x: 2, y: 14, width: 34, height: 20)
        Draw.fill(UIBezierPath(ovalIn: body), yellow)
        Draw.stroke(UIBezierPath(ovalIn: body.insetBy(dx: 1, dy: 1)), PaletteUI.goldDeep, width: 2)
        let head = CGRect(x: 20, y: 2, width: 16, height: 16)
        Draw.fill(UIBezierPath(ovalIn: head), yellow)
        Draw.stroke(UIBezierPath(ovalIn: head.insetBy(dx: 1, dy: 1)), PaletteUI.goldDeep, width: 2)
        Draw.fill(UIBezierPath(ovalIn: CGRect(x: 29, y: 7, width: 3, height: 3)), PaletteUI.cocoa)
        box(CGRect(x: 33, y: 10, width: 7, height: 5), radius: 2.5, color: PaletteUI.coral)
    }

    /// 400 × 32: a string of little bulbs across the wall.
    private static func drawFairyLights(size: CGSize) {
        let wire = UIBezierPath()
        wire.move(to: CGPoint(x: 2, y: 6))
        let loops = 4
        let width = (size.width - 4) / CGFloat(loops)
        for index in 0..<loops {
            let start = 2 + CGFloat(index) * width
            wire.addQuadCurve(to: CGPoint(x: start + width, y: 6), controlPoint: CGPoint(x: start + width / 2, y: 30))
        }
        Draw.stroke(wire, UIColor(hex: 0x6E5A4E), width: 2)
        let colors = [PaletteUI.butter, PaletteUI.rose, PaletteUI.sky, PaletteUI.mint]
        let bulbs = 20
        for index in 0..<bulbs {
            let t = (CGFloat(index) + 0.5) / CGFloat(bulbs)
            let x = 2 + t * (size.width - 4)
            let local = (x - 2).truncatingRemainder(dividingBy: width) / width
            let y = 6 + 24 * 2 * local * (1 - local) * 0.97
            let color = colors[index % colors.count]
            Draw.fill(UIBezierPath(ovalIn: CGRect(x: x - 6, y: y - 2, width: 12, height: 12)), color.withAlphaComponent(0.35))
            Draw.fill(UIBezierPath(ovalIn: CGRect(x: x - 3.5, y: y, width: 7, height: 9)), color)
        }
    }

    /// 50 × 110: a birdhouse on a pole.
    private static func drawBirdhouse() {
        box(CGRect(x: 21, y: 48, width: 8, height: 62), radius: 3, color: UIColor(hex: 0x9C7A5B))
        box(CGRect(x: 7, y: 20, width: 36, height: 32), radius: 4, color: PaletteUI.sky)
        let roof = UIBezierPath()
        roof.move(to: CGPoint(x: 2, y: 24))
        roof.addLine(to: CGPoint(x: 25, y: 2))
        roof.addLine(to: CGPoint(x: 48, y: 24))
        roof.close()
        Draw.fill(roof, PaletteUI.coral)
        Draw.stroke(roof, PaletteUI.coralDeep, width: 2.5)
        Draw.fill(UIBezierPath(ovalIn: CGRect(x: 18, y: 28, width: 14, height: 14)), PaletteUI.cocoa)
        box(CGRect(x: 22, y: 44, width: 6, height: 3), radius: 1.5, color: UIColor(hex: 0x9C7A5B))
    }
}
