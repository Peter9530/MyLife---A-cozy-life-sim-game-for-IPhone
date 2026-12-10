import CoreGraphics
import Foundation

/// A place on the town map. The player taps one and the car drives there.
enum TownPlace: String, CaseIterable, Sendable, Identifiable {
    case home, market, nailSalon, garage, makeupStudio, friends, farm, zoo

    var id: String { rawValue }

    var displayName: LocalizedStringResource {
        switch self {
        case .home: "Hjem"
        case .market: "Marked"
        case .nailSalon: "Neglesalon"
        case .garage: "Garage"
        case .makeupStudio: "Makeup-studie"
        case .friends: "Venner"
        case .farm: "Gården"
        case .zoo: "Zoo"
        }
    }

    var icon: String {
        switch self {
        case .home: "house.fill"
        case .market: "basket.fill"
        case .nailSalon: JobID.nails.icon
        case .garage: "wrench.and.screwdriver.fill"
        case .makeupStudio: JobID.makeup.icon
        case .friends: "person.2.fill"
        case .farm: "leaf.fill"
        case .zoo: "pawprint.fill"
        }
    }

    /// The job worked here, if any.
    var job: JobID? {
        switch self {
        case .nailSalon: .nails
        case .makeupStudio: .makeup
        default: nil
        }
    }

    /// Building colour on the map.
    var colorHex: UInt32 {
        switch self {
        case .home: 0xFFB38A
        case .market: 0x9ED9C3
        case .nailSalon: 0xFFC2CF
        case .garage: 0xA9D6F5
        case .makeupStudio: 0xC9B6F2
        case .friends: 0xFFE08A
        case .farm: 0xA8D89A
        case .zoo: 0xEBD3BA
        }
    }
}

/// Whether a place can be visited.
enum PlaceStatus: Equatable, Sendable {
    case open
    case needsLevel(Int)
    case needsJob(JobID, level: Int)
    /// A part of the game that isn't built yet.
    case comingLater
}

extension GameState {

    func placeStatus(_ place: TownPlace) -> PlaceStatus {
        if let job = place.job {
            switch jobStatus(job) {
            case .available: return .open
            case .needsLevel(let level): return .needsLevel(level)
            case .needsJob(let other, let level): return .needsJob(other, level: level)
            }
        }
        switch place {
        case .home, .market, .garage, .nailSalon, .makeupStudio: return .open
        case .friends:
            return level < GameBalance.friendsUnlockLevel ? .needsLevel(GameBalance.friendsUnlockLevel) : .open
        case .farm:
            // At the level it opens: the first visit offers to buy it.
            return farm == nil && level < GameBalance.farmUnlockLevel ? .needsLevel(GameBalance.farmUnlockLevel) : .open
        case .zoo:
            return zoo == nil && level < GameBalance.zooUnlockLevel ? .needsLevel(GameBalance.zooUnlockLevel) : .open
        }
    }
}

/// Where things are on the town map, in a fixed 390 × 680 design space (y down).
/// One main road runs up the middle; four streets cross it, with a place on each side.
enum TownLayout {
    static let size = CGSize(width: 390, height: 680)
    static let mainRoadX: CGFloat = 195
    static let streetYs: [CGFloat] = [160, 310, 460, 610]
    static let streetMinX: CGFloat = 36
    static let streetMaxX: CGFloat = 354

    /// Where the car stops for a place (on the street, in front of the door).
    static func door(of place: TownPlace) -> CGPoint {
        switch place {
        case .home: CGPoint(x: 86, y: streetYs[3])
        case .market: CGPoint(x: 304, y: streetYs[3])
        case .nailSalon: CGPoint(x: 86, y: streetYs[2])
        case .garage: CGPoint(x: 304, y: streetYs[2])
        case .makeupStudio: CGPoint(x: 86, y: streetYs[1])
        case .friends: CGPoint(x: 304, y: streetYs[1])
        case .farm: CGPoint(x: 86, y: streetYs[0])
        case .zoo: CGPoint(x: 304, y: streetYs[0])
        }
    }

