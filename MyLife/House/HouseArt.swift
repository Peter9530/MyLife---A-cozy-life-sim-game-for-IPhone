import SpriteKit
import UIKit

/// Code-drawn placeholder art for the house and world.
///
/// Every function asks `ArtProvider` for a named texture. Adding an image with the same
/// name to `Assets.xcassets` replaces the placeholder (see `docs/ART_AND_AUDIO.md`).
@MainActor
enum HouseArt {
    private static var art: ArtProvider { ArtProvider.shared }

    /// Desaturating "dust" mixed into everything that is still run-down.
    private static var grime: UIColor { UIColor(hex: 0x9C8B7E) }
    private static var darkWood: UIColor { UIColor(hex: 0x6E4E38) }

    // MARK: - Room styles

    struct RoomStyle {
        enum Pattern { case stripes, dots, tiles, diamonds }

        let wall: UIColor
        let trim: UIColor
        let floor: UIColor
        let tiledFloor: Bool
        let windowX: CGFloat
        let pattern: Pattern
    }

    static func style(for room: RoomID) -> RoomStyle {
        switch room {
        case .livingRoom:
            RoomStyle(wall: UIColor(hex: 0xF4CFB4), trim: UIColor(hex: 0xF3E3D0), floor: UIColor(hex: 0xC99363), tiledFloor: false, windowX: 0.7, pattern: .stripes)
        case .kitchen:
            RoomStyle(wall: UIColor(hex: 0xCDE8D5), trim: UIColor(hex: 0xF5EEDF), floor: UIColor(hex: 0xE3D3B8), tiledFloor: true, windowX: 0.5, pattern: .dots)
        case .bedroom:
            RoomStyle(wall: UIColor(hex: 0xDCCDF2), trim: UIColor(hex: 0xF4ECF8), floor: UIColor(hex: 0xC18F67), tiledFloor: false, windowX: 0.3, pattern: .diamonds)
        case .bathroom:
            RoomStyle(wall: UIColor(hex: 0xCFE6F4), trim: UIColor(hex: 0xF2F7FA), floor: UIColor(hex: 0xE4ECF0), tiledFloor: true, windowX: 0.72, pattern: .tiles)
        case .garden:
            RoomStyle(wall: PaletteUI.grass, trim: UIColor(hex: 0xF3E3D0), floor: UIColor(hex: 0xB98D66), tiledFloor: false, windowX: 0.5, pattern: .stripes)
        }
    }

    private static func seed(for room: RoomID) -> UInt64 {
        room.rawValue.unicodeScalars.reduce(UInt64(17)) { $0 &* 31 &+ UInt64($1.value) }
    }

    // MARK: - Sky & world

    static func sky() -> SKTexture {
        art.texture("world_sky", size: CGSize(width: 16, height: 512), scale: 1) { ctx, size in
            Draw.linearGradient(ctx, in: CGRect(origin: .zero, size: size),
                                colors: [UIColor(hex: 0x8FCBF0), UIColor(hex: 0xC4E6F8), UIColor(hex: 0xFFE9D8)])
        }
    }

    static func sunGlow() -> SKTexture {
        art.texture("world_sun", size: CGSize(width: 240, height: 240), scale: 1) { ctx, size in
            let center = CGPoint(x: size.width / 2, y: size.height / 2)
            Draw.radialGlow(ctx, center: center, radius: size.width / 2, color: UIColor(hex: 0xFFF3C4, alpha: 0.85))
            Draw.fill(UIBezierPath(ovalIn: CGRect(x: center.x - 40, y: center.y - 40, width: 80, height: 80)), UIColor(hex: 0xFFF7DC))
        }
    }

    static func cloud() -> SKTexture {
        art.texture("world_cloud", size: CGSize(width: 200, height: 100)) { _, _ in
            let puffs = [
                CGRect(x: 20, y: 40, width: 70, height: 50),
                CGRect(x: 55, y: 14, width: 80, height: 76),
                CGRect(x: 110, y: 30, width: 70, height: 60),
                CGRect(x: 28, y: 54, width: 150, height: 38),
            ]
            for puff in puffs { Draw.fill(UIBezierPath(ovalIn: puff.offsetBy(dx: 0, dy: 5)), UIColor(hex: 0xDCEAF5)) }
            for puff in puffs { Draw.fill(UIBezierPath(ovalIn: puff), .white) }
        }
    }

    static var soilColor: UIColor { UIColor(hex: 0x5E9E63) }

    /// Wide grassy hill. Its flat top sits 10 pt below the texture's top edge.
    static func hill(size: CGSize) -> SKTexture {
        art.texture("world_hill", size: size, scale: 1) { ctx, size in
            let path = UIBezierPath()
            path.move(to: CGPoint(x: 0, y: 90))
            path.addQuadCurve(to: CGPoint(x: 260, y: 10), controlPoint: CGPoint(x: 60, y: 10))
            path.addLine(to: CGPoint(x: size.width - 260, y: 10))
            path.addQuadCurve(to: CGPoint(x: size.width, y: 90), controlPoint: CGPoint(x: size.width - 60, y: 10))
            path.addLine(to: CGPoint(x: size.width, y: size.height))
            path.addLine(to: CGPoint(x: 0, y: size.height))
            path.close()
            Draw.linearGradient(ctx, in: CGRect(origin: .zero, size: size),
                                colors: [PaletteUI.grass, PaletteUI.grassDeep, soilColor], clip: path)

            let rim = UIBezierPath()
            rim.move(to: CGPoint(x: 200, y: 16))
            rim.addLine(to: CGPoint(x: size.width - 200, y: 16))
            Draw.stroke(rim, PaletteUI.grass.lighter(0.3), width: 5)

            var rng = SeededRandom(seed: 7)
            for _ in 0..<90 {
                let x = rng.value(60...(size.width - 60))
                let y = rng.value(40...(size.height - 40))
                tuft(at: CGPoint(x: x, y: y), color: PaletteUI.grassDeep.darker(0.1))
            }
            let flowerColors = [UIColor.white, UIColor(hex: 0xFFC2CF), PaletteUI.butter, PaletteUI.lavender]
            for index in 0..<40 {
                let x = rng.value(80...(size.width - 80))
                let y = rng.value(36...180)
                flower(at: CGPoint(x: x, y: y), color: flowerColors[index % flowerColors.count])
            }
        }
    }

    private static func tuft(at point: CGPoint, color: UIColor) {
        let path = UIBezierPath()
        for dx in [-7.0, 0.0, 7.0] as [CGFloat] {
            path.move(to: CGPoint(x: point.x + dx * 0.4, y: point.y))
            path.addQuadCurve(to: CGPoint(x: point.x + dx, y: point.y - 14), controlPoint: CGPoint(x: point.x + dx * 0.3, y: point.y - 8))
        }
        Draw.stroke(path, color, width: 3)
    }

