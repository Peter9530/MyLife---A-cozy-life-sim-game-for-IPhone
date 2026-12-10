import SpriteKit
import UIKit

/// What the house scene reports back to the game logic.
enum HouseSceneEvent: Sendable {
    /// Screen points are in window coordinates, so SwiftUI can fly coins from there.
    case tappedWelcomeGift(screenPoint: CGPoint)
    case tappedObject(HouseObjectID, screenPoint: CGPoint)
    case tappedRoom(RoomID)
    case tappedLockedRoom(RoomID, screenPoint: CGPoint)
    case tappedPet(PetKind)
    case tappedGuest(GuestID)
}

/// How a room looks from the outside.
enum RoomVisualState: Equatable, Sendable {
    /// Boarded up; shows the level it opens at.
    case locked(level: Int)
    /// Boarded up, but the player can open it now.
    case unlockable(cost: Int)
    case open(renovated: Bool)
}

/// The part of the game state the house scene needs to draw itself.
struct HouseSnapshot: Equatable, Sendable {
    var rooms: [RoomID: RoomVisualState]
    var objects: [HouseObjectID: ObjectStage]
    var scrubs: [HouseObjectID: Int]
    var showsWelcomeGift: Bool
    var pets: [PetKind]
    var decor: Set<DecorID>
    /// The repaired stove shows a "cook here" bubble.
    var kitchenIsOpen: Bool
    /// Guests waiting on the lawn, in queue order.
    var guests: [GuestVisit]
}

/// The player's house: a dollhouse cut-away on a grassy hill, with pan, pinch-zoom and taps.
@MainActor
final class HouseScene: SKScene {
    var onEvent: ((HouseSceneEvent) -> Void)?

    private let cameraNode = SKCameraNode()
    private let world = SKNode()
    private var skyNode: SKSpriteNode?
    private var sunNode: SKSpriteNode?
    private var clouds: [SKSpriteNode] = []
    private var roomNodes: [RoomID: RoomNode] = [:]
    private var objectNodes: [HouseObjectID: ObjectNode] = [:]
    private var petNodes: [PetKind: PetNode] = [:]
    private var decorNodes: [DecorID: SKSpriteNode] = [:]
    private var guestNodes: [GuestID: GuestNode] = [:]
    /// Rooms the pets may wander in, in house order.
    private var openRooms: [RoomID] = []
    private var giftNode: SKNode?
    private var snapshot: HouseSnapshot?
    private var isBuilt = false

    // Chimney smoke timer.
    private var chimneyTop: CGPoint = .zero
    private var nextSmokeTime: TimeInterval = 0

    // Camera interaction.
    private var panTouch: UITouch?
    private var touchStartLocation: CGPoint = .zero
    private var isPanning = false
    private var panVelocity = CGVector.zero
    private var lastPanTimestamp: TimeInterval = 0
    private var lastUpdateTime: TimeInterval = 0
    private var pinchStartScale: CGFloat = 1
    private var pinchRecognizer: UIPinchGestureRecognizer?
    private var hasPlacedCamera = false

    override init(size: CGSize) {
        super.init(size: size)
        scaleMode = .resizeFill
        anchorPoint = CGPoint(x: 0.5, y: 0.5)
        backgroundColor = PaletteUI.sky
    }

    required init?(coder aDecoder: NSCoder) {
        fatalError("init(coder:) is not supported")
    }

    // MARK: - Lifecycle

