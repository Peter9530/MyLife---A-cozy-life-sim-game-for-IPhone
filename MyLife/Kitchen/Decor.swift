import CoreGraphics
import Foundation

/// A decoration bought in the shop (or given by a friend). It appears in a fixed spot in its room.
enum DecorID: String, Codable, CaseIterable, Sendable, Identifiable {
    case plant, clock, herbs, cakeStand, towels, teddy, birdbath, gnome
    // Unique gifts from best friends (milestone 8); never sold in the shop.
    case gramophone, copperPans, rubberDuck, fairyLights, birdhouse

    /// Decorations the shop sells.
    static var shopItems: [DecorID] { allCases.filter { $0.giftFrom == nil } }

    /// The friend who gives this decoration, if it can't be bought.
    var giftFrom: FriendID? {
        FriendID.allCases.first { $0.gift == self }
    }

    var id: String { rawValue }

    var room: RoomID {
        switch self {
        case .plant, .clock, .gramophone: .livingRoom
        case .herbs, .cakeStand, .copperPans: .kitchen
        case .towels, .rubberDuck: .bathroom
        case .teddy, .fairyLights: .bedroom
        case .birdbath, .gnome, .birdhouse: .garden
        }
    }

    var displayName: LocalizedStringResource {
        switch self {
        case .plant: "Stueplante"
        case .clock: "Vægur"
        case .herbs: "Krydderurter"
        case .cakeStand: "Kagefad"
        case .towels: "Håndklæder"
        case .teddy: "Bamse"
        case .birdbath: "Fuglebad"
        case .gnome: "Havenisse"
        case .gramophone: "Grammofon"
        case .copperPans: "Kobberpander"
        case .rubberDuck: "Badeand"
        case .fairyLights: "Lyskæde"
        case .birdhouse: "Fuglehus"
        }
    }
}

/// Whether a decoration can be bought.
enum DecorStatus: Equatable, Sendable {
    case owned
    /// The room isn't open yet.
    case needsRoom(RoomID)
    case needsLevel(Int)
    case available(cost: Int)
    /// Only a best friend can give it.
    case giftOnly(FriendID)
}

extension HouseLayout {

    /// Where decorations sit, in room-local coordinates (same system as furniture).
    static func placement(for decor: DecorID) -> ObjectPlacement {
        let floor = roomFloorY
        switch decor {
        case .plant:
            return ObjectPlacement(position: CGPoint(x: 168, y: floor - 44), size: CGSize(width: 70, height: 120))
        case .clock:
            return ObjectPlacement(position: CGPoint(x: 185, y: 128), size: CGSize(width: 60, height: 60), anchorY: 0.5)
        case .herbs:
            return ObjectPlacement(position: CGPoint(x: 0, y: 8), size: CGSize(width: 100, height: 44))
        case .cakeStand:
            return ObjectPlacement(position: CGPoint(x: -160, y: floor - 44 + 205), size: CGSize(width: 64, height: 44))
        case .towels:
            return ObjectPlacement(position: CGPoint(x: -62, y: 4), size: CGSize(width: 70, height: 84))
        case .teddy:
            return ObjectPlacement(position: CGPoint(x: 30, y: floor + 20), size: CGSize(width: 50, height: 56), z: 3)
        case .birdbath:
            return ObjectPlacement(position: CGPoint(x: 70, y: -112), size: CGSize(width: 70, height: 90), z: 2)
        case .gnome:
            return ObjectPlacement(position: CGPoint(x: -222, y: -118), size: CGSize(width: 48, height: 72), z: 3)
        case .gramophone:
            return ObjectPlacement(position: CGPoint(x: 98, y: floor - 44), size: CGSize(width: 60, height: 84), z: 2)
        case .copperPans:
            return ObjectPlacement(position: CGPoint(x: 160, y: 72), size: CGSize(width: 100, height: 56), anchorY: 0.5)
        case .rubberDuck:
            return ObjectPlacement(position: CGPoint(x: 150, y: -10), size: CGSize(width: 40, height: 36), z: 3)
        case .fairyLights:
            return ObjectPlacement(position: CGPoint(x: 0, y: 142), size: CGSize(width: 400, height: 32), anchorY: 0.5)
        case .birdhouse:
            return ObjectPlacement(position: CGPoint(x: 0, y: -118), size: CGSize(width: 50, height: 110), z: 2)
        }
    }
}

extension GameState {

    func decorStatus(_ decor: DecorID) -> DecorStatus {
        if ownedDecor.contains(decor) { return .owned }
        if let friend = decor.giftFrom { return .giftOnly(friend) }
        if !unlockedRooms.contains(decor.room) { return .needsRoom(decor.room) }
        let level = GameBalance.decorLevel(decor)
        if self.level < level { return .needsLevel(level) }
        return .available(cost: GameBalance.decorPrice(decor))
    }

    /// Buys a decoration. Returns the XP reward to grant, or nil if it couldn't be bought.
    mutating func buyDecor(_ decor: DecorID) -> Reward? {
        guard kitchenIsOpen, case .available(let cost) = decorStatus(decor), spend(cost) else { return nil }
        ownedDecor.insert(decor)
        return Reward(xp: GameBalance.decorXP(decor))
    }
}
