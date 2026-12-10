import SpriteKit
import UIKit

/// Code-drawn furniture and garden features, each in a run-down and a renovated version.
/// Asset names: `prop_<object>_<condition>`, e.g. `prop_sofa_renovated` (see `docs/ART_AND_AUDIO.md`).
/// Coordinates inside the drawings are y-down, in points of the object's size from `HouseLayout.placement(for:)`.
extension HouseArt {

    static func prop(_ object: HouseObjectID, condition: RoomCondition) -> SKTexture {
        let size = HouseLayout.placement(for: object).size
        let rundown = condition == .rundown
        return art.texture("prop_\(object.rawValue)_\(condition.rawValue)", size: size) { ctx, size in
            switch object {
            case .sofa: HouseArt.drawSofa(rundown: rundown)
            case .rug: HouseArt.drawRug(size: size, rundown: rundown)
            case .lamp: HouseArt.drawLamp(ctx, rundown: rundown)
            case .picture: HouseArt.drawPicture(ctx, rundown: rundown)
            case .fridge: HouseArt.drawFridge(rundown: rundown)
            case .counter: HouseArt.drawCounter(rundown: rundown)
            case .stove: HouseArt.drawStove(ctx, rundown: rundown)
            case .bathtub: HouseArt.drawBathtub(ctx, rundown: rundown)
            case .sink: HouseArt.drawSink(rundown: rundown)
            case .mirror: HouseArt.drawMirror(ctx, rundown: rundown)
            case .bed: HouseArt.drawBed(rundown: rundown)
            case .wardrobe: HouseArt.drawWardrobe(rundown: rundown)
            case .nightstand: HouseArt.drawNightstand(rundown: rundown)
            case .fence: HouseArt.drawFence(size: size, rundown: rundown)
            case .bench: HouseArt.drawBench(rundown: rundown)
            case .mailbox: HouseArt.drawMailbox(rundown: rundown)
            }
        }
    }

    /// Worn colors are mixed with dusty grime; renovated ones are fresh.
    private static func tone(_ hex: UInt32, rundown: Bool, amount: CGFloat = 0.4) -> UIColor {
        rundown ? UIColor(hex: hex).mixed(with: grime, amount: amount) : UIColor(hex: hex)
    }

    private static func heart(in rect: CGRect) -> UIBezierPath {
        let path = UIBezierPath()
        let w = rect.width
        let h = rect.height
        path.move(to: CGPoint(x: rect.midX, y: rect.maxY))
        path.addCurve(to: CGPoint(x: rect.minX, y: rect.minY + h * 0.3),
                      controlPoint1: CGPoint(x: rect.midX - w * 0.1, y: rect.maxY - h * 0.2),
                      controlPoint2: CGPoint(x: rect.minX, y: rect.minY + h * 0.6))
        path.addArc(withCenter: CGPoint(x: rect.minX + w * 0.25, y: rect.minY + h * 0.3), radius: w * 0.25,
                    startAngle: .pi, endAngle: 0, clockwise: true)
        path.addArc(withCenter: CGPoint(x: rect.minX + w * 0.75, y: rect.minY + h * 0.3), radius: w * 0.25,
                    startAngle: .pi, endAngle: 0, clockwise: true)
        path.addCurve(to: CGPoint(x: rect.midX, y: rect.maxY),
                      controlPoint1: CGPoint(x: rect.maxX, y: rect.minY + h * 0.6),
                      controlPoint2: CGPoint(x: rect.midX + w * 0.1, y: rect.maxY - h * 0.2))
        path.close()
        return path
    }

    private static func crackLine(_ points: [CGPoint], color: UIColor = UIColor(hex: 0x4A3628, alpha: 0.6), width: CGFloat = 2) {
        guard let first = points.first else { return }
        let path = UIBezierPath()
        path.move(to: first)
        for point in points.dropFirst() { path.addLine(to: point) }
        Draw.stroke(path, color, width: width)
    }

    // MARK: - Living room

