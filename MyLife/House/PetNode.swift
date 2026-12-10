import SpriteKit
import UIKit

/// The line a pet walks on inside a room (room-local coordinates).
struct PetWalkway: Sendable {
    let y: CGFloat
    let minX: CGFloat
    let maxX: CGFloat
}

/// How each kind of pet likes to move. Pure presentation; nothing here affects the economy.
private struct PetTraits {
    /// Walking speed in world units per second.
    let speed: CGFloat
    /// How high each step bounces (rabbits hop).
    let hop: CGFloat
    /// Steps per second.
    let stepRate: CGFloat
    /// Chance to take a nap when deciding what to do next.
    let sleepiness: Double
    /// Chance to wander to another room.
    let wanderlust: Double

    static func of(_ kind: PetKind) -> PetTraits {
        switch kind {
        case .cat: PetTraits(speed: 70, hop: 3, stepRate: 4.5, sleepiness: 0.3, wanderlust: 0.15)
        case .dog: PetTraits(speed: 100, hop: 5, stepRate: 5.5, sleepiness: 0.1, wanderlust: 0.25)
        case .rabbit: PetTraits(speed: 85, hop: 16, stepRate: 2.6, sleepiness: 0.12, wanderlust: 0.18)
        case .guineaPig: PetTraits(speed: 45, hop: 2, stepRate: 7, sleepiness: 0.2, wanderlust: 0.1)
        }
    }
}

/// A pet roaming the house. The scene calls `step(_:canChangeRoom:)` every frame.
@MainActor
final class PetNode: SKNode {
    let kind: PetKind
    private(set) var room: RoomID = .livingRoom
    /// Set when the pet has walked out of its room; the scene then moves it to another one.
    private(set) var wantsNewRoom = false

    private enum State {
        case idle(TimeInterval)
        case walking(target: CGFloat)
        case sleeping(TimeInterval)
        case leaving(target: CGFloat)
        case gone(TimeInterval)
        case happy(TimeInterval)
    }

    private let traits: PetTraits
    private let body = SKNode()
    private let sprite: SKSpriteNode
    private var state: State = .idle(1)
    private var walkway = PetWalkway(y: 0, minX: -150, maxX: 150)
    private var walkPhase: CGFloat = 0
    private var nextZ: TimeInterval = 0

    init(kind: PetKind) {
        self.kind = kind
        traits = PetTraits.of(kind)
        sprite = SKSpriteNode(texture: HouseArt.pet(kind, sleeping: false), size: kind.size)
        super.init()

        let shadow = SKSpriteNode(texture: HouseArt.softShadow(), size: CGSize(width: kind.size.width * 0.8, height: 16))
        shadow.position = CGPoint(x: 0, y: 2)
        shadow.zPosition = -1
        addChild(shadow)

        sprite.anchorPoint = CGPoint(x: 0.5, y: 0)
        body.addChild(sprite)
        addChild(body)

        let hit = SKSpriteNode(color: .clear, size: CGSize(width: max(kind.size.width, 110), height: max(kind.size.height, 100)))
        hit.position = CGPoint(x: 0, y: kind.size.height / 2)
        hit.zPosition = 5
        hit.name = "tap.pet.\(kind.rawValue)"
        addChild(hit)
    }

    required init?(coder aDecoder: NSCoder) {
        fatalError("init(coder:) is not supported")
    }

    // MARK: - Moving between rooms

    /// Puts the pet in a room: somewhere on the walkway, or at an edge it then walks in from.
    func enter(room: RoomID, walkway: PetWalkway, fromEdge: Bool) {
        self.room = room
        self.walkway = walkway
        wantsNewRoom = false
        body.removeAllActions()
        body.position = .zero
        sprite.texture = HouseArt.pet(kind, sleeping: false)

        if fromEdge {
            let fromLeft = Bool.random()
            position = CGPoint(x: fromLeft ? walkway.minX : walkway.maxX, y: walkway.y)
            alpha = 0
            run(.fadeIn(withDuration: 0.4))
            state = .walking(target: CGFloat.random(in: walkway.minX...walkway.maxX))
        } else {
            alpha = 1
            position = CGPoint(x: CGFloat.random(in: walkway.minX...walkway.maxX), y: walkway.y)
            state = .idle(TimeInterval.random(in: 0.5...3))
        }
        face(right: Bool.random())
    }

