import Foundation

enum RoomID: String, Codable, CaseIterable, Sendable, Identifiable {
    case livingRoom
    case kitchen
    case bathroom
    case bedroom
    case garden

    var id: String { rawValue }

    var displayName: LocalizedStringResource {
        switch self {
        case .livingRoom: "Stue"
        case .kitchen: "Køkken"
        case .bathroom: "Badeværelse"
        case .bedroom: "Soveværelse"
        case .garden: "Have"
        }
    }

    /// The name with the Danish definite ending, for use inside sentences ("Gør rent i stuen").
    var definiteName: LocalizedStringResource {
        switch self {
        case .livingRoom: "stuen"
        case .kitchen: "køkkenet"
        case .bathroom: "badeværelset"
        case .bedroom: "soveværelset"
        case .garden: "haven"
        }
    }

    /// Headline of the celebration when every object in the room is repaired.
    var completedTitle: LocalizedStringResource {
        switch self {
        case .livingRoom: "Stuen er sat i stand!"
        case .kitchen: "Køkkenet er sat i stand!"
        case .bathroom: "Badeværelset er sat i stand!"
        case .bedroom: "Soveværelset er sat i stand!"
        case .garden: "Haven er sat i stand!"
        }
    }

    var icon: String {
        switch self {
        case .livingRoom: "sofa.fill"
        case .kitchen: "frying.pan.fill"
        case .bathroom: "bathtub.fill"
        case .bedroom: "bed.double.fill"
        case .garden: "leaf.fill"
        }
    }

    var unlockLevel: Int { GameBalance.unlockLevel(for: self) }

    var isOutdoor: Bool { self == .garden }
}

/// How worn a room or object looks. A room becomes renovated when all its objects are repaired.
enum RoomCondition: String, Sendable {
    case rundown
    case renovated
}

/// Positions of everything in the house, in SpriteKit world coordinates (y up, ground at y = 0).
enum HouseLayout {
    static let roomSize = CGSize(width: 440, height: 340)
    static let wall: CGFloat = 26
    static let roofHeight: CGFloat = 250
    static let roofOverhang: CGFloat = 50
    static let gardenSize = CGSize(width: 520, height: 300)

    static var bodySize: CGSize {
        CGSize(width: roomSize.width * 2 + wall * 3, height: roomSize.height * 2 + wall * 3)
    }

    static var bodyRect: CGRect {
        CGRect(x: -bodySize.width / 2, y: 0, width: bodySize.width, height: bodySize.height)
    }

    static var roofSize: CGSize {
        CGSize(width: bodySize.width + roofOverhang * 2, height: roofHeight)
    }

    static let indoorRooms: [RoomID] = [.livingRoom, .kitchen, .bedroom, .bathroom]

    static func rect(for room: RoomID) -> CGRect {
        let body = bodyRect
        let leftX = body.minX + wall
        let rightX = body.minX + wall * 2 + roomSize.width
        let groundY = body.minY + wall
        let upperY = body.minY + wall * 2 + roomSize.height
        switch room {
        case .livingRoom: return CGRect(origin: CGPoint(x: leftX, y: groundY), size: roomSize)
        case .kitchen: return CGRect(origin: CGPoint(x: rightX, y: groundY), size: roomSize)
        case .bedroom: return CGRect(origin: CGPoint(x: leftX, y: upperY), size: roomSize)
        case .bathroom: return CGRect(origin: CGPoint(x: rightX, y: upperY), size: roomSize)
        case .garden:
            return CGRect(origin: CGPoint(x: body.minX - 70 - gardenSize.width, y: -6), size: gardenSize)
        }
    }

    /// The area the camera may show.
    static var worldBounds: CGRect {
        CGRect(x: -1280, y: -380, width: 2560, height: 1800)
    }

    /// Where the camera starts: the two usable rooms, slightly below center to leave room for the roof.
    static var focusPoint: CGPoint {
        CGPoint(x: 0, y: bodySize.height * 0.5)
    }
}
