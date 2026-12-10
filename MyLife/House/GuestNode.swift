import SpriteKit

/// A guest waiting on the lawn in front of the house, with the wished-for dish in a bubble.
/// Walking in, moving up the queue and leaving are plain SKAction sequences (no closures).
@MainActor
final class GuestNode: SKNode {
    let guest: GuestID
    private(set) var wish: RecipeID
    private let figure: SKSpriteNode
    private let bubble: SKSpriteNode
    private let dish: SKLabelNode
    private(set) var isLeaving = false

    /// Where guests come from and go to (off to the right of the house).
    static let offstageX: CGFloat = 1250
    private static let walkSpeed: CGFloat = 420

    init(visit: GuestVisit) {
        guest = visit.guest
        wish = visit.wish
        let size = HouseArt.guestSize
        figure = SKSpriteNode(texture: HouseArt.guest(visit.guest), size: size)
        bubble = SKSpriteNode(texture: HouseArt.wishBubble(), size: CGSize(width: 80, height: 84))
        dish = SKLabelNode(text: visit.wish.emoji)
        super.init()

        let shadow = SKSpriteNode(texture: HouseArt.softShadow(), size: CGSize(width: size.width * 0.9, height: 18))
        shadow.position = CGPoint(x: 0, y: 2)
        shadow.zPosition = -1
        addChild(shadow)

        figure.anchorPoint = CGPoint(x: 0.5, y: 0)
        figure.name = "tap.guest.\(guest.rawValue)"
        addChild(figure)

        bubble.anchorPoint = CGPoint(x: 0.5, y: 0)
        bubble.position = CGPoint(x: 0, y: size.height + 4)
        bubble.zPosition = 2
        bubble.name = "tap.guest.\(guest.rawValue)"
        dish.fontSize = 38
        dish.verticalAlignmentMode = .center
        dish.horizontalAlignmentMode = .center
        dish.position = CGPoint(x: 0, y: 49)
        dish.zPosition = 1
        bubble.addChild(dish)
        addChild(bubble)
        bubble.run(SceneEffects.bob(distance: 5, duration: 0.9), withKey: "bob")
    }

    required init?(coder aDecoder: NSCoder) {
        fatalError("init(coder:) is not supported")
    }

    /// Places the guest without animation (launch, reset).
    func place(at point: CGPoint) {
        removeAction(forKey: "walk")
        position = point
        startIdle()
    }

    /// Walks in from the right edge of the world; the wish pops up on arrival.
    func walkIn(to point: CGPoint) {
        position = CGPoint(x: Self.offstageX, y: point.y)
        bubble.setScale(0)
        let duration = walkDuration(to: point)
        run(.sequence([walk(to: point, duration: duration)]), withKey: "walk")
        figure.position = .zero
        figure.run(.sequence([.repeat(hop(), count: max(1, Int(duration / 0.3))), idle()]), withKey: "body")
        bubble.run(.sequence([.wait(forDuration: duration), .scale(to: 1.15, duration: 0.16), .scale(to: 1, duration: 0.1)]))
    }

    /// Moves to a new spot in the queue (someone in front left).
    func move(to point: CGPoint) {
        guard !isLeaving, point != position else { return }
        let duration = walkDuration(to: point)
        run(walk(to: point, duration: duration), withKey: "walk")
        figure.position = .zero
        figure.run(.sequence([.repeat(hop(), count: max(1, Int(duration / 0.3))), idle()]), withKey: "body")
    }

    /// Served: hearts, a happy hop, then off to the right and gone.
    func leaveHappily() {
        guard !isLeaving else { return }
        isLeaving = true
        figure.name = nil
        bubble.name = nil
        removeAction(forKey: "walk")
        bubble.run(.sequence([.scale(to: 0, duration: 0.15), .removeFromParent()]))
        if let parent {
            SceneEffects.hearts(at: CGPoint(x: position.x, y: position.y + HouseArt.guestSize.height * 0.8), in: parent, count: 8)
        }
        let target = CGPoint(x: Self.offstageX, y: position.y)
        let duration = walkDuration(to: target)
        let jump = SKAction.sequence([hop(height: 26, duration: 0.36), hop(height: 26, duration: 0.36)])
        figure.position = .zero
        figure.run(.sequence([jump, .repeat(hop(), count: max(1, Int(duration / 0.3)))]), withKey: "body")
        run(.sequence([.wait(forDuration: 0.72), walk(to: target, duration: duration), .removeFromParent()]), withKey: "leave")
    }

    /// Leaves straight away without a fuss (game reset).
    func vanish() {
        isLeaving = true
        figure.name = nil
        bubble.name = nil
        run(.sequence([.fadeOut(withDuration: 0.2), .removeFromParent()]))
    }

    func tapped() {
        guard !isLeaving else { return }
        figure.run(SceneEffects.squash(), withKey: "squash")
    }

    // MARK: - Actions

    private func startIdle() {
        bubble.setScale(1)
        figure.removeAction(forKey: "body")
        figure.position = .zero
        figure.run(idle(), withKey: "body")
    }

    /// Gentle breathing while waiting.
    private func idle() -> SKAction {
        let up = SKAction.scaleY(to: 1.03, duration: 0.9)
        up.timingMode = .easeInEaseOut
        let down = SKAction.scaleY(to: 1, duration: 0.9)
        down.timingMode = .easeInEaseOut
        return .repeatForever(.sequence([up, down]))
    }

    private func hop(height: CGFloat = 8, duration: TimeInterval = 0.3) -> SKAction {
        let up = SKAction.moveBy(x: 0, y: height, duration: duration / 2)
        up.timingMode = .easeOut
        let down = SKAction.moveBy(x: 0, y: -height, duration: duration / 2)
        down.timingMode = .easeIn
        return .sequence([up, down])
    }

    private func walk(to point: CGPoint, duration: TimeInterval) -> SKAction {
        let action = SKAction.move(to: point, duration: duration)
        action.timingMode = .easeOut
        return action
    }

    private func walkDuration(to point: CGPoint) -> TimeInterval {
        TimeInterval(max(0.3, hypot(point.x - position.x, point.y - position.y) / Self.walkSpeed))
    }
}

extension HouseLayout {

    /// Where the guest at a queue position stands: on the lawn in front of the house.
    static func guestSpot(_ index: Int) -> CGPoint {
        let spots = [CGPoint(x: -60, y: -205), CGPoint(x: 220, y: -215), CGPoint(x: -330, y: -215)]
        return spots[min(max(index, 0), spots.count - 1)]
    }
}