    /// 240 × 140
    private static func drawSofa(rundown: Bool) {
        let fabric = tone(0xE59A8C, rundown: rundown)
        box(CGRect(x: 22, y: 10, width: 196, height: 72), radius: 24, color: fabric.darker(0.08))
        if !rundown {
            for x in stride(from: CGFloat(56), through: 184, by: 32) {
                Draw.fill(UIBezierPath(ovalIn: CGRect(x: x - 3, y: 36, width: 6, height: 6)), fabric.darker(0.3))
            }
        }
        box(CGRect(x: 16, y: 64, width: 208, height: 46), radius: 14, color: fabric)
        Draw.fill(UIBezierPath(rect: CGRect(x: 119, y: 68, width: 2, height: 38)), fabric.darker(0.25))
        box(CGRect(x: 0, y: 46, width: 44, height: 70), radius: 18, color: fabric.darker(0.04))
        box(CGRect(x: 196, y: 46, width: 44, height: 70), radius: 18, color: fabric.darker(0.04))
        box(CGRect(x: 10, y: 104, width: 220, height: 18), radius: 8, color: fabric.darker(0.22))
        let legs = rundown ? darkWood : UIColor(hex: 0xB07A52)
        box(CGRect(x: 26, y: 120, width: 12, height: 18), radius: 3, color: legs)

        if rundown {
            box(CGRect(x: 202, y: 120, width: 12, height: 10), radius: 3, color: legs)
            let patch = CGRect(x: 54, y: 26, width: 36, height: 28)
            box(patch, radius: 4, color: UIColor(hex: 0x9FB8C9))
            let stitch = UIBezierPath(roundedRect: patch.insetBy(dx: 4, dy: 4), cornerRadius: 2)
            stitch.setLineDash([4, 3], count: 2, phase: 0)
            Draw.stroke(stitch, UIColor(white: 1, alpha: 0.8), width: 1.5)
            Draw.fill(UIBezierPath(ovalIn: CGRect(x: 150, y: 74, width: 36, height: 14)), UIColor(hex: 0xF4EEE6))
            Draw.stroke(UIBezierPath(ovalIn: CGRect(x: 150, y: 74, width: 36, height: 14)), fabric.darker(0.3), width: 2)
        } else {
            box(CGRect(x: 202, y: 120, width: 12, height: 18), radius: 3, color: legs)
            box(CGRect(x: 46, y: 34, width: 52, height: 44), radius: 16, color: PaletteUI.butter)
            Draw.fill(heart(in: CGRect(x: 62, y: 46, width: 20, height: 18)), PaletteUI.coral)
            box(CGRect(x: 142, y: 34, width: 52, height: 44), radius: 16, color: PaletteUI.mint)
            Draw.fill(UIBezierPath(rect: CGRect(x: 166, y: 37, width: 4, height: 38)), PaletteUI.mint.lighter(0.45))
            box(CGRect(x: 2, y: 42, width: 40, height: 46), radius: 14, color: PaletteUI.lavender)
            Draw.fill(UIBezierPath(rect: CGRect(x: 4, y: 58, width: 36, height: 4)), PaletteUI.lavender.lighter(0.4))
        }
    }

    /// 300 × 70
    private static func drawRug(size: CGSize, rundown: Bool) {
        let color = rundown ? UIColor(hex: 0xE7B7A9).mixed(with: grime, amount: 0.4) : UIColor(hex: 0xF2A59A)
        let outer = CGRect(x: 4, y: 6, width: size.width - 8, height: size.height - 12)
        Draw.fill(UIBezierPath(ovalIn: outer), color.darker(0.12))
        Draw.fill(UIBezierPath(ovalIn: outer.insetBy(dx: 14, dy: 7)), color)
        Draw.stroke(UIBezierPath(ovalIn: outer.insetBy(dx: 28, dy: 14)), color.lighter(0.25), width: 3)
        if rundown {
            Draw.fill(UIBezierPath(ovalIn: CGRect(x: 180, y: 24, width: 50, height: 20)), UIColor(hex: 0x7A5A3A, alpha: 0.25))
            Draw.fill(UIBezierPath(ovalIn: CGRect(x: 60, y: 30, width: 28, height: 12)), UIColor(hex: 0x7A5A3A, alpha: 0.2))
        } else {
            Draw.stroke(UIBezierPath(ovalIn: outer.insetBy(dx: 46, dy: 20)), PaletteUI.butter, width: 4)
            for x in stride(from: CGFloat(110), through: 190, by: 40) {
                let diamond = UIBezierPath()
                diamond.move(to: CGPoint(x: x, y: 27))
                diamond.addLine(to: CGPoint(x: x + 8, y: 35))
                diamond.addLine(to: CGPoint(x: x, y: 43))
                diamond.addLine(to: CGPoint(x: x - 8, y: 35))
                diamond.close()
                Draw.fill(diamond, UIColor.white.withAlphaComponent(0.8))
            }
        }
    }

    /// 80 × 200
    private static func drawLamp(_ ctx: CGContext, rundown: Bool) {
        let metal = rundown ? darkWood : UIColor(hex: 0xC9A26B)
        if !rundown {
            Draw.radialGlow(ctx, center: CGPoint(x: 40, y: 56), radius: 40, color: PaletteUI.butter.withAlphaComponent(0.6))
        }
        box(CGRect(x: 18, y: 184, width: 44, height: 12), radius: 6, color: metal)
        Draw.fill(UIBezierPath(rect: CGRect(x: 37, y: 58, width: 6, height: 128)), metal)
        ctx.saveGState()
        ctx.translateBy(x: 40, y: 40)
        ctx.rotate(by: rundown ? -0.18 : 0)
        let shade = UIBezierPath()
        shade.move(to: CGPoint(x: -18, y: -30))
        shade.addLine(to: CGPoint(x: 18, y: -30))
        shade.addLine(to: CGPoint(x: 32, y: 18))
        shade.addLine(to: CGPoint(x: -32, y: 18))
        shade.close()
        let shadeColor = rundown ? PaletteUI.butter.mixed(with: grime, amount: 0.45) : PaletteUI.butter
        Draw.fill(shade, shadeColor)
        Draw.stroke(shade, shadeColor.darker(0.35), width: 3)
        if rundown {
            let tear = UIBezierPath()
            tear.move(to: CGPoint(x: 8, y: 18))
            tear.addLine(to: CGPoint(x: 14, y: 2))
            tear.addLine(to: CGPoint(x: 20, y: 18))
            tear.close()
            Draw.fill(tear, UIColor(hex: 0x4A3628, alpha: 0.7))
        } else {
            Draw.fill(UIBezierPath(rect: CGRect(x: -26, y: 6, width: 52, height: 4)), PaletteUI.coral)
        }
        ctx.restoreGState()
    }