    override func didMove(to view: SKView) {
        super.didMove(to: view)
        buildIfNeeded()
        view.isMultipleTouchEnabled = true
        if pinchRecognizer == nil {
            let pinch = UIPinchGestureRecognizer(target: self, action: #selector(handlePinch(_:)))
            view.addGestureRecognizer(pinch)
            pinchRecognizer = pinch
        }
        layoutForCurrentSize()
    }

    override func willMove(from view: SKView) {
        super.willMove(from: view)
        if let pinchRecognizer {
            view.removeGestureRecognizer(pinchRecognizer)
        }
        pinchRecognizer = nil
    }

    override func didChangeSize(_ oldSize: CGSize) {
        super.didChangeSize(oldSize)
        guard isBuilt else { return }
        layoutForCurrentSize()
    }

    /// Updates the scene to match the game state.
    func apply(_ newSnapshot: HouseSnapshot) {
        let hadSnapshot = snapshot != nil
        snapshot = newSnapshot
        guard isBuilt else { return }
        applySnapshot(newSnapshot, animated: hadSnapshot)
    }

    // MARK: - Building the world

    private func buildIfNeeded() {
        guard !isBuilt else { return }
        isBuilt = true
        addChild(cameraNode)
        camera = cameraNode
        addChild(world)
        buildSky()
        buildGround()
        buildHouse()
        buildGarden()
        buildTrees()
        if let snapshot {
            applySnapshot(snapshot, animated: false)
        }
    }

    private func buildSky() {
        let sky = SKSpriteNode(texture: HouseArt.sky())
        sky.zPosition = -100
        cameraNode.addChild(sky)
        skyNode = sky

        let sun = SKSpriteNode(texture: HouseArt.sunGlow())
        sun.size = CGSize(width: 200, height: 200)
        sun.zPosition = -95
        sun.run(SceneEffects.pulse(to: 1.07, duration: 3))
        cameraNode.addChild(sun)
        sunNode = sun

        for index in 0..<4 {
            let cloud = SKSpriteNode(texture: HouseArt.cloud())
            let scale = 0.55 + CGFloat(index % 3) * 0.2
            cloud.size = CGSize(width: 180 * scale, height: 90 * scale)
            cloud.alpha = 0.95
            cloud.zPosition = -90
            cameraNode.addChild(cloud)
            clouds.append(cloud)
        }
    }

    private func buildGround() {
        let hillSize = CGSize(width: 2900, height: 560)
        let hill = SKSpriteNode(texture: HouseArt.hill(size: hillSize))
        hill.size = hillSize
        hill.anchorPoint = CGPoint(x: 0.5, y: 1)
        hill.position = CGPoint(x: 0, y: 10)
        hill.zPosition = -50
        world.addChild(hill)

        // Solid soil below the hill so zooming out never shows sky underneath.
        let soil = SKSpriteNode(color: HouseArt.soilColor, size: CGSize(width: 6000, height: 3000))
        soil.anchorPoint = CGPoint(x: 0.5, y: 1)
        soil.position = CGPoint(x: 0, y: 10 - hillSize.height + 2)
        soil.zPosition = -51
        world.addChild(soil)
    }

    private func buildHouse() {
        let body = HouseLayout.bodyRect

        let chimney = SKSpriteNode(texture: HouseArt.chimney(), size: CGSize(width: 90, height: 170))
        chimney.anchorPoint = CGPoint(x: 0.5, y: 0)
        chimney.position = CGPoint(x: body.midX + 260, y: body.maxY + 40)
        chimney.zPosition = -2
        world.addChild(chimney)
        chimneyTop = CGPoint(x: chimney.position.x, y: chimney.position.y + 170)

        let shell = SKSpriteNode(texture: HouseArt.houseShell(), size: body.size)
        shell.anchorPoint = .zero
        shell.position = body.origin
        shell.zPosition = 0
        world.addChild(shell)

        let roof = SKSpriteNode(texture: HouseArt.roof(), size: HouseLayout.roofSize)
        roof.anchorPoint = CGPoint(x: 0.5, y: 0)
        roof.position = CGPoint(x: body.midX, y: body.maxY - 20)
        roof.zPosition = 3
        world.addChild(roof)

        let foundationWidth = body.width + 40
        let foundation = SKSpriteNode(texture: HouseArt.foundation(width: foundationWidth), size: CGSize(width: foundationWidth, height: 40))
        foundation.anchorPoint = CGPoint(x: 0.5, y: 1)
        foundation.position = CGPoint(x: body.midX, y: 8)
        foundation.zPosition = 4
        world.addChild(foundation)

        for room in HouseLayout.indoorRooms {
            let node = RoomNode(room: room, rect: HouseLayout.rect(for: room))
            node.zPosition = 5
            world.addChild(node)
            roomNodes[room] = node
            addObjects(to: node)
        }
    }

    private func buildGarden() {
        let node = RoomNode(room: .garden, rect: HouseLayout.rect(for: .garden))
        node.zPosition = 5
        world.addChild(node)
        roomNodes[.garden] = node
        addObjects(to: node)
    }

    /// The furniture (or garden features) the player cleans and repairs.
    private func addObjects(to roomNode: RoomNode) {
        for object in HouseObjectID.objects(in: roomNode.room) {
            let node = ObjectNode(object: object, placement: HouseLayout.placement(for: object))
            roomNode.addProp(node)
            objectNodes[object] = node
        }
    }

    private func buildTrees() {
        let trees: [(x: CGFloat, scale: CGFloat, z: CGFloat)] = [(650, 1.0, -10), (880, 0.82, -12), (-1200, 0.9, -10)]
        for tree in trees {
            let node = SKSpriteNode(texture: HouseArt.tree(), size: CGSize(width: 260 * tree.scale, height: 340 * tree.scale))
            node.anchorPoint = CGPoint(x: 0.5, y: 0.02)
            node.position = CGPoint(x: tree.x, y: 0)
            node.zPosition = tree.z
            let sway = SKAction.sequence([.rotate(toAngle: 0.025, duration: 2.6), .rotate(toAngle: -0.025, duration: 2.6)])
            sway.timingMode = .easeInEaseOut
            node.run(.repeatForever(sway))
            world.addChild(node)
        }
    }

    // MARK: - State

    private func applySnapshot(_ snapshot: HouseSnapshot, animated: Bool) {
        for (room, node) in roomNodes {
            switch snapshot.rooms[room] ?? .locked(level: room.unlockLevel) {
            case .locked(let level):
                node.setRenovated(false, animated: false)
                node.setLock(.level(level), animated: animated)
            case .unlockable:
                node.setRenovated(false, animated: false)
                node.setLock(.ready, animated: animated)
            case .open(let renovated):
                node.setLock(nil, animated: animated)
                node.setRenovated(renovated, animated: animated)
            }
        }
        for (object, node) in objectNodes {
            let isOpen: Bool
            if case .open? = snapshot.rooms[object.room] { isOpen = true } else { isOpen = false }
            node.apply(stage: snapshot.objects[object] ?? .dirty,
                       scrubs: snapshot.scrubs[object] ?? 0,
                       interactive: isOpen,
                       animated: animated)
        }
        if snapshot.showsWelcomeGift {
            addWelcomeGift()
        } else {
            removeWelcomeGift(animated: animated)
        }
        objectNodes[.stove]?.setCookHint(snapshot.kitchenIsOpen, animated: animated)
        applyDecor(snapshot, animated: animated)
        applyPets(snapshot, animated: animated)
        applyGuests(snapshot, animated: animated)
    }

    // MARK: - Guests

    private func applyGuests(_ snapshot: HouseSnapshot, animated: Bool) {
        let waiting = Set(snapshot.guests.map(\.guest))
        for (guest, node) in guestNodes where !waiting.contains(guest) || node.wish != snapshot.guests.first(where: { $0.guest == guest })?.wish {
            // Gone from the queue: served (happy exit) or the game was reset.
            if animated && snapshot.kitchenIsOpen {
                node.leaveHappily()
            } else {
                node.vanish()
            }
            guestNodes[guest] = nil
        }
        for (index, visit) in snapshot.guests.enumerated() {
            let spot = HouseLayout.guestSpot(index)
            if let node = guestNodes[visit.guest] {
                if animated {
                    node.move(to: spot)
                } else {
                    node.place(at: spot)
                }
                node.zPosition = Self.guestZ(for: spot)
                continue
            }
            let node = GuestNode(visit: visit)
            node.zPosition = Self.guestZ(for: spot)
            world.addChild(node)
            guestNodes[visit.guest] = node
            if animated {
                node.walkIn(to: spot)
            } else {
                node.place(at: spot)
            }
        }
    }

    /// Guests lower on the lawn stand in front of those further back.
    private static func guestZ(for spot: CGPoint) -> CGFloat {
        20 - spot.y / 100
    }

    // MARK: - Decorations

    private func applyDecor(_ snapshot: HouseSnapshot, animated: Bool) {
        for (decor, node) in decorNodes where !snapshot.decor.contains(decor) {
            node.removeFromParent()
            decorNodes[decor] = nil
        }
        for decor in DecorID.allCases where snapshot.decor.contains(decor) && decorNodes[decor] == nil {
            guard let roomNode = roomNodes[decor.room] else { continue }
            let placement = HouseLayout.placement(for: decor)
            let node = SKSpriteNode(texture: HouseArt.decor(decor), size: placement.size)
            node.anchorPoint = CGPoint(x: 0.5, y: placement.anchorY)
            node.position = placement.position
            node.zPosition = placement.z
            roomNode.addProp(node)
            decorNodes[decor] = node
            if animated {
                node.setScale(0.01)
                node.run(.sequence([.scale(to: 1.2, duration: 0.22), .scale(to: 1, duration: 0.12)]))
                let center = CGPoint(x: placement.position.x, y: placement.position.y + placement.size.height * (0.5 - placement.anchorY))
                SceneEffects.sparkleBurst(at: center, in: roomNode, count: 30)
            }
        }
    }

    // MARK: - Pets

    private func applyPets(_ snapshot: HouseSnapshot, animated: Bool) {
        openRooms = RoomID.allCases.filter { room in
            if case .open? = snapshot.rooms[room] { return true }
            return false
        }
        for (kind, node) in petNodes where !snapshot.pets.contains(kind) {
            node.removeFromParent()
            petNodes[kind] = nil
        }
        for kind in snapshot.pets where petNodes[kind] == nil {
            let node = PetNode(kind: kind)
            petNodes[kind] = node
            // Newcomers show up in the living room; on launch everyone is spread over the open rooms.
            let room = animated ? RoomID.livingRoom : (openRooms.randomElement() ?? .livingRoom)
            place(node, in: room)
            if animated { node.arrive() }
        }
        for node in petNodes.values where !openRooms.contains(node.room) {
            place(node, in: openRooms.first ?? .livingRoom)
        }
    }

    private func place(_ pet: PetNode, in room: RoomID, fromEdge: Bool = false) {
        guard let roomNode = roomNodes[room] else { return }
        pet.removeFromParent()
        roomNode.addPet(pet)
        pet.enter(room: room, walkway: roomNode.petWalkway, fromEdge: fromEdge)
    }

    /// A pet walked out of its room: it comes in at the edge of another open room.
    private func relocate(_ pet: PetNode) {
        let others = openRooms.filter { $0 != pet.room }
        place(pet, in: others.randomElement() ?? pet.room, fromEdge: true)
    }

    private func addWelcomeGift() {
        guard giftNode == nil, let living = roomNodes[.livingRoom] else { return }
        let gift = SKNode()
        gift.position = CGPoint(x: 140, y: living.floorY - 40)
        gift.zPosition = 10

        let glow = SKSpriteNode(texture: HouseArt.glow(), size: CGSize(width: 220, height: 220))
        glow.position = CGPoint(x: 0, y: 52)
        glow.alpha = 0.7
        glow.zPosition = -1
        glow.run(SceneEffects.pulse(to: 1.15, duration: 1.1))
        gift.addChild(glow)

        let shadow = SKSpriteNode(texture: HouseArt.softShadow(), size: CGSize(width: 90, height: 24))
        shadow.position = CGPoint(x: 0, y: 2)
        gift.addChild(shadow)

        let box = SKSpriteNode(texture: HouseArt.giftBox(), size: CGSize(width: 100, height: 104))
        box.anchorPoint = CGPoint(x: 0.5, y: 0)
        box.name = "tap.gift"
        box.zPosition = 1
        box.run(SceneEffects.bob(distance: 10, duration: 0.6))
        let wiggle = SKAction.sequence([.wait(forDuration: 2.4), SceneEffects.shake(amount: 0.1), SceneEffects.shake(amount: 0.08)])
        box.run(.repeatForever(wiggle), withKey: "wiggle")
        gift.addChild(box)

        living.addProp(gift)
        giftNode = gift
    }

    private func removeWelcomeGift(animated: Bool) {
        guard let gift = giftNode else { return }
        giftNode = nil
        guard animated, let parent = gift.parent else {
            gift.removeFromParent()
            return
        }
        SceneEffects.sparkleBurst(at: CGPoint(x: gift.position.x, y: gift.position.y + 50), in: parent, count: 36)
        gift.run(.sequence([
            .scale(to: 1.3, duration: 0.1),
            .group([.scale(to: 0.01, duration: 0.18), .fadeOut(withDuration: 0.18)]),
            .removeFromParent(),
        ]))
    }

    // MARK: - Frame update

    override func update(_ currentTime: TimeInterval) {
        let dt = lastUpdateTime == 0 ? 1.0 / 60.0 : min(currentTime - lastUpdateTime, 1.0 / 20.0)
        lastUpdateTime = currentTime
        let step = CGFloat(dt)

        // Pan inertia.
        if panTouch == nil, hypot(panVelocity.dx, panVelocity.dy) > 8 {
            cameraNode.position.x += panVelocity.dx * step
            cameraNode.position.y += panVelocity.dy * step
            let friction = CGFloat(pow(0.02, dt))
            panVelocity.dx *= friction
            panVelocity.dy *= friction
            clampCamera()
        }

        // Drifting clouds (in camera space).
        for (index, cloud) in clouds.enumerated() {
            cloud.position.x -= step * (7 + CGFloat(index) * 3)
            if cloud.position.x < -size.width / 2 - cloud.size.width {
                cloud.position.x = size.width / 2 + cloud.size.width
            }
        }

        // Chimney smoke.
        if isBuilt, currentTime >= nextSmokeTime {
            SceneEffects.smokePuff(from: chimneyTop, in: world)
            nextSmokeTime = currentTime + Double.random(in: 1.0...1.7)
        }

        // Wandering pets.
        let canChangeRoom = openRooms.count > 1
        for pet in petNodes.values {
            pet.step(dt, canChangeRoom: canChangeRoom)
            if pet.wantsNewRoom {
                relocate(pet)
            }
        }
    }

    // MARK: - Camera

    private var fittedScale: CGFloat { (HouseLayout.bodySize.width + 180) / max(size.width, 1) }
    private var minScale: CGFloat { (HouseLayout.roomSize.width + 40) / max(size.width, 1) }
    private var maxScale: CGFloat { max(fittedScale * 1.6, minScale) }

    private func layoutForCurrentSize() {
        guard size.width > 0, size.height > 0 else { return }
        skyNode?.size = size
        sunNode?.position = CGPoint(x: -size.width * 0.28, y: size.height * 0.33)
        if !hasPlacedCamera {
            hasPlacedCamera = true
            for (index, cloud) in clouds.enumerated() {
                let x = -size.width / 2 + size.width * (CGFloat(index) + 0.5) / CGFloat(max(clouds.count, 1))
                cloud.position = CGPoint(x: x, y: size.height * (0.14 + 0.07 * CGFloat(index % 3)))
            }
            cameraNode.position = HouseLayout.focusPoint
            cameraNode.setScale(fittedScale)
        } else {
            cameraNode.setScale(min(max(cameraNode.xScale, minScale), maxScale))
        }
        clampCamera()
    }

    private func clampCamera() {
        let bounds = HouseLayout.worldBounds
        let scale = cameraNode.xScale
        let halfWidth = size.width * scale / 2
        let halfHeight = size.height * scale / 2
        var position = cameraNode.position
        if halfWidth * 2 >= bounds.width {
            position.x = bounds.midX
        } else {
            position.x = min(max(position.x, bounds.minX + halfWidth), bounds.maxX - halfWidth)
        }
        if halfHeight * 2 >= bounds.height {
            position.y = bounds.midY
        } else {
            position.y = min(max(position.y, bounds.minY + halfHeight), bounds.maxY - halfHeight)
        }
        cameraNode.position = position
    }

    @objc private func handlePinch(_ recognizer: UIPinchGestureRecognizer) {
        guard let view else { return }
        switch recognizer.state {
        case .began:
            pinchStartScale = cameraNode.xScale
            panVelocity = .zero
        case .changed:
            let anchorInView = recognizer.location(in: view)
            let before = convertPoint(fromView: anchorInView)
            let target = pinchStartScale / max(recognizer.scale, 0.01)
            cameraNode.setScale(min(max(target, minScale), maxScale))
            let after = convertPoint(fromView: anchorInView)
            cameraNode.position.x += before.x - after.x
            cameraNode.position.y += before.y - after.y
            clampCamera()
        default:
            break
        }
    }

    // MARK: - Touches

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard panTouch == nil, let touch = touches.first, let view else { return }
        panTouch = touch
        touchStartLocation = touch.location(in: view)
        isPanning = false
        panVelocity = .zero
        lastPanTimestamp = touch.timestamp
    }

