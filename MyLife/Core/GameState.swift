import Foundation

/// The complete, Codable snapshot of a player's game.
///
/// Saved as JSON inside a SwiftData `SaveSlot`. Every field is decoded with a
/// default, so saves from older versions keep loading when new fields are added.
struct GameState: Codable, Equatable, Sendable {
    static let currentVersion = 1

    var version: Int
    var coins: Int
    var totalXP: Int
    var unlockedRooms: Set<RoomID>
    /// Objects that have been cleaned (repaired objects stay in this set too).
    var cleanedObjects: Set<HouseObjectID>
    var repairedObjects: Set<HouseObjectID>
    /// Rooms where every object is repaired. The completion bonus is paid once, when a room is added here.
    var completedRooms: Set<RoomID>
    /// The pets living in the house, in the order they moved in.
    var pets: [PetKind]
    /// Ingredients in the pantry (missing key = none).
    var ingredients: [IngredientID: Int]
    var ownedDecor: Set<DecorID>
    /// Guests waiting in front of the house, in arrival order.
    var guests: [GuestVisit]
    /// How many times each guest has been served.
    var friendship: [GuestID: Int]
    /// Shifts finished in each job (drives the job level).
    var jobShifts: [JobID: Int]
    /// The car's colour, and the colours bought in the garage.
    var carPaint: CarPaint
    var ownedCarPaints: Set<CarPaint>
    /// Hearts and today's visits with each simulated friend.
    var friends: [FriendID: FriendProgress]
    /// Today's tasks (nil until the first draw).
    var dailyTasks: DailyTasks?
    /// Steps claimed of each long-term goal.
    var achievementSteps: [Achievement: Int]
    /// Every dish ever made (sold or served).
    var dishesCooked: Int
    /// The farm (nil until bought).
    var farm: FarmState?
    /// The zoo (nil until bought).
    var zoo: ZooState?
    var flags: Set<GameFlag>
    var settings: GameSettings
    var createdAt: Date
    var lastPlayedAt: Date
}

extension GameState {

    static func newGame(now: Date = .now) -> GameState {
        GameState(
            version: currentVersion,
            coins: GameBalance.startingCoins,
            totalXP: 0,
            unlockedRooms: GameBalance.startingRooms,
            cleanedObjects: [],
            repairedObjects: [],
            completedRooms: [],
            pets: [],
            ingredients: [:],
            ownedDecor: [],
            guests: [],
            friendship: [:],
            jobShifts: [:],
            carPaint: .red,
            ownedCarPaints: [.red],
            friends: [:],
            dailyTasks: nil,
            achievementSteps: [:],
            dishesCooked: 0,
            farm: nil,
            zoo: nil,
            flags: [],
            settings: GameSettings(),
            createdAt: now,
            lastPlayedAt: now
        )
    }

    /// Upgrades an older save to the current format.
    static func migrated(_ state: GameState) -> GameState {
        var state = state
        // Future migrations go here, keyed on `state.version`.
        state.version = currentVersion
        return state
    }

