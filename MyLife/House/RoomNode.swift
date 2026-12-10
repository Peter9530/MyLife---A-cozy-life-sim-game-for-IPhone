import SpriteKit
import UIKit

/// What the boards over a locked room say.
enum LockDisplay: Equatable {
    /// Opens at this level.
    case level(Int)
    /// Can be opened now.
    case ready
}

/// One room (or the garden) in the house scene: interior art, props, name sign and lock overlay.
@MainActor
final class RoomNode: SKNode {
    let room: RoomID
    let rect: CGRect

    private let content = SKNode()
    private let background: SKSpriteNode
    private var dust: SKEmitterNode?
    private var lockOverlay: SKNode?
    private var lockIcon: SKNode?
    private var lockPill: SKSpriteNode?
    private var lockDisplay: LockDisplay?
    private var isRenovated = false

    var isLocked: Bool { lockOverlay != nil }

    init(room: RoomID, rect: CGRect) {
        self.room = room
        self.rect = rect
        background = SKSpriteNode(texture: RoomNode.texture(for: room, condition: .rundown, size: rect.size))
        super.init()
        position = CGPoint(x: rect.midX, y: rect.midY)

        background.size = rect.size
        background.name = "tap.room.\(room.rawValue)"
        addChild(background)

        content.zPosition = 2
        addChild(content)

        let sign = HouseArt.plaque(text: String(localized: room.displayName))
        let plaque = SKSpriteNode(texture: sign.texture, size: sign.size)
        plaque.position = room.isOutdoor
            ? CGPoint(x: -rect.width / 2 + sign.size.width / 2 + 24, y: rect.height / 2 - 40)
            : CGPoint(x: -rect.width / 2 + sign.size.width / 2 + 40, y: rect.height / 2 - 40)
        plaque.zPosition = 20
        plaque.zRotation = room.isOutdoor ? 0.04 : -0.03
        addChild(plaque)

        if !room.isOutdoor {
            let dust = SceneEffects.dustMotes(size: rect.size)
            dust.zPosition = 15
            addChild(dust)
            self.dust = dust
        }
    }

    private static func texture(for room: RoomID, condition: RoomCondition, size: CGSize) -> SKTexture {
        room.isOutdoor ? HouseArt.garden(condition: condition) : HouseArt.roomInterior(room, condition: condition, size: size)
    }

    required init?(coder aDecoder: NSCoder) {
        fatalError("init(coder:) is not supported")
    }

    /// Props live in room-local coordinates: (0, 0) is the room's center, the floor line is at `floorY`.
    var floorY: CGFloat { -rect.height / 2 + rect.height * 0.27 }

    func addProp(_ node: SKNode) {
        content.addChild(node)
    }

    /// Pets walk on a line just in front of the furniture.
    var petWalkway: PetWalkway {
        let inset: CGFloat = room.isOutdoor ? 50 : 40
        let y = room.isOutdoor ? -rect.height / 2 + 12 : floorY - 64
        return PetWalkway(y: y, minX: -rect.width / 2 + inset, maxX: rect.width / 2 - inset)
    }

    func addPet(_ pet: SKNode) {
        pet.zPosition = 12
        content.addChild(pet)
    }

    // MARK: - Renovation

    /// Swaps the worn interior for the renovated one (cross-fade, sparkles, the dust settles).
    func setRenovated(_ renovated: Bool, animated: Bool) {
        guard renovated != isRenovated else { return }
        isRenovated = renovated
        let texture = RoomNode.texture(for: room, condition: renovated ? .renovated : .rundown, size: rect.size)
        dust?.particleBirthRate = renovated ? 0 : 3
        guard animated else {
            background.texture = texture
            return
        }
        // Let the last repair's poof play first, then fade the new room in over the old one.
        let fresh = SKSpriteNode(texture: texture, size: rect.size)
        fresh.alpha = 0
        fresh.zPosition = 0.5
        addChild(fresh)
        fresh.run(.sequence([.wait(forDuration: 0.4), .fadeIn(withDuration: 0.9), .wait(forDuration: 0.1), .removeFromParent()]))
        background.run(.sequence([.wait(forDuration: 1.3), .setTexture(texture)]))
        for x in [-rect.width * 0.3, 0, rect.width * 0.3] {
            SceneEffects.sparkleBurst(at: CGPoint(x: x, y: 0), in: self, count: 24)
        }
    }