    private static func flower(at point: CGPoint, color: UIColor) {
        for index in 0..<5 {
            let angle = CGFloat(index) / 5 * 2 * .pi
            let petal = CGRect(x: point.x + cos(angle) * 5 - 4, y: point.y + sin(angle) * 5 - 4, width: 8, height: 8)
            Draw.fill(UIBezierPath(ovalIn: petal), color)
        }
        Draw.fill(UIBezierPath(ovalIn: CGRect(x: point.x - 3, y: point.y - 3, width: 6, height: 6)), PaletteUI.gold)
    }

    static func tree() -> SKTexture {
        art.texture("world_tree", size: CGSize(width: 260, height: 340)) { _, _ in
            let trunk = CGRect(x: 114, y: 190, width: 32, height: 148)
            box(trunk, radius: 12, color: UIColor(hex: 0x9A6B4A))
            let leaf = PaletteUI.grassDeep
            let canopy = [
                CGRect(x: 30, y: 70, width: 130, height: 120),
                CGRect(x: 92, y: 16, width: 136, height: 132),
                CGRect(x: 130, y: 86, width: 116, height: 110),
                CGRect(x: 56, y: 116, width: 150, height: 100),
            ]
            for blob in canopy { Draw.fill(UIBezierPath(ovalIn: blob.insetBy(dx: -3, dy: -3)), leaf.darker(0.3)) }
            for blob in canopy { Draw.fill(UIBezierPath(ovalIn: blob), leaf) }
            for blob in canopy {
                let highlight = CGRect(x: blob.minX + blob.width * 0.18, y: blob.minY + blob.height * 0.12, width: blob.width * 0.45, height: blob.height * 0.35)
                Draw.fill(UIBezierPath(ovalIn: highlight), PaletteUI.grass.withAlphaComponent(0.8))
            }
        }
    }

    // MARK: - House exterior

    static func houseShell() -> SKTexture {
        art.texture("house_shell_rundown", size: HouseLayout.bodySize) { ctx, size in
            let full = CGRect(origin: .zero, size: size)
            let body = UIBezierPath(roundedRect: full, cornerRadius: 16)
            let siding = UIColor(hex: 0xE6B58E).mixed(with: grime, amount: 0.3)
            Draw.linearGradient(ctx, in: full, colors: [siding.lighter(0.08), siding.darker(0.08)], clip: body)

            ctx.saveGState()
            body.addClip()
            var y: CGFloat = 18
            while y < size.height {
                Draw.fill(UIBezierPath(rect: CGRect(x: 0, y: y, width: size.width, height: 2)), siding.darker(0.15))
                y += 20
            }
            var rng = SeededRandom(seed: 11)
            for _ in 0..<16 {
                let spot = CGRect(x: rng.value(0...(size.width - 40)), y: rng.value(0...(size.height - 30)),
                                  width: rng.value(14...42), height: rng.value(8...20))
                Draw.fill(UIBezierPath(roundedRect: spot, cornerRadius: 6), UIColor(hex: 0xCFC0B0, alpha: 0.75))
            }
            // Wooden beam between the two floors.
            let beamTop = size.height - (HouseLayout.wall * 2 + HouseLayout.roomSize.height)
            let beam = CGRect(x: 0, y: beamTop, width: size.width, height: HouseLayout.wall)
            Draw.fill(UIBezierPath(rect: beam), UIColor(hex: 0x9A7458).mixed(with: grime, amount: 0.2))
            Draw.fill(UIBezierPath(rect: CGRect(x: 0, y: beamTop, width: size.width, height: 4)), UIColor(hex: 0xC59C7A))
            ctx.restoreGState()

            // Dark frames around each room opening.
            for room in HouseLayout.indoorRooms {
                let frame = localRect(of: room).insetBy(dx: -7, dy: -7)
                Draw.fill(UIBezierPath(roundedRect: frame, cornerRadius: 10), UIColor(hex: 0x5A4334, alpha: 0.6))
            }
            Draw.stroke(UIBezierPath(roundedRect: full.insetBy(dx: 2, dy: 2), cornerRadius: 16), siding.darker(0.35), width: 4)
        }
    }

    /// A room's rect inside the house shell texture (y down).
    private static func localRect(of room: RoomID) -> CGRect {
        let body = HouseLayout.bodyRect
        let rect = HouseLayout.rect(for: room)
        return CGRect(x: rect.minX - body.minX, y: body.maxY - rect.maxY, width: rect.width, height: rect.height)
    }

    static func roof() -> SKTexture {
        art.texture("house_roof_rundown", size: HouseLayout.roofSize) { ctx, size in
            let w = size.width
            let h = size.height
            let eave: CGFloat = 28
            let path = UIBezierPath()
            path.move(to: CGPoint(x: 0, y: h - eave))
            path.addLine(to: CGPoint(x: w / 2 - 44, y: 16))
            path.addQuadCurve(to: CGPoint(x: w / 2 + 44, y: 16), controlPoint: CGPoint(x: w / 2, y: -4))
            path.addLine(to: CGPoint(x: w, y: h - eave))
            path.close()

            let tile = UIColor(hex: 0xDB7B6C).mixed(with: grime, amount: 0.3)
            Draw.linearGradient(ctx, in: CGRect(origin: .zero, size: size), colors: [tile.lighter(0.1), tile.darker(0.12)], clip: path)

            ctx.saveGState()
            path.addClip()
            var rowY: CGFloat = 40
            var row = 0
            while rowY < h {
                var x: CGFloat = row.isMultiple(of: 2) ? 0 : -22
                while x < w {
                    let scallop = UIBezierPath()
                    scallop.addArc(withCenter: CGPoint(x: x + 22, y: rowY), radius: 22, startAngle: 0, endAngle: .pi, clockwise: true)
                    Draw.stroke(scallop, tile.darker(0.22), width: 2.5)
                    x += 44
                }
                rowY += 30
                row += 1
            }
            var rng = SeededRandom(seed: 23)
            for _ in 0..<7 {
                let center = CGPoint(x: rng.value((w * 0.22)...(w * 0.78)), y: rng.value(80...(h - 60)))
                let gap = CGRect(x: center.x - 18, y: center.y - 11, width: 36, height: 22)
                Draw.fill(UIBezierPath(roundedRect: gap, cornerRadius: 8), UIColor(hex: 0x4A3628, alpha: 0.8))
            }
            ctx.restoreGState()

            // Round attic window (the attic is a future expansion).
            let attic = CGRect(x: w / 2 - 44, y: h * 0.34, width: 88, height: 88)
            Draw.fill(UIBezierPath(ovalIn: attic.insetBy(dx: -9, dy: -9)), UIColor(hex: 0xEADBC8).mixed(with: grime, amount: 0.3))
            Draw.linearGradient(ctx, in: attic, colors: [UIColor(hex: 0x56677A), UIColor(hex: 0x2F3A45)], clip: UIBezierPath(ovalIn: attic))
            let bars = UIBezierPath()
            bars.move(to: CGPoint(x: attic.midX, y: attic.minY))
            bars.addLine(to: CGPoint(x: attic.midX, y: attic.maxY))
            bars.move(to: CGPoint(x: attic.minX, y: attic.midY))
            bars.addLine(to: CGPoint(x: attic.maxX, y: attic.midY))
            Draw.stroke(bars, UIColor(hex: 0xEADBC8).mixed(with: grime, amount: 0.3), width: 6)

            // Eave board.
            let eaveRect = CGRect(x: 4, y: h - eave - 4, width: w - 8, height: eave)
            box(eaveRect, radius: 10, color: UIColor(hex: 0xEADBC8).mixed(with: grime, amount: 0.3))
            Draw.stroke(path, tile.darker(0.35), width: 4)
        }
    }