    /// The building's centre: just above its door.
    static func building(of place: TownPlace) -> CGPoint {
        let door = door(of: place)
        return CGPoint(x: door.x, y: door.y - 58)
    }

    /// The roads between two places: along the street to the main road, up or down it, then along the other street.
    static func route(from start: TownPlace, to end: TownPlace) -> [CGPoint] {
        let a = door(of: start)
        let b = door(of: end)
        guard a != b else { return [a] }
        if a.y == b.y { return [a, b] }
        return [a, CGPoint(x: mainRoadX, y: a.y), CGPoint(x: mainRoadX, y: b.y), b]
    }

    static func length(of route: [CGPoint]) -> CGFloat {
        zip(route, route.dropFirst()).reduce(0) { $0 + hypot($1.1.x - $1.0.x, $1.1.y - $1.0.y) }
    }

    /// Seconds the drive takes.
    static func driveDuration(for route: [CGPoint]) -> TimeInterval {
        let length = length(of: route)
        guard length > 0 else { return 0 }
        return max(0.6, TimeInterval(length / GameBalance.carSpeed))
    }

    /// Where the car is (and which way it faces, in radians, 0 = right) a fraction of the way along a route.
    static func pose(on route: [CGPoint], progress: Double) -> (point: CGPoint, angle: Double) {
        guard let first = route.first else { return (.zero, 0) }
        guard route.count > 1 else { return (first, 0) }
        let total = length(of: route)
        var remaining = total * CGFloat(min(max(progress, 0), 1))
        var angle = 0.0
        for (from, to) in zip(route, route.dropFirst()) {
            let segment = hypot(to.x - from.x, to.y - from.y)
            angle = atan2(Double(to.y - from.y), Double(to.x - from.x))
            if remaining <= segment, segment > 0 {
                let t = remaining / segment
                return (CGPoint(x: from.x + (to.x - from.x) * t, y: from.y + (to.y - from.y) * t), angle)
            }
            remaining -= segment
        }
        return (route[route.count - 1], angle)
    }
}

// MARK: - Car paint

/// Cosmetic car colours from the garage.
enum CarPaint: String, Codable, CaseIterable, Sendable, Identifiable {
    case red, blue, green, yellow, purple, brown, gold

    var id: String { rawValue }

    var displayName: LocalizedStringResource {
        switch self {
        case .red: "Rød"
        case .blue: "Blå"
        case .green: "Grøn"
        case .yellow: "Gul"
        case .purple: "Lilla"
        case .brown: "Brun"
        case .gold: "Guld"
        }
    }

    var hex: UInt32 {
        switch self {
        case .red: 0xFF6F61
        case .blue: 0x5BA8DE
        case .green: 0x4FAE8E
        case .yellow: 0xFFD045
        case .purple: 0x9579D6
        case .brown: 0x9C6B4E
        case .gold: 0xE8B52E
        }
    }
}

enum CarPaintStatus: Equatable, Sendable {
    case selected
    case owned
    case needsLevel(Int)
    case available(cost: Int)
}

extension GameState {

    func carPaintStatus(_ paint: CarPaint) -> CarPaintStatus {
        if paint == carPaint { return .selected }
        if ownedCarPaints.contains(paint) { return .owned }
        let level = GameBalance.carPaintLevel(paint)
        if self.level < level { return .needsLevel(level) }
        return .available(cost: GameBalance.carPaintPrice(paint))
    }

    /// Buys a paint and puts it on the car. Returns the XP reward, or nil if it couldn't be bought.
    mutating func buyCarPaint(_ paint: CarPaint) -> Reward? {
        guard case .available(let cost) = carPaintStatus(paint), spend(cost) else { return nil }
        ownedCarPaints.insert(paint)
        carPaint = paint
        return Reward(xp: GameBalance.carPaintXP(paint))
    }

    /// Switches to a paint the player already owns.
    @discardableResult
    mutating func selectCarPaint(_ paint: CarPaint) -> Bool {
        guard ownedCarPaints.contains(paint) else { return false }
        carPaint = paint
        return true
    }
}
