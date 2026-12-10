import SpriteKit
import UIKit

/// One piece of furniture (or garden feature) in a room.
///
/// - dirty: worn art, a brownish tint and grime splotches that fade with every scrub, plus a soap bubble hint.
/// - clean: worn art without the grime, plus a hammer hint (tap to repair).
/// - repaired: the renovated art, straightened up.
@MainActor
final class ObjectNode: SKNode {
    let object: HouseObjectID
    let placement: ObjectPlacement

    private let sprite: SKSpriteNode
    private let grime = SKNode()
    private var bubble: SKSpriteNode?
    private var bubbleIcon: String?
    private var stage: ObjectStage?
    private var scrubs = 0
    private var isInteractive = false
    /// The repaired stove offers cooking.
    private var showsCookHint = false

    init(object: HouseObjectID, placement: ObjectPlacement) {
        self.object = object
        self.placement = placement
        sprite = SKSpriteNode(texture: HouseArt.prop(object, condition: .rundown), size: placement.size)
        super.init()
        position = placement.position
        zPosition = placement.z

        sprite.anchorPoint = CGPoint(x: 0.5, y: placement.anchorY)
        sprite.zRotation = placement.rundownRotation
        sprite.color = HouseArt.grimeTint
        addChild(sprite)

        grime.zPosition = 1
        sprite.addChild(grime)
        addGrimeSplotches()

        // Small things get a bigger invisible hit area so they're easy to tap.
        let frame = spriteFrame
        let hit = SKSpriteNode(color: .clear, size: CGSize(width: max(frame.width, 110), height: max(frame.height, 110)))
        hit.position = CGPoint(x: frame.midX, y: frame.midY)
        hit.zPosition = 5
        hit.name = "tap.object.\(object.rawValue)"
        addChild(hit)
    }

    required init?(coder aDecoder: NSCoder) {
        fatalError("init(coder:) is not supported")
    }

    /// The object's unrotated bounds in node-local coordinates.
    private var spriteFrame: CGRect {
        let size = placement.size
        return CGRect(x: -size.width / 2, y: -size.height * placement.anchorY, width: size.width, height: size.height)
    }

    /// Where rewards start flying from: just above the object's middle.
    var rewardOffsetY: CGFloat { spriteFrame.midY + spriteFrame.height * 0.25 }

    // MARK: - State

    func apply(stage newStage: ObjectStage, scrubs newScrubs: Int, interactive: Bool, animated: Bool) {
        let previous = stage
        let previousScrubs = scrubs
        guard newStage != previous || newScrubs != previousScrubs || interactive != isInteractive else { return }
        stage = newStage
        scrubs = newScrubs
        isInteractive = interactive
        let animate = animated && previous != nil

        switch newStage {
        case .dirty:
            sprite.texture = HouseArt.prop(object, condition: .rundown)
            sprite.zRotation = placement.rundownRotation
            let remaining = 1 - CGFloat(min(newScrubs, GameBalance.scrubsToClean)) / CGFloat(GameBalance.scrubsToClean)
            if animate {
                grime.run(.fadeAlpha(to: remaining, duration: 0.2))
                sprite.run(.colorize(withColorBlendFactor: 0.35 * remaining, duration: 0.2))
                if newScrubs > previousScrubs {
                    SceneEffects.soapBubbles(at: CGPoint(x: spriteFrame.midX, y: spriteFrame.midY), in: self)
                }
            } else {
                grime.alpha = remaining
                sprite.colorBlendFactor = 0.35 * remaining
            }

        case .clean:
            sprite.texture = HouseArt.prop(object, condition: .rundown)
            sprite.zRotation = placement.rundownRotation
            if animate && previous == .dirty {
                grime.run(.fadeOut(withDuration: 0.3))
                sprite.run(.colorize(withColorBlendFactor: 0, duration: 0.3))
                let center = CGPoint(x: spriteFrame.midX, y: spriteFrame.midY)
                SceneEffects.soapBubbles(at: center, in: self, count: 16)
                SceneEffects.sparkleBurst(at: center, in: self, count: 18)
            } else {
                grime.alpha = 0
                sprite.colorBlendFactor = 0
            }

        case .repaired:
            grime.alpha = 0
            sprite.colorBlendFactor = 0
            let renovated = HouseArt.prop(object, condition: .renovated)
            if animate && previous != .repaired {
                playRepair(to: renovated)
            } else {
                sprite.texture = renovated
                sprite.zRotation = 0
            }
        }
        updateBubble(animated: animate)
    }