    static func chimney() -> SKTexture {
        art.texture("house_chimney", size: CGSize(width: 90, height: 170)) { _, size in
            let brick = UIColor(hex: 0xB86F5E).mixed(with: grime, amount: 0.25)
            let body = CGRect(x: 12, y: 22, width: 66, height: size.height - 22)
            Draw.fill(UIBezierPath(rect: body), brick)
            var y: CGFloat = 40
            var row = 0
            while y < size.height {
                Draw.fill(UIBezierPath(rect: CGRect(x: body.minX, y: y, width: body.width, height: 2)), brick.darker(0.25))
                var x = body.minX + (row.isMultiple(of: 2) ? 16 : 32)
                while x < body.maxX {
                    Draw.fill(UIBezierPath(rect: CGRect(x: x, y: y - 18, width: 2, height: 18)), brick.darker(0.25))
                    x += 32
                }
                y += 18
                row += 1
            }
            Draw.stroke(UIBezierPath(rect: body), brick.darker(0.35), width: 3)
            box(CGRect(x: 2, y: 6, width: 86, height: 24), radius: 7, color: brick.darker(0.2))
        }
    }

    static func foundation(width: CGFloat) -> SKTexture {
        art.texture("house_foundation", size: CGSize(width: width, height: 40)) { _, size in
            let stone = UIColor(hex: 0xBDB3A9)
            box(CGRect(x: 2, y: 2, width: size.width - 4, height: size.height - 4), radius: 10, color: stone)
            var x: CGFloat = 50
            var index = 0
            while x < size.width - 20 {
                let offset: CGFloat = index.isMultiple(of: 2) ? 0 : 18
                Draw.fill(UIBezierPath(rect: CGRect(x: x + offset, y: 6, width: 3, height: size.height - 12)), stone.darker(0.2))
                x += 70
                index += 1
            }
            Draw.fill(UIBezierPath(rect: CGRect(x: 6, y: size.height / 2 - 1, width: size.width - 12, height: 2)), stone.darker(0.15))
        }
    }

    // MARK: - Rooms

    static func roomInterior(_ room: RoomID, condition: RoomCondition, size: CGSize) -> SKTexture {
        art.texture("house_room_\(room.rawValue)_\(condition.rawValue)", size: size) { ctx, size in
            let style = HouseArt.style(for: room)
            let rundown = condition == .rundown
            var rng = SeededRandom(seed: HouseArt.seed(for: room))
            let full = CGRect(origin: .zero, size: size)
            let floorHeight = (size.height * 0.27).rounded()
            let wallRect = CGRect(x: 0, y: 0, width: size.width, height: size.height - floorHeight)
            let floorRect = CGRect(x: 0, y: wallRect.maxY, width: size.width, height: floorHeight)
            let wall = rundown ? style.wall.mixed(with: grime, amount: 0.35) : style.wall

            Draw.linearGradient(ctx, in: wallRect, colors: [wall.darker(0.08), wall])
            drawPattern(style.pattern, in: wallRect, color: wall.darker(0.07))
            drawWindow(ctx, center: CGPoint(x: size.width * style.windowX, y: 110), trim: style.trim, rundown: rundown, rng: &rng)

            let floorColor = rundown ? style.floor.mixed(with: grime, amount: 0.3) : style.floor
            drawFloor(ctx, rect: floorRect, color: floorColor, tiles: style.tiledFloor, rundown: rundown, rng: &rng)
            let baseboard = CGRect(x: 0, y: wallRect.maxY - 14, width: size.width, height: 14)
            Draw.fill(UIBezierPath(rect: baseboard), rundown ? style.trim.mixed(with: grime, amount: 0.45) : style.trim)
            Draw.fill(UIBezierPath(rect: CGRect(x: 0, y: baseboard.minY, width: size.width, height: 2)), style.trim.darker(0.25))

            if rundown {
                // Peeling wallpaper in the top-right corner.
                let peel = UIBezierPath()
                peel.move(to: CGPoint(x: size.width - 80, y: 0))
                peel.addLine(to: CGPoint(x: size.width, y: 0))
                peel.addLine(to: CGPoint(x: size.width, y: 96))
                peel.addQuadCurve(to: CGPoint(x: size.width - 80, y: 0), controlPoint: CGPoint(x: size.width - 56, y: 56))
                Draw.fill(peel, wall.darker(0.22))
                let curl = UIBezierPath()
                curl.move(to: CGPoint(x: size.width - 80, y: 0))
                curl.addQuadCurve(to: CGPoint(x: size.width - 30, y: 70), controlPoint: CGPoint(x: size.width - 86, y: 50))
                curl.addLine(to: CGPoint(x: size.width - 48, y: 34))
                curl.close()
                Draw.fill(curl, wall.lighter(0.3))

                for _ in 0..<5 {
                    let stain = CGRect(x: rng.value(10...(size.width - 90)), y: rng.value(20...(wallRect.maxY - 70)),
                                       width: rng.value(36...84), height: rng.value(22...50))
                    Draw.fill(UIBezierPath(ovalIn: stain), UIColor(hex: 0x7A5A3A, alpha: rng.value(0.08...0.16)))
                }
                for _ in 0..<2 {
                    let start = CGPoint(x: rng.value(40...(size.width - 40)), y: rng.value(8...40))
                    let length = rng.value(60...100)
                    let angle = rng.value(1.2...1.9)
                    let crack = Draw.crack(from: start, length: length, angle: angle, rng: &rng)
                    Draw.stroke(crack, UIColor(hex: 0x4A3628, alpha: 0.5), width: 2)
                }
                drawCobweb(corner: .zero, mirrored: false, radius: 76)
                drawCobweb(corner: CGPoint(x: size.width, y: wallRect.maxY - 14), mirrored: true, radius: 40, upward: true)
                Draw.fill(UIBezierPath(rect: full), UIColor(hex: 0x5A4A3E, alpha: 0.1))
            }

            // Depth: ceiling and side shading.
            Draw.linearGradient(ctx, in: CGRect(x: 0, y: 0, width: size.width, height: 48),
                                colors: [UIColor(white: 0, alpha: 0.28), UIColor(white: 0, alpha: 0)])
            Draw.linearGradient(ctx, in: CGRect(x: 0, y: 0, width: 28, height: size.height),
                                colors: [UIColor(white: 0, alpha: 0.18), UIColor(white: 0, alpha: 0)], vertical: false)
            Draw.linearGradient(ctx, in: CGRect(x: size.width - 28, y: 0, width: 28, height: size.height),
                                colors: [UIColor(white: 0, alpha: 0), UIColor(white: 0, alpha: 0.18)], vertical: false)
        }
    }