    // MARK: - Locking

    /// Shows the boards (with a level or "ready" label), or takes them off when `display` is nil.
    func setLock(_ display: LockDisplay?, animated: Bool) {
        guard display != lockDisplay else { return }
        lockDisplay = display
        if let display {
            if let overlay = lockOverlay {
                setPill(display, in: overlay, animated: animated)
            } else {
                let overlay = makeLockOverlay()
                setPill(display, in: overlay, animated: false)
                addChild(overlay)
                lockOverlay = overlay
            }
            return
        }

        guard let overlay = lockOverlay else { return }
        lockOverlay = nil
        lockIcon = nil
        lockPill = nil
        guard animated else {
            overlay.removeFromParent()
            return
        }
        for child in overlay.children {
            let fall = SKAction.group([
                .moveBy(x: CGFloat.random(in: -60...60), y: -260, duration: 0.6),
                .rotate(byAngle: CGFloat.random(in: -1...1), duration: 0.6),
                .fadeOut(withDuration: 0.6),
            ])
            fall.timingMode = .easeIn
            child.run(fall)
        }
        overlay.run(.sequence([.wait(forDuration: 0.65), .removeFromParent()]))
        SceneEffects.sparkleBurst(at: .zero, in: self, count: 40)
    }

    func shakeLock() {
        lockIcon?.run(SceneEffects.shake(amount: 0.25))
    }

    func wiggle() {
        content.run(SceneEffects.squash())
    }

    private func makeLockOverlay() -> SKNode {
        let overlay = SKNode()
        overlay.zPosition = 30

        if !room.isOutdoor {
            let shade = SKSpriteNode(color: UIColor(hex: 0x3B2A20, alpha: 0.55), size: rect.size)
            shade.name = "tap.locked.\(room.rawValue)"
            overlay.addChild(shade)
        } else {
            let hitArea = SKSpriteNode(color: .clear, size: rect.size)
            hitArea.name = "tap.locked.\(room.rawValue)"
            overlay.addChild(hitArea)
        }

        let plankWidth = rect.width * 0.95
        for (index, angle) in [CGFloat(0.16), CGFloat(-0.13)].enumerated() {
            let plank = SKSpriteNode(texture: HouseArt.plank(), size: CGSize(width: plankWidth, height: 46))
            plank.zRotation = angle
            plank.position = CGPoint(x: 0, y: index == 0 ? 34 : -36)
            plank.zPosition = 1
            overlay.addChild(plank)
        }

        let lock = SKSpriteNode(texture: HouseArt.padlock(), size: CGSize(width: 66, height: 80))
        lock.position = CGPoint(x: 0, y: 14)
        lock.zPosition = 3
        overlay.addChild(lock)
        lockIcon = lock
        let sway = SKAction.sequence([.rotate(toAngle: 0.05, duration: 1.4), .rotate(toAngle: -0.05, duration: 1.4)])
        sway.timingMode = .easeInEaseOut
        lock.run(.repeatForever(sway))

        return overlay
    }

    private func setPill(_ display: LockDisplay, in overlay: SKNode, animated: Bool) {
        lockPill?.removeFromParent()
        let label: (texture: SKTexture, size: CGSize)
        switch display {
        case .level(let level):
            label = HouseArt.pill(text: String(localized: "Niveau \(level)"), icon: "star.fill")
        case .ready:
            label = HouseArt.pill(text: String(localized: "Tryk for at åbne"), icon: "hammer.fill", background: PaletteUI.mint)
        }
        let pill = SKSpriteNode(texture: label.texture, size: label.size)
        pill.position = CGPoint(x: 0, y: -58)
        pill.zPosition = 3
        overlay.addChild(pill)
        lockPill = pill

        var pillActions: [SKAction] = []
        if animated {
            pill.setScale(0.2)
            pillActions.append(.scale(to: 1, duration: 0.25))
            SceneEffects.sparkleBurst(at: pill.position, in: overlay, count: 20)
        }
        if display == .ready {
            pillActions.append(SceneEffects.pulse(to: 1.08, duration: 0.7))
            lockIcon?.run(.repeatForever(.sequence([.wait(forDuration: 1.6), SceneEffects.shake(amount: 0.18)])), withKey: "ready")
        } else {
            lockIcon?.removeAction(forKey: "ready")
        }
        if !pillActions.isEmpty {
            pill.run(.sequence(pillActions))
        }
    }
}