    /// 90 × 74
    private static func drawPicture(_ ctx: CGContext, rundown: Bool) {
        let outer = CGRect(x: 4, y: 4, width: 82, height: 66)
        box(outer, radius: 6, color: rundown ? UIColor(hex: 0xB0855E).mixed(with: grime, amount: 0.3) : PaletteUI.gold)
        let inner = outer.insetBy(dx: 9, dy: 9)
        Draw.linearGradient(ctx, in: inner, colors: rundown ? [UIColor(hex: 0xBFD9E6), UIColor(hex: 0xE6D9C6)] : [UIColor(hex: 0x9FD3F2), UIColor(hex: 0xFFE9D8)])
        ctx.saveGState()
        UIBezierPath(rect: inner).addClip()
        Draw.fill(UIBezierPath(ovalIn: CGRect(x: inner.minX - 10, y: inner.maxY - 18, width: inner.width + 20, height: 34)),
                  rundown ? PaletteUI.grass.mixed(with: grime, amount: 0.4) : PaletteUI.grass)
        Draw.fill(UIBezierPath(ovalIn: CGRect(x: inner.maxX - 22, y: inner.minY + 6, width: 14, height: 14)), PaletteUI.butter)
        if !rundown {
            Draw.fill(UIBezierPath(ovalIn: CGRect(x: inner.minX + 8, y: inner.maxY - 26, width: 26, height: 22)), PaletteUI.grassDeep)
            Draw.fill(UIBezierPath(rect: CGRect(x: inner.minX + 19, y: inner.maxY - 8, width: 4, height: 8)), darkWood)
        }
        ctx.restoreGState()
        if rundown {
            crackLine([CGPoint(x: inner.minX + 8, y: inner.minY), CGPoint(x: inner.minX + 22, y: inner.midY), CGPoint(x: inner.minX + 14, y: inner.maxY)],
                      color: UIColor(white: 1, alpha: 0.85), width: 1.5)
        }
    }

    // MARK: - Kitchen

    /// 100 × 210
    private static func drawFridge(rundown: Bool) {
        let body = tone(rundown ? 0xF1E6D2 : 0xBFE6D6, rundown: rundown, amount: 0.35)
        box(CGRect(x: 6, y: 4, width: 88, height: 202), radius: 18, color: body)
        Draw.fill(UIBezierPath(rect: CGRect(x: 8, y: 74, width: 84, height: 3)), body.darker(0.3))
        let handle = rundown ? body.darker(0.25) : UIColor(hex: 0xE3E7EA)
        box(CGRect(x: 72, y: 26, width: 8, height: 34), radius: 4, color: handle)
        box(CGRect(x: 72, y: 92, width: 8, height: 50), radius: 4, color: handle)
        if rundown {
            for spot in [CGRect(x: 18, y: 160, width: 16, height: 10), CGRect(x: 40, y: 182, width: 22, height: 9), CGRect(x: 20, y: 40, width: 10, height: 8)] {
                Draw.fill(UIBezierPath(ovalIn: spot), UIColor(hex: 0xB0703F, alpha: 0.45))
            }
            Draw.fill(UIBezierPath(ovalIn: CGRect(x: 30, y: 100, width: 16, height: 14)), PaletteUI.coral)
        } else {
            Draw.fill(UIBezierPath(roundedRect: CGRect(x: 12, y: 12, width: 6, height: 54), cornerRadius: 3), UIColor(white: 1, alpha: 0.6))
            Draw.fill(heart(in: CGRect(x: 24, y: 96, width: 18, height: 16)), PaletteUI.coral)
            box(CGRect(x: 26, y: 120, width: 30, height: 34), radius: 3, color: .white)
            for y in [CGFloat(128), 136, 144] {
                Draw.fill(UIBezierPath(rect: CGRect(x: 31, y: y, width: 20, height: 2)), PaletteUI.sky)
            }
            Draw.fill(UIBezierPath(ovalIn: CGRect(x: 36, y: 116, width: 10, height: 10)), PaletteUI.gold)
        }
    }