    private static func drawPattern(_ pattern: RoomStyle.Pattern, in rect: CGRect, color: UIColor) {
        color.setFill()
        switch pattern {
        case .stripes:
            var x: CGFloat = 12
            while x < rect.maxX {
                UIBezierPath(rect: CGRect(x: x, y: rect.minY, width: 10, height: rect.height)).fill()
                x += 34
            }
        case .dots:
            var y: CGFloat = 16
            var row = 0
            while y < rect.maxY {
                var x: CGFloat = row.isMultiple(of: 2) ? 14 : 34
                while x < rect.maxX {
                    UIBezierPath(ovalIn: CGRect(x: x, y: y, width: 8, height: 8)).fill()
                    x += 40
                }
                y += 26
                row += 1
            }
        case .tiles:
            var y: CGFloat = 30
            while y < rect.maxY {
                UIBezierPath(rect: CGRect(x: rect.minX, y: y, width: rect.width, height: 2)).fill()
                y += 30
            }
            var x: CGFloat = 30
            while x < rect.maxX {
                UIBezierPath(rect: CGRect(x: x, y: rect.minY, width: 2, height: rect.height)).fill()
                x += 30
            }
        case .diamonds:
            var y: CGFloat = 20
            var row = 0
            while y < rect.maxY {
                var x: CGFloat = row.isMultiple(of: 2) ? 20 : 44
                while x < rect.maxX {
                    let diamond = UIBezierPath()
                    diamond.move(to: CGPoint(x: x, y: y - 6))
                    diamond.addLine(to: CGPoint(x: x + 6, y: y))
                    diamond.addLine(to: CGPoint(x: x, y: y + 6))
                    diamond.addLine(to: CGPoint(x: x - 6, y: y))
                    diamond.close()
                    diamond.fill()
                    x += 48
                }
                y += 30
                row += 1
            }
        }
    }

    private static func drawWindow(_ ctx: CGContext, center: CGPoint, trim: UIColor, rundown: Bool, rng: inout SeededRandom) {
        let frame = CGRect(x: center.x - 66, y: center.y - 58, width: 132, height: 116)
        let glass = frame.insetBy(dx: 12, dy: 12)
        let frameColor = rundown ? trim.mixed(with: grime, amount: 0.35) : trim.lighter(0.3)
        Draw.fill(UIBezierPath(roundedRect: frame.offsetBy(dx: 0, dy: 5), cornerRadius: 14), UIColor(white: 0, alpha: 0.12))
        Draw.fill(UIBezierPath(roundedRect: frame, cornerRadius: 14), frameColor)
        let glassPath = UIBezierPath(roundedRect: glass, cornerRadius: 8)
        Draw.linearGradient(ctx, in: glass, colors: [UIColor(hex: 0x9FD3F2), UIColor(hex: 0xFFEBD9)], clip: glassPath)

        ctx.saveGState()
        glassPath.addClip()
        let hill = UIBezierPath(ovalIn: CGRect(x: glass.minX - 20, y: glass.maxY - 26, width: glass.width + 40, height: 60))
        Draw.fill(hill, PaletteUI.grass)
        let glare = UIBezierPath()
        glare.move(to: CGPoint(x: glass.minX + 12, y: glass.maxY - 14))
        glare.addLine(to: CGPoint(x: glass.minX + 44, y: glass.minY + 10))
        Draw.stroke(glare, UIColor(white: 1, alpha: 0.45), width: 7)
        if rundown {
            Draw.fill(UIBezierPath(rect: glass), UIColor(hex: 0x8A7A5A, alpha: 0.3))
            let crack = Draw.crack(from: CGPoint(x: glass.maxX - 18, y: glass.minY + 6), length: 56, angle: 2.1, rng: &rng)
            Draw.stroke(crack, UIColor(white: 1, alpha: 0.85), width: 1.5)
        }
        ctx.restoreGState()

        Draw.fill(UIBezierPath(rect: CGRect(x: glass.midX - 4, y: glass.minY, width: 8, height: glass.height)), frameColor)
        Draw.fill(UIBezierPath(rect: CGRect(x: glass.minX, y: glass.midY - 4, width: glass.width, height: 8)), frameColor)
        box(CGRect(x: frame.minX - 10, y: frame.maxY - 8, width: frame.width + 20, height: 16), radius: 6, color: frameColor.darker(0.08))
    }

    private static func drawFloor(_ ctx: CGContext, rect: CGRect, color: UIColor, tiles: Bool, rundown: Bool, rng: inout SeededRandom) {
        Draw.linearGradient(ctx, in: rect, colors: [color.lighter(0.05), color.darker(0.12)])
        let line = color.darker(0.22)
        if tiles {
            let tile: CGFloat = 36
            var y = rect.minY
            var row = 0
            while y < rect.maxY {
                var x = rect.minX + (row.isMultiple(of: 2) ? 0 : tile)
                while x < rect.maxX {
                    Draw.fill(UIBezierPath(rect: CGRect(x: x, y: y, width: tile, height: tile)), color.darker(0.1))
                    x += tile * 2
                }
                y += tile
                row += 1
            }
        } else {
            var y = rect.minY + 20
            var row = 0
            while y < rect.maxY {
                Draw.fill(UIBezierPath(rect: CGRect(x: rect.minX, y: y, width: rect.width, height: 2)), line)
                var x = rect.minX + (row.isMultiple(of: 2) ? 40 : 110)
                while x < rect.maxX {
                    Draw.fill(UIBezierPath(rect: CGRect(x: x, y: y - 20, width: 2, height: 20)), line)
                    x += 140
                }
                y += 22
                row += 1
            }
        }
        if rundown {
            let hole = CGRect(x: rng.value((rect.minX + 60)...(rect.maxX - 160)), y: rect.minY + 34, width: 92, height: 18)
            Draw.fill(UIBezierPath(roundedRect: hole, cornerRadius: 6), UIColor(hex: 0x3B2A20, alpha: 0.85))
            for _ in 0..<4 {
                let scuff = CGRect(x: rng.value(rect.minX...(rect.maxX - 50)), y: rng.value((rect.minY + 10)...(rect.maxY - 16)),
                                   width: rng.value(24...50), height: 7)
                Draw.fill(UIBezierPath(ovalIn: scuff), UIColor(hex: 0x4A3628, alpha: 0.18))
            }
        }
        Draw.linearGradient(ctx, in: CGRect(x: rect.minX, y: rect.minY, width: rect.width, height: 16),
                            colors: [UIColor(white: 0, alpha: 0.22), UIColor(white: 0, alpha: 0)])
    }

