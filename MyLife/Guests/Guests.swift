import Foundation

/// A neighbour who drops by and wishes for a dish. Guests come back again and again,
/// and grow fonder of the player each time they are served.
enum GuestID: String, Codable, CaseIterable, Sendable, Identifiable, CodingKeyRepresentable {
    case anna, mads, freja, oskar, ida, karl

    var id: String { rawValue }

    var name: LocalizedStringResource {
        switch self {
        case .anna: "Anna"
        case .mads: "Mads"
        case .freja: "Freja"
        case .oskar: "Oskar"
        case .ida: "Ida"
        case .karl: "Karl"
        }
    }

    /// The dish this guest asks for most often (once the player can cook it).
    var favorite: RecipeID {
        switch self {
        case .anna: .pancakes
        case .mads: .pizza
        case .freja: .applePie
        case .oskar: .tomatoSoup
        case .ida: .layerCake
        case .karl: .bakedPotato
        }
    }
}

/// Names of the friendship levels (0 = just met).
enum Friendship {
    static func title(level: Int) -> LocalizedStringResource {
        switch level {
        case ...0: "Ny gæst"
        case 1: "Bekendt"
        case 2: "Ven"
        default: "Bedste ven"
        }
    }
}

/// A guest waiting in front of the house, and the dish they wish for.
struct GuestVisit: Codable, Equatable, Sendable, Identifiable {
    var guest: GuestID
    var wish: RecipeID

    var id: GuestID { guest }
}

/// What serving a guest gave.
struct ServeOutcome: Equatable, Sendable {
    /// Dish payment with the guest bonus, plus the friendship gift if one was reached.
    var reward: Reward
    /// The friendship level this serve reached, if it was a new one.
    var newFriendshipLevel: Int?
}

extension GameState {

    /// Guests start coming once the player can cook.
    var guestsCanVisit: Bool { kitchenIsOpen }

    func serves(of guest: GuestID) -> Int {
        friendship[guest] ?? 0
    }

    func friendshipLevel(of guest: GuestID) -> Int {
        GameBalance.friendshipLevel(serves: serves(of: guest))
    }

    func visit(of guest: GuestID) -> GuestVisit? {
        guests.first { $0.guest == guest }
    }

    /// The first waiting guest who wishes for this dish.
    func guestWishing(_ recipe: RecipeID) -> GuestVisit? {
        guests.first { $0.wish == recipe }
    }

    /// Dishes guests may wish for: everything the player's level allows, except the free oatmeal.
    var wishableRecipes: [RecipeID] {
        RecipeID.allCases.filter { $0 != .oatmeal && GameBalance.recipe($0).level <= level }
    }

    /// Fills the free spots in front of the house with new guests. `excluding` (the guest who
    /// just left) only comes back if nobody else can. Returns the newcomers.
    @discardableResult
    mutating func inviteGuests<R: RandomNumberGenerator>(excluding: GuestID? = nil, using generator: inout R) -> [GuestVisit] {
        guard guestsCanVisit else { return [] }
        let wishes = wishableRecipes
        guard !wishes.isEmpty else { return [] }
        var arrived: [GuestVisit] = []
        while guests.count < GameBalance.guestSlots(level: level) {
            let free = GuestID.allCases.filter { visit(of: $0) == nil }
            let preferred = free.filter { $0 != excluding }
            guard let guest = (preferred.isEmpty ? free : preferred).randomElement(using: &generator) else { break }
            let wish: RecipeID
            if wishes.contains(guest.favorite) && Double.random(in: 0..<1, using: &generator) < GameBalance.favoriteWishChance {
                wish = guest.favorite
            } else {
                wish = wishes.randomElement(using: &generator) ?? guest.favorite
            }
            let newcomer = GuestVisit(guest: guest, wish: wish)
            guests.append(newcomer)
            arrived.append(newcomer)
        }
        return arrived
    }

    /// Serves a waiting guest the dish they wished for: uses the ingredients, pays with the
    /// guest bonus and raises the friendship. Nil if the guest isn't waiting or the dish can't be made.
    mutating func serve(_ guest: GuestID, stars: Int) -> ServeOutcome? {
        guard let index = guests.firstIndex(where: { $0.guest == guest }) else { return nil }
        let recipe = guests[index].wish
        guard cook(recipe, stars: stars) != nil else { return nil }
        guests.remove(at: index)

        let before = friendshipLevel(of: guest)
        friendship[guest, default: 0] += 1
        let after = friendshipLevel(of: guest)

        var reward = GameBalance.guestReward(recipe, stars: stars)
        var reached: Int?
        if after > before {
            reached = after
            reward = reward + GameBalance.friendshipGift(level: after)
            for (ingredient, amount) in GameBalance.friendshipGiftIngredients(for: guest) {
                ingredients[ingredient, default: 0] += amount
            }
        }
        return ServeOutcome(reward: reward, newFriendshipLevel: reached)
    }
}