    /// 210 × 124
    private static func drawCounter(rundown: Bool) {
        let wood = tone(0xA8D1C0, rundown: rundown)
        box(CGRect(x: 4, y: 30, width: 202, height: 92), radius: 10, color: wood)
        for index in 0..<3 {
            let door = CGRect(x: 12 + CGFloat(index) * 66, y: 40, width: 58, height: 74)
            if rundown && index == 2 {
                Draw.fill(UIBezierPath(roundedRect: door, cornerRadius: 6), UIColor(hex: 0x3B2A20, alpha: 0.7))
                let ajar = UIBezierPath()
                ajar.move(to: CGPoint(x: door.maxX, y: door.minY))
                ajar.addLine(to: CGPoint(x: door.maxX + 8, y: door.minY + 6))
                ajar.addLine(to: CGPoint(x: door.maxX + 8, y: door.maxY - 6))
                ajar.addLine(to: CGPoint(x: door.maxX, y: door.maxY))
                ajar.close()
                Draw.fill(ajar, wood.darker(0.15))
            } else {
                box(door, radius: 6, color: wood.lighter(0.08))
                box(CGRect(x: door.midX - 10, y: door.minY + 10, width: 20, height: 6), radius: 3, color: rundown ? darkWood : PaletteUI.gold)
            }
        }
        box(CGRect(x: 0, y: 18, width: 210, height: 18), radius: 6, color: tone(0xE9DCC6, rundown: rundown, amount: 0.3))
        if rundown {
            for index in 0..<3 {
                let plate = CGRect(x: 30 - CGFloat(index) * 2, y: 10 - CGFloat(index) * 6, width: 44 + CGFloat(index) * 4, height: 9)
                box(plate, radius: 4, color: UIColor(hex: 0xF4F1EA))
            }
            Draw.fill(UIBezierPath(ovalIn: CGRect(x: 40, y: 0, width: 14, height: 6)), UIColor(hex: 0x9C7A4A, alpha: 0.7))
        } else {
            // Fruit bowl and a little herb pot.
            for (x, color) in [(CGFloat(40), PaletteUI.coral), (54, PaletteUI.butter), (68, PaletteUI.grass)] {
                Draw.fill(UIBezierPath(ovalIn: CGRect(x: x - 8, y: 1, width: 16, height: 14)), color)
            }
            let bowl = UIBezierPath()
            bowl.move(to: CGPoint(x: 30, y: 9))
            bowl.addLine(to: CGPoint(x: 80, y: 9))
            bowl.addQuadCurve(to: CGPoint(x: 30, y: 9), controlPoint: CGPoint(x: 55, y: 30))
            Draw.fill(bowl, PaletteUI.sky)
            Draw.stroke(bowl, PaletteUI.skyDeep, width: 2)
            box(CGRect(x: 160, y: 6, width: 20, height: 13), radius: 3, color: PaletteUI.peach)
            for dx in [CGFloat(-6), 0, 6] {
                Draw.fill(UIBezierPath(ovalIn: CGRect(x: 170 + dx - 4, y: -1, width: 8, height: 10)), PaletteUI.grassDeep)
            }
        }
    }

    /// 110 × 128
    private static func drawStove(_ ctx: CGContext, rundown: Bool) {
        let body = tone(rundown ? 0xE9E4DE : 0xF7F2EA, rundown: rundown, amount: 0.35)
        box(CGRect(x: 4, y: 16, width: 102, height: 110), radius: 12, color: body)
        box(CGRect(x: 4, y: 8, width: 102, height: 14), radius: 5, color: rundown ? body.darker(0.2) : PaletteUI.coral)
        for x in [24, 76] as [CGFloat] {
            Draw.fill(UIBezierPath(ovalIn: CGRect(x: x - 16, y: 4, width: 32, height: 9)), UIColor(hex: 0x3B3B3B))
        }
        for index in 0..<4 {
            let knob = CGRect(x: 16 + CGFloat(index) * 22, y: 28, width: 12, height: 12)
            Draw.fill(UIBezierPath(ovalIn: knob), rundown ? body.darker(0.4) : PaletteUI.coralDeep)
        }
        let window = CGRect(x: 20, y: 56, width: 70, height: 46)
        let glass = rundown ? [UIColor(hex: 0x4E4A46), UIColor(hex: 0x2C2926)] : [UIColor(hex: 0xFFD9A0), UIColor(hex: 0xF0A060)]
        Draw.linearGradient(ctx, in: window, colors: glass, clip: UIBezierPath(roundedRect: window, cornerRadius: 8))
        if rundown {
            Draw.fill(UIBezierPath(ovalIn: CGRect(x: 60, y: 90, width: 40, height: 26)), UIColor(hex: 0x2C2926, alpha: 0.35))
        } else {
            box(CGRect(x: 30, y: 108, width: 50, height: 7), radius: 3, color: UIColor(hex: 0xD9DEE2))
            Draw.fill(UIBezierPath(roundedRect: CGRect(x: 26, y: 62, width: 5, height: 24), cornerRadius: 2), UIColor(white: 1, alpha: 0.6))
        }
    }

    // MARK: - Bathroom