    private static func drawCobweb(corner: CGPoint, mirrored: Bool, radius: CGFloat, upward: Bool = false) {
        let color = UIColor(white: 1, alpha: 0.55)
        let sx: CGFloat = mirrored ? -1 : 1
        let sy: CGFloat = upward ? -1 : 1
        let angles: [CGFloat] = [0.12, 0.5, 0.95, 1.42]
        func point(_ angle: CGFloat, _ distance: CGFloat) -> CGPoint {
            CGPoint(x: corner.x + sx * cos(angle) * distance, y: corner.y + sy * sin(angle) * distance)
        }
        for angle in angles {
            let spoke = UIBezierPath()
            spoke.move(to: corner)
            spoke.addLine(to: point(angle, radius))
            Draw.stroke(spoke, color, width: 1.2)
        }
        for ring in [0.35, 0.62, 0.9] as [CGFloat] {
            let path = UIBezierPath()
            path.move(to: point(angles[0], radius * ring))
            for index in 1..<angles.count {
                let end = point(angles[index], radius * ring)
                let mid = point((angles[index] + angles[index - 1]) / 2, radius * ring * 0.86)
                path.addQuadCurve(to: end, controlPoint: mid)
            }
            Draw.stroke(path, color, width: 1.2)
        }
    }

    // MARK: - Garden

    static func garden(condition: RoomCondition) -> SKTexture {
        art.texture("house_garden_\(condition.rawValue)", size: HouseLayout.gardenSize) { _, size in
            let rundown = condition == .rundown
            var rng = SeededRandom(seed: seed(for: .garden))
            let wood = rundown ? UIColor(hex: 0xD9C2A3).mixed(with: grime, amount: 0.35) : UIColor(hex: 0xF5E6D0)

            // Dirt bed.
            let bed = CGRect(x: 20, y: size.height - 96, width: size.width - 40, height: 80)
            box(bed, radius: 26, color: UIColor(hex: 0x9A7458).mixed(with: grime, amount: rundown ? 0.2 : 0))

            // Fence.
            let railY: [CGFloat] = [size.height - 170, size.height - 128]
            for y in railY {
                box(CGRect(x: 8, y: y, width: size.width - 16, height: 12), radius: 5, color: wood.darker(0.08))
            }
            var x: CGFloat = 16
            var index = 0
            while x < size.width - 30 {
                let broken = rundown && (index == 3 || index == 7)
                let height: CGFloat = broken ? 70 : 120
                let picket = UIBezierPath()
                let top = size.height - 90 - height
                picket.move(to: CGPoint(x: x, y: size.height - 90))
                picket.addLine(to: CGPoint(x: x, y: top + 12))
                picket.addLine(to: CGPoint(x: x + 13, y: top))
                picket.addLine(to: CGPoint(x: x + 26, y: top + 12))
                picket.addLine(to: CGPoint(x: x + 26, y: size.height - 90))
                picket.close()
                if rundown && index == 5 {
                    let tilt = CGAffineTransform(translationX: x + 13, y: size.height - 90).rotated(by: 0.3).translatedBy(x: -(x + 13), y: -(size.height - 90))
                    picket.apply(tilt)
                }
                Draw.fill(picket, wood)
                Draw.stroke(picket, wood.darker(0.35), width: 3)
                x += 38
                index += 1
            }

            // Weeds and stones.
            if rundown {
                for _ in 0..<26 {
                    let point = CGPoint(x: rng.value(30...(size.width - 30)), y: rng.value((size.height - 90)...(size.height - 22)))
                    weed(at: point, height: rng.value(18...40))
                }
                for _ in 0..<5 {
                    let stone = CGRect(x: rng.value(30...(size.width - 60)), y: rng.value((size.height - 80)...(size.height - 30)), width: 26, height: 16)
                    box(stone, radius: 8, color: UIColor(hex: 0xAFA59A))
                }
            }
        }
    }

    private static func weed(at point: CGPoint, height: CGFloat) {
        let path = UIBezierPath()
        for dx in [-10.0, -3.0, 4.0, 11.0] as [CGFloat] {
            path.move(to: point)
            path.addQuadCurve(to: CGPoint(x: point.x + dx, y: point.y - height), controlPoint: CGPoint(x: point.x + dx * 0.2, y: point.y - height * 0.6))
        }
        Draw.stroke(path, UIColor(hex: 0x7F9A55), width: 3.5)
    }

    // MARK: - Props (run-down versions)

    static func sofa() -> SKTexture {
        art.texture("prop_sofa_rundown", size: CGSize(width: 240, height: 140)) { _, _ in
            let fabric = UIColor(hex: 0xE59A8C).mixed(with: grime, amount: 0.4)
            box(CGRect(x: 22, y: 10, width: 196, height: 72), radius: 24, color: fabric.darker(0.08))
            box(CGRect(x: 16, y: 64, width: 208, height: 46), radius: 14, color: fabric)
            Draw.fill(UIBezierPath(rect: CGRect(x: 119, y: 68, width: 2, height: 38)), fabric.darker(0.25))
            box(CGRect(x: 0, y: 46, width: 44, height: 70), radius: 18, color: fabric.darker(0.04))
            box(CGRect(x: 196, y: 46, width: 44, height: 70), radius: 18, color: fabric.darker(0.04))
            box(CGRect(x: 10, y: 104, width: 220, height: 18), radius: 8, color: fabric.darker(0.22))
            box(CGRect(x: 26, y: 120, width: 12, height: 18), radius: 3, color: darkWood)
            box(CGRect(x: 202, y: 120, width: 12, height: 18), radius: 3, color: darkWood)
            // Patch with stitches.
            let patch = CGRect(x: 54, y: 26, width: 36, height: 28)
            box(patch, radius: 4, color: UIColor(hex: 0x9FB8C9))
            let stitch = UIBezierPath(roundedRect: patch.insetBy(dx: 4, dy: 4), cornerRadius: 2)
            stitch.setLineDash([4, 3], count: 2, phase: 0)
            Draw.stroke(stitch, UIColor(white: 1, alpha: 0.8), width: 1.5)
            // Torn seat with stuffing.
            Draw.fill(UIBezierPath(ovalIn: CGRect(x: 150, y: 74, width: 36, height: 14)), UIColor(hex: 0xF4EEE6))
            Draw.stroke(UIBezierPath(ovalIn: CGRect(x: 150, y: 74, width: 36, height: 14)), fabric.darker(0.3), width: 2)
        }
    }