    /// Pop-in for a pet that just moved in.
    func arrive() {
        setScale(0.01)
        run(.sequence([.scale(to: 1.2, duration: 0.25), .scale(to: 1, duration: 0.12)]))
        SceneEffects.sparkleBurst(at: CGPoint(x: 0, y: kind.size.height / 2), in: self, count: 30)
        SceneEffects.hearts(at: CGPoint(x: 0, y: kind.size.height), in: self)
        state = .happy(1.2)
    }

    // MARK: - Petting

    func petted() {
        if case .sleeping = state {
            sprite.texture = HouseArt.pet(kind, sleeping: false)
        }
        if case .leaving = state { return }
        if case .gone = state { return }
        state = .happy(1.4)
        body.removeAllActions()
        body.position = .zero
        let up = SKAction.moveBy(x: 0, y: 26, duration: 0.14)
        up.timingMode = .easeOut
        let down = SKAction.moveBy(x: 0, y: -26, duration: 0.16)
        down.timingMode = .easeIn
        body.run(.sequence([up, down, SceneEffects.squash()]))
        SceneEffects.hearts(at: CGPoint(x: 0, y: kind.size.height + 10), in: self)
    }

    // MARK: - Behaviour

    func step(_ dt: TimeInterval, canChangeRoom: Bool) {
        switch state {
        case .idle(let remaining):
            let left = remaining - dt
            if left <= 0 {
                decide(canChangeRoom: canChangeRoom)
            } else {
                state = .idle(left)
            }

        case .walking(let target):
            if walk(toward: target, dt: dt) {
                state = .idle(TimeInterval.random(in: 1.2...4))
            }

        case .leaving(let target):
            if walk(toward: target, dt: dt) {
                run(.fadeOut(withDuration: 0.35))
                state = .gone(0.4)
            }

        case .gone(let remaining):
            let left = remaining - dt
            if left <= 0 {
                wantsNewRoom = true
                state = .gone(.infinity)
            } else {
                state = .gone(left)
            }

        case .sleeping(let remaining):
            let left = remaining - dt
            nextZ -= dt
            if nextZ <= 0 {
                nextZ = 1.3
                let headX: CGFloat = sprite.xScale > 0 ? kind.size.width * 0.3 : -kind.size.width * 0.3
                SceneEffects.sleepyZ(at: CGPoint(x: headX, y: kind.size.height * 0.8), in: self)
            }
            if left <= 0 {
                sprite.texture = HouseArt.pet(kind, sleeping: false)
                state = .idle(1)
            } else {
                state = .sleeping(left)
            }

        case .happy(let remaining):
            let left = remaining - dt
            state = left <= 0 ? .idle(0.5) : .happy(left)
        }
    }

    private func decide(canChangeRoom: Bool) {
        let roll = Double.random(in: 0..<1)
        if roll < traits.sleepiness {
            sprite.texture = HouseArt.pet(kind, sleeping: true)
            nextZ = 0.6
            state = .sleeping(TimeInterval.random(in: 7...15))
        } else if canChangeRoom && roll < traits.sleepiness + traits.wanderlust {
            let exitLeft = position.x < (walkway.minX + walkway.maxX) / 2
            state = .leaving(target: exitLeft ? walkway.minX : walkway.maxX)
        } else {
            var target = CGFloat.random(in: walkway.minX...walkway.maxX)
            if abs(target - position.x) < 40 {
                target = position.x < (walkway.minX + walkway.maxX) / 2 ? walkway.maxX : walkway.minX
            }
            state = .walking(target: target)
        }
    }

    /// Moves toward `target` with a bouncy gait. Returns true on arrival.
    private func walk(toward target: CGFloat, dt: TimeInterval) -> Bool {
        let distance = target - position.x
        let stepLength = traits.speed * CGFloat(dt)
        face(right: distance > 0)
        if abs(distance) <= stepLength {
            position.x = target
            body.position.y = 0
            body.zRotation = 0
            walkPhase = 0
            return true
        }
        position.x += distance > 0 ? stepLength : -stepLength
        walkPhase += CGFloat(dt) * traits.stepRate * .pi
        body.position.y = abs(sin(walkPhase)) * traits.hop
        body.zRotation = sin(walkPhase * 2) * 0.03
        return false
    }

    /// The art faces right; flip it to face left.
    private func face(right: Bool) {
        sprite.xScale = right ? 1 : -1
    }
}