    override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let touch = panTouch, touches.contains(touch), let view else { return }
        let current = touch.location(in: view)
        let previous = touch.previousLocation(in: view)
        if !isPanning, hypot(current.x - touchStartLocation.x, current.y - touchStartLocation.y) > 10 {
            isPanning = true
        }
        guard isPanning else { return }
        let scale = cameraNode.xScale
        let dx = -(current.x - previous.x) * scale
        let dy = (current.y - previous.y) * scale
        cameraNode.position.x += dx
        cameraNode.position.y += dy
        let elapsed = max(touch.timestamp - lastPanTimestamp, 1.0 / 120.0)
        panVelocity = CGVector(dx: dx / CGFloat(elapsed), dy: dy / CGFloat(elapsed))
        lastPanTimestamp = touch.timestamp
        clampCamera()
    }

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let touch = panTouch, touches.contains(touch) else { return }
        panTouch = nil
        if isPanning {
            // A finger that stopped before lifting shouldn't fling the camera.
            if touch.timestamp - lastPanTimestamp > 0.08 { panVelocity = .zero }
        } else {
            handleTap(at: touch.location(in: self))
        }
        isPanning = false
    }

    override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) {
        panTouch = nil
        isPanning = false
        panVelocity = .zero
    }

    private func handleTap(at point: CGPoint) {
        var tappedGift = false
        var lockedRoom: RoomID?
        var room: RoomID?
        var object: ObjectNode?
        var pet: PetNode?
        var guest: GuestNode?
        for node in nodes(at: point) {
            guard let name = node.name else { continue }
            if name == "tap.gift" {
                tappedGift = true
            } else if name.hasPrefix("tap.guest.") {
                if let id = GuestID(rawValue: String(name.dropFirst("tap.guest.".count))) {
                    guest = guestNodes[id]
                }
            } else if name.hasPrefix("tap.pet.") {
                if let kind = PetKind(rawValue: String(name.dropFirst("tap.pet.".count))) {
                    pet = petNodes[kind]
                }
            } else if name.hasPrefix("tap.locked.") {
                lockedRoom = RoomID(rawValue: String(name.dropFirst("tap.locked.".count)))
            } else if name.hasPrefix("tap.object.") {
                guard let id = HouseObjectID(rawValue: String(name.dropFirst("tap.object.".count))),
                      let candidate = objectNodes[id] else { continue }
                // Overlapping objects (rug under the sofa): the one in front wins.
                if let current = object, current.zPosition >= candidate.zPosition { continue }
                object = candidate
            } else if name.hasPrefix("tap.room.") {
                room = RoomID(rawValue: String(name.dropFirst("tap.room.".count)))
            }
        }

        if tappedGift, let giftNode {
            giftNode.run(SceneEffects.squash())
            onEvent?(.tappedWelcomeGift(screenPoint: screenPoint(of: giftNode, offsetY: 50)))
        } else if let guest {
            guest.tapped()
            onEvent?(.tappedGuest(guest.guest))
        } else if let pet {
            pet.petted()
            onEvent?(.tappedPet(pet.kind))
        } else if let lockedRoom, let roomNode = roomNodes[lockedRoom] {
            roomNode.shakeLock()
            onEvent?(.tappedLockedRoom(lockedRoom, screenPoint: screenPoint(of: roomNode)))
        } else if let object {
            object.tapped()
            onEvent?(.tappedObject(object.object, screenPoint: screenPoint(of: object, offsetY: object.rewardOffsetY)))
        } else if let room {
            roomNodes[room]?.wiggle()
            onEvent?(.tappedRoom(room))
        }
    }

    /// Converts a node's position to window coordinates for SwiftUI overlays.
    private func screenPoint(of node: SKNode, offsetY: CGFloat = 0) -> CGPoint {
        guard let view, let parent = node.parent else { return .zero }
        let local = CGPoint(x: node.position.x, y: node.position.y + offsetY)
        let scenePoint = convert(local, from: parent)
        let viewPoint = convertPoint(toView: scenePoint)
        return view.convert(viewPoint, to: nil)
    }
}