    static func rug() -> SKTexture {
        art.texture("prop_rug_rundown", size: CGSize(width: 300, height: 70)) { _, size in
            let color = UIColor(hex: 0xE7B7A9).mixed(with: grime, amount: 0.4)
            let outer = CGRect(x: 4, y: 6, width: size.width - 8, height: size.height - 12)
            Draw.fill(UIBezierPath(ovalIn: outer), color.darker(0.12))
            Draw.fill(UIBezierPath(ovalIn: outer.insetBy(dx: 14, dy: 7)), color)
            Draw.stroke(UIBezierPath(ovalIn: outer.insetBy(dx: 28, dy: 14)), color.lighter(0.25), width: 3)
            Draw.fill(UIBezierPath(ovalIn: CGRect(x: 180, y: 24, width: 50, height: 20)), UIColor(hex: 0x7A5A3A, alpha: 0.25))
        }
    }

    static func floorLamp() -> SKTexture {
        art.texture("prop_lamp_rundown", size: CGSize(width: 80, height: 200)) { ctx, _ in
            box(CGRect(x: 18, y: 184, width: 44, height: 12), radius: 6, color: darkWood)
            Draw.fill(UIBezierPath(rect: CGRect(x: 37, y: 58, width: 6, height: 128)), darkWood)
            ctx.saveGState()
            ctx.translateBy(x: 40, y: 40)
            ctx.rotate(by: -0.18)
            let shade = UIBezierPath()
            shade.move(to: CGPoint(x: -18, y: -30))
            shade.addLine(to: CGPoint(x: 18, y: -30))
            shade.addLine(to: CGPoint(x: 32, y: 18))
            shade.addLine(to: CGPoint(x: -32, y: 18))
            shade.close()
            let shadeColor = PaletteUI.butter.mixed(with: grime, amount: 0.45)
            Draw.fill(shade, shadeColor)
            Draw.stroke(shade, shadeColor.darker(0.35), width: 3)
            let tear = UIBezierPath()
            tear.move(to: CGPoint(x: 8, y: 18))
            tear.addLine(to: CGPoint(x: 14, y: 2))
            tear.addLine(to: CGPoint(x: 20, y: 18))
            tear.close()
            Draw.fill(tear, UIColor(hex: 0x4A3628, alpha: 0.7))
            ctx.restoreGState()
        }
    }

    static func pictureFrame() -> SKTexture {
        art.texture("prop_picture_rundown", size: CGSize(width: 90, height: 74)) { ctx, _ in
            let outer = CGRect(x: 4, y: 4, width: 82, height: 66)
            box(outer, radius: 6, color: UIColor(hex: 0xB0855E).mixed(with: grime, amount: 0.3))
            let inner = outer.insetBy(dx: 9, dy: 9)
            Draw.linearGradient(ctx, in: inner, colors: [UIColor(hex: 0xBFD9E6), UIColor(hex: 0xE6D9C6)])
            Draw.fill(UIBezierPath(ovalIn: CGRect(x: inner.minX - 10, y: inner.maxY - 18, width: inner.width + 20, height: 34)), PaletteUI.grass.mixed(with: grime, amount: 0.4))
            Draw.fill(UIBezierPath(ovalIn: CGRect(x: inner.maxX - 22, y: inner.minY + 6, width: 14, height: 14)), PaletteUI.butter)
            let crack = UIBezierPath()
            crack.move(to: CGPoint(x: inner.minX + 8, y: inner.minY))
            crack.addLine(to: CGPoint(x: inner.minX + 22, y: inner.midY))
            crack.addLine(to: CGPoint(x: inner.minX + 14, y: inner.maxY))
            Draw.stroke(crack, UIColor(white: 1, alpha: 0.85), width: 1.5)
        }
    }

    static func fridge() -> SKTexture {
        art.texture("prop_fridge_rundown", size: CGSize(width: 100, height: 210)) { _, _ in
            let body = UIColor(hex: 0xF1E6D2).mixed(with: grime, amount: 0.35)
            box(CGRect(x: 6, y: 4, width: 88, height: 202), radius: 18, color: body)
            Draw.fill(UIBezierPath(rect: CGRect(x: 8, y: 74, width: 84, height: 3)), body.darker(0.3))
            box(CGRect(x: 72, y: 26, width: 8, height: 34), radius: 4, color: body.darker(0.25))
            box(CGRect(x: 72, y: 92, width: 8, height: 50), radius: 4, color: body.darker(0.25))
            for spot in [CGRect(x: 18, y: 160, width: 16, height: 10), CGRect(x: 40, y: 182, width: 22, height: 9), CGRect(x: 20, y: 40, width: 10, height: 8)] {
                Draw.fill(UIBezierPath(ovalIn: spot), UIColor(hex: 0xB0703F, alpha: 0.45))
            }
            Draw.fill(UIBezierPath(ovalIn: CGRect(x: 30, y: 100, width: 16, height: 14)), PaletteUI.coral)
        }
    }

    static func counter() -> SKTexture {
        art.texture("prop_counter_rundown", size: CGSize(width: 210, height: 124)) { _, _ in
            let wood = UIColor(hex: 0xA8D1C0).mixed(with: grime, amount: 0.4)
            box(CGRect(x: 4, y: 30, width: 202, height: 92), radius: 10, color: wood)
            for index in 0..<3 {
                let door = CGRect(x: 12 + CGFloat(index) * 66, y: 40, width: 58, height: 74)
                if index == 2 {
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
                    box(CGRect(x: door.midX - 10, y: door.minY + 10, width: 20, height: 6), radius: 3, color: darkWood)
                }
            }
            box(CGRect(x: 0, y: 18, width: 210, height: 18), radius: 6, color: UIColor(hex: 0xE9DCC6).mixed(with: grime, amount: 0.3))
            // Stack of dirty plates.
            for index in 0..<3 {
                let plate = CGRect(x: 30 - CGFloat(index) * 2, y: 10 - CGFloat(index) * 6, width: 44 + CGFloat(index) * 4, height: 9)
                box(plate, radius: 4, color: UIColor(hex: 0xF4F1EA))
            }
            Draw.fill(UIBezierPath(ovalIn: CGRect(x: 40, y: 0, width: 14, height: 6)), UIColor(hex: 0x9C7A4A, alpha: 0.7))
        }
    }

