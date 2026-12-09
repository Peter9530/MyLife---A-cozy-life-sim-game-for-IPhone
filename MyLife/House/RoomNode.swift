import SpriteKit
import UIKit

/// One room (or the garden) in the house scene: interior art, props, name sign and lock overlay.
@MainActor
final class RoomNode: SKNode {
    let room: RoomID
    let rect: CGRect

    private let content = SKNode()
    private var lockOverlay: SKNode?
    private var lockIcon: SKNode?
    private(set) var isLocked = false

    init(room: RoomID, rect: CGRect) {
        self.room = room
        self.rect = rect
        super.init()
        position = CGPoint(x: rect.midX, y: rect.midY)

        let background: SKSpriteNode
        if room.isOutdoor {
            background = SKSpriteNode(texture: HouseArt.garden(condition: .rundown))
        } else {
            background = SKSpriteNode(texture: HouseArt.roomInterior(room, condition: .rundown, size: rect.size))
        }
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
        }
    }

    required init?(coder aDecoder: NSCoder) {
        fatalError("init(coder:) is not supported")
    }

    /// Props live in room-local coordinates: (0, 0) is the room's center, the floor line is at `floorY`.
    var floorY: CGFloat { -rect.height / 2 + rect.height * 0.27 }

    func addProp(_ node: SKNode) {
        content.addChild(node)
    }

    // MARK: - Locking

    func setLocked(_ locked: Bool, level: Int, animated: Bool) {
        if locked {
            guard lockOverlay == nil else { return }
            let overlay = makeLockOverlay(level: level)
            addChild(overlay)
            lockOverlay = overlay
            isLocked = true
        } else {
            guard let overlay = lockOverlay else { return }
            lockOverlay = nil
            lockIcon = nil
            isLocked = false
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
    }

    func shakeLock() {
        lockIcon?.run(SceneEffects.shake(amount: 0.25))
    }

    func wiggle() {
        content.run(SceneEffects.squash())
    }

    private func makeLockOverlay(level: Int) -> SKNode {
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

        let label = HouseArt.pill(text: String(localized: "Niveau \(level)"), icon: "star.fill")
        let pill = SKSpriteNode(texture: label.texture, size: label.size)
        pill.position = CGPoint(x: 0, y: -58)
        pill.zPosition = 3
        overlay.addChild(pill)

        return overlay
    }
}
