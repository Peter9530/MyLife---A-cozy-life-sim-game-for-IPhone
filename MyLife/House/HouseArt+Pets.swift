import SpriteKit
import UIKit

/// Code-drawn pets, side view facing right. Asset names: `pet_<kind>_stand`, `pet_<kind>_sleep`
/// (see `docs/ART_AND_AUDIO.md`). Coordinates are y-down within `PetKind.size`.
extension HouseArt {

    static func pet(_ kind: PetKind, sleeping: Bool) -> SKTexture {
        art.texture("pet_\(kind.rawValue)_\(sleeping ? "sleep" : "stand")", size: kind.size) { _, _ in
            switch kind {
            case .cat: HouseArt.drawCat(sleeping: sleeping)
            case .dog: HouseArt.drawDog(sleeping: sleeping)
            case .rabbit: HouseArt.drawRabbit(sleeping: sleeping)
            case .guineaPig: HouseArt.drawGuineaPig(sleeping: sleeping)
            }
        }
    }

    /// The standing pet as an image, for SwiftUI popups.
    static func petImage(_ kind: PetKind) -> UIImage {
        UIImage(cgImage: pet(kind, sleeping: false).cgImage())
    }

    static func heartParticle() -> SKTexture {
        art.texture("fx_heart", size: CGSize(width: 48, height: 44)) { _, _ in
            let shape = heart(in: CGRect(x: 4, y: 4, width: 40, height: 36))
            Draw.fill(shape, .white)
        }
    }

    // MARK: - Helpers

    private static func blob(_ rect: CGRect, _ color: UIColor) {
        let path = UIBezierPath(ovalIn: rect)
        Draw.fill(path, color)
        Draw.stroke(UIBezierPath(ovalIn: rect.insetBy(dx: 1.2, dy: 1.2)), color.darker(0.32), width: 2.5)
    }

    private static func triangle(_ a: CGPoint, _ b: CGPoint, _ c: CGPoint, _ color: UIColor, outline: Bool = true) {
        let path = UIBezierPath()
        path.move(to: a)
        path.addLine(to: b)
        path.addLine(to: c)
        path.close()
        Draw.fill(path, color)
        if outline { Draw.stroke(path, color.darker(0.32), width: 2.5) }
    }

    private static func eye(at point: CGPoint, closed: Bool, size: CGFloat = 7) {
        if closed {
            let lid = UIBezierPath()
            lid.addArc(withCenter: point, radius: size / 2, startAngle: 0, endAngle: .pi, clockwise: true)
            Draw.stroke(lid, PaletteUI.cocoa, width: 2.5)
        } else {
            Draw.fill(UIBezierPath(ovalIn: CGRect(x: point.x - size / 2, y: point.y - size / 2, width: size, height: size * 1.1)), PaletteUI.cocoa)
            Draw.fill(UIBezierPath(ovalIn: CGRect(x: point.x - size * 0.1, y: point.y - size * 0.35, width: size * 0.35, height: size * 0.35)), .white)
        }
    }

    private static func line(_ from: CGPoint, _ to: CGPoint, _ color: UIColor, width: CGFloat) {
        let path = UIBezierPath()
        path.move(to: from)
        path.addLine(to: to)
        Draw.stroke(path, color, width: width)
    }

    private static func cheek(at point: CGPoint) {
        Draw.fill(UIBezierPath(ovalIn: CGRect(x: point.x - 5, y: point.y - 3, width: 10, height: 6)), PaletteUI.rose.withAlphaComponent(0.8))
    }

    // MARK: - Cat (100 × 80)