    /// 230 × 120
    private static func drawBathtub(_ ctx: CGContext, rundown: Bool) {
        let feet = rundown ? UIColor(hex: 0x8E7A62) : PaletteUI.gold
        for x in [CGFloat(32), 180] {
            box(CGRect(x: x, y: 88, width: 20, height: 30), radius: 8, color: feet)
        }
        // Faucet on the left end.
        let chrome = rundown ? UIColor(hex: 0x9A938C) : UIColor(hex: 0xDDE3E8)
        box(CGRect(x: 18, y: 4, width: 10, height: 30), radius: 4, color: chrome)
        box(CGRect(x: 18, y: 4, width: 28, height: 9), radius: 4, color: chrome)

        let tub = CGRect(x: 14, y: 34, width: 202, height: 64)
        let enamel = rundown ? [UIColor(hex: 0xE6DDD0), UIColor(hex: 0xC9BCA8)] : [UIColor.white, UIColor(hex: 0xD6ECF7)]
        let tubPath = UIBezierPath(roundedRect: tub, byRoundingCorners: [.bottomLeft, .bottomRight], cornerRadii: CGSize(width: 34, height: 34))
        Draw.linearGradient(ctx, in: tub, colors: enamel, clip: tubPath)
        Draw.stroke(tubPath, enamel[1].darker(0.3), width: 3)
        box(CGRect(x: 6, y: 26, width: 218, height: 14), radius: 7, color: rundown ? UIColor(hex: 0xD8CCBA) : .white)

        if rundown {
            Draw.fill(UIBezierPath(rect: CGRect(x: 20, y: 48, width: 190, height: 4)), UIColor(hex: 0x8A6A44, alpha: 0.35))
            let rust = UIBezierPath(roundedRect: CGRect(x: 26, y: 40, width: 7, height: 30), cornerRadius: 3)
            Draw.fill(rust, UIColor(hex: 0xA8663A, alpha: 0.6))
            for chip in [CGRect(x: 120, y: 66, width: 16, height: 10), CGRect(x: 168, y: 58, width: 10, height: 8)] {
                Draw.fill(UIBezierPath(ovalIn: chip), UIColor(hex: 0x4A4440, alpha: 0.6))
            }
        } else {
            // Bubble foam and a rubber duck.
            var x: CGFloat = 40
            var index = 0
            while x < 200 {
                let r: CGFloat = index.isMultiple(of: 2) ? 13 : 10
                Draw.fill(UIBezierPath(ovalIn: CGRect(x: x - r, y: 26 - r, width: r * 2, height: r * 2)), UIColor(white: 1, alpha: 0.95))
                Draw.stroke(UIBezierPath(ovalIn: CGRect(x: x - r, y: 26 - r, width: r * 2, height: r * 2)), PaletteUI.sky, width: 1.5)
                x += 17
                index += 1
            }
            Draw.fill(UIBezierPath(ovalIn: CGRect(x: 150, y: 2, width: 30, height: 20)), PaletteUI.butter)
            Draw.fill(UIBezierPath(ovalIn: CGRect(x: 168, y: -4, width: 16, height: 16)), PaletteUI.butter)
            Draw.fill(UIBezierPath(ovalIn: CGRect(x: 182, y: 3, width: 8, height: 5)), PaletteUI.coral)
            Draw.fill(UIBezierPath(ovalIn: CGRect(x: 175, y: 1, width: 3, height: 3)), PaletteUI.cocoa)
        }
    }

    /// 90 × 130
    private static func drawSink(rundown: Bool) {
        let porcelain = rundown ? UIColor(hex: 0xE2D9CB) : UIColor.white
        let pedestal = UIBezierPath()
        pedestal.move(to: CGPoint(x: 34, y: 48))
        pedestal.addLine(to: CGPoint(x: 56, y: 48))
        pedestal.addLine(to: CGPoint(x: 62, y: 120))
        pedestal.addLine(to: CGPoint(x: 28, y: 120))
        pedestal.close()
        Draw.fill(pedestal, porcelain.darker(0.04))
        Draw.stroke(pedestal, porcelain.darker(0.3), width: 2.5)
        box(CGRect(x: 22, y: 116, width: 46, height: 12), radius: 6, color: porcelain.darker(0.06))

        let chrome = rundown ? UIColor(hex: 0x9A938C) : UIColor(hex: 0xDDE3E8)
        box(CGRect(x: 40, y: 4, width: 10, height: 22), radius: 4, color: chrome)
        box(CGRect(x: 40, y: 4, width: 22, height: 8), radius: 4, color: chrome)
        Draw.fill(UIBezierPath(ovalIn: CGRect(x: 28, y: 12, width: 10, height: 10)), rundown ? chrome : PaletteUI.coral)
        Draw.fill(UIBezierPath(ovalIn: CGRect(x: 52, y: 14, width: 10, height: 10)), rundown ? chrome : PaletteUI.skyDeep)

        box(CGRect(x: 4, y: 22, width: 82, height: 30), radius: 14, color: porcelain)
        if rundown {
            crackLine([CGPoint(x: 20, y: 24), CGPoint(x: 28, y: 36), CGPoint(x: 24, y: 50)])
            Draw.fill(UIBezierPath(roundedRect: CGRect(x: 58, y: 30, width: 6, height: 18), cornerRadius: 3), UIColor(hex: 0xA8663A, alpha: 0.5))
        } else {
            box(CGRect(x: 64, y: 14, width: 18, height: 9), radius: 4, color: PaletteUI.mint)
            Draw.fill(UIBezierPath(roundedRect: CGRect(x: 10, y: 28, width: 24, height: 4), cornerRadius: 2), UIColor(hex: 0xD6ECF7))
        }
    }

