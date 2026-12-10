import CoreGraphics
import Foundation

/// A decoration bought in the shop. It appears in a fixed spot in its room.
enum DecorID: String, Codable, CaseIterable, Sendable, Identifiable {
    case plant, clock, herbs, cakeStand, towels, teddy, birdbath, gnome

    var id: String { rawValue }

    var room: RoomID {
        switch self {
        case .plant, .clock: .livingRoom
        case .herbs, .cakeStand: .kitchen
        case .towels: .bathroom
        case .teddy: .bedroom
        case .birdbath, .gnome: .garden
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
        }
    }
}

extension GameState {

    func decorStatus(_ decor: DecorID) -> DecorStatus {
        if ownedDecor.contains(decor) { return .owned }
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
