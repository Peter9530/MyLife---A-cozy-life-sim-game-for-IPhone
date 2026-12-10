import Foundation

/// The single source of truth for every tunable number in the game:
/// prices, rewards, the XP curve and unlock levels.
/// Change numbers here (and note why in `Hukommelse/balance.md`).
enum GameBalance {

    // MARK: - New game

    static let startingCoins = 150
    static let startingRooms: Set<RoomID> = [.livingRoom, .kitchen]

    // MARK: - Levels & XP

    static let maxLevel = 60
    static let maxCoins = 99_999_999

    /// XP needed to go from `level` to `level + 1`.
    /// Gentle start (30, 55, 95 …) that grows steadily so later levels feel earned.
    static func xpToNextLevel(from level: Int) -> Int {
        let l = Double(max(1, level))
        let raw = 30.0 + 25.0 * pow(l - 1.0, 1.35)
        return Int((raw / 5.0).rounded()) * 5
    }

    // MARK: - Rooms

    /// Player level at which a room *can* be unlocked.
    static func unlockLevel(for room: RoomID) -> Int {
        switch room {
        case .livingRoom, .kitchen: 1
        case .bathroom: 6
        case .bedroom: 8
        case .garden: 11
        }
    }

    /// Coins needed to take the boards off a locked room (once its level is reached
    /// and every open room is renovated).
    static func unlockCost(for room: RoomID) -> Int {
        switch room {
        case .livingRoom, .kitchen: 0
        case .bathroom: 150
        case .bedroom: 180
        case .garden: 250
        }
    }

    /// XP for opening a room.
    static func unlockReward(for room: RoomID) -> Reward {
        switch room {
        case .livingRoom, .kitchen: Reward()
        case .bathroom: Reward(xp: 30)
        case .bedroom: Reward(xp: 50)
        case .garden: Reward(xp: 80)
        }
    }

    /// Paid once when the last object in a room is repaired.
    static func completionBonus(for room: RoomID) -> Reward {
        switch room {
        case .livingRoom, .kitchen: Reward(coins: 120, xp: 60)
        case .bathroom: Reward(coins: 250, xp: 100)
        case .bedroom: Reward(coins: 350, xp: 300)
        case .garden: Reward(coins: 400, xp: 300)
        }
    }

    // MARK: - Cleaning & repairing

    /// Taps needed to scrub a dirty object clean.
    static let scrubsToClean = 3

    struct ObjectEconomy: Sendable {
        /// Earned when the object is scrubbed clean (free).
        let clean: Reward
        /// Coins the repair costs.
        let repairCost: Int
        /// XP earned by repairing.
        let repairXP: Int
    }

    /// Until jobs arrive (milestone 6) cleaning is the only coin income, so in every room
    /// the cleaning coins plus what the player carries in must cover all repairs.
    /// `RenovationTests.fullHousePlaythroughNeverGetsStuck` checks this.
    static func economy(for object: HouseObjectID) -> ObjectEconomy {
        switch object {
        // Living room + kitchen: the player starts with 150 + 100 (gift) coins.
        case .sofa: ObjectEconomy(clean: Reward(coins: 15, xp: 15), repairCost: 55, repairXP: 55)
        case .rug: ObjectEconomy(clean: Reward(coins: 10, xp: 10), repairCost: 30, repairXP: 35)
        case .lamp: ObjectEconomy(clean: Reward(coins: 10, xp: 10), repairCost: 30, repairXP: 35)
        case .picture: ObjectEconomy(clean: Reward(coins: 10, xp: 10), repairCost: 30, repairXP: 35)
        case .fridge: ObjectEconomy(clean: Reward(coins: 15, xp: 15), repairCost: 55, repairXP: 55)
        case .counter: ObjectEconomy(clean: Reward(coins: 15, xp: 15), repairCost: 55, repairXP: 55)
        case .stove: ObjectEconomy(clean: Reward(coins: 15, xp: 15), repairCost: 55, repairXP: 55)
        // Bathroom
        case .bathtub: ObjectEconomy(clean: Reward(coins: 35, xp: 30), repairCost: 90, repairXP: 120)
        case .sink: ObjectEconomy(clean: Reward(coins: 30, xp: 25), repairCost: 70, repairXP: 110)
        case .mirror: ObjectEconomy(clean: Reward(coins: 20, xp: 20), repairCost: 35, repairXP: 80)
        // Bedroom
        case .bed: ObjectEconomy(clean: Reward(coins: 60, xp: 60), repairCost: 110, repairXP: 330)
        case .wardrobe: ObjectEconomy(clean: Reward(coins: 50, xp: 50), repairCost: 80, repairXP: 300)
        case .nightstand: ObjectEconomy(clean: Reward(coins: 40, xp: 40), repairCost: 30, repairXP: 210)
        // Garden
        case .fence: ObjectEconomy(clean: Reward(coins: 80, xp: 80), repairCost: 140, repairXP: 300)
        case .bench: ObjectEconomy(clean: Reward(coins: 60, xp: 60), repairCost: 100, repairXP: 260)
        case .mailbox: ObjectEconomy(clean: Reward(coins: 50, xp: 50), repairCost: 50, repairXP: 200)
        }
    }

    static func cleanReward(for object: HouseObjectID) -> Reward { economy(for: object).clean }
    static func repairCost(for object: HouseObjectID) -> Int { economy(for: object).repairCost }
    static func repairReward(for object: HouseObjectID) -> Reward { Reward(xp: economy(for: object).repairXP) }

    // MARK: - Pets

    /// How many pets live in the house: the one picked at the start, plus one per room opened since.
    /// Pets are free; they are a reward for growing the home, not a coin sink.
    static func petCapacity(unlockedRooms: Set<RoomID>) -> Int {
        1 + unlockedRooms.subtracting(startingRooms).count
    }

    // MARK: - Expansions (long-term goals)

    static let farmUnlockLevel = 25
    static let farmPrice = 250_000
    static let zooUnlockLevel = 40
    static let zooPrice = 1_500_000

    // MARK: - Rewards

    /// The gift waiting in the living room on the very first launch.
    /// Exactly enough XP for level 2, so the first minute ends with a level-up.
    static let welcomeGift = Reward(coins: 100, xp: 30)

    // MARK: - Unlock announcements

    /// What becomes available when the player reaches `level` (shown in the level-up popup).
    static func unlocks(atLevel level: Int) -> [UnlockInfo] {
        var result: [UnlockInfo] = RoomID.allCases
            .filter { unlockLevel(for: $0) == level && !startingRooms.contains($0) }
            .map { UnlockInfo(icon: $0.icon, title: $0.displayName) }
        if level == farmUnlockLevel { result.append(UnlockInfo(icon: "leaf.fill", title: "Gården kan købes")) }
        if level == zooUnlockLevel { result.append(UnlockInfo(icon: "pawprint.fill", title: "Zoo kan købes")) }
        return result
    }
}

struct UnlockInfo: Sendable {
    let icon: String
    let title: LocalizedStringResource
}
