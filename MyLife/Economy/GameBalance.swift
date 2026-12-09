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