    /// 76 × 92
    private static func drawMirror(_ ctx: CGContext, rundown: Bool) {
        let frame = CGRect(x: 4, y: 4, width: 68, height: 84)
        Draw.fill(UIBezierPath(ovalIn: frame.offsetBy(dx: 0, dy: 3)), UIColor(white: 0, alpha: 0.15))
        let frameColor = rundown ? UIColor(hex: 0xB0855E).mixed(with: grime, amount: 0.35) : PaletteUI.gold
        Draw.fill(UIBezierPath(ovalIn: frame), frameColor)
        Draw.stroke(UIBezierPath(ovalIn: frame.insetBy(dx: 1.5, dy: 1.5)), frameColor.darker(0.3), width: 3)
        let glass = frame.insetBy(dx: 9, dy: 9)
        let glassColors = rundown ? [UIColor(hex: 0xB8C2C4), UIColor(hex: 0x9AA4A6)] : [UIColor(hex: 0xE6F5FF), UIColor(hex: 0xA9D6F5)]
        Draw.linearGradient(ctx, in: glass, colors: glassColors, clip: UIBezierPath(ovalIn: glass))
        if rundown {
            for spot in [CGRect(x: 22, y: 26, width: 18, height: 12), CGRect(x: 36, y: 54, width: 20, height: 14)] {
                Draw.fill(UIBezierPath(ovalIn: spot), UIColor(white: 1, alpha: 0.3))
            }
            crackLine([CGPoint(x: 48, y: 16), CGPoint(x: 40, y: 36), CGPoint(x: 46, y: 48), CGPoint(x: 34, y: 74)],
                      color: UIColor(white: 1, alpha: 0.9), width: 1.5)
        } else {
            let shine = UIBezierPath()
            shine.move(to: CGPoint(x: 24, y: 44))
            shine.addLine(to: CGPoint(x: 38, y: 22))
            Draw.stroke(shine, UIColor(white: 1, alpha: 0.85), width: 5)
            let shine2 = UIBezierPath()
            shine2.move(to: CGPoint(x: 28, y: 56))
            shine2.addLine(to: CGPoint(x: 46, y: 28))
            Draw.stroke(shine2, UIColor(white: 1, alpha: 0.6), width: 3)
        }
    }

    // MARK: - Bedroom

    /// 240 × 130
    private static func drawBed(rundown: Bool) {
        let wood = tone(0xC99363, rundown: rundown)
        box(CGRect(x: 0, y: 0, width: 32, height: 122), radius: 14, color: wood)
        box(CGRect(x: 6, y: 116, width: 14, height: 14), radius: 3, color: wood.darker(0.2))
        box(CGRect(x: 220, y: 116, width: 14, height: 14), radius: 3, color: wood.darker(0.2))

        let mattress = rundown ? UIColor(hex: 0xD9CFC0) : UIColor(hex: 0xFFF6EC)
        box(CGRect(x: 22, y: 64, width: 202, height: 34), radius: 10, color: mattress)
        box(CGRect(x: 20, y: 92, width: 206, height: 16), radius: 6, color: wood.darker(0.08))

        let pillow = CGRect(x: 30, y: 38, width: 60, height: 30)
        if rundown {
            box(pillow.insetBy(dx: 0, dy: 6).offsetBy(dx: 0, dy: 6), radius: 10, color: UIColor(hex: 0xE5DCCB))
            Draw.fill(UIBezierPath(ovalIn: CGRect(x: 50, y: 50, width: 16, height: 8)), UIColor(hex: 0xA88A5E, alpha: 0.4))
            let blanket = UIColor(hex: 0x9C9488)
            box(CGRect(x: 96, y: 58, width: 124, height: 40), radius: 10, color: blanket)
            for hole in [CGRect(x: 130, y: 70, width: 14, height: 9), CGRect(x: 182, y: 78, width: 10, height: 7)] {
                Draw.fill(UIBezierPath(ovalIn: hole), UIColor(hex: 0x4A3628, alpha: 0.6))
            }
            crackLine([CGPoint(x: 10, y: 14), CGPoint(x: 18, y: 34), CGPoint(x: 12, y: 52)])
        } else {
            box(pillow, radius: 14, color: .white)
            Draw.fill(heart(in: CGRect(x: 92, y: 40, width: 26, height: 24)), PaletteUI.rose)
            let blanket = PaletteUI.lavender
            box(CGRect(x: 96, y: 56, width: 126, height: 44), radius: 12, color: blanket)
            box(CGRect(x: 96, y: 56, width: 126, height: 12), radius: 6, color: .white)
            for x in stride(from: CGFloat(116), through: 206, by: 22) {
                Draw.fill(UIBezierPath(ovalIn: CGRect(x: x - 4, y: 78, width: 8, height: 8)), UIColor.white.withAlphaComponent(0.85))
            }
        }
        box(CGRect(x: 212, y: 44, width: 28, height: 78), radius: 12, color: wood)
    }