    private static func drawCat(sleeping: Bool) {
        let fur = UIColor(hex: 0xF2A65A)
        let stripe = UIColor(hex: 0xD9822B)
        let belly = UIColor(hex: 0xFFE3C2)
        let pink = UIColor(hex: 0xF7A1B0)

        if sleeping {
            let tail = UIBezierPath()
            tail.move(to: CGPoint(x: 16, y: 66))
            tail.addQuadCurve(to: CGPoint(x: 82, y: 74), controlPoint: CGPoint(x: 40, y: 84))
            Draw.stroke(tail, stripe.darker(0.2), width: 12)
            Draw.stroke(tail, fur, width: 8)
            blob(CGRect(x: 12, y: 38, width: 74, height: 40), fur)
            for x in [CGFloat(30), 44, 58] {
                line(CGPoint(x: x, y: 40), CGPoint(x: x - 4, y: 52), stripe, width: 4)
            }
            triangle(CGPoint(x: 62, y: 46), CGPoint(x: 64, y: 30), CGPoint(x: 74, y: 42), fur)
            triangle(CGPoint(x: 80, y: 42), CGPoint(x: 90, y: 30), CGPoint(x: 92, y: 48), fur)
            blob(CGRect(x: 60, y: 38, width: 36, height: 32), fur)
            eye(at: CGPoint(x: 72, y: 54), closed: true)
            eye(at: CGPoint(x: 86, y: 54), closed: true)
            triangle(CGPoint(x: 77, y: 59), CGPoint(x: 81, y: 59), CGPoint(x: 79, y: 62), pink, outline: false)
            cheek(at: CGPoint(x: 68, y: 62))
            return
        }

        let tail = UIBezierPath()
        tail.move(to: CGPoint(x: 18, y: 46))
        tail.addQuadCurve(to: CGPoint(x: 8, y: 8), controlPoint: CGPoint(x: -2, y: 34))
        Draw.stroke(tail, stripe.darker(0.2), width: 12)
        Draw.stroke(tail, fur, width: 8)
        for x in [CGFloat(20), 32, 58, 70] {
            let leg = CGRect(x: x, y: 56, width: 10, height: 22)
            Draw.fill(UIBezierPath(roundedRect: leg, cornerRadius: 5), x < 50 ? fur.darker(0.08) : fur)
            Draw.stroke(UIBezierPath(roundedRect: leg, cornerRadius: 5), fur.darker(0.32), width: 2.5)
        }
        blob(CGRect(x: 12, y: 30, width: 68, height: 36), fur)
        Draw.fill(UIBezierPath(ovalIn: CGRect(x: 34, y: 50, width: 36, height: 13)), belly)
        for x in [CGFloat(30), 42, 54] {
            line(CGPoint(x: x, y: 32), CGPoint(x: x - 3, y: 44), stripe, width: 4)
        }
        triangle(CGPoint(x: 62, y: 18), CGPoint(x: 64, y: 0), CGPoint(x: 76, y: 12), fur)
        triangle(CGPoint(x: 84, y: 12), CGPoint(x: 94, y: 0), CGPoint(x: 96, y: 20), fur)
        triangle(CGPoint(x: 66, y: 14), CGPoint(x: 66, y: 6), CGPoint(x: 72, y: 12), pink, outline: false)
        triangle(CGPoint(x: 88, y: 12), CGPoint(x: 92, y: 6), CGPoint(x: 93, y: 16), pink, outline: false)
        blob(CGRect(x: 58, y: 8, width: 40, height: 38), fur)
        eye(at: CGPoint(x: 72, y: 26), closed: false)
        eye(at: CGPoint(x: 88, y: 26), closed: false)
        triangle(CGPoint(x: 78, y: 33), CGPoint(x: 84, y: 33), CGPoint(x: 81, y: 37), pink, outline: false)
        cheek(at: CGPoint(x: 66, y: 36))
        for dy in [CGFloat(-2), 3] {
            line(CGPoint(x: 90, y: 35 + dy), CGPoint(x: 100, y: 33 + dy * 2), PaletteUI.cocoa.withAlphaComponent(0.6), width: 1.2)
        }
    }

    // MARK: - Dog (116 × 92)

    private static func drawDog(sleeping: Bool) {
        let fur = UIColor(hex: 0xC98B55)
        let light = UIColor(hex: 0xF2D7B0)
        let ear = UIColor(hex: 0x8C5A35)
        let collar = PaletteUI.coral

        if sleeping {
            let tail = UIBezierPath()
            tail.move(to: CGPoint(x: 14, y: 76))
            tail.addQuadCurve(to: CGPoint(x: 56, y: 88), controlPoint: CGPoint(x: 24, y: 92))
            Draw.stroke(tail, fur.darker(0.3), width: 12)
            Draw.stroke(tail, fur, width: 8)
            blob(CGRect(x: 10, y: 46, width: 86, height: 44), fur)
            Draw.fill(UIBezierPath(ovalIn: CGRect(x: 30, y: 70, width: 50, height: 16)), light)
            blob(CGRect(x: 70, y: 52, width: 38, height: 34), fur)
            blob(CGRect(x: 94, y: 66, width: 20, height: 16), light)
            Draw.fill(UIBezierPath(ovalIn: CGRect(x: 106, y: 66, width: 8, height: 7)), PaletteUI.cocoa)
            Draw.fill(UIBezierPath(roundedRect: CGRect(x: 72, y: 50, width: 16, height: 30), cornerRadius: 8), ear)
            eye(at: CGPoint(x: 96, y: 62), closed: true)
            return
        }

        let tail = UIBezierPath()
        tail.move(to: CGPoint(x: 22, y: 46))
        tail.addQuadCurve(to: CGPoint(x: 8, y: 16), controlPoint: CGPoint(x: 4, y: 40))
        Draw.stroke(tail, fur.darker(0.3), width: 12)
        Draw.stroke(tail, fur, width: 8)
        for x in [CGFloat(24), 38, 66, 80] {
            let leg = CGRect(x: x, y: 62, width: 12, height: 28)
            Draw.fill(UIBezierPath(roundedRect: leg, cornerRadius: 6), x < 50 ? fur.darker(0.08) : fur)
            Draw.stroke(UIBezierPath(roundedRect: leg, cornerRadius: 6), fur.darker(0.32), width: 2.5)
            Draw.fill(UIBezierPath(ovalIn: CGRect(x: x, y: 82, width: 12, height: 8)), light)
        }
        blob(CGRect(x: 16, y: 34, width: 76, height: 40), fur)
        Draw.fill(UIBezierPath(ovalIn: CGRect(x: 38, y: 56, width: 44, height: 14)), light)
        box(CGRect(x: 74, y: 44, width: 14, height: 18), radius: 6, color: collar)
        Draw.fill(UIBezierPath(ovalIn: CGRect(x: 78, y: 58, width: 8, height: 8)), PaletteUI.gold)
        blob(CGRect(x: 70, y: 10, width: 44, height: 42), fur)
        blob(CGRect(x: 96, y: 30, width: 20, height: 18), light)
        Draw.fill(UIBezierPath(ovalIn: CGRect(x: 107, y: 30, width: 9, height: 8)), PaletteUI.cocoa)
        let mouth = UIBezierPath()
        mouth.move(to: CGPoint(x: 102, y: 43))
        mouth.addQuadCurve(to: CGPoint(x: 110, y: 42), controlPoint: CGPoint(x: 106, y: 47))
        Draw.stroke(mouth, PaletteUI.cocoa, width: 2)
        Draw.fill(UIBezierPath(roundedRect: CGRect(x: 72, y: 12, width: 16, height: 32), cornerRadius: 8), ear)
        eye(at: CGPoint(x: 98, y: 24), closed: false)
        cheek(at: CGPoint(x: 92, y: 38))
    }