    func setCookHint(_ show: Bool, animated: Bool) {
        guard show != showsCookHint else { return }
        showsCookHint = show
        updateBubble(animated: animated)
    }

    /// Tap feedback; what the tap *does* is decided by the game logic.
    func tapped() {
        sprite.run(SceneEffects.squash(), withKey: "squash")
    }

    // MARK: - Effects

    private func playRepair(to texture: SKTexture) {
        let center = CGPoint(x: spriteFrame.midX, y: spriteFrame.midY)
        SceneEffects.poof(at: center, in: self, spread: max(placement.size.width, placement.size.height) * 0.45)
        sprite.removeAllActions()
        sprite.run(.sequence([
            .group([.scaleX(to: 1.12, duration: 0.09), .scaleY(to: 0.84, duration: 0.09)]),
            .group([.scale(to: 0.55, duration: 0.14), .fadeAlpha(to: 0.15, duration: 0.14)]),
            .setTexture(texture),
            .rotate(toAngle: 0, duration: 0),
            .group([.scale(to: 1.12, duration: 0.16), .fadeIn(withDuration: 0.12)]),
            .scale(to: 1, duration: 0.12),
        ]))
        SceneEffects.sparkleBurst(at: center, in: self, count: 32)
    }

    private func addGrimeSplotches() {
        let frame = spriteFrame
        let seed = object.rawValue.unicodeScalars.reduce(UInt64(5)) { $0 &* 33 &+ UInt64($1.value) }
        var rng = SeededRandom(seed: seed)
        let count = min(7, max(3, Int(frame.width * frame.height / 5000)))
        for _ in 0..<count {
            let width = rng.value(34...62)
            let splotch = SKSpriteNode(texture: HouseArt.grimeSplotch(), size: CGSize(width: width, height: width * 0.62))
            splotch.position = CGPoint(
                x: rng.value((frame.minX + frame.width * 0.15)...(frame.maxX - frame.width * 0.15)),
                y: rng.value((frame.minY + frame.height * 0.15)...(frame.maxY - frame.height * 0.15))
            )
            splotch.zRotation = rng.value(-0.6...0.6)
            splotch.alpha = 0.85
            grime.addChild(splotch)
        }
    }

    // MARK: - Hint bubble

    private func updateBubble(animated: Bool) {
        let icon: String?
        switch stage {
        case .dirty?: icon = isInteractive ? "bubbles.and.sparkles.fill" : nil
        case .clean?: icon = isInteractive ? "hammer.fill" : nil
        case .repaired?: icon = isInteractive && showsCookHint ? "frying.pan.fill" : nil
        case nil: icon = nil
        }
        guard icon != bubbleIcon else { return }
        bubbleIcon = icon

        if let old = bubble {
            bubble = nil
            if animated {
                old.run(.sequence([.scale(to: 0.01, duration: 0.15), .removeFromParent()]))
            } else {
                old.removeFromParent()
            }
        }
        guard let icon else { return }

        let tint: UIColor
        switch stage {
        case .dirty?: tint = PaletteUI.skyDeep
        case .repaired?: tint = PaletteUI.goldDeep
        case .clean?, nil: tint = PaletteUI.coral
        }
        let node = SKSpriteNode(texture: HouseArt.actionBubble(icon: icon, tint: tint), size: CGSize(width: 76, height: 84))
        let frame = spriteFrame
        node.position = placement.bubble ?? CGPoint(x: frame.midX, y: frame.midY + frame.height * 0.15)
        node.zPosition = 40
        node.name = "tap.object.\(object.rawValue)"
        node.run(SceneEffects.bob(distance: 8, duration: 0.8))
        if animated {
            node.setScale(0.01)
            node.run(.sequence([.wait(forDuration: 0.3), .scale(to: 1, duration: 0.22)]))
        }
        addChild(node)
        bubble = node
    }
}