    /// 110 × 210
    private static func drawWardrobe(rundown: Bool) {
        let wood = tone(rundown ? 0xC9A27E : 0xF3E6D8, rundown: rundown)
        box(CGRect(x: 10, y: 196, width: 16, height: 14), radius: 3, color: wood.darker(0.3))
        box(CGRect(x: 84, y: 196, width: 16, height: 14), radius: 3, color: wood.darker(0.3))
        box(CGRect(x: 6, y: 16, width: 98, height: 184), radius: 8, color: wood)
        box(CGRect(x: 0, y: 6, width: 110, height: 18), radius: 6, color: wood.darker(0.12))

        let left = CGRect(x: 13, y: 30, width: 40, height: 160)
        let right = CGRect(x: 57, y: 30, width: 40, height: 160)
        box(left, radius: 6, color: wood.lighter(0.06))
        if rundown {
            Draw.fill(UIBezierPath(roundedRect: right, cornerRadius: 6), UIColor(hex: 0x3B2A20, alpha: 0.75))
            let ajar = UIBezierPath()
            ajar.move(to: CGPoint(x: right.maxX, y: right.minY))
            ajar.addLine(to: CGPoint(x: right.maxX + 6, y: right.minY + 12))
            ajar.addLine(to: CGPoint(x: right.maxX + 6, y: right.maxY + 4))
            ajar.addLine(to: CGPoint(x: right.maxX, y: right.maxY))
            ajar.close()
            Draw.fill(ajar, wood.darker(0.2))
            box(CGRect(x: 42, y: 104, width: 6, height: 18), radius: 3, color: darkWood)
            Draw.fill(UIBezierPath(rect: CGRect(x: 18, y: 150, width: 26, height: 14)), wood.darker(0.25))
        } else {
            box(right, radius: 6, color: wood.lighter(0.06))
            for door in [left, right] {
                box(door.insetBy(dx: 7, dy: 14), radius: 4, color: PaletteUI.lavender.lighter(0.35))
            }
            box(CGRect(x: 44, y: 100, width: 6, height: 20), radius: 3, color: PaletteUI.gold)
            box(CGRect(x: 60, y: 100, width: 6, height: 20), radius: 3, color: PaletteUI.gold)
            Draw.fill(heart(in: CGRect(x: 45, y: 9, width: 20, height: 12)), PaletteUI.rose)
        }
    }

    /// 56 × 80
    private static func drawNightstand(rundown: Bool) {
        let wood = tone(0xC99363, rundown: rundown)
        box(CGRect(x: 6, y: 70, width: 8, height: 10), radius: 2, color: wood.darker(0.3))
        box(CGRect(x: 42, y: 70, width: 8, height: 10), radius: 2, color: wood.darker(0.3))
        box(CGRect(x: 4, y: 32, width: 48, height: 42), radius: 6, color: wood)
        box(CGRect(x: 0, y: 26, width: 56, height: 10), radius: 4, color: wood.darker(0.1))
        if rundown {
            box(CGRect(x: 6, y: 44, width: 48, height: 18), radius: 4, color: wood.lighter(0.08))
            box(CGRect(x: 14, y: 14, width: 14, height: 12), radius: 3, color: UIColor(hex: 0xE5DCCB))
            Draw.fill(UIBezierPath(ovalIn: CGRect(x: 26, y: 20, width: 16, height: 6)), UIColor(hex: 0x8A6A44, alpha: 0.5))
        } else {
            box(CGRect(x: 9, y: 42, width: 38, height: 18), radius: 4, color: wood.lighter(0.08))
            Draw.fill(UIBezierPath(ovalIn: CGRect(x: 24, y: 47, width: 8, height: 8)), PaletteUI.gold)
            box(CGRect(x: 20, y: 12, width: 18, height: 15), radius: 3, color: PaletteUI.peach)
            for (dx, dy) in [(CGFloat(-7), CGFloat(2)), (0, -4), (7, 2)] {
                Draw.fill(UIBezierPath(ovalIn: CGRect(x: 29 + dx - 5, y: 2 + dy, width: 10, height: 12)), PaletteUI.grassDeep)
            }
        }
    }

    // MARK: - Garden

