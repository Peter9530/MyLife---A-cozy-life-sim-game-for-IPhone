import CoreGraphics
import Foundation

/// A piece of furniture (or garden feature) the player first cleans and then repairs.
enum HouseObjectID: String, Codable, CaseIterable, Sendable, Identifiable {
    // Living room
    case sofa, rug, lamp, picture
    // Kitchen
    case fridge, counter, stove
    // Bathroom
    case bathtub, sink, mirror
    // Bedroom
    case bed, wardrobe, nightstand
    // Garden
    case fence, bench, mailbox

    var id: String { rawValue }

    var room: RoomID {
        switch self {
        case .sofa, .rug, .lamp, .picture: .livingRoom
        case .fridge, .counter, .stove: .kitchen
        case .bathtub, .sink, .mirror: .bathroom
        case .bed, .wardrobe, .nightstand: .bedroom
        case .fence, .bench, .mailbox: .garden
        }
    }

    static func objects(in room: RoomID) -> [HouseObjectID] {
        allCases.filter { $0.room == room }
    }

    var displayName: LocalizedStringResource {
        switch self {
        case .sofa: "Sofa"
        case .rug: "Tæppe"
        case .lamp: "Lampe"
        case .picture: "Maleri"
        case .fridge: "Køleskab"
        case .counter: "Køkkenbord"
        case .stove: "Komfur"
        case .bathtub: "Badekar"
        case .sink: "Håndvask"
        case .mirror: "Spejl"
        case .bed: "Seng"
        case .wardrobe: "Klædeskab"
        case .nightstand: "Natbord"
        case .fence: "Hegn"
        case .bench: "Havebænk"
        case .mailbox: "Postkasse"
        }
    }

    /// The name with the Danish definite ending, for use inside sentences ("Sæt sofaen i stand").
    var definiteName: LocalizedStringResource {
        switch self {
        case .sofa: "sofaen"
        case .rug: "tæppet"
        case .lamp: "lampen"
        case .picture: "maleriet"
        case .fridge: "køleskabet"
        case .counter: "køkkenbordet"
        case .stove: "komfuret"
        case .bathtub: "badekarret"
        case .sink: "håndvasken"
        case .mirror: "spejlet"
        case .bed: "sengen"
        case .wardrobe: "klædeskabet"
        case .nightstand: "natbordet"
        case .fence: "hegnet"
        case .bench: "havebænken"
        case .mailbox: "postkassen"
        }
    }

    var icon: String {
        switch self {
        case .sofa: "sofa.fill"
        case .rug: "rectangle.fill"
        case .lamp: "lamp.floor.fill"
        case .picture: "photo.artframe"
        case .fridge: "refrigerator.fill"
        case .counter: "cabinet.fill"
        case .stove: "stove.fill"
        case .bathtub: "bathtub.fill"
        case .sink: "sink.fill"
        case .mirror: "oval.portrait.fill"
        case .bed: "bed.double.fill"
        case .wardrobe: "tshirt.fill"
        case .nightstand: "lamp.table.fill"
        case .fence: "rectangle.split.3x1.fill"
        case .bench: "chair.fill"
        case .mailbox: "envelope.fill"
        }
    }
}

/// Where an object is in its clean-up: dirty → clean → repaired.
enum ObjectStage: String, Sendable {
    case dirty
    case clean
    case repaired
}

/// Where and how big an object is, in room-local coordinates ((0, 0) is the room's center).
struct ObjectPlacement: Sendable {
    var position: CGPoint
    var size: CGSize
    /// 0 = the position is the bottom center (standing on the floor), 0.5 = the center.
    var anchorY: CGFloat = 0
    var z: CGFloat = 1
    /// Run-down objects can hang crooked; repaired ones are straight.
    var rundownRotation: CGFloat = 0
    /// Where the "tap me" bubble floats, relative to `position`. Nil = over the object's middle.
    var bubble: CGPoint? = nil
}

extension HouseLayout {

    /// The floor line inside a room, in room-local coordinates.
    static var roomFloorY: CGFloat { -roomSize.height / 2 + roomSize.height * 0.27 }

    static func placement(for object: HouseObjectID) -> ObjectPlacement {
        let floor = roomFloorY
        switch object {
        // Living room
        case .rug:
            return ObjectPlacement(position: CGPoint(x: -20, y: floor - 50), size: CGSize(width: 300, height: 70),
                                   anchorY: 0.5, z: 0, bubble: CGPoint(x: 110, y: 0))
        case .sofa:
            return ObjectPlacement(position: CGPoint(x: -60, y: floor - 46), size: CGSize(width: 240, height: 140), z: 2)
        case .lamp:
            return ObjectPlacement(position: CGPoint(x: -192, y: floor - 40), size: CGSize(width: 80, height: 200),
                                   bubble: CGPoint(x: 0, y: 150))
        case .picture:
            return ObjectPlacement(position: CGPoint(x: -70, y: 60), size: CGSize(width: 90, height: 74),
                                   anchorY: 0.5, rundownRotation: 0.12)
        // Kitchen
        case .fridge:
            return ObjectPlacement(position: CGPoint(x: -160, y: floor - 44), size: CGSize(width: 100, height: 210))
        case .counter:
            return ObjectPlacement(position: CGPoint(x: 10, y: floor - 44), size: CGSize(width: 210, height: 124))
        case .stove:
            return ObjectPlacement(position: CGPoint(x: 160, y: floor - 44), size: CGSize(width: 110, height: 128))
        // Bathroom
        case .bathtub:
            return ObjectPlacement(position: CGPoint(x: 60, y: floor - 44), size: CGSize(width: 230, height: 120))
        case .sink:
            return ObjectPlacement(position: CGPoint(x: -160, y: floor - 44), size: CGSize(width: 90, height: 130), z: 2)
        case .mirror:
            return ObjectPlacement(position: CGPoint(x: -160, y: 56), size: CGSize(width: 76, height: 92),
                                   anchorY: 0.5, rundownRotation: -0.08)
        // Bedroom
        case .bed:
            return ObjectPlacement(position: CGPoint(x: -40, y: floor - 44), size: CGSize(width: 240, height: 130))
        case .nightstand:
            return ObjectPlacement(position: CGPoint(x: -190, y: floor - 44), size: CGSize(width: 56, height: 80), z: 2)
        case .wardrobe:
            return ObjectPlacement(position: CGPoint(x: 160, y: floor - 44), size: CGSize(width: 110, height: 210))
        // Garden (the garden rect is 520 × 300)
        case .fence:
            return ObjectPlacement(position: CGPoint(x: 0, y: -60), size: CGSize(width: 504, height: 140), z: 0,
                                   bubble: CGPoint(x: 40, y: 80))
        case .bench:
            return ObjectPlacement(position: CGPoint(x: -110, y: -112), size: CGSize(width: 150, height: 84), z: 2)
        case .mailbox:
            return ObjectPlacement(position: CGPoint(x: 190, y: -112), size: CGSize(width: 56, height: 120), z: 2)
        }
    }
}