    static func stove() -> SKTexture {
        art.texture("prop_stove_rundown", size: CGSize(width: 110, height: 128)) { ctx, _ in
            let body = UIColor(hex: 0xE9E4DE).mixed(with: grime, amount: 0.35)
            box(CGRect(x: 4, y: 16, width: 102, height: 110), radius: 12, color: body)
            box(CGRect(x: 4, y: 8, width: 102, height: 14), radius: 5, color: body.darker(0.2))
            for x in [24, 76] as [CGFloat] {
                Draw.fill(UIBezierPath(ovalIn: CGRect(x: x - 16, y: 4, width: 32, height: 9)), UIColor(hex: 0x3B3B3B))
            }
            for index in 0..<4 {
                Draw.fill(UIBezierPath(ovalIn: CGRect(x: 16 + CGFloat(index) * 22, y: 28, width: 12, height: 12)), body.darker(0.4))
            }
            let window = CGRect(x: 20, y: 56, width: 70, height: 46)
            Draw.linearGradient(ctx, in: window, colors: [UIColor(hex: 0x4E4A46), UIColor(hex: 0x2C2926)], clip: UIBezierPath(roundedRect: window, cornerRadius: 8))
            Draw.fill(UIBezierPath(ovalIn: CGRect(x: 60, y: 90, width: 40, height: 26)), UIColor(hex: 0x2C2926, alpha: 0.35))
        }
    }

    // MARK: - Locks, labels & items

    static func plank() -> SKTexture {
        art.texture("house_lock_plank", size: CGSize(width: 420, height: 46)) { ctx, size in
            let board = CGRect(x: 2, y: 4, width: size.width - 4, height: size.height - 10)
            Draw.fill(UIBezierPath(roundedRect: board.offsetBy(dx: 0, dy: 4), cornerRadius: 8), UIColor(white: 0, alpha: 0.25))
            let wood = UIColor(hex: 0xC79A6B)
            Draw.linearGradient(ctx, in: board, colors: [wood.lighter(0.1), wood.darker(0.1)], clip: UIBezierPath(roundedRect: board, cornerRadius: 8))
            for y in [board.minY + 10, board.minY + 22] {
                let grain = UIBezierPath()
                grain.move(to: CGPoint(x: board.minX + 20, y: y))
                grain.addCurve(to: CGPoint(x: board.maxX - 20, y: y + 2),
                               controlPoint1: CGPoint(x: board.width * 0.3, y: y - 4),
                               controlPoint2: CGPoint(x: board.width * 0.7, y: y + 6))
                Draw.stroke(grain, wood.darker(0.25), width: 1.5)
            }
            Draw.stroke(UIBezierPath(roundedRect: board, cornerRadius: 8), wood.darker(0.4), width: 2.5)
            for x in [board.minX + 16, board.maxX - 22] {
                Draw.fill(UIBezierPath(ovalIn: CGRect(x: x, y: board.midY - 3, width: 6, height: 6)), UIColor(hex: 0x6F6A66))
            }
        }
    }

    static func padlock() -> SKTexture {
        art.texture("ui_padlock", size: CGSize(width: 72, height: 88)) { ctx, _ in
            let shackle = UIBezierPath()
            shackle.addArc(withCenter: CGPoint(x: 36, y: 34), radius: 20, startAngle: .pi, endAngle: 0, clockwise: true)
            shackle.addLine(to: CGPoint(x: 56, y: 46))
            shackle.move(to: CGPoint(x: 16, y: 34))
            shackle.addLine(to: CGPoint(x: 16, y: 46))
            Draw.stroke(shackle, UIColor(hex: 0x8E949A), width: 9)
            let body = CGRect(x: 6, y: 40, width: 60, height: 46)
            Draw.linearGradient(ctx, in: body, colors: [PaletteUI.butter, PaletteUI.gold], clip: UIBezierPath(roundedRect: body, cornerRadius: 12))
            Draw.stroke(UIBezierPath(roundedRect: body.insetBy(dx: 1.5, dy: 1.5), cornerRadius: 11), PaletteUI.goldDeep, width: 3)
            Draw.fill(UIBezierPath(ovalIn: CGRect(x: 30, y: 52, width: 12, height: 12)), PaletteUI.cocoa)
            Draw.fill(UIBezierPath(roundedRect: CGRect(x: 33, y: 60, width: 6, height: 14), cornerRadius: 2), PaletteUI.cocoa)
        }
    }

    /// Wooden sign with the room's name.
    static func plaque(text: String) -> (texture: SKTexture, size: CGSize) {
        let font = UIFont.rounded(size: 30, weight: .heavy)
        let textSize = Draw.textSize(text, font: font)
        let size = CGSize(width: ceil(textSize.width) + 52, height: 60)
        let texture = art.texture("ui_plaque_\(text)", size: size) { ctx, size in
            let board = CGRect(x: 2, y: 4, width: size.width - 4, height: size.height - 12)
            Draw.fill(UIBezierPath(roundedRect: board.offsetBy(dx: 0, dy: 4), cornerRadius: 14), darkWood)
            Draw.linearGradient(ctx, in: board, colors: [UIColor(hex: 0xC99A6E), UIColor(hex: 0xA97A52)], clip: UIBezierPath(roundedRect: board, cornerRadius: 14))
            Draw.stroke(UIBezierPath(roundedRect: board.insetBy(dx: 5, dy: 5), cornerRadius: 10), UIColor(hex: 0xE3BC8F, alpha: 0.7), width: 2)
            Draw.text(text, font: font, color: PaletteUI.cream, in: board.offsetBy(dx: 0, dy: -1))
        }
        return (texture, size)
    }