    /// 504 × 140
    private static func drawFence(size: CGSize, rundown: Bool) {
        let wood = rundown ? UIColor(hex: 0xD9C2A3).mixed(with: grime, amount: 0.35) : UIColor(hex: 0xFFFBF4)
        for y in [CGFloat(40), 84] {
            box(CGRect(x: 2, y: y, width: size.width - 4, height: 12), radius: 5, color: wood.darker(0.08))
        }
        var x: CGFloat = 8
        var index = 0
        while x < size.width - 26 {
            let broken = rundown && (index == 3 || index == 9)
            let height: CGFloat = broken ? 70 : 120
            let bottom = size.height - 2
            let top = bottom - height
            let picket = UIBezierPath()
            picket.move(to: CGPoint(x: x, y: bottom))
            picket.addLine(to: CGPoint(x: x, y: top + 12))
            picket.addLine(to: CGPoint(x: x + 13, y: top))
            picket.addLine(to: CGPoint(x: x + 26, y: top + 12))
            picket.addLine(to: CGPoint(x: x + 26, y: bottom))
            picket.close()
            if rundown && index == 6 {
                let pivot = CGPoint(x: x + 13, y: bottom)
                picket.apply(CGAffineTransform(translationX: pivot.x, y: pivot.y).rotated(by: 0.3).translatedBy(x: -pivot.x, y: -pivot.y))
            }
            Draw.fill(picket, wood)
            Draw.stroke(picket, wood.darker(0.35), width: 3)
            x += 38
            index += 1
        }
        if !rundown {
            let colors = [UIColor(hex: 0xFFC2CF), PaletteUI.butter, PaletteUI.lavender, PaletteUI.coral]
            var flowerIndex = 0
            for fx in stride(from: CGFloat(30), to: size.width - 20, by: 58) {
                let center = CGPoint(x: fx, y: size.height - 14)
                Draw.fill(UIBezierPath(ovalIn: CGRect(x: center.x - 14, y: center.y - 6, width: 28, height: 16)), PaletteUI.grassDeep)
                for petal in 0..<5 {
                    let angle = CGFloat(petal) / 5 * 2 * .pi
                    let rect = CGRect(x: center.x + cos(angle) * 6 - 5, y: center.y - 10 + sin(angle) * 6 - 5, width: 10, height: 10)
                    Draw.fill(UIBezierPath(ovalIn: rect), colors[flowerIndex % colors.count])
                }
                Draw.fill(UIBezierPath(ovalIn: CGRect(x: center.x - 3, y: center.y - 13, width: 6, height: 6)), PaletteUI.gold)
                flowerIndex += 1
            }
        }
    }

    /// 150 × 84
    private static func drawBench(rundown: Bool) {
        let wood = tone(0xD9A066, rundown: rundown)
        let iron = rundown ? UIColor(hex: 0x6F6A66) : UIColor(hex: 0x3F6F5A)
        for x in [CGFloat(16), 124] {
            box(CGRect(x: x, y: 8, width: 10, height: 76), radius: 4, color: iron)
            box(CGRect(x: x - 6, y: 34, width: 22, height: 8), radius: 4, color: iron)
        }
        if rundown {
            box(CGRect(x: 6, y: 8, width: 138, height: 10), radius: 4, color: wood)
            box(CGRect(x: 4, y: 44, width: 64, height: 10), radius: 4, color: wood)
            box(CGRect(x: 80, y: 46, width: 66, height: 10), radius: 4, color: wood.darker(0.1))
            box(CGRect(x: 4, y: 58, width: 142, height: 9), radius: 4, color: wood.darker(0.06))
            Draw.fill(UIBezierPath(ovalIn: CGRect(x: 40, y: 10, width: 24, height: 6)), UIColor(hex: 0x6E8A4A, alpha: 0.6))
        } else {
            box(CGRect(x: 6, y: 6, width: 138, height: 10), radius: 4, color: wood)
            box(CGRect(x: 6, y: 20, width: 138, height: 10), radius: 4, color: wood)
            box(CGRect(x: 4, y: 44, width: 142, height: 10), radius: 4, color: wood)
            box(CGRect(x: 4, y: 57, width: 142, height: 9), radius: 4, color: wood.darker(0.06))
            box(CGRect(x: 92, y: 30, width: 34, height: 16), radius: 7, color: PaletteUI.rose)
        }
    }

    /// 56 × 120
    private static func drawMailbox(rundown: Bool) {
        let post = tone(0xB07A52, rundown: rundown)
        box(CGRect(x: 23, y: 48, width: 10, height: 72), radius: 3, color: post)
        let color = rundown ? UIColor(hex: 0x8FA3B0).mixed(with: grime, amount: 0.35) : PaletteUI.coral
        let body = UIBezierPath()
        body.move(to: CGPoint(x: 4, y: 54))
        body.addLine(to: CGPoint(x: 4, y: 30))
        body.addArc(withCenter: CGPoint(x: 28, y: 30), radius: 24, startAngle: .pi, endAngle: 0, clockwise: true)
        body.addLine(to: CGPoint(x: 52, y: 54))
        body.close()
        Draw.fill(body, color)
        Draw.stroke(body, color.darker(0.32), width: 2.5)
        if rundown {
            Draw.fill(UIBezierPath(ovalIn: CGRect(x: 14, y: 30, width: 14, height: 10)), color.darker(0.2))
            box(CGRect(x: 46, y: 42, width: 6, height: 22), radius: 2, color: UIColor(hex: 0xA86A4A))
            Draw.fill(UIBezierPath(roundedRect: CGRect(x: 32, y: 44, width: 6, height: 12), cornerRadius: 2), UIColor(hex: 0xA8663A, alpha: 0.6))
        } else {
            box(CGRect(x: 46, y: 6, width: 6, height: 30), radius: 2, color: darkWood)
            box(CGRect(x: 46, y: 6, width: 10, height: 12), radius: 2, color: PaletteUI.butter)
            Draw.fill(heart(in: CGRect(x: 18, y: 28, width: 20, height: 18)), .white)
        }
    }
}