    // MARK: - Rabbit (80 × 92)

    private static func drawRabbit(sleeping: Bool) {
        let fur = UIColor(hex: 0xEDE6E0)
        let shade = UIColor(hex: 0xC9BFB6)
        let pink = UIColor(hex: 0xF7A1B0)

        if sleeping {
            blob(CGRect(x: 6, y: 54, width: 66, height: 36), fur)
            Draw.fill(UIBezierPath(ovalIn: CGRect(x: 2, y: 64, width: 16, height: 16)), .white)
            blob(CGRect(x: 14, y: 46, width: 40, height: 12), shade)
            blob(CGRect(x: 20, y: 52, width: 40, height: 11), shade)
            blob(CGRect(x: 46, y: 54, width: 32, height: 28), fur)
            eye(at: CGPoint(x: 64, y: 67), closed: true)
            Draw.fill(UIBezierPath(ovalIn: CGRect(x: 73, y: 70, width: 5, height: 4)), pink)
            cheek(at: CGPoint(x: 58, y: 74))
            return
        }

        blob(CGRect(x: 40, y: 0, width: 13, height: 38), fur)
        blob(CGRect(x: 54, y: 2, width: 13, height: 36), shade)
        Draw.fill(UIBezierPath(ovalIn: CGRect(x: 43, y: 6, width: 7, height: 26)), pink)
        blob(CGRect(x: 8, y: 44, width: 54, height: 46), fur)
        Draw.fill(UIBezierPath(ovalIn: CGRect(x: 3, y: 64, width: 18, height: 18)), .white)
        Draw.stroke(UIBezierPath(ovalIn: CGRect(x: 3, y: 64, width: 18, height: 18)), shade, width: 2)
        blob(CGRect(x: 34, y: 80, width: 32, height: 12), fur)
        blob(CGRect(x: 38, y: 24, width: 36, height: 34), fur)
        eye(at: CGPoint(x: 62, y: 38), closed: false)
        Draw.fill(UIBezierPath(ovalIn: CGRect(x: 70, y: 43, width: 6, height: 5)), pink)
        cheek(at: CGPoint(x: 56, y: 48))
    }

    // MARK: - Guinea pig (74 × 48)

    private static func drawGuineaPig(sleeping: Bool) {
        let white = UIColor(hex: 0xFFF8F0)
        let orange = UIColor(hex: 0xE8A25E)
        let brown = UIColor(hex: 0x8C5A35)
        let body = CGRect(x: 4, y: sleeping ? 14 : 8, width: 66, height: sleeping ? 32 : 36)
        let shape = UIBezierPath(ovalIn: body)

        for x in [CGFloat(16), 48] where !sleeping {
            Draw.fill(UIBezierPath(ovalIn: CGRect(x: x, y: 40, width: 10, height: 7)), UIColor(hex: 0xF7C6B0))
        }
        Draw.fill(shape, white)
        guard let context = UIGraphicsGetCurrentContext() else { return }
        context.saveGState()
        shape.addClip()
        Draw.fill(UIBezierPath(ovalIn: CGRect(x: 0, y: 4, width: 34, height: 34)), orange)
        Draw.fill(UIBezierPath(ovalIn: CGRect(x: 40, y: 2, width: 22, height: 22)), brown)
        context.restoreGState()
        Draw.stroke(UIBezierPath(ovalIn: body.insetBy(dx: 1.2, dy: 1.2)), white.darker(0.35), width: 2.5)

        let earY: CGFloat = sleeping ? 16 : 10
        blob(CGRect(x: 48, y: earY, width: 10, height: 9), UIColor(hex: 0xF7C6B0))
        eye(at: CGPoint(x: 60, y: sleeping ? 27 : 22), closed: sleeping, size: 6)
        Draw.fill(UIBezierPath(ovalIn: CGRect(x: 67, y: sleeping ? 31 : 27, width: 5, height: 4)), UIColor(hex: 0xF7A1B0))
        cheek(at: CGPoint(x: 58, y: sleeping ? 36 : 31))
    }
}
