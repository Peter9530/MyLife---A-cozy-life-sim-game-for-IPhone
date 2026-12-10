import CoreGraphics
import Foundation

/// A house pet. Pets are decoration: they roam the open rooms and enjoy being petted.
/// The player picks the first one at the start; another moves in every time a new room opens.
enum PetKind: String, Codable, CaseIterable, Sendable, Identifiable {
    case cat
    case dog
    case rabbit
    case guineaPig

    var id: String { rawValue }

    var displayName: LocalizedStringResource {
        switch self {
        case .cat: "Kat"
        case .dog: "Hund"
        case .rabbit: "Kanin"
        case .guineaPig: "Marsvin"
        }
    }

    /// The pet's own name.
    var petName: LocalizedStringResource {
        switch self {
        case .cat: "Misse"
        case .dog: "Bølle"
        case .rabbit: "Trampe"
        case .guineaPig: "Pip"
        }
    }

    var icon: String {
        switch self {
        case .cat: "cat.fill"
        case .dog: "dog.fill"
        case .rabbit: "hare.fill"
        case .guineaPig: "pawprint.fill"
        }
    }

    /// Sprite size in world units (the sofa is 240 × 140).
    var size: CGSize {
        switch self {
        case .cat: CGSize(width: 100, height: 80)
        case .dog: CGSize(width: 116, height: 92)
        case .rabbit: CGSize(width: 80, height: 92)
        case .guineaPig: CGSize(width: 74, height: 48)
        }
    }
}

extension GameState {

    /// True until the player has picked their first pet.
    var needsFirstPet: Bool { pets.isEmpty }

    /// Adopts the first pet (only possible while the player has none).
    @discardableResult
    mutating func adoptFirstPet(_ kind: PetKind) -> Bool {
        guard pets.isEmpty else { return false }
        pets.append(kind)
        return true
    }

    /// Moves in new pets until there is one per `GameBalance.petCapacity`. Returns the newcomers.
    /// Does nothing before the first pet is chosen.
    mutating func welcomeNewPets() -> [PetKind] {
        guard !pets.isEmpty else { return [] }
        var arrived: [PetKind] = []
        let capacity = GameBalance.petCapacity(unlockedRooms: unlockedRooms)
        while pets.count < capacity, let next = PetKind.allCases.first(where: { !pets.contains($0) }) {
            pets.append(next)
            arrived.append(next)
        }
        return arrived
    }
}