    /// Rounded label pill, optionally with an SF Symbol in front.
    static func pill(text: String, icon: String? = nil, background: UIColor = PaletteUI.cream, foreground: UIColor = PaletteUI.cocoa) -> (texture: SKTexture, size: CGSize) {
        let font = UIFont.rounded(size: 30, weight: .heavy)
        let textSize = Draw.textSize(text, font: font)
        let iconWidth: CGFloat = icon == nil ? 0 : 38
        let size = CGSize(width: ceil(textSize.width) + 48 + iconWidth, height: 58)
        let texture = art.texture("ui_pill_\(icon ?? "none")_\(text)", size: size) { _, size in
            let capsule = CGRect(x: 2, y: 2, width: size.width - 4, height: size.height - 8)
            Draw.fill(UIBezierPath(roundedRect: capsule.offsetBy(dx: 0, dy: 4), cornerRadius: capsule.height / 2), UIColor(white: 0, alpha: 0.2))
            Draw.fill(UIBezierPath(roundedRect: capsule, cornerRadius: capsule.height / 2), background)
            Draw.stroke(UIBezierPath(roundedRect: capsule.insetBy(dx: 1.5, dy: 1.5), cornerRadius: capsule.height / 2), UIColor.white, width: 3)
            var textRect = capsule
            let configuration = UIImage.SymbolConfiguration(pointSize: 24, weight: .bold)
            if let icon, let base = UIImage(systemName: icon, withConfiguration: configuration) {
                let symbol = base.withTintColor(foreground, renderingMode: .alwaysOriginal)
                let symbolSize = symbol.size
                let origin = CGPoint(x: capsule.minX + 22, y: capsule.midY - symbolSize.height / 2)
                symbol.draw(in: CGRect(origin: origin, size: symbolSize))
                textRect = CGRect(x: capsule.minX + iconWidth, y: capsule.minY, width: capsule.width - iconWidth, height: capsule.height)
            }
            Draw.text(text, font: font, color: foreground, in: textRect)
        }
        return (texture, size)
    }

    static func giftBox() -> SKTexture {
        art.texture("item_welcome_gift", size: CGSize(width: 100, height: 104)) { ctx, _ in
            let box = CGRect(x: 12, y: 46, width: 76, height: 54)
            let lid = CGRect(x: 6, y: 32, width: 88, height: 20)
            Draw.linearGradient(ctx, in: box, colors: [PaletteUI.lavender, PaletteUI.lavenderDeep], clip: UIBezierPath(roundedRect: box, cornerRadius: 10))
            for dot in [CGPoint(x: 24, y: 64), CGPoint(x: 70, y: 84), CGPoint(x: 26, y: 88), CGPoint(x: 72, y: 60)] {
                Draw.fill(UIBezierPath(ovalIn: CGRect(x: dot.x - 4, y: dot.y - 4, width: 8, height: 8)), UIColor(white: 1, alpha: 0.6))
            }
            Draw.stroke(UIBezierPath(roundedRect: box, cornerRadius: 10), PaletteUI.lavenderDeep.darker(0.25), width: 3)
            Draw.fill(UIBezierPath(rect: CGRect(x: 43, y: 46, width: 14, height: 54)), PaletteUI.butter)
            Draw.linearGradient(ctx, in: lid, colors: [PaletteUI.lavender.lighter(0.25), PaletteUI.lavender], clip: UIBezierPath(roundedRect: lid, cornerRadius: 8))
            Draw.fill(UIBezierPath(rect: CGRect(x: 43, y: 32, width: 14, height: 20)), PaletteUI.gold)
            Draw.stroke(UIBezierPath(roundedRect: lid, cornerRadius: 8), PaletteUI.lavenderDeep.darker(0.25), width: 3)
            for loop in [CGRect(x: 18, y: 8, width: 32, height: 26), CGRect(x: 50, y: 8, width: 32, height: 26)] {
                Draw.fill(UIBezierPath(ovalIn: loop), PaletteUI.butter)
                Draw.stroke(UIBezierPath(ovalIn: loop), PaletteUI.goldDeep, width: 3)
            }
            Draw.fill(UIBezierPath(ovalIn: CGRect(x: 41, y: 18, width: 18, height: 18)), PaletteUI.gold)
            Draw.stroke(UIBezierPath(ovalIn: CGRect(x: 41, y: 18, width: 18, height: 18)), PaletteUI.goldDeep, width: 3)
        }
    }

    // MARK: - Effects

    static func sparkle() -> SKTexture {
        art.texture("fx_sparkle", size: CGSize(width: 64, height: 64)) { ctx, _ in
            let center = CGPoint(x: 32, y: 32)
            Draw.radialGlow(ctx, center: center, radius: 30, color: UIColor(white: 1, alpha: 0.55))
            let star = UIBezierPath()
            star.move(to: CGPoint(x: 32, y: 2))
            star.addQuadCurve(to: CGPoint(x: 62, y: 32), controlPoint: center)
            star.addQuadCurve(to: CGPoint(x: 32, y: 62), controlPoint: center)
            star.addQuadCurve(to: CGPoint(x: 2, y: 32), controlPoint: center)
            star.addQuadCurve(to: CGPoint(x: 32, y: 2), controlPoint: center)
            Draw.fill(star, .white)
        }
    }

    static func softDot() -> SKTexture {
        art.texture("fx_dot", size: CGSize(width: 32, height: 32)) { ctx, size in
            Draw.radialGlow(ctx, center: CGPoint(x: size.width / 2, y: size.height / 2), radius: size.width / 2, color: .white)
        }
    }

    static func glow() -> SKTexture {
        art.texture("fx_glow", size: CGSize(width: 128, height: 128), scale: 1) { ctx, size in
            Draw.radialGlow(ctx, center: CGPoint(x: size.width / 2, y: size.height / 2), radius: size.width / 2, color: PaletteUI.butter.withAlphaComponent(0.9))
        }
    }

    static func softShadow() -> SKTexture {
        art.texture("fx_shadow", size: CGSize(width: 100, height: 30), scale: 1) { ctx, size in
            ctx.scaleBy(x: 1, y: size.height / size.width)
            Draw.radialGlow(ctx, center: CGPoint(x: size.width / 2, y: size.width / 2), radius: size.width / 2, color: UIColor(white: 0, alpha: 0.35))
        }
    }

    static func smokePuff() -> SKTexture {
        art.texture("fx_smoke", size: CGSize(width: 64, height: 64)) { _, _ in
            Draw.fill(UIBezierPath(ovalIn: CGRect(x: 6, y: 10, width: 52, height: 46)), UIColor(white: 0.97, alpha: 1))
            Draw.fill(UIBezierPath(ovalIn: CGRect(x: 14, y: 14, width: 22, height: 16)), UIColor(white: 1, alpha: 1))
        }
    }

    // MARK: - Helpers

    /// Filled rounded rect with the darker cartoon outline used on all props.
    private static func box(_ rect: CGRect, radius: CGFloat, color: UIColor) {
        let path = UIBezierPath(roundedRect: rect, cornerRadius: radius)
        Draw.fill(path, color)
        Draw.stroke(UIBezierPath(roundedRect: rect.insetBy(dx: 1.25, dy: 1.25), cornerRadius: max(0, radius - 1)), color.darker(0.32), width: 2.5)
    }
}