    init(from decoder: Decoder) throws {
        let fresh = GameState.newGame()
        let container = try decoder.container(keyedBy: CodingKeys.self)
        version = try container.decodeIfPresent(Int.self, forKey: .version) ?? 1
        coins = try container.decodeIfPresent(Int.self, forKey: .coins) ?? fresh.coins
        totalXP = try container.decodeIfPresent(Int.self, forKey: .totalXP) ?? fresh.totalXP
        unlockedRooms = try Self.decodeSet(container, .unlockedRooms) ?? fresh.unlockedRooms
        cleanedObjects = try Self.decodeSet(container, .cleanedObjects) ?? fresh.cleanedObjects
        repairedObjects = try Self.decodeSet(container, .repairedObjects) ?? fresh.repairedObjects
        completedRooms = try Self.decodeSet(container, .completedRooms) ?? fresh.completedRooms
        flags = try Self.decodeSet(container, .flags) ?? fresh.flags
        if let rawPets = try container.decodeIfPresent([String].self, forKey: .pets) {
            var seen: Set<PetKind> = []
            pets = rawPets.compactMap(PetKind.init(rawValue:)).filter { seen.insert($0).inserted }
        } else {
            pets = fresh.pets
        }
        if let rawIngredients = try container.decodeIfPresent([String: Int].self, forKey: .ingredients) {
            var pantry: [IngredientID: Int] = [:]
            for (key, amount) in rawIngredients {
                if let ingredient = IngredientID(rawValue: key), amount > 0 { pantry[ingredient] = amount }
            }
            ingredients = pantry
        } else {
            ingredients = fresh.ingredients
        }
        ownedDecor = try Self.decodeSet(container, .ownedDecor) ?? fresh.ownedDecor
        // Waiting guests are easy to replace, so an unreadable list just starts empty.
        if let rawGuests = (try? container.decodeIfPresent([[String: String]].self, forKey: .guests)) ?? nil {
            var waiting: [GuestVisit] = []
            for raw in rawGuests {
                guard let guest = raw["guest"].flatMap(GuestID.init(rawValue:)),
                      let wish = raw["wish"].flatMap(RecipeID.init(rawValue:)),
                      !waiting.contains(where: { $0.guest == guest }) else { continue }
                waiting.append(GuestVisit(guest: guest, wish: wish))
            }
            guests = waiting
        } else {
            guests = fresh.guests
        }
        if let rawFriendship = try container.decodeIfPresent([String: Int].self, forKey: .friendship) {
            var serves: [GuestID: Int] = [:]
            for (key, count) in rawFriendship {
                if let guest = GuestID(rawValue: key), count > 0 { serves[guest] = count }
            }
            friendship = serves
        } else {
            friendship = fresh.friendship
        }
        if let rawShifts = try container.decodeIfPresent([String: Int].self, forKey: .jobShifts) {
            var shifts: [JobID: Int] = [:]
            for (key, count) in rawShifts {
                if let job = JobID(rawValue: key), count > 0 { shifts[job] = count }
            }
            jobShifts = shifts
        } else {
            jobShifts = fresh.jobShifts
        }
        // Locals, not `self`, inside closures: the initializer hasn't set every property yet.
        let paints: Set<CarPaint> = (try Self.decodeSet(container, .ownedCarPaints) ?? fresh.ownedCarPaints).union([.red])
        let paint = (try? container.decodeIfPresent(String.self, forKey: .carPaint)).flatMap { $0 }.flatMap(CarPaint.init(rawValue:))
        ownedCarPaints = paints
        if let paint, paints.contains(paint) {
            carPaint = paint
        } else {
            carPaint = fresh.carPaint
        }
        if let rawFriends = (try? container.decodeIfPresent([String: FriendProgress].self, forKey: .friends)) ?? nil {
            var progress: [FriendID: FriendProgress] = [:]
            for (key, value) in rawFriends {
                if let friend = FriendID(rawValue: key) { progress[friend] = value }
            }
            friends = progress
        } else {
            friends = fresh.friends
        }
        // Today's tasks are easy to draw again, so an unreadable set is simply dropped.
        dailyTasks = (try? container.decodeIfPresent(DailyTasks.self, forKey: .dailyTasks)) ?? nil
        if let rawSteps = (try? container.decodeIfPresent([String: Int].self, forKey: .achievementSteps)) ?? nil {
            var steps: [Achievement: Int] = [:]
            for (key, count) in rawSteps {
                if let achievement = Achievement(rawValue: key), count > 0 { steps[achievement] = count }
            }
            achievementSteps = steps
        } else {
            achievementSteps = fresh.achievementSteps
        }
        dishesCooked = max(0, (try? container.decodeIfPresent(Int.self, forKey: .dishesCooked)) ?? 0)
        // `FarmState` decodes leniently itself; `try?` only guards against a completely broken entry.
        farm = (try? container.decodeIfPresent(FarmState.self, forKey: .farm)) ?? nil
        zoo = (try? container.decodeIfPresent(ZooState.self, forKey: .zoo)) ?? nil
        settings = try container.decodeIfPresent(GameSettings.self, forKey: .settings) ?? fresh.settings
        createdAt = try container.decodeIfPresent(Date.self, forKey: .createdAt) ?? fresh.createdAt
        lastPlayedAt = try container.decodeIfPresent(Date.self, forKey: .lastPlayedAt) ?? fresh.lastPlayedAt
    }

    /// Decodes a set of string enums as raw strings, so unknown values from newer builds
    /// are skipped instead of failing. Returns nil when the key is missing (older saves).
    private static func decodeSet<Value: RawRepresentable & Hashable>(
        _ container: KeyedDecodingContainer<CodingKeys>,
        _ key: CodingKeys
    ) throws -> Set<Value>? where Value.RawValue == String {
        guard let raw = try container.decodeIfPresent([String].self, forKey: key) else { return nil }
        return Set(raw.compactMap(Value.init(rawValue:)))
    }
}

/// One-off story beats and tutorial steps the player has completed.
enum GameFlag: String, Codable, Sendable {
    case welcomeGiftClaimed
    case cookedFirstDish
}

struct GameSettings: Codable, Equatable, Sendable {
    var soundOn = true
    var musicOn = true
    var hapticsOn = true
}

extension GameSettings {
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        soundOn = try container.decodeIfPresent(Bool.self, forKey: .soundOn) ?? true
        musicOn = try container.decodeIfPresent(Bool.self, forKey: .musicOn) ?? true
        hapticsOn = try container.decodeIfPresent(Bool.self, forKey: .hapticsOn) ?? true
    }
}
